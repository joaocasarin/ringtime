using Ringtime.Models;

namespace Ringtime.Overlay;

public static class OverlayPlacement
{
    private const double Margin = 40;
    private const double TopOffset = 60;
    private const double RowSpacing = 30;
    private const int SlotsPerColumn = 8;

    /// <summary>
    /// The position is in physical pixels, so it is scaled; the size is in DIPs and is not.
    /// </summary>
    public static OverlayFrame DefaultFrame(int slot, ScreenArea area, double scale)
    {
        var row = slot % SlotsPerColumn;
        var size = TimerItem.DefaultOverlaySize;
        var x = area.Left + Round(Margin * scale);
        var y = area.Top + Round((TopOffset + row * (size.Height + RowSpacing)) * scale);
        return new OverlayFrame(x, y, (int)size.Width, (int)size.Height);
    }

    private static int Round(double value) =>
        (int)Math.Round(value, MidpointRounding.AwayFromZero);
}
