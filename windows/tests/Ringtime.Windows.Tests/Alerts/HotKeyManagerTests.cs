using Ringtime.Alerts;
using Ringtime.Models;
using Ringtime.Support;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Alerts;

// Registers real system-wide shortcuts, so it only runs on Windows; the combinations are released at the end of each test.
public sealed class HotKeyManagerTests
{
    [Fact]
    public void ShortcutHeldByAnotherAppBecomesAProblem() => Sta.Run(() =>
    {
        using var first = new HotKeyManager();
        Assert.Empty(first.Register(ShortcutModifiers.ControlAltShift, ShortcutModifiers.AltShift));

        using var second = new HotKeyManager();
        var problems = second.Register(ShortcutModifiers.ControlAltShift, ShortcutModifiers.AltShift);

        Assert.Equal(TimerShortcut.Count * 2, problems.Count);
        Assert.Contains(problems, problem => problem.Keys == "Ctrl+Alt+Shift+1" && problem.TimerIndex == 0);
        Assert.Contains(problems, problem => problem.Keys == "Alt+Shift+9" && problem.TimerIndex == 8);
    });

    [Fact]
    public void RegisteringAgainReleasesThePreviousShortcuts() => Sta.Run(() =>
    {
        using var manager = new HotKeyManager();
        manager.Register(ShortcutModifiers.ControlAltShift, ShortcutModifiers.AltShift);
        manager.Register(ShortcutModifiers.ControlAlt, ShortcutModifiers.AltShift);

        using var other = new HotKeyManager();
        var problems = other.Register(ShortcutModifiers.ControlAltShift, ShortcutModifiers.ControlAlt);

        Assert.DoesNotContain(problems, problem => problem.Keys.StartsWith("Ctrl+Alt+Shift+", StringComparison.Ordinal));
    });

    [Fact]
    public void PressedShortcutReachesTheRightTimer() => Sta.Run(() =>
    {
        using var manager = new HotKeyManager();
        var pressed = new List<string>();
        manager.RestartPressed += index => pressed.Add($"restart {index}");
        manager.TogglePressed += index => pressed.Add($"toggle {index}");
        manager.EscapePressed += () => pressed.Add("escape");

        TestNative.PostMessage(manager.Handle, Native.WM_HOTKEY, 3, 0);
        TestNative.PostMessage(manager.Handle, Native.WM_HOTKEY, HotKeyManager.ToggleIdOffset + 9, 0);
        TestNative.PostMessage(manager.Handle, Native.WM_HOTKEY, HotKeyManager.EscapeId, 0);
        Sta.HandlePendingMessages();

        Assert.Equal(["restart 2", "toggle 8", "escape"], pressed);
    });
}
