using Ringtime.Models;

namespace Ringtime.Store;

public sealed class ShortcutSettings(SettingsStore settings)
{
    public ShortcutModifiers Restart { get; private set; } =
        settings.RestartModifiers ?? ShortcutModifiers.ControlShift;

    public ShortcutModifiers Toggle { get; private set; } =
        ResolveToggle(settings.ToggleModifiers, settings.RestartModifiers);

    /// <summary>Set by the app after it registers the shortcuts.</summary>
    public IReadOnlyList<ShortcutProblem> Problems { get; set; } = [];

    public event Action? Changed;

    /// <summary>Picking the other action's modifiers swaps the two, so they never clash.</summary>
    public void SetRestart(ShortcutModifiers modifiers)
    {
        if (modifiers == Restart)
        {
            return;
        }

        if (modifiers == Toggle)
        {
            Toggle = Restart;
        }

        Restart = modifiers;
        Save();
    }

    public void SetToggle(ShortcutModifiers modifiers)
    {
        if (modifiers == Toggle)
        {
            return;
        }

        if (modifiers == Restart)
        {
            Restart = Toggle;
        }

        Toggle = modifiers;
        Save();
    }

    public IReadOnlyList<ShortcutProblem> ProblemsFor(int timerCount) =>
        Problems.Where(problem => problem.TimerIndex < timerCount).ToList();

    // Saved values can clash (edited by hand, or the default of one equals the other's saved value).
    // The on/off default moves to the other combination, so the two always differ.
    private static ShortcutModifiers ResolveToggle(ShortcutModifiers? toggle, ShortcutModifiers? restart)
    {
        var restartValue = restart ?? ShortcutModifiers.ControlShift;
        var toggleValue = toggle ?? ShortcutModifiers.ControlAltShift;
        if (toggleValue != restartValue)
        {
            return toggleValue;
        }

        return restartValue == ShortcutModifiers.ControlAltShift
            ? ShortcutModifiers.ControlShift
            : ShortcutModifiers.ControlAltShift;
    }

    private void Save()
    {
        settings.RestartModifiers = Restart;
        settings.ToggleModifiers = Toggle;
        Changed?.Invoke();
    }
}
