namespace Ringtime.Models;

/// <summary>
/// X and Y are the top-left corner in physical pixels. Width and Height are in
/// device-independent pixels, so an overlay keeps its size on screens with different scales.
/// </summary>
public readonly record struct OverlayFrame(int X, int Y, int Width, int Height);
