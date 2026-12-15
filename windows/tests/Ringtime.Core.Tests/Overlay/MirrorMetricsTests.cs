using Ringtime.Models;
using Ringtime.Overlay;
using Xunit;

namespace Ringtime.Tests.Overlay;

public sealed class MirrorMetricsTests
{
    private static readonly MirrorArea Square = new(10, 20, 32, 32);

    [Fact]
    public void ResizingKeepsTheAreasShape()
    {
        var frame = MirrorMetrics.Resized(new OverlayFrame(0, 0, 80, 40), deltaX: 40, scale: 1, new MirrorArea(0, 0, 40, 20));

        Assert.Equal(new OverlayFrame(0, 0, 120, 60), frame);
    }

    [Fact]
    public void ResizingOnAScaledScreenConvertsTheMouseMovement()
    {
        var frame = MirrorMetrics.Resized(new OverlayFrame(5, 6, 64, 64), deltaX: 30, scale: 1.5, Square);

        Assert.Equal(new OverlayFrame(5, 6, 84, 84), frame);
    }

    [Fact]
    public void ResizingStopsAtTheMinimumWidthAndKeepsTheTopLeftCorner()
    {
        var frame = MirrorMetrics.Resized(new OverlayFrame(-300, 40, 64, 64), deltaX: -5000, scale: 1, Square);

        Assert.Equal(new OverlayFrame(-300, 40, 16, 16), frame);
    }

    [Fact]
    public void NewMirrorIsTwiceThePickedSizeAndCentered()
    {
        var frame = MirrorMetrics.StartFrame(new ScreenArea(0, 0, 1000, 800), scale: 1, Square);

        Assert.Equal(new OverlayFrame(468, 368, 64, 64), frame);
    }

    [Fact]
    public void CenteringScalesTheSizeToPhysicalPixelsAndRoundsHalfAway()
    {
        // 100 x 50 at 150% is 150 x 75 physical pixels: (1500 - 150) / 2 = 675 and (900 - 75) / 2 = 412.5.
        var frame = MirrorMetrics.Centered(new OverlayFrame(9999, 9999, 100, 50), new ScreenArea(-1500, 0, 1500, 900), scale: 1.5);

        Assert.Equal(new OverlayFrame(-825, 413, 100, 50), frame);
    }

    [Theory]
    [InlineData(0.7, 1, 0.8)]
    [InlineData(0.7, -1, 0.6)]
    [InlineData(0.53, 120, 0.6)]
    [InlineData(1, 1, 1)]
    [InlineData(0.2, -1, 0.2)]
    public void WheelStepsOpacityWithinItsLimits(double current, int wheelDirection, double expected) =>
        Assert.Equal(expected, MirrorMetrics.StepOpacity(current, wheelDirection));
}
