using System.Windows;
using System.Windows.Input;
using System.Windows.Media;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Overlay;

/// <summary>
/// Edit mode on one overlay: dragging moves it, dragging the bottom-right corner resizes it.
/// Window.DragMove isn't used because it activates the window, which would take focus from the game.
/// </summary>
internal sealed class OverlayDragResize
{
    private readonly Window _window;
    private readonly Func<OverlayFrame> _frame;
    private readonly Action<OverlayFrame> _move;
    private readonly Action<OverlayFrame> _finish;
    private bool _isEnabled;
    private bool _isResizing;
    private Native.POINT _startMouse;
    private OverlayFrame _startFrame;

    public OverlayDragResize(Window window, Func<OverlayFrame> frame, Action<OverlayFrame> move, Action<OverlayFrame> finish)
    {
        _window = window;
        _frame = frame;
        _move = move;
        _finish = finish;
        window.MouseLeftButtonDown += OnMouseDown;
        window.MouseMove += OnMouseMove;
        window.MouseLeftButtonUp += (_, _) => Finish();
        // Capture can be taken away (another window grabs the mouse); what the user already saw is kept.
        window.LostMouseCapture += (_, _) => Finish();
    }

    public bool IsDragging { get; private set; }

    /// <summary>Turning it off mid-drag drops that drag without saving it.</summary>
    public bool IsEnabled
    {
        get => _isEnabled;
        set
        {
            _isEnabled = value;
            if (value)
            {
                return;
            }

            IsDragging = false;
            _window.ReleaseMouseCapture();
            _window.Cursor = null;
        }
    }

    private void OnMouseDown(object sender, MouseButtonEventArgs e)
    {
        if (!_isEnabled || !Native.GetCursorPos(out _startMouse))
        {
            return;
        }

        _isResizing = IsInResizeGrip(e.GetPosition(_window));
        _startFrame = _frame();
        IsDragging = true;
        _window.CaptureMouse();
        e.Handled = true;
    }

    // The mouse is read in screen pixels rather than relative to the window, which moves under it while dragging.
    private void OnMouseMove(object sender, MouseEventArgs e)
    {
        if (!_isEnabled)
        {
            return;
        }

        if (!IsDragging)
        {
            _window.Cursor = IsInResizeGrip(e.GetPosition(_window)) ? Cursors.SizeNWSE : Cursors.SizeAll;
            return;
        }

        if (!Native.GetCursorPos(out var mouse))
        {
            return;
        }

        var deltaX = mouse.X - _startMouse.X;
        var deltaY = mouse.Y - _startMouse.Y;
        _move(_isResizing
            ? OverlayMetrics.Resized(_startFrame, deltaX, deltaY, VisualTreeHelper.GetDpi(_window).DpiScaleX)
            : _startFrame with { X = _startFrame.X + deltaX, Y = _startFrame.Y + deltaY });
    }

    private void Finish()
    {
        if (!IsDragging)
        {
            return;
        }

        IsDragging = false;
        _window.ReleaseMouseCapture();
        _finish(_frame());
    }

    // The timer box sits at the bottom of the window, below the shortcut strip, so its corner is the window's.
    private bool IsInResizeGrip(Point point) =>
        point.X >= _window.ActualWidth - OverlayMetrics.ResizeGripSize
        && point.Y >= _window.ActualHeight - OverlayMetrics.ResizeGripSize;
}
