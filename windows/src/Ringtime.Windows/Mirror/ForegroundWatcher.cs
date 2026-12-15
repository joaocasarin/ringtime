using System.Runtime.InteropServices;
using Ringtime.Support;

namespace Ringtime.Mirror;

/// <summary>
/// Tells when the window in front changes or a window is minimized or restored. Windows pushes these, so
/// nothing is polled. Minimizing is watched too because the window in front can stay the same meanwhile.
/// </summary>
internal sealed class ForegroundWatcher : IDisposable
{
    private const uint EVENT_SYSTEM_FOREGROUND = 0x3;
    private const uint EVENT_SYSTEM_MINIMIZESTART = 0x16;
    private const uint EVENT_SYSTEM_MINIMIZEEND = 0x17;

    // Kept in a field so the garbage collector doesn't free the callback Windows still holds.
    private readonly Native.WinEventProc _onEvent;
    private readonly nint _foregroundHook;
    private readonly nint _minimizeHook;

    public ForegroundWatcher()
    {
        _onEvent = (_, _, _, _, _, _, _) => Changed?.Invoke();
        var callback = Marshal.GetFunctionPointerForDelegate(_onEvent);
        _foregroundHook = Native.SetWinEventHook(
            EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, 0, callback, 0, 0, Native.WINEVENT_OUTOFCONTEXT);
        _minimizeHook = Native.SetWinEventHook(
            EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZEEND, 0, callback, 0, 0, Native.WINEVENT_OUTOFCONTEXT);
    }

    public event Action? Changed;

    /// <summary>The process that owns the window in front.</summary>
    public static int FrontProcess()
    {
        Native.GetWindowThreadProcessId(Native.GetForegroundWindow(), out var processId);
        return processId;
    }

    public void Dispose()
    {
        Native.UnhookWinEvent(_foregroundHook);
        Native.UnhookWinEvent(_minimizeHook);
    }
}
