using System.Diagnostics;
using Ringtime.Support;

namespace Ringtime.Mirror;

/// <summary>
/// DWM mirrors windows, not screen areas, so a picked area becomes the window under its center plus the area
/// in that window's own coordinates. The mirror then follows the window even when something covers it.
/// </summary>
internal sealed record SourceWindow(nint Handle, Native.RECT Area, string Program, string Title)
{
    public static SourceWindow? Under(Native.RECT screenArea)
    {
        var centerX = (screenArea.Left + screenArea.Right) / 2;
        var centerY = (screenArea.Top + screenArea.Bottom) / 2;

        // Top to bottom in z-order, so the first match is the window the user saw there.
        foreach (var window in Mirrorable())
        {
            if (!Native.GetWindowRect(window, out var bounds)
                || centerX < bounds.Left || centerX >= bounds.Right || centerY < bounds.Top || centerY >= bounds.Bottom)
            {
                continue;
            }

            Native.GetWindowThreadProcessId(window, out var processId);
            var area = new Native.RECT
            {
                Left = screenArea.Left - bounds.Left,
                Top = screenArea.Top - bounds.Top,
                Right = screenArea.Right - bounds.Left,
                Bottom = screenArea.Bottom - bounds.Top,
            };
            return new SourceWindow(window, area, ProgramOf(processId), TitleOf(window));
        }

        return null;
    }

    /// <summary>
    /// A window of the program, preferring one with the same title, so with two game clients open each mirror
    /// goes back to its own character. 0 while the program isn't running.
    /// </summary>
    public static nint Find(string program, string title)
    {
        var processes = Process.GetProcessesByName(program);
        var processIds = processes.Select(process => process.Id).ToHashSet();
        foreach (var process in processes)
        {
            process.Dispose();
        }

        if (processIds.Count == 0)
        {
            return 0;
        }

        nint first = 0;
        foreach (var window in Mirrorable())
        {
            Native.GetWindowThreadProcessId(window, out var processId);
            if (!processIds.Contains(processId))
            {
                continue;
            }

            if (TitleOf(window) == title)
            {
                return window;
            }

            if (first == 0)
            {
                first = window;
            }
        }

        return first;
    }

    private static IEnumerable<nint> Mirrorable()
    {
        for (var window = Native.GetTopWindow(0); window != 0; window = Native.GetWindow(window, Native.GW_HWNDNEXT))
        {
            if (CanMirror(window))
            {
                yield return window;
            }
        }
    }

    private static string ProgramOf(int processId)
    {
        try
        {
            using var process = Process.GetProcessById(processId);
            return process.ProcessName;
        }
        catch (Exception exception) when (exception is ArgumentException or InvalidOperationException)
        {
            return "";
        }
    }

    private static string TitleOf(nint window)
    {
        var text = new char[256];
        var length = Native.GetWindowText(window, text, text.Length);
        return new string(text, 0, length);
    }

    // Ringtime's own windows are skipped, and so are click-through overlays of other apps, which sit on top
    // of the game without being what the user meant. Cloaked windows are on another virtual desktop.
    private static bool CanMirror(nint window)
    {
        if (!Native.IsWindowVisible(window) || Native.IsIconic(window))
        {
            return false;
        }

        Native.GetWindowThreadProcessId(window, out var processId);
        if (processId == Environment.ProcessId)
        {
            return false;
        }

        var style = (long)Native.GetWindowLongPtr(window, Native.GWL_EXSTYLE);
        if ((style & Native.WS_EX_TRANSPARENT) != 0)
        {
            return false;
        }

        return Native.DwmGetWindowAttribute(window, Native.DWMWA_CLOAKED, out var cloaked, sizeof(int)) != 0 || cloaked == 0;
    }
}
