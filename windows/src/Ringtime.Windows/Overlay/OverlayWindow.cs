using System.Windows;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Support;

namespace Ringtime.Overlay;

/// <summary>
/// One timer on screen: borderless, see-through, always on top, never in the taskbar or Alt+Tab, and never
/// taking focus from the game. Outside edit mode clicks go through it to the game.
/// </summary>
internal sealed class OverlayWindow : Window
{
    // Fully transparent pixels of a layered window let clicks through, so in edit mode the whole window gets
    // a background too faint to see, which also makes the strip's gaps and the rounded corners draggable.
    private static readonly Brush EditBackground = Frozen(new SolidColorBrush(Color.FromArgb(1, 0, 0, 0)));

    private readonly Grid _root = new();
    private readonly ShortcutStrip _strip = new() { Visibility = Visibility.Collapsed };
    private readonly OverlayTimerBox _box = new();
    private readonly OverlayDragResize _dragResize;
    private OverlayFrame _frame;
    private bool _editMode;

    public OverlayWindow(OverlayFrame frame)
    {
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        ShowActivated = false;
        ResizeMode = ResizeMode.NoResize;

        _root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        _root.RowDefinitions.Add(new RowDefinition());
        Grid.SetRow(_box, 1);
        _root.Children.Add(_strip);
        _root.Children.Add(_box);
        Content = _root;

        _frame = frame;
        _dragResize = new OverlayDragResize(this, () => _frame, Place, chosen => FrameChosen?.Invoke(chosen), OverlayMetrics.Resized);
        ApplySize();

        SourceInitialized += (_, _) =>
        {
            ApplyStyles();
            ApplyPosition();
        };
        // Crossing to a screen with another scale makes Windows move the window; keep it where it was put.
        DpiChanged += (_, _) => ApplyPosition();

        // Placed before it first shows, so it never flashes at a default spot.
        new WindowInteropHelper(this).EnsureHandle();
    }

    /// <summary>A move or resize the user finished; the strip is not part of it.</summary>
    public event Action<OverlayFrame>? FrameChosen;

    public bool IsDragging => _dragResize.IsDragging;

    private nint Handle => new WindowInteropHelper(this).Handle;

    public void SetFrame(OverlayFrame frame)
    {
        if (frame != _frame)
        {
            Place(frame);
        }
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
        _root.Background = editMode ? EditBackground : null;
        ApplyStyles();
        ApplySize();
        ApplyPosition();
    }

    public void Render(TimerItem timer, DateTimeOffset now) => _box.Render(timer, now, _editMode, _frame.Height);

    public void RenderShortcuts(int timerIndex, ShortcutSettings shortcuts, Localizer localizer) =>
        _strip.Render(timerIndex, _frame.Width, shortcuts, localizer);

    private void Place(OverlayFrame frame)
    {
        _frame = frame;
        ApplySize();
        ApplyPosition();
    }

    private void ApplySize()
    {
        Width = _frame.Width;
        Height = _frame.Height + (_editMode ? OverlayMetrics.EditStripHeight : 0);
    }

    private void ApplyStyles()
    {
        var style = (long)Native.GetWindowLongPtr(Handle, Native.GWL_EXSTYLE) | Native.WS_EX_TOOLWINDOW | Native.WS_EX_NOACTIVATE;
        style = _editMode ? style & ~Native.WS_EX_TRANSPARENT : style | Native.WS_EX_TRANSPARENT;
        Native.SetWindowLongPtr(Handle, Native.GWL_EXSTYLE, (nint)style);
    }

    // WPF's Left and Top depend on the scale of the screen the window is on, so the saved spot is set in pixels.
    // The strip goes above the saved spot, so the timer itself doesn't move when edit mode turns on.
    private void ApplyPosition()
    {
        var stripPixels = _editMode ? (int)Math.Round(OverlayMetrics.EditStripHeight * VisualTreeHelper.GetDpi(this).DpiScaleY) : 0;
        Native.SetWindowPos(Handle, 0, _frame.X, _frame.Y - stripPixels, 0, 0, Native.SWP_NOSIZE | Native.SWP_NOZORDER | Native.SWP_NOACTIVATE);
    }

    private static T Frozen<T>(T freezable) where T : Freezable
    {
        freezable.Freeze();
        return freezable;
    }
}
