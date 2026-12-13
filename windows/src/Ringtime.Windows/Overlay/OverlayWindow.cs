using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Overlay;

/// <summary>
/// One timer on screen: borderless, see-through, always on top, never in the taskbar or Alt+Tab, and never
/// taking focus from the game. Outside edit mode clicks go through it to the game.
/// </summary>
internal sealed class OverlayWindow : Window
{
    private readonly OverlayTimerBox _box = new();
    private OverlayFrame _frame;
    private bool _clickThrough = true;

    public OverlayWindow(OverlayFrame frame)
    {
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        ShowActivated = false;
        ResizeMode = ResizeMode.NoResize;
        Content = _box;
        _frame = frame;
        Width = frame.Width;
        Height = frame.Height;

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

    private nint Handle => new WindowInteropHelper(this).Handle;

    public void SetFrame(OverlayFrame frame)
    {
        if (frame == _frame)
        {
            return;
        }

        _frame = frame;
        Width = frame.Width;
        Height = frame.Height;
        ApplyPosition();
    }

    public void SetClickThrough(bool clickThrough)
    {
        if (clickThrough == _clickThrough)
        {
            return;
        }

        _clickThrough = clickThrough;
        ApplyStyles();
    }

    public void Render(TimerItem timer, DateTimeOffset now, bool editMode) => _box.Render(timer, now, editMode, Height);

    private void ApplyStyles()
    {
        var style = (long)Native.GetWindowLongPtr(Handle, Native.GWL_EXSTYLE) | Native.WS_EX_TOOLWINDOW | Native.WS_EX_NOACTIVATE;
        style = _clickThrough ? style | Native.WS_EX_TRANSPARENT : style & ~Native.WS_EX_TRANSPARENT;
        Native.SetWindowLongPtr(Handle, Native.GWL_EXSTYLE, (nint)style);
    }

    // WPF's Left and Top depend on the scale of the screen the window is on, so the saved spot is set in pixels.
    private void ApplyPosition() =>
        Native.SetWindowPos(Handle, 0, _frame.X, _frame.Y, 0, 0, Native.SWP_NOSIZE | Native.SWP_NOZORDER | Native.SWP_NOACTIVATE);
}
