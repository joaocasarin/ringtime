using System.Windows.Interop;
using System.Windows.Media;
using Ringtime.Models;
using Ringtime.Overlay;
using Ringtime.Support;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Overlay;

public sealed class OverlayWindowTests
{
    private static readonly OverlayFrame Frame = new(200, 300, 170, 56);

    [Fact]
    public void ClicksGoThroughOnlyOutsideEditMode() => Sta.Run(() =>
    {
        var window = new OverlayWindow(Frame);

        Assert.True(HasStyle(window, Native.WS_EX_TRANSPARENT));
        window.SetEditMode(true);
        Assert.False(HasStyle(window, Native.WS_EX_TRANSPARENT));
        window.SetEditMode(false);
        Assert.True(HasStyle(window, Native.WS_EX_TRANSPARENT));
        window.Close();
    });

    [Fact]
    public void NeverTakesFocusNorShowsInAltTab() => Sta.Run(() =>
    {
        var window = new OverlayWindow(Frame);

        foreach (var editMode in new[] { false, true })
        {
            window.SetEditMode(editMode);
            Assert.True(HasStyle(window, Native.WS_EX_NOACTIVATE));
            Assert.True(HasStyle(window, Native.WS_EX_TOOLWINDOW));
        }

        window.Close();
    });

    [Fact]
    public void ShortcutStripGrowsAboveTheTimerWithoutMovingIt() => Sta.Run(() =>
    {
        var window = new OverlayWindow(Frame);
        window.SetEditMode(true);
        var strip = (int)Math.Round(OverlayMetrics.EditStripHeight * VisualTreeHelper.GetDpi(window).DpiScaleY);

        TestNative.GetWindowRect(Handle(window), out var rect);

        Assert.Equal(Frame.X, rect.Left);
        Assert.Equal(Frame.Y - strip, rect.Top);
        Assert.Equal(Frame.Height + OverlayMetrics.EditStripHeight, window.Height);
        window.Close();
    });

    private static nint Handle(OverlayWindow window) => new WindowInteropHelper(window).Handle;

    private static bool HasStyle(OverlayWindow window, long style) =>
        ((long)Native.GetWindowLongPtr(Handle(window), Native.GWL_EXSTYLE) & style) != 0;
}
