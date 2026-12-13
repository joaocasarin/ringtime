using System.ComponentModel;
using Ringtime.Models;
using Ringtime.Store;

namespace Ringtime.Overlay;

/// <summary>Keeps one overlay per timer, shown while the timer runs or while in edit mode.</summary>
internal sealed class OverlayManager
{
    private readonly TimerStore _store;
    private readonly Dictionary<Guid, OverlayWindow> _windows = [];

    public OverlayManager(TimerStore store)
    {
        _store = store;
        store.Changed += Sync;
        store.PropertyChanged += OnStoreChanged;
        Sync();
    }

    private void Sync()
    {
        foreach (var id in _windows.Keys.Where(id => _store.Timer(id) is null).ToList())
        {
            _windows[id].Close();
            _windows.Remove(id);
        }

        for (var index = 0; index < _store.Timers.Count; index++)
        {
            var timer = _store.Timers[index];
            var frame = FrameOnScreen(timer, index);
            if (!_windows.TryGetValue(timer.Id, out var window))
            {
                window = new OverlayWindow(frame);
                _windows[timer.Id] = window;
            }

            window.SetFrame(frame);
            window.SetClickThrough(!_store.EditMode);
            window.Render(timer, _store.Now, _store.EditMode);
            if (_store.EditMode || timer.IsRunning)
            {
                window.Show();
            }
            else
            {
                window.Hide();
            }
        }
    }

    private void OnStoreChanged(object? sender, PropertyChangedEventArgs e)
    {
        if (e.PropertyName != nameof(TimerStore.Now))
        {
            return;
        }

        foreach (var timer in _store.Timers)
        {
            if (_windows.TryGetValue(timer.Id, out var window) && window.IsVisible)
            {
                window.Render(timer, _store.Now, _store.EditMode);
            }
        }
    }

    // A frame saved outside the size limits is shown within them; one on a screen that is gone (a monitor was
    // unplugged) is shown at the default spot, without changing what is saved.
    private static OverlayFrame FrameOnScreen(TimerItem timer, int index)
    {
        var frame = OverlayMetrics.AllowedFrame(timer.Frame ?? ScreenInfo.DefaultFrame(index));
        return ScreenInfo.IsOnAnyScreen(frame) ? frame : OverlayMetrics.AllowedFrame(ScreenInfo.DefaultFrame(index));
    }
}
