using Ringtime.Models;

namespace Ringtime.Overlay;

public static class MirrorMetrics
{
    /// <summary>Ring and amulet slots are tiny, so a new mirror starts larger than the area it shows.</summary>
    public const double StartZoom = 2;

    public const double MinWidth = 16;
    public const double OpacityStep = 0.1;

    /// <summary>
    /// The frame after dragging the bottom-right corner. The width follows the mouse and the height follows the
    /// picked area, so the mirror never looks stretched. The mouse moves in physical pixels and the size is in
    /// device-independent pixels, so the movement is divided by the screen's scale.
    /// </summary>
    public static OverlayFrame Resized(OverlayFrame start, int deltaX, double scale, MirrorArea area)
    {
        var width = Math.Max(MinWidth, start.Width + deltaX / scale);
        return start with { Width = Round(width), Height = Round(width * area.Height / area.Width) };
    }

    /// <summary>A new mirror, centered on the usable area of the screen it was picked on.</summary>
    public static OverlayFrame StartFrame(ScreenArea work, double scale, MirrorArea picked) =>
        Centered(new OverlayFrame(0, 0, Round(picked.Width * StartZoom / scale), Round(picked.Height * StartZoom / scale)), work, scale);

    /// <summary>The position is in physical pixels, so the size, in device-independent pixels, is scaled to center it.</summary>
    public static OverlayFrame Centered(OverlayFrame frame, ScreenArea work, double scale) =>
        frame with
        {
            X = work.Left + Round((work.Width - frame.Width * scale) / 2),
            Y = work.Top + Round((work.Height - frame.Height * scale) / 2),
        };

    /// <summary>One wheel notch moves to the next step, so the opacity always lands on a round percentage.</summary>
    public static double StepOpacity(double current, int wheelDirection)
    {
        var steps = Math.Round(current / OpacityStep) + Math.Sign(wheelDirection);
        return Math.Clamp(Math.Round(steps * OpacityStep, 2), MirrorItem.MinOpacity, MirrorItem.MaxOpacity);
    }

    private static int Round(double value) =>
        (int)Math.Round(value, MidpointRounding.AwayFromZero);
}
