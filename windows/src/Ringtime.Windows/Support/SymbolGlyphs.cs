namespace Ringtime.Support;

/// <summary>
/// The Windows look of each SF Symbol name the timers file stores. Segoe Fluent Icons has no flame, crown,
/// paw and the like, so those come from Segoe UI Symbol; both fonts ship with Windows 11.
/// </summary>
public static class SymbolGlyphs
{
    private const string Fluent = "Segoe Fluent Icons";
    private const string Symbol = "Segoe UI Symbol";

    private static readonly Dictionary<string, Glyph> Glyphs = new()
    {
        ["circle.circle"] = new(Fluent, ""),
        ["circle.dashed"] = new(Symbol, "◌"),
        ["seal.fill"] = new(Fluent, ""),
        ["shield.fill"] = new(Fluent, ""),
        ["shield.lefthalf.filled"] = new(Fluent, ""),
        ["sparkles"] = new(Symbol, "✦"),
        ["bolt.fill"] = new(Fluent, ""),
        ["flame.fill"] = new(Symbol, "\U0001F525"),
        ["drop.fill"] = new(Fluent, ""),
        ["heart.fill"] = new(Fluent, ""),
        ["star.fill"] = new(Fluent, ""),
        ["leaf.fill"] = new(Fluent, ""),
        ["crown.fill"] = new(Symbol, "♛"),
        ["moon.fill"] = new(Fluent, ""),
        ["sun.max.fill"] = new(Fluent, ""),
        ["diamond.fill"] = new(Symbol, "◆"),
        ["hourglass"] = new(Symbol, "⏳"),
        ["wand.and.stars"] = new(Fluent, ""),
        ["eye.fill"] = new(Fluent, ""),
        ["figure.run"] = new(Fluent, ""),
        ["pawprint.fill"] = new(Symbol, "\U0001F43E"),
        ["snowflake"] = new(Symbol, "❄"),
        ["bell.fill"] = new(Fluent, ""),
        ["staroflife.fill"] = new(Fluent, ""),
    };

    /// <summary>For a name this version doesn't know, e.g. one added by a newer Mac version.</summary>
    public static Glyph Fallback { get; } = new(Fluent, "");

    public static IReadOnlyCollection<string> Names => Glyphs.Keys;

    public static Glyph For(string symbol) => Glyphs.GetValueOrDefault(symbol, Fallback);

    public readonly record struct Glyph(string Font, string Text);
}
