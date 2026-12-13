using System.Runtime.InteropServices;
using System.Windows.Interop;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Support;

namespace Ringtime.Alerts;

/// <summary>
/// System-wide shortcuts, which work even while the game is in front. They arrive at a window that only
/// receives messages, so no visible window is needed.
/// </summary>
internal sealed class HotKeyManager : IDisposable
{
    public const int ToggleIdOffset = 100;
    public const int EscapeId = 200;
    private const int VK_ESCAPE = 0x1B;
    private const int FirstNumberKey = 0x31;

    private readonly HwndSource _source;
    private readonly List<int> _timerIds = [];
    private bool _holdsEscape;

    public HotKeyManager()
    {
        _source = new HwndSource(new HwndSourceParameters("RingtimeHotKeys") { ParentWindow = Native.HWND_MESSAGE, WindowStyle = 0 });
        _source.AddHook(OnMessage);
    }

    /// <summary>The zero-based index of the timer whose restart shortcut was pressed.</summary>
    public event Action<int>? RestartPressed;

    public event Action<int>? TogglePressed;

    public event Action? EscapePressed;

    /// <summary>The window WM_HOTKEY arrives at; tests post to it to press a shortcut.</summary>
    public nint Handle => _source.Handle;

    /// <summary>Replaces the timer shortcuts and returns the ones Windows or another app already takes.</summary>
    public IReadOnlyList<ShortcutProblem> Register(ShortcutModifiers restart, ShortcutModifiers toggle)
    {
        foreach (var id in _timerIds)
        {
            Native.UnregisterHotKey(_source.Handle, id);
        }

        _timerIds.Clear();
        var problems = new List<ShortcutProblem>();
        for (var index = 0; index < TimerShortcut.Count; index++)
        {
            foreach (var (id, modifiers) in new[] { (index + 1, restart), (ToggleIdOffset + index + 1, toggle) })
            {
                if (Add(id, modifiers.Win32Flags, FirstNumberKey + index))
                {
                    _timerIds.Add(id);
                }
                else
                {
                    var keys = TimerShortcut.Text(modifiers, index);
                    Log.Info($"{keys} is taken (error {Marshal.GetLastPInvokeError()})");
                    problems.Add(new ShortcutProblem(keys, index));
                }
            }
        }

        return problems;
    }

    /// <summary>Esc is held only while edit mode needs it, so it keeps working in every other app.</summary>
    public void SetHoldsEscape(bool holdsEscape)
    {
        if (holdsEscape == _holdsEscape)
        {
            return;
        }

        if (!holdsEscape)
        {
            Native.UnregisterHotKey(_source.Handle, EscapeId);
            _holdsEscape = false;
        }
        else if (Add(EscapeId, 0, VK_ESCAPE))
        {
            _holdsEscape = true;
        }
        else
        {
            Log.Info($"Esc is taken by another app (error {Marshal.GetLastPInvokeError()})");
        }
    }

    public void Dispose()
    {
        foreach (var id in _timerIds)
        {
            Native.UnregisterHotKey(_source.Handle, id);
        }

        SetHoldsEscape(false);
        _source.Dispose();
    }

    // Holding the keys down would otherwise restart the timer over and over.
    private bool Add(int id, int modifiers, int key) =>
        Native.RegisterHotKey(_source.Handle, id, (uint)modifiers | Native.MOD_NOREPEAT, (uint)key);

    private nint OnMessage(nint window, int message, nint wParam, nint lParam, ref bool handled)
    {
        if (message != Native.WM_HOTKEY)
        {
            return 0;
        }

        var id = (int)wParam;
        if (id == EscapeId)
        {
            EscapePressed?.Invoke();
        }
        else if (id > ToggleIdOffset)
        {
            TogglePressed?.Invoke(id - ToggleIdOffset - 1);
        }
        else
        {
            RestartPressed?.Invoke(id - 1);
        }

        handled = true;
        return 0;
    }
}
