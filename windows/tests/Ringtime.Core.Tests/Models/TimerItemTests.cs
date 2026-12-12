using System.Text.Json;
using Ringtime.Models;
using Xunit;

namespace Ringtime.Tests.Models;

public sealed class TimerItemTests
{
    private static readonly DateTimeOffset Start = new(2026, 12, 8, 20, 0, 0, TimeSpan.Zero);

    [Fact]
    public void StoppedTimerShowsCountdownAndNeverTimesUp()
    {
        var timer = new TimerItem { Duration = 600, WarnBefore = 10 };

        Assert.Equal(590, timer.Remaining(Start));
        Assert.False(timer.IsTimeUp(Start.AddDays(1000)));
    }

    [Fact]
    public void RunningTimerCountsDownToFireDateAndStopsAtZero()
    {
        var timer = new TimerItem { FireDate = Start.AddSeconds(100) };

        Assert.Equal(100, timer.Remaining(Start));
        Assert.Equal(40, timer.Remaining(Start.AddSeconds(60)));
        Assert.Equal(0, timer.Remaining(Start.AddSeconds(150)));
    }

    [Fact]
    public void RunningTimerIsTimeUpExactlyAtFireDate()
    {
        var fireDate = Start.AddSeconds(100);
        var timer = new TimerItem { FireDate = fireDate };

        Assert.False(timer.IsTimeUp(fireDate.AddMilliseconds(-1)));
        Assert.True(timer.IsTimeUp(fireDate));
    }

    [Fact]
    public void DefaultsUseFirstSymbolAndSoundWithOpacityInRange()
    {
        var timer = new TimerItem();

        Assert.Equal(TimerOptions.Symbols[0], timer.Symbol);
        Assert.Equal(TimerOptions.Sounds[0], timer.Sound);
        Assert.InRange(timer.Opacity, TimerItem.MinOpacity, TimerItem.MaxOpacity);
    }

    [Fact]
    public void NewTimersGetDifferentIds()
    {
        Assert.NotEqual(new TimerItem().Id, new TimerItem().Id);
    }

    [Fact]
    public void SerializationWritesStoredFieldsOnly()
    {
        var json = JsonSerializer.Serialize(new TimerItem { FireDate = Start });

        Assert.Contains("FireDate", json);
        Assert.DoesNotContain("Countdown", json);
        Assert.DoesNotContain("IsRunning", json);
    }
}
