using System.Windows;
using Ringtime.Store;

namespace Ringtime.App;

/// <summary>
/// The main and Settings windows. Closing one only hides it, so Ringtime keeps running in the tray;
/// once none is visible, edit mode turns off. Overlays, menus and About don't count.
/// </summary>
public sealed class AppWindows(TimerStore store, Func<bool> isQuitting)
{
    private readonly List<Window> _windows = [];

    public void Track(Window window)
    {
        _windows.Add(window);
        window.Closing += (_, e) =>
        {
            if (!isQuitting())
            {
                e.Cancel = true;
                window.Hide();
            }
        };
        window.IsVisibleChanged += (_, _) =>
        {
            if (!_windows.Any(tracked => tracked.IsVisible))
            {
                store.EditMode = false;
            }
        };
    }
}
