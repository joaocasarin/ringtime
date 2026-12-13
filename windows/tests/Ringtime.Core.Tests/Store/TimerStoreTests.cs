using System.ComponentModel;
using Microsoft.Extensions.Time.Testing;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Store;

public sealed class TimerStoreTests
{
    private static readonly DateTimeOffset Start = DateTimeOffset.FromUnixTimeSeconds(1_796_760_000);

    [Fact]
    public void LoadsSavedTimers()
    {
        using var folder = new TemporaryFolder();
        var tea = Timer("Tea");
        var eggs = Timer("Eggs");

        var store = CreateStore(folder, new FakeTimeProvider(Start), [tea, eggs]);

        Assert.Equal(["Tea", "Eggs"], store.Timers.Select(timer => timer.Name));
        Assert.Equal([tea.Id, eggs.Id], store.Timers.Select(timer => timer.Id));
    }

    [Fact]
    public void GivesTimerWithoutSavedPositionTheDefaultSpotForItsPlace()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea") with { Frame = null }, Timer("Eggs") with { Frame = null }]);

        Assert.Equal(FrameAt(0), store.Timers[0].Frame);
        Assert.Equal(FrameAt(1), store.Timers[1].Frame);
    }

    [Fact]
    public void LoadingDoesNotRewriteTheFile()
    {
        using var folder = new TemporaryFolder();
        const string original = """[{"id":"6F1C2E3A-0000-4000-8000-000000000001","name":"Tea","duration":60}]""";
        var storage = new TimerStorage(folder.Path);
        File.WriteAllText(storage.FilePath, original);
        var clock = new FakeTimeProvider(Start);

        var store = new TimerStore(storage, clock, FrameAt);
        clock.Advance(TimeSpan.FromSeconds(10));
        store.Tick();

        Assert.Equal(original, File.ReadAllText(storage.FilePath));
    }

    [Fact]
    public void RestartingCountsDownFromFullTime()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 600, warnBefore: 10)]);

        store.Restart(store.Timers[0].Id);

        Assert.Equal(590, store.Timers[0].Remaining(clock.GetUtcNow()));
    }

    [Fact]
    public void StoppingClearsTheCountdown()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 600, warnBefore: 10)]);
        var id = store.Timers[0].Id;
        store.Restart(id);
        clock.Advance(TimeSpan.FromSeconds(100));

        store.Stop(id);

        Assert.Null(store.Timers[0].FireDate);
        Assert.Equal(590, store.Timers[0].Remaining(clock.GetUtcNow()));
    }

    [Fact]
    public void OnOffStopsARunningTimerAndRestartsAStoppedOne()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea", duration: 600, warnBefore: 10)]);

        store.ToggleAt(0);
        Assert.True(store.Timers[0].IsRunning);

        store.ToggleAt(0);
        Assert.False(store.Timers[0].IsRunning);

        store.ToggleAt(0);
        Assert.True(store.Timers[0].IsRunning);
    }

    [Fact]
    public void ShortcutsForPositionsWithoutTimerDoNothing()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var changes = 0;
        store.Changed += () => changes++;

        store.RestartAt(5);
        store.ToggleAt(-1);
        store.ToggleAt(1);

        Assert.Equal(0, changes);
        Assert.Null(store.Timers[0].FireDate);
    }

    [Fact]
    public void RestartingStoppingOrRemovingDismissesThatTimersAlert()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea"), Timer("Eggs"), Timer("Rice")]);
        var dismissed = new List<Guid>();
        store.AlertDismissed += dismissed.Add;
        var tea = store.Timers[0].Id;
        var eggs = store.Timers[1].Id;
        var rice = store.Timers[2].Id;

        store.Restart(tea);
        store.Stop(eggs);
        store.Remove(rice);

        Assert.Equal([tea, eggs, rice], dismissed);
    }

    [Fact]
    public void AlertsOnceWhenTimerHitsZeroNotBefore()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 60)]);
        var alerts = CountTimeUps(store);
        store.Restart(store.Timers[0].Id);

        clock.Advance(TimeSpan.FromSeconds(59.999));
        store.Tick();
        Assert.Equal(0, alerts.Count);

        clock.Advance(TimeSpan.FromSeconds(0.001));
        store.Tick();
        store.Tick();
        Assert.Equal(1, alerts.Count);
    }

    [Fact]
    public void AlertsAgainAfterTimerIsRestartedAndHitsZeroAgain()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 60)]);
        var alerts = CountTimeUps(store);
        var id = store.Timers[0].Id;
        store.Restart(id);
        clock.Advance(TimeSpan.FromSeconds(60));
        store.Tick();

        store.Restart(id);
        clock.Advance(TimeSpan.FromSeconds(60));
        store.Tick();

        Assert.Equal(2, alerts.Count);
    }

    [Fact]
    public void StoppedTimersNeverAlert()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 60)]);
        var alerts = CountTimeUps(store);

        clock.Advance(TimeSpan.FromSeconds(600));
        store.Tick();

        Assert.Equal(0, alerts.Count);
    }

    [Fact]
    public void ClockOnlyMovesWhileATimerRuns()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 60)]);

        clock.Advance(TimeSpan.FromSeconds(10));
        store.Tick();

        Assert.Equal(Start, store.Now);
    }

    [Fact]
    public void ClockFollowsTicksWhileATimerRuns()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 600)]);
        store.Restart(store.Timers[0].Id);

        clock.Advance(TimeSpan.FromSeconds(5));
        store.Tick();

        Assert.Equal(clock.GetUtcNow(), store.Now);
    }

    [Fact]
    public void MovesTimerUpOrDownButNotPastEitherEnd()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea"), Timer("Eggs"), Timer("Rice")]);
        var tea = store.Timers[0].Id;
        var rice = store.Timers[2].Id;

        store.Move(tea, -1);
        store.Move(rice, 1);
        Assert.Equal(["Tea", "Eggs", "Rice"], store.Timers.Select(timer => timer.Name));

        store.Move(store.Timers[1].Id, -1);
        Assert.Equal(["Eggs", "Tea", "Rice"], store.Timers.Select(timer => timer.Name));

        store.Move(store.Timers[1].Id, 1);
        Assert.Equal(["Eggs", "Rice", "Tea"], store.Timers.Select(timer => timer.Name));
    }

    [Fact]
    public void RemovesOnlyChosenTimer()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea"), Timer("Eggs")]);

        store.Remove(store.Timers[0].Id);

        Assert.Equal(["Eggs"], store.Timers.Select(timer => timer.Name));
    }

    [Fact]
    public void SavesNewOverlayPositionAndIgnoresOneThatDidNotChange()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var id = store.Timers[0].Id;
        var changes = 0;
        store.Changed += () => changes++;
        var moved = FrameAt(0) with { X = 300 };

        store.SetFrame(id, moved);
        Assert.Equal(moved, store.Timers[0].Frame);
        Assert.Equal(1, changes);

        store.SetFrame(id, moved);
        Assert.Equal(1, changes);
    }

    [Fact]
    public void ChangesToUnknownTimerAreIgnored()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var unknown = Guid.NewGuid();
        var changes = 0;
        store.Changed += () => changes++;

        store.Restart(unknown);
        store.Stop(unknown);
        store.Remove(unknown);
        store.Move(unknown, 1);
        store.SetFrame(unknown, FrameAt(3));
        store.BeginEdit(unknown);

        Assert.Equal(0, changes);
        Assert.Single(store.Timers);
        Assert.Null(store.Draft);
    }

    [Fact]
    public void TellsAppAboutEveryChangeToTimersOrEditMode()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var changes = 0;
        store.Changed += () => changes++;

        store.Restart(store.Timers[0].Id);
        store.EditMode = true;
        store.Remove(store.Timers[0].Id);

        Assert.Equal(3, changes);
    }

    [Fact]
    public void PropertyChangedIsRaisedOnlyWhenValueReallyChanges()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var raised = new List<string?>();
        ((INotifyPropertyChanged)store).PropertyChanged += (_, args) => raised.Add(args.PropertyName);

        store.EditMode = true;
        store.EditMode = true;

        Assert.Equal(["EditMode"], raised);
    }

    [Fact]
    public void NewTimerStartsWithGivenNameAndNextFreeOverlaySpot()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea"), Timer("Eggs")]);

        store.BeginNew("Rice");

        var draft = Assert.IsType<EditorDraft>(store.Draft);
        Assert.True(draft.IsNew);
        Assert.Equal("Rice", draft.Item.Name);
        Assert.Equal(FrameAt(2), draft.Item.Frame);
    }

    [Fact]
    public void AddingFromEditorAppendsTimer()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        store.BeginNew("Rice");

        store.Commit(store.Draft!);

        Assert.Equal(["Tea", "Rice"], store.Timers.Select(timer => timer.Name));
        Assert.Null(store.Draft);
    }

    [Fact]
    public void OpacityStaysWithinLimitsAndKeepsCountdown()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var id = store.Timers[0].Id;
        store.Restart(id);
        var fireDate = store.Timers[0].FireDate;

        store.SetOpacity(id, 0.01);
        Assert.Equal(TimerItem.MinOpacity, store.Timers[0].Opacity);
        store.SetOpacity(id, 2);
        Assert.Equal(TimerItem.MaxOpacity, store.Timers[0].Opacity);
        Assert.Equal(fireDate, store.Timers[0].FireDate);
    }

    [Fact]
    public void CancelingEditorChangesNothing()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        store.BeginNew("Rice");

        store.CancelDraft();

        Assert.Equal(["Tea"], store.Timers.Select(timer => timer.Name));
        Assert.Null(store.Draft);
    }

    [Fact]
    public void SavingEditKeepsRunningCountdownAndOverlayPosition()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var store = CreateStore(folder, clock, [Timer("Tea", duration: 600, warnBefore: 10)]);
        var id = store.Timers[0].Id;
        store.Restart(id);
        var running = store.Timers[0];
        clock.Advance(TimeSpan.FromSeconds(100));

        store.BeginEdit(id);
        var draft = Assert.IsType<EditorDraft>(store.Draft);
        store.Commit(draft with { Item = draft.Item with { Name = "Long tea", Duration = 1200 } });

        Assert.Equal("Long tea", store.Timers[0].Name);
        Assert.Equal(1200, store.Timers[0].Duration);
        Assert.Equal(running.FireDate, store.Timers[0].FireDate);
        Assert.Equal(running.Frame, store.Timers[0].Frame);
    }

    [Fact]
    public void SavingEditOfTimerRemovedMeanwhileDoesNotBringItBack()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        var id = store.Timers[0].Id;
        store.BeginEdit(id);
        var draft = Assert.IsType<EditorDraft>(store.Draft);
        store.Remove(id);

        store.Commit(draft);

        Assert.Empty(store.Timers);
        Assert.Null(store.Draft);
    }

    [Fact]
    public void EditingUnknownTimerOpensNothing()
    {
        using var folder = new TemporaryFolder();
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);

        store.BeginEdit(Guid.NewGuid());

        Assert.Null(store.Draft);
    }

    [Fact]
    public void WritesChangesToDiskShortlyAfterOnceForBurst()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var storage = new TimerStorage(folder.Path);
        var store = CreateStore(folder, clock, [Timer("Tea")]);
        var id = store.Timers[0].Id;
        var savedX = FrameAt(0).X;

        store.SetFrame(id, FrameAt(0) with { X = 1 });
        clock.Advance(TimeSpan.FromMilliseconds(100));
        store.SetFrame(id, FrameAt(0) with { X = 2 });
        clock.Advance(TimeSpan.FromMilliseconds(100));
        store.SetFrame(id, FrameAt(0) with { X = 3 });

        // 400 ms after the last change is still inside the save delay, so nothing is written yet.
        clock.Advance(TimeSpan.FromMilliseconds(400));
        store.Tick();
        Assert.Equal(savedX, storage.Load()[0].Frame!.Value.X);

        clock.Advance(TimeSpan.FromMilliseconds(100));
        store.Tick();
        Assert.Equal(3, storage.Load()[0].Frame!.Value.X);
    }

    [Fact]
    public void WritesRightAwayWhenAsked()
    {
        using var folder = new TemporaryFolder();
        var storage = new TimerStorage(folder.Path);
        var store = CreateStore(folder, new FakeTimeProvider(Start), [Timer("Tea")]);
        store.SetFrame(store.Timers[0].Id, FrameAt(0) with { X = 7 });

        var saved = store.SaveNow();

        Assert.True(saved);
        Assert.Equal(7, storage.Load()[0].Frame!.Value.X);
    }

    [Fact]
    public void FailedSaveIsReportedAndRetried()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var storage = new TimerStorage(folder.Path);
        var store = CreateStore(folder, clock, [Timer("Tea")]);
        var failures = 0;
        store.SaveFailed += () => failures++;
        var blocker = Path.Combine(folder.Path, "timers.json.tmp");
        Directory.CreateDirectory(blocker);
        store.SetFrame(store.Timers[0].Id, FrameAt(0) with { X = 9 });

        clock.Advance(TimeSpan.FromMilliseconds(500));
        store.Tick();
        Assert.Equal(1, failures);

        Directory.Delete(blocker);
        clock.Advance(TimeSpan.FromMilliseconds(500));
        store.Tick();

        Assert.Equal(1, failures);
        Assert.Equal(9, storage.Load()[0].Frame!.Value.X);
    }

    [Fact]
    public void AfterRelaunchTimersAtZeroDoNotAlertAgain()
    {
        using var folder = new TemporaryFolder();
        var clock = new FakeTimeProvider(Start);
        var finished = Timer("Tea") with { FireDate = Start.AddSeconds(-1) };
        var store = CreateStore(folder, clock, [finished], relaunched: true);
        var alerts = CountTimeUps(store);

        store.Tick();

        Assert.Equal(0, alerts.Count);
        Assert.True(store.Timers[0].IsTimeUp(clock.GetUtcNow()));
    }

    private static TimerStore CreateStore(
        TemporaryFolder folder,
        FakeTimeProvider clock,
        IReadOnlyList<TimerItem> saved,
        bool relaunched = false)
    {
        new TimerStorage(folder.Path).Save(saved);
        return new TimerStore(new TimerStorage(folder.Path), clock, FrameAt, relaunched);
    }

    private static TimerItem Timer(string name, double duration = 600, double warnBefore = 0) =>
        new()
        {
            Name = name,
            Duration = duration,
            WarnBefore = warnBefore,
            Frame = FrameAt(0),
        };

    private static OverlayFrame FrameAt(int index) => new(10 + index * 200, 10, 170, 56);

    private static AlertCounter CountTimeUps(TimerStore store)
    {
        var counter = new AlertCounter();
        store.TimeUp += _ => counter.Count++;
        return counter;
    }

    private sealed class AlertCounter
    {
        public int Count { get; set; }
    }
}
