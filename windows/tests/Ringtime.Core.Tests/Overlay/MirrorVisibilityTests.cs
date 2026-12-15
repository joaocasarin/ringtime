using Ringtime.Overlay;
using Xunit;

namespace Ringtime.Tests.Overlay;

public sealed class MirrorVisibilityTests
{
    [Fact]
    public void EditModeAlwaysShows() =>
        Assert.True(MirrorVisibility.Shows(editMode: true, ringtimeInFront: false, onlyWithSourceInFront: true, sourceInFront: false));

    [Fact]
    public void RingtimeInFrontAlwaysShows() =>
        Assert.True(MirrorVisibility.Shows(editMode: false, ringtimeInFront: true, onlyWithSourceInFront: true, sourceInFront: false));

    [Fact]
    public void WithoutTheOptionAlwaysShows() =>
        Assert.True(MirrorVisibility.Shows(editMode: false, ringtimeInFront: false, onlyWithSourceInFront: false, sourceInFront: false));

    [Theory]
    [InlineData(true, true)]
    [InlineData(false, false)]
    public void WithTheOptionShowsOnlyWithTheSourceInFront(bool sourceInFront, bool shows) =>
        Assert.Equal(shows, MirrorVisibility.Shows(editMode: false, ringtimeInFront: false, onlyWithSourceInFront: true, sourceInFront));
}
