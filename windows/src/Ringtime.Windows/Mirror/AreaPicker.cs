using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Shapes;
using Ringtime.Localization;
using Ringtime.Support;
using Ringtime.Views;

namespace Ringtime.Mirror;

/// <summary>
/// Dims every screen and lets the user drag a rectangle over the part to mirror. Esc or a right click cancels.
/// The rectangle is read in physical pixels, since it spans screens that may have different scales. An area
/// with no window under it keeps the picker open with a note, so the user can drag again right away.
/// </summary>
internal sealed class AreaPicker : Window
{
    private const int MinSide = 4;
    private const double HintTop = 48;

    private readonly Canvas _canvas = new() { Background = Frozen(new SolidColorBrush(Color.FromArgb(0x55, 0, 0, 0))) };
    private readonly Rectangle _selection = new()
    {
        Stroke = Frozen(new SolidColorBrush(Color.FromRgb(0x32, 0xE0, 0xD1))),
        StrokeThickness = 2,
        Fill = Frozen(new SolidColorBrush(Color.FromArgb(0x33, 0x32, 0xE0, 0xD1))),
        Visibility = Visibility.Collapsed,
    };

    private readonly TextBlock _hintText = new()
    {
        Text = TrExtension.Get(L10n.MirrorPickHint),
        Foreground = Brushes.White,
        FontSize = 14,
        TextWrapping = TextWrapping.Wrap,
        MaxWidth = 520,
        TextAlignment = TextAlignment.Center,
    };
    private readonly Border _hint;
    private readonly Func<Native.RECT, bool> _accepts;

    private Native.POINT _start;
    private bool _isDragging;

    private AreaPicker(Func<Native.RECT, bool> accepts)
    {
        _accepts = accepts;
        _hint = new Border
        {
            Background = Frozen(new SolidColorBrush(Color.FromRgb(0x0A, 0x22, 0x39))),
            CornerRadius = new CornerRadius(8),
            Padding = new Thickness(14, 8, 14, 8),
            Child = _hintText,
        };
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        ResizeMode = ResizeMode.NoResize;
        Cursor = Cursors.Cross;
        _canvas.Children.Add(_selection);
        _canvas.Children.Add(_hint);
        Content = _canvas;

        SourceInitialized += (_, _) => Native.SetWindowPos(
            new System.Windows.Interop.WindowInteropHelper(this).Handle, 0,
            Native.GetSystemMetrics(Native.SM_XVIRTUALSCREEN),
            Native.GetSystemMetrics(Native.SM_YVIRTUALSCREEN),
            Native.GetSystemMetrics(Native.SM_CXVIRTUALSCREEN),
            Native.GetSystemMetrics(Native.SM_CYVIRTUALSCREEN),
            Native.SWP_NOZORDER);
        Loaded += (_, _) =>
        {
            PlaceHint();
            Activate();
        };
    }

    private Native.RECT? Picked { get; set; }

    /// <summary>
    /// The chosen area in physical screen pixels, or null when cancelled. An area <paramref name="accepts"/>
    /// turns down is not returned: the picker stays open and says there is no window there.
    /// </summary>
    public static Native.RECT? Pick(Func<Native.RECT, bool> accepts)
    {
        var picker = new AreaPicker(accepts);
        picker.ShowDialog();
        return picker.Picked;
    }

    protected override void OnPreviewKeyDown(KeyEventArgs e)
    {
        if (e.Key == Key.Escape)
        {
            e.Handled = true;
            Close();
        }
    }

    protected override void OnMouseRightButtonDown(MouseButtonEventArgs e) => Close();

    protected override void OnMouseLeftButtonDown(MouseButtonEventArgs e)
    {
        if (!Native.GetCursorPos(out _start))
        {
            return;
        }

        _isDragging = true;
        CaptureMouse();
        Draw(_start);
        _selection.Visibility = Visibility.Visible;
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (_isDragging && Native.GetCursorPos(out var mouse))
        {
            Draw(mouse);
        }
    }

    protected override void OnMouseLeftButtonUp(MouseButtonEventArgs e)
    {
        if (!_isDragging || !Native.GetCursorPos(out var end))
        {
            return;
        }

        _isDragging = false;
        ReleaseMouseCapture();
        var area = Normalized(_start, end);
        if (area.Right - area.Left < MinSide || area.Bottom - area.Top < MinSide)
        {
            // A click without a drag: nothing to mirror yet, so the user can still drag.
            _selection.Visibility = Visibility.Collapsed;
            return;
        }

        if (!_accepts(area))
        {
            _selection.Visibility = Visibility.Collapsed;
            _hintText.Text = TrExtension.Get(L10n.MirrorNoWindow);
            PlaceHint();
            return;
        }

        Picked = area;
        Close();
    }

    // Centered at the top of the main screen, where the user looks first; the picker spans every screen.
    private void PlaceHint()
    {
        var monitor = Native.MonitorFromPoint(default, Native.MONITOR_DEFAULTTOPRIMARY);
        var info = new Native.MONITORINFO { Size = Marshal.SizeOf<Native.MONITORINFO>() };
        Native.GetMonitorInfo(monitor, ref info);
        var topLeft = PointFromScreen(new Point(info.Work.Left, info.Work.Top));
        var bottomRight = PointFromScreen(new Point(info.Work.Right, info.Work.Bottom));
        _hint.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
        Canvas.SetLeft(_hint, (topLeft.X + bottomRight.X - _hint.DesiredSize.Width) / 2);
        Canvas.SetTop(_hint, topLeft.Y + HintTop);
    }

    private void Draw(Native.POINT end)
    {
        var area = Normalized(_start, end);
        var topLeft = PointFromScreen(new Point(area.Left, area.Top));
        var bottomRight = PointFromScreen(new Point(area.Right, area.Bottom));
        Canvas.SetLeft(_selection, topLeft.X);
        Canvas.SetTop(_selection, topLeft.Y);
        _selection.Width = Math.Max(0, bottomRight.X - topLeft.X);
        _selection.Height = Math.Max(0, bottomRight.Y - topLeft.Y);
    }

    private static Native.RECT Normalized(Native.POINT a, Native.POINT b) => new()
    {
        Left = Math.Min(a.X, b.X),
        Top = Math.Min(a.Y, b.Y),
        Right = Math.Max(a.X, b.X),
        Bottom = Math.Max(a.Y, b.Y),
    };

    private static T Frozen<T>(T freezable) where T : Freezable
    {
        freezable.Freeze();
        return freezable;
    }
}
