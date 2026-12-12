using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Store;

public sealed class ShortcutSettingsTests
{
    [Fact]
    public void StartsWithCtrlShiftToRestartAndCtrlAltShiftForOnOff()
    {
        using var folder = new TemporaryFolder();

        var settings = new ShortcutSettings(new SettingsStore(folder.Path));

        Assert.Equal(ShortcutModifiers.ControlShift, settings.Restart);
        Assert.Equal(ShortcutModifiers.ControlAltShift, settings.Toggle);
    }

    [Fact]
    public void RemembersTheChoicesAcrossInstances()
    {
        using var folder = new TemporaryFolder();
        var settings = new ShortcutSettings(new SettingsStore(folder.Path));
        settings.SetRestart(ShortcutModifiers.AltShift);
        settings.SetToggle(ShortcutModifiers.ControlShift);

        var reopened = new ShortcutSettings(new SettingsStore(folder.Path));

        Assert.Equal(ShortcutModifiers.AltShift, reopened.Restart);
        Assert.Equal(ShortcutModifiers.ControlShift, reopened.Toggle);
    }

    [Fact]
    public void PickingTheOtherActionsModifiersSwapsTheTwo()
    {
        using var folder = new TemporaryFolder();
        var settings = new ShortcutSettings(new SettingsStore(folder.Path));

        settings.SetToggle(ShortcutModifiers.ControlShift);
        Assert.Equal(ShortcutModifiers.ControlAltShift, settings.Restart);
        Assert.Equal(ShortcutModifiers.ControlShift, settings.Toggle);

        settings.SetRestart(ShortcutModifiers.ControlShift);
        Assert.Equal(ShortcutModifiers.ControlShift, settings.Restart);
        Assert.Equal(ShortcutModifiers.ControlAltShift, settings.Toggle);
    }

    [Fact]
    public void ChangedFiresOnlyOnARealChange()
    {
        using var folder = new TemporaryFolder();
        var settings = new ShortcutSettings(new SettingsStore(folder.Path));
        var changes = 0;
        settings.Changed += () => changes++;

        settings.SetRestart(ShortcutModifiers.ControlShift);
        settings.SetToggle(ShortcutModifiers.ControlAltShift);
        Assert.Equal(0, changes);

        settings.SetRestart(ShortcutModifiers.AltShift);
        Assert.Equal(1, changes);
    }

    [Fact]
    public void RepairsSavedChoicesThatClash()
    {
        using var folder = new TemporaryFolder();
        var store = new SettingsStore(folder.Path);
        store.RestartModifiers = ShortcutModifiers.ControlShift;
        store.ToggleModifiers = ShortcutModifiers.ControlShift;

        var repaired = new ShortcutSettings(new SettingsStore(folder.Path));
        Assert.Equal(ShortcutModifiers.ControlShift, repaired.Restart);
        Assert.Equal(ShortcutModifiers.ControlAltShift, repaired.Toggle);

        // The on/off default is the one that moves when it is the clashing value.
        store.RestartModifiers = ShortcutModifiers.ControlAltShift;
        store.ToggleModifiers = ShortcutModifiers.ControlAltShift;

        var repairedOther = new ShortcutSettings(new SettingsStore(folder.Path));
        Assert.Equal(ShortcutModifiers.ControlAltShift, repairedOther.Restart);
        Assert.Equal(ShortcutModifiers.ControlShift, repairedOther.Toggle);
    }

    [Fact]
    public void IgnoresUnknownSavedValues()
    {
        using var folder = new TemporaryFolder();
        File.WriteAllText(folder.File("settings.json"), """{ "restartModifiers": "hyperKey" }""");

        var settings = new ShortcutSettings(new SettingsStore(folder.Path));

        Assert.Equal(ShortcutModifiers.ControlShift, settings.Restart);
    }

    [Fact]
    public void ProblemsForReportsOnlyTimersThatExist()
    {
        using var folder = new TemporaryFolder();
        var settings = new ShortcutSettings(new SettingsStore(folder.Path))
        {
            Problems =
            [
                new ShortcutProblem("Ctrl+Shift+3", 2),
                new ShortcutProblem("Ctrl+Shift+5", 4),
                new ShortcutProblem("Ctrl+Alt+Shift+1", 0),
            ],
        };

        Assert.Empty(settings.ProblemsFor(0));
        Assert.Equal(new[] { "Ctrl+Alt+Shift+1" }, settings.ProblemsFor(1).Select(problem => problem.Keys).ToArray());
        Assert.Equal(
            new[] { "Ctrl+Shift+3", "Ctrl+Alt+Shift+1" },
            settings.ProblemsFor(3).Select(problem => problem.Keys).ToArray());
        Assert.Equal(3, settings.ProblemsFor(9).Count);
    }
}
