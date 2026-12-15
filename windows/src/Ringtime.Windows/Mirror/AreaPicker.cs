using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Shapes;
using Ringtime.Support;

namespace Ringtime.Mirror;

/// <summary>
/// Dims every screen and lets the user drag a rectangle over the part to mirror. Esc or a right click cancels.
/// The rectangle is read in physical pixels, since it spans screens that may have different scales.
/// </summary>
internal sealed class AreaPicker : Window
{
    private const int MinSide = 4;

    private readonly Canvas _canvas = new() { Background = Frozen(new SolidColorBrush(Color.FromArgb(0x55, 0, 0, 0))) };
    private readonly Rectangle _selection = new()
    {
        Stroke = Frozen(new SolidColorBrush(Color.FromRgb(0x32, 0xE0, 0xD1))),
        StrokeThickness = 2,
        Fill = Frozen(new SolidColorBrush(Color.FromArgb(0x33, 0x32, 0xE0, 0xD1))),
        Visibility = Visibility.Collapsed,
    };

    private Native.POINT _start;
    private bool _isDragging;

    private AreaPicker()
    {
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        Topmost = true;
        ShowInTaskbar = false;
        ResizeMode = ResizeMode.NoResize;
        Cursor = Cursors.Cross;
        _canvas.Children.Add(_selection);
        Content = _canvas;

        SourceInitialized += (_, _) => Native.SetWindowPos(
            new System.Windows.Interop.WindowInteropHelper(this).Handle, 0,
            Native.GetSystemMetrics(Native.SM_XVIRTUALSCREEN),
            Native.GetSystemMetrics(Native.SM_YVIRTUALSCREEN),
            Native.GetSystemMetrics(Native.SM_CXVIRTUALSCREEN),
            Native.GetSystemMetrics(Native.SM_CYVIRTUALSCREEN),
            Native.SWP_NOZORDER);
        Loaded += (_, _) => Activate();
    }

    private Native.RECT? Picked { get; set; }

    /// <summary>The chosen area in physical screen pixels, or null when cancelled.</summary>
    public static Native.RECT? Pick()
    {
        var picker = new AreaPicker();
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
        if (area.Right - area.Left >= MinSide && area.Bottom - area.Top >= MinSide)
        {
            Picked = area;
        }

        Close();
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
