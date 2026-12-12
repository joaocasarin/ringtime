namespace Ringtime.Overlay;

/// <summary>A screen's usable area in physical pixels.</summary>
public readonly record struct ScreenArea(int Left, int Top, int Width, int Height);
