using Ringtime.Overlay;
using Xunit;

namespace Ringtime.Tests.Overlay;

public sealed class MirrorSourceChoiceTests
{
    [Fact]
    public void SameTitleWinsEvenBehindAnotherWindow()
    {
        (int, string)[] windows = [(1, "Tibia - Knight"), (2, "Tibia - Druid")];

        Assert.Equal(2, MirrorSourceChoice.Pick(windows, "Tibia - Druid"));
    }

    [Fact]
    public void WithoutTheSameTitleTheTopWindowIsChosen()
    {
        (int, string)[] windows = [(1, "Tibia - Paladin"), (2, "Tibia - Druid")];

        Assert.Equal(1, MirrorSourceChoice.Pick(windows, "Tibia - Knight"));
    }

    [Fact]
    public void NoWindowGivesNull() =>
        Assert.Null(MirrorSourceChoice.Pick(Array.Empty<(int, string)>(), "Tibia"));
}
