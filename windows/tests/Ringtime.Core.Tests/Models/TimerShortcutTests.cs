using System.Numerics;
using Ringtime.Models;
using Xunit;

namespace Ringtime.Tests.Models;

public sealed class TimerShortcutTests
{
    [Fact]
    public void LabelsFollowTheModifiersAndTheTimersPosition()
    {
        Assert.Equal("Ctrl+Shift+1", TimerShortcut.Text(ShortcutModifiers.ControlShift, 0));
        Assert.Equal("Alt+Shift+9", TimerShortcut.Text(ShortcutModifiers.AltShift, 8));
        Assert.Equal("Ctrl+Alt+Shift+3", TimerShortcut.Text(ShortcutModifiers.ControlAltShift, 2));
    }

    [Fact]
    public void OnlyTheFirstNineTimersHaveShortcuts()
    {
        Assert.Equal(9, TimerShortcut.Count);
        Assert.True(TimerShortcut.Has(0));
        Assert.True(TimerShortcut.Has(8));
        Assert.False(TimerShortcut.Has(9));
        Assert.False(TimerShortcut.Has(-1));
    }

    [Fact]
    public void TheFourModifierChoicesHaveDistinctIdsTextsAndFlags()
    {
        var all = ShortcutModifiers.All;

        Assert.Equal(4, all.Count);
        Assert.Equal(4, all.Select(modifiers => modifiers.Id).Distinct().Count());
        Assert.Equal(4, all.Select(modifiers => modifiers.Text).Distinct().Count());
        Assert.Equal(4, all.Select(modifiers => modifiers.Win32Flags).Distinct().Count());
    }

    [Fact]
    public void FlagsAreTheWin32ModifierValues()
    {
        // MOD_ALT = 0x1, MOD_CONTROL = 0x2, MOD_SHIFT = 0x4
        Assert.Equal(0x2 | 0x4, ShortcutModifiers.ControlShift.Win32Flags);
        Assert.Equal(0x2 | 0x1, ShortcutModifiers.ControlAlt.Win32Flags);
        Assert.Equal(0x1 | 0x4, ShortcutModifiers.AltShift.Win32Flags);
        Assert.Equal(0x2 | 0x1 | 0x4, ShortcutModifiers.ControlAltShift.Win32Flags);
    }

    [Fact]
    public void EveryChoiceUsesTwoOrThreeModifiers()
    {
        foreach (var modifiers in ShortcutModifiers.All)
        {
            var count = BitOperations.PopCount((uint)modifiers.Win32Flags);

            Assert.InRange(count, 2, 3);
        }
    }

    [Fact]
    public void FromIdFindsTheChoiceOrReturnsNull()
    {
        Assert.Equal(ShortcutModifiers.AltShift, ShortcutModifiers.FromId("altShift"));
        Assert.Null(ShortcutModifiers.FromId("hyperKey"));
        Assert.Null(ShortcutModifiers.FromId(null));
    }
}
