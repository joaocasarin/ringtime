namespace Ringtime.Overlay;

public static class MirrorSourceChoice
{
    /// <summary>
    /// The window a mirror reconnects to, from its program's windows in z-order. The same title comes first, so
    /// with two game clients open each mirror goes back to its own character; otherwise the top window, so a
    /// single client is found again even after logging in with another character. Null when there is none.
    /// </summary>
    public static T? Pick<T>(IEnumerable<(T Window, string Title)> windowsOfProgram, string title) where T : struct
    {
        T? first = null;
        foreach (var (window, windowTitle) in windowsOfProgram)
        {
            if (windowTitle == title)
            {
                return window;
            }

            first ??= window;
        }

        return first;
    }
}
