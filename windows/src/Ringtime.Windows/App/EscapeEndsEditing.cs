using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Input;
using System.Windows.Interop;
using Ringtime.Alerts;
using Ringtime.Store;
using Ringtime.Support;

namespace Ringtime.App;

/// <summary>
/// Esc ends edit mode. The overlays never take key presses, so with another app in front Esc is a global
/// shortcut, held only while editing. With Ringtime in front (one of its windows or the tray menu) Esc reaches
/// Ringtime directly, so a menu, a dialog or a control that uses Esc gets it first.
/// </summary>
internal sealed class EscapeEndsEditing : IDisposable
{
    private const uint EVENT_SYSTEM_FOREGROUND = 3;

    private readonly TimerStore _store;
    private readonly HotKeyManager _hotKeys;
    // Kept in a field so the garbage collector doesn't free the callback Windows still holds.
    private readonly Native.WinEventProc _onForegroundChanged;
    private readonly nint _hook;

    public EscapeEndsEditing(TimerStore store, HotKeyManager hotKeys)
    {
        _store = store;
        _hotKeys = hotKeys;
        _onForegroundChanged = (_, _, _, _, _, _, _) => Update();
        _hook = Native.SetWinEventHook(
            EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, 0,
            Marshal.GetFunctionPointerForDelegate(_onForegroundChanged), 0, 0, Native.WINEVENT_OUTOFCONTEXT);
        store.Changed += Update;
        hotKeys.EscapePressed += () => store.EditMode = false;
        // Bubbling, after the focused control and the window had their turn.
        EventManager.RegisterClassHandler(typeof(Window), Keyboard.KeyDownEvent, new KeyEventHandler(OnKeyDown));
        Update();
    }

    public void Dispose()
    {
        Native.UnhookWinEvent(_hook);
        _hotKeys.SetHoldsEscape(false);
    }

    private void Update() => _hotKeys.SetHoldsEscape(_store.EditMode && !RingtimeIsInFront());

    private static bool RingtimeIsInFront()
    {
        Native.GetWindowThreadProcessId(Native.GetForegroundWindow(), out var processId);
        return processId == Environment.ProcessId;
    }

    // An open dialog, such as the timer editor, keeps Esc for itself.
    private void OnKeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key != Key.Escape || Keyboard.Modifiers != ModifierKeys.None
            || !_store.EditMode || ComponentDispatcher.IsThreadModal)
        {
            return;
        }

        _store.EditMode = false;
        e.Handled = true;
    }
}
