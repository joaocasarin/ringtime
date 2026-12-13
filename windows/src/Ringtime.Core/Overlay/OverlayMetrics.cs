using Ringtime.Models;

namespace Ringtime.Overlay;

public static class OverlayMetrics
{
    /// <summary>The strip with the timer's shortcuts shown above the overlay in edit mode; never part of the saved frame.</summary>
    public const double EditStripHeight = 22;

    public const double ResizeGripSize = 18;

    /// <summary>Large enough to read, small enough not to cover the game; the text is half the height.</summary>
    public const double MinHeight = 28;
    public const double MaxHeight = 120;

    /// <summary>Room for the icon and "59:59" at least, some spare room at most.</summary>
    public const double MinWidthToHeight = 2.5;
    public const double MaxWidthToHeight = 5;

    public static OverlaySize AllowedSize(OverlaySize size)
    {
        // Height goes first because it sets the text size, which the width limits depend on.
        var height = Math.Clamp(size.Height, MinHeight, MaxHeight);
        var width = Math.Clamp(size.Width, height * MinWidthToHeight, height * MaxWidthToHeight);
        return new OverlaySize(width, height);
    }

    /// <summary>
    /// The frame after dragging the bottom-right corner. The mouse moves in physical pixels, the size is in
    /// device-independent pixels, so the movement is divided by the screen's scale.
    /// </summary>
    public static OverlayFrame Resized(OverlayFrame start, int deltaX, int deltaY, double scale) =>
        AllowedFrame(start with
        {
            Width = (int)Math.Round(start.Width + deltaX / scale, MidpointRounding.AwayFromZero),
            Height = (int)Math.Round(start.Height + deltaY / scale, MidpointRounding.AwayFromZero),
        });

    /// <summary>
    /// Keeps the top-left corner in place; y grows down on Windows, so resizing extends right and down.
    /// </summary>
    public static OverlayFrame AllowedFrame(OverlayFrame frame)
    {
        var size = AllowedSize(new OverlaySize(frame.Width, frame.Height));
        return new OverlayFrame(
            frame.X,
            frame.Y,
            (int)Math.Round(size.Width, MidpointRounding.AwayFromZero),
            (int)Math.Round(size.Height, MidpointRounding.AwayFromZero));
    }
}
