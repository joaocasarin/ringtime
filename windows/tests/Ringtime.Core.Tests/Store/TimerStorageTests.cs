using System.Text.Json;
using Ringtime.Models;
using Ringtime.Overlay;
using Ringtime.Store;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Store;

public sealed class TimerStorageTests
{
    private static readonly DateTimeOffset FireDate = new(2026, 12, 8, 20, 15, 0, TimeSpan.Zero);

    [Fact]
    public void MissingFileLoadsEmptyAndConstructorCreatesFolder()
    {
        using var folder = new TemporaryFolder();
        var nested = Path.Combine(folder.Path, "nested");

        var storage = new TimerStorage(nested);

        Assert.True(Directory.Exists(nested));
        Assert.Empty(storage.Load());
    }

    [Fact]
    public void SavedTimersReadBackEqual()
    {
        using var folder = new TemporaryFolder();
        var storage = new TimerStorage(folder.Path);
        IReadOnlyList<TimerItem> timers =
        [
            new TimerItem
            {
                Id = Guid.NewGuid(),
                Name = "Tea",
                Symbol = "heart.fill",
                Duration = 600,
                WarnBefore = 10,
                Sound = "Hero",
                Opacity = 0.5,
                Frame = new OverlayFrame(40, 900, 170, 56),
                FireDate = FireDate,
            },
        ];

        Assert.True(storage.Save(timers));

        Assert.Equal(timers, storage.Load());
    }

    [Fact]
    public void SaveLeavesNoTempFileAndReplacesExistingFile()
    {
        using var folder = new TemporaryFolder();
        var storage = new TimerStorage(folder.Path);
        var first = new TimerItem { Name = "First" };
        var second = new TimerItem { Name = "Second" };

        Assert.True(storage.Save([first]));
        Assert.True(storage.Save([second]));

        Assert.Equal(["timers.json"], folder.FileNames);
        Assert.Equal([second], storage.Load());
    }

    [Fact]
    public void StoppedTimerWritesNoFrameOrFireDateKeys()
    {
        using var folder = new TemporaryFolder();
        var storage = new TimerStorage(folder.Path);

        Assert.True(storage.Save([new TimerItem { Name = "Stopped" }]));

        using var document = JsonDocument.Parse(File.ReadAllText(storage.FilePath));
        var timer = document.RootElement[0];
        Assert.False(timer.TryGetProperty("frame", out _));
        Assert.False(timer.TryGetProperty("fireDate", out _));
    }

    [Fact]
    public void SaveReturnsFalseWhenTempPathIsDirectory()
    {
        using var folder = new TemporaryFolder();
        var storage = new TimerStorage(folder.Path);
        Directory.CreateDirectory(folder.File("timers.json.tmp"));

        Assert.False(storage.Save([new TimerItem()]));
        Assert.False(File.Exists(storage.FilePath));
    }
}
