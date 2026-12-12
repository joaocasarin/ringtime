namespace Ringtime.Models;

/// <summary>Only the first nine timers have shortcuts.</summary>
public static class TimerShortcut
{
    public const int Count = 9;

    /// <summary>The label for a timer's shortcut, e.g. "Ctrl+Shift+1" for the first timer.</summary>
    public static string Text(ShortcutModifiers modifiers, int timerIndex) =>
        $"{modifiers.Text}+{timerIndex + 1}";

    public static bool Has(int timerIndex) => timerIndex >= 0 && timerIndex < Count;
}
