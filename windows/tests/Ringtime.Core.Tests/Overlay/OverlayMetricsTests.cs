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
}
