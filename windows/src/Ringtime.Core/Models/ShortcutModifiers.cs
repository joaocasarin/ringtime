namespace Ringtime.Models;

/// <summary>
/// The Ctrl/Alt/Shift combinations a timer shortcut can use. Ctrl+Alt is left out of the defaults
/// because it is AltGr on many keyboards, so Ctrl+Alt+Shift is the default for on/off.
/// </summary>
/// <param name="Id">The value settings.json stores.</param>
/// <param name="Text">The label shown to the user, modifiers in the order Ctrl, Alt, Shift.</param>
/// <param name="Win32Flags">The MOD_ values RegisterHotKey takes; plain numbers, so this stays testable off Windows.</param>
public sealed record ShortcutModifiers(string Id, string Text, int Win32Flags)
{
    public static ShortcutModifiers ControlShift { get; } = new("controlShift", "Ctrl+Shift", 0x2 | 0x4);

    public static ShortcutModifiers ControlAlt { get; } = new("controlAlt", "Ctrl+Alt", 0x2 | 0x1);

    public static ShortcutModifiers AltShift { get; } = new("altShift", "Alt+Shift", 0x1 | 0x4);

    public static ShortcutModifiers ControlAltShift { get; } = new("controlAltShift", "Ctrl+Alt+Shift", 0x2 | 0x1 | 0x4);

    public static IReadOnlyList<ShortcutModifiers> All { get; } =
        [ControlShift, ControlAlt, AltShift, ControlAltShift];

    public static ShortcutModifiers? FromId(string? id) => All.FirstOrDefault(modifiers => modifiers.Id == id);
}
