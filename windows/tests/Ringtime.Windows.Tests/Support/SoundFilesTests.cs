using System.IO;
using Ringtime.Models;
using Ringtime.Support;
using Xunit;

namespace Ringtime.Tests.Support;

public sealed class SoundFilesTests
{
    [Fact]
    public void EverySoundTheEditorOffersHasItsOwnWindowsFile()
    {
        Assert.Equal(TimerOptions.Sounds.Order(), SoundFiles.Names.Order());
        Assert.Equal(TimerOptions.Sounds.Count, TimerOptions.Sounds.Select(name => SoundFiles.For(name).Path).Distinct().Count());
    }

    [Fact]
    public void EverySoundFileShipsWithWindows() =>
        Assert.All(TimerOptions.Sounds, name => Assert.True(File.Exists(SoundFiles.For(name).Path), SoundFiles.For(name).Path));

    [Fact]
    public void UnknownSoundFromANewerVersionPlaysTheFirstOne() =>
        Assert.Equal(SoundFiles.For(TimerOptions.Sounds[0]), SoundFiles.For("NotASound"));
}
