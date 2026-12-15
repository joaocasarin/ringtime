namespace Ringtime.Models;

/// <summary>
/// The mirrored part of a window, in that window's own physical pixels from its top-left corner,
/// so the mirror follows the window wherever it moves.
/// </summary>
public readonly record struct MirrorArea(int X, int Y, int Width, int Height);
