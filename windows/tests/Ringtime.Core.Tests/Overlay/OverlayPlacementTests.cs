using Ringtime.Models;
using Ringtime.Overlay;
using Xunit;

namespace Ringtime.Tests.Overlay;

public sealed class OverlayPlacementTests
{
    [Fact]
    public void PositionScalesWithScreenButSizeDoesNot()
    {
        var frame = OverlayPlacement.DefaultFrame(1, new ScreenArea(0, 0, 2880, 1800), 1.5);

        Assert.Equal(new OverlayFrame(60, 219, 170, 56), frame);
    }
}
