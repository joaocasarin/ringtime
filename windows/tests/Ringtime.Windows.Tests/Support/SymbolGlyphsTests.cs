using Ringtime.Models;
using Ringtime.Support;
using Xunit;

namespace Ringtime.Tests.Support;

public sealed class SymbolGlyphsTests
{
    [Fact]
    public void EveryIconTheEditorOffersHasItsOwnGlyph()
    {
        Assert.Equal(TimerOptions.Symbols.Order(), SymbolGlyphs.Names.Order());
        Assert.Equal(TimerOptions.Symbols.Count, TimerOptions.Symbols.Select(SymbolGlyphs.For).Distinct().Count());
    }

    [Fact]
    public void UnknownIconFromANewerVersionGetsTheFallback() =>
        Assert.Equal(SymbolGlyphs.Fallback, SymbolGlyphs.For("not.a.symbol"));
}
