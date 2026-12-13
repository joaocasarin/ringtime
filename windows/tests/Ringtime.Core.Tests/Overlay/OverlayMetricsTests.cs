using Ringtime.Models;
using Ringtime.Overlay;
using Xunit;

namespace Ringtime.Tests.Overlay;

public sealed class OverlayMetricsTests
{
    [Fact]
    public void MinimumWidthIsRoundedUpWhenHeightMakesItFractional()
    {
        // 29 * 2.5 = 72.5; rounding down would break the minimum.
        var frame = OverlayMetrics.AllowedFrame(new OverlayFrame(5, 6, 1, 29));

        Assert.Equal(new OverlayFrame(5, 6, 73, 29), frame);
    }

    [Fact]
    public void ResizingOnAScaledScreenConvertsTheMouseMovement()
    {
        var frame = OverlayMetrics.Resized(new OverlayFrame(100, 200, 170, 56), deltaX: 45, deltaY: 30, scale: 1.5);

        Assert.Equal(new OverlayFrame(100, 200, 200, 76), frame);
    }

    [Fact]
    public void ResizingStopsAtTheLimitsAndKeepsTheTopLeftCorner()
    {
        var start = new OverlayFrame(-300, 40, 170, 56);

        Assert.Equal(new OverlayFrame(-300, 40, 600, 120), OverlayMetrics.Resized(start, 5000, 5000, 1));
        Assert.Equal(new OverlayFrame(-300, 40, 70, 28), OverlayMetrics.Resized(start, -5000, -5000, 1));
    }

    [Fact]
    public void ResizingKeepsTheWidthWithinTheNewHeightsLimits()
    {
        var frame = OverlayMetrics.Resized(new OverlayFrame(0, 0, 170, 56), deltaX: 0, deltaY: 64, scale: 1);

        Assert.Equal(new OverlayFrame(0, 0, 300, 120), frame);
    }
}
