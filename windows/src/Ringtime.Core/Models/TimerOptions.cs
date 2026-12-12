namespace Ringtime.Models;

/// <summary>
/// SF Symbol and macOS sound names, kept as-is so the timers file is the same on every
/// system; the Windows app maps them.
/// </summary>
public static class TimerOptions
{
    public static IReadOnlyList<string> Symbols { get; } =
    [
        "circle.circle", "circle.dashed", "seal.fill", "shield.fill",
        "shield.lefthalf.filled", "sparkles", "bolt.fill", "flame.fill",
        "drop.fill", "heart.fill", "star.fill", "leaf.fill",
        "crown.fill", "moon.fill", "sun.max.fill", "diamond.fill",
        "hourglass", "wand.and.stars", "eye.fill", "figure.run",
        "pawprint.fill", "snowflake", "bell.fill", "staroflife.fill",
    ];

    public static IReadOnlyList<string> Sounds { get; } =
    [
        "Glass", "Hero", "Ping", "Submarine", "Funk", "Purr", "Blow",
        "Bottle", "Frog", "Pop", "Sosumi", "Tink", "Basso", "Morse",
    ];
}
