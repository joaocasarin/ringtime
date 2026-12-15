namespace Ringtime.Models;

/// <summary>
/// One mirror as saved. The source is a program and a window title, not a window handle, which dies with the
/// window: that is what lets a reopened program be mirrored again.
/// </summary>
public sealed record MirrorItem
{
    public Guid Id { get; init; } = Guid.NewGuid();

    /// <summary>The process name, such as "client" for Tibia.</summary>
    public required string Program { get; init; }

    /// <summary>The window title when the area was picked; it tells apart two windows of the same program.</summary>
    public required string Title { get; init; }

    public required MirrorArea Area { get; init; }
    public required OverlayFrame Frame { get; init; }
    public double Opacity { get; init; } = 1;

    /// <summary>False by default, so a file written before this option existed keeps its mirrors always shown.</summary>
    public bool OnlyWithSourceInFront { get; init; }

    /// <summary>Faint enough to see the game through, still enough to find the mirror.</summary>
    public const double MinOpacity = 0.2;
    public const double MaxOpacity = 1;
}
