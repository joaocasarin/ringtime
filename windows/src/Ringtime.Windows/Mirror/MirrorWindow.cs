using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using Ringtime.Models;
using Ringtime.Overlay;
using Ringtime.Support;

namespace Ringtime.Mirror;

/// <summary>
/// One mirrored area, drawn by the desktop compositor itself (a DWM thumbnail), so Ringtime never copies
/// pixels or touches the game. Placed and edited like a timer overlay: X and Y in physical pixels, the size in
/// device-independent pixels, click-through outside edit mode. In edit mode the mouse wheel sets its opacity.
/// </summary>
internal sealed class MirrorWindow : Window
{
    private const double SmallestWidth = 16;
    private const double EditBorder = 2;
    private const double OpacityStep = 0.1;
    public const double MinOpacity = 0.2;

    private static readonly Brush Teal = Frozen(new SolidColorBrush(Color.FromRgb(0x32, 0xE0, 0xD1)));
    private static readonly Brush Navy = Frozen(new SolidColorBrush(Color.FromRgb(0x0A, 0x22, 0x39)));
    // Fully transparent pixels of a layered window let clicks through, so in edit mode the mirror gets a
    // background too faint to see, which keeps it draggable even where the mirrored area is see-through.
    private static readonly Brush EditBackground = Frozen(new SolidColorBrush(Color.FromArgb(1, 0, 0, 0)));

    private readonly Guid _id;
    private nint _source;
    private int _sourceProcess;
    private readonly Grid _strip = new() { Height = OverlayMetrics.EditStripHeight, Background = Navy, Visibility = Visibility.Collapsed };
    private readonly Border _body = new();
    private readonly TextBlock _title = new()
    {
        Foreground = Brushes.White,
        FontSize = 11,
        Margin = new Thickness(6, 0, 0, 0),
        VerticalAlignment = VerticalAlignment.Center,
        TextTrimming = TextTrimming.CharacterEllipsis,
    };
    private readonly OverlayDragResize _dragResize;
    private OverlayFrame _frame;
    private bool _editMode;
    private nint _thumbnail;
    private double _mirrorOpacity = 1;

    public MirrorWindow(MirrorRecord record)
    {
        _id = record.Id;
        Program = record.Program;
        SourceTitle = record.Title;
        Area = record.Area;
        _frame = record.Frame;
        _mirrorOpacity = Math.Clamp(record.Opacity, MinOpacity, 1);
        OnlyWithSourceInFront = record.OnlyWithSourceInFront;
        WindowStyle = WindowStyle.None;
        // The same see-through window as the timer overlays, whose click-through already works; the
        // mirror's opacity is then the thumbnail's own, with the game showing through.
        AllowsTransparency = true;
        ResizeMode = ResizeMode.NoResize;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        ShowActivated = false;

        BuildStrip();
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition());
        Grid.SetRow(_body, 1);
        root.Children.Add(_strip);
        root.Children.Add(_body);
        Content = root;

        _dragResize = new OverlayDragResize(this, () => _frame, Place, chosen =>
        {
            _frame = chosen;
            Changed?.Invoke();
        }, Resized);
        ApplySize();

        SourceInitialized += (_, _) =>
        {
            ApplyStyles();
            ApplyPosition();
        };
        DpiChanged += (_, _) => ApplyPosition();
        SizeChanged += (_, _) => UpdateThumbnail();
        Closed += (_, _) => Disconnect();

        new WindowInteropHelper(this).EnsureHandle();
    }

    public event Action<MirrorWindow>? RemoveRequested;

    /// <summary>Raised when the user moves, resizes or fades the mirror on screen, so it is saved and the list follows.</summary>
    public event Action? Changed;

    public string Program { get; }

    public string SourceTitle { get; }

    public Native.RECT Area { get; }

    /// <summary>False once the mirrored window closes, until the program opens a window again.</summary>
    public bool IsConnected => _source != 0 && Native.IsWindow(_source);

    /// <summary>Still holds a window, which may have closed since.</summary>
    public bool HasSource => _source != 0;

    /// <summary>Hides the mirror while another program is in front, as when the game is minimized.</summary>
    public bool OnlyWithSourceInFront { get; set; }

    public MirrorRecord Record => new(_id, Program, SourceTitle, Area, _frame, _mirrorOpacity, OnlyWithSourceInFront);

    public double MirrorOpacity
    {
        get => _mirrorOpacity;
        set
        {
            _mirrorOpacity = Math.Clamp(value, MinOpacity, 1);
            RenderTitle();
            UpdateThumbnail();
        }
    }

    private nint Handle => new WindowInteropHelper(this).Handle;

    /// <summary>
    /// Compared by process, not window, so a dialog or a second window of the same program keeps the mirror.
    /// A minimized window can still be in front until another one is clicked.
    /// </summary>
    public bool SourceIsInFront(int frontProcess) =>
        IsConnected && _sourceProcess == frontProcess && !Native.IsIconic(_source);

    private double AspectRatio => (double)(Area.Bottom - Area.Top) / (Area.Right - Area.Left);

    public void Connect(nint source)
    {
        Disconnect();
        _source = source;
        Native.GetWindowThreadProcessId(source, out _sourceProcess);
        var result = Native.DwmRegisterThumbnail(Handle, source, out _thumbnail);
        Log.Info($"Mirror: connected to {Program} (0x{result:X8})");
        RenderTitle();
        UpdateThumbnail();
    }

    public void Disconnect()
    {
        if (_thumbnail != 0)
        {
            Native.DwmUnregisterThumbnail(_thumbnail);
            _thumbnail = 0;
        }

        _source = 0;
        _sourceProcess = 0;
        RenderTitle();
    }

    public void SetEditMode(bool editMode)
    {
        if (editMode == _editMode)
        {
            return;
        }

        _editMode = editMode;
        _dragResize.IsEnabled = editMode;
        _strip.Visibility = editMode ? Visibility.Visible : Visibility.Collapsed;
        _body.BorderBrush = editMode ? Teal : null;
        _body.BorderThickness = new Thickness(editMode ? EditBorder : 0);
        _body.Background = editMode ? EditBackground : null;
        ApplyStyles();
        ApplySize();
        ApplyPosition();
        UpdateThumbnail();
    }

    private void BuildStrip()
    {
        _strip.ColumnDefinitions.Add(new ColumnDefinition());
        _strip.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        RenderTitle();
        _strip.Children.Add(_title);

        // A plain text button: a WPF Button would pick up the Fluent padding, too tall for the strip.
        var remove = new TextBlock
        {
            Text = "",
            FontFamily = new FontFamily("Segoe Fluent Icons"),
            Foreground = Brushes.White,
            FontSize = 10,
            Padding = new Thickness(6, 0, 6, 0),
            VerticalAlignment = VerticalAlignment.Center,
            Cursor = Cursors.Hand,
            ToolTip = "Remove mirror",
        };
        remove.MouseLeftButtonDown += (_, e) =>
        {
            e.Handled = true;
            RemoveRequested?.Invoke(this);
        };
        Grid.SetColumn(remove, 1);
        _strip.Children.Add(remove);
    }

    protected override void OnMouseWheel(MouseWheelEventArgs e)
    {
        if (!_editMode)
        {
            return;
        }

        MirrorOpacity = (Math.Round(_mirrorOpacity / OpacityStep) + Math.Sign(e.Delta)) * OpacityStep;
        Changed?.Invoke();
        e.Handled = true;
    }

    private void RenderTitle() =>
        _title.Text = _source == 0 ? $"Waiting for {Program}" : $"Mirror {Math.Round(_mirrorOpacity * 100)}%";

    // The width leads and the height follows the picked area, so the mirror never looks stretched.
    private OverlayFrame Resized(OverlayFrame start, int deltaX, int deltaY, double scale)
    {
        var width = Math.Max(SmallestWidth, start.Width + deltaX / scale);
        return start with
        {
            Width = (int)Math.Round(width, MidpointRounding.AwayFromZero),
            Height = (int)Math.Round(width * AspectRatio, MidpointRounding.AwayFromZero),
        };
    }

    private void Place(OverlayFrame frame)
    {
        _frame = frame;
        ApplySize();
        ApplyPosition();
    }

    private void ApplySize()
    {
        Width = _frame.Width + (_editMode ? 2 * EditBorder : 0);
        Height = _frame.Height + (_editMode ? OverlayMetrics.EditStripHeight + 2 * EditBorder : 0);
    }

    private void ApplyStyles()
    {
        var style = (long)Native.GetWindowLongPtr(Handle, Native.GWL_EXSTYLE) | Native.WS_EX_TOOLWINDOW | Native.WS_EX_NOACTIVATE;
        style = _editMode ? style & ~Native.WS_EX_TRANSPARENT : style | Native.WS_EX_TRANSPARENT;
        Native.SetWindowLongPtr(Handle, Native.GWL_EXSTYLE, (nint)style);
    }

    // The strip and border go around the mirror, so the mirror itself doesn't move when edit mode turns on.
    private void ApplyPosition()
    {
        var scale = VisualTreeHelper.GetDpi(this).DpiScaleY;
        var offsetX = _editMode ? (int)Math.Round(EditBorder * scale) : 0;
        var offsetY = _editMode ? (int)Math.Round((OverlayMetrics.EditStripHeight + EditBorder) * scale) : 0;
        Native.SetWindowPos(Handle, 0, _frame.X - offsetX, _frame.Y - offsetY, 0, 0, Native.SWP_NOSIZE | Native.SWP_NOZORDER | Native.SWP_NOACTIVATE);
    }

    private void UpdateThumbnail()
    {
        if (_thumbnail == 0)
        {
            return;
        }

        // The destination is in this window's physical pixels, below the strip and inside the border.
        var dpi = VisualTreeHelper.GetDpi(this);
        var left = _editMode ? EditBorder : 0;
        var top = _editMode ? OverlayMetrics.EditStripHeight + EditBorder : 0;
        var properties = new Native.DWM_THUMBNAIL_PROPERTIES
        {
            Flags = Native.DWM_TNP_RECTDESTINATION | Native.DWM_TNP_RECTSOURCE | Native.DWM_TNP_OPACITY
                | Native.DWM_TNP_VISIBLE | Native.DWM_TNP_SOURCECLIENTAREAONLY,
            Destination = new Native.RECT
            {
                Left = (int)Math.Round(left * dpi.DpiScaleX),
                Top = (int)Math.Round(top * dpi.DpiScaleY),
                Right = (int)Math.Round((left + _frame.Width) * dpi.DpiScaleX),
                Bottom = (int)Math.Round((top + _frame.Height) * dpi.DpiScaleY),
            },
            Source = Area,
            Opacity = (byte)Math.Round(_mirrorOpacity * 255),
            Visible = 1,
            SourceClientAreaOnly = 0,
        };
        Native.DwmUpdateThumbnailProperties(_thumbnail, properties);
    }

    private static T Frozen<T>(T freezable) where T : Freezable
    {
        freezable.Freeze();
        return freezable;
    }
}
