using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Runtime.CompilerServices;
using Ringtime.Models;

namespace Ringtime.Store;

/// <summary>
/// Not thread-safe: the app calls it from the UI thread only, and drives the clock by calling
/// <see cref="Tick"/> every 250 ms.
/// </summary>
public sealed class TimerStore : INotifyPropertyChanged
{
    private static readonly TimeSpan DefaultSaveDelay = TimeSpan.FromMilliseconds(500);

    private readonly TimerStorage _storage;
    private readonly TimeProvider _clock;
    private readonly Func<int, OverlayFrame> _defaultFrame;
    private readonly TimeSpan _saveDelay;
    private readonly ObservableCollection<TimerItem> _timers = [];
    private readonly HashSet<Guid> _alertedTimerIds = [];
    private DateTimeOffset? _saveDueAt;
    private DateTimeOffset _now;
    private bool _editMode;
    private bool _notificationsBlocked;
    private EditorDraft? _draft;

    /// <param name="defaultFrame">The overlay position for a timer that has none, given its index in the list.</param>
    /// <param name="relaunched">True when the app restarted itself, for example for a language change.</param>
    /// <param name="saveDelay">
    /// Changes are written this long after the last one, so a burst of changes (like dragging the
    /// opacity slider) is written once. Default 500 ms.
    /// </param>
    public TimerStore(
        TimerStorage storage,
        TimeProvider clock,
        Func<int, OverlayFrame> defaultFrame,
        bool relaunched = false,
        TimeSpan? saveDelay = null)
    {
        _storage = storage;
        _clock = clock;
        _defaultFrame = defaultFrame;
        _saveDelay = saveDelay ?? DefaultSaveDelay;
        _now = clock.GetUtcNow();
        Timers = new ReadOnlyObservableCollection<TimerItem>(_timers);

        // Added directly rather than through TimersChanged, so loading never schedules a save.
        var loaded = storage.Load();
        for (var index = 0; index < loaded.Count; index++)
        {
            var timer = loaded[index];
            _timers.Add(timer.Frame is null ? timer with { Frame = defaultFrame(index) } : timer);
        }

        if (relaunched)
        {
            // Timers at zero keep blinking after the restart, but they already alerted before it.
            foreach (var timer in _timers.Where(timer => timer.IsTimeUp(_now)))
            {
                _alertedTimerIds.Add(timer.Id);
            }
        }
    }

    public event PropertyChangedEventHandler? PropertyChanged;

    public event Action<TimerItem>? TimeUp;

    public event Action<Guid>? AlertDismissed;

    /// <summary>Raised after every change to the timers or to <see cref="EditMode"/>.</summary>
    public event Action? Changed;

    public event Action? SaveFailed;

    public ReadOnlyObservableCollection<TimerItem> Timers { get; }

    public bool EditMode
    {
        get => _editMode;
        set
        {
            if (Set(ref _editMode, value))
            {
                Changed?.Invoke();
            }
        }
    }

    public DateTimeOffset Now
    {
        get => _now;
        private set => Set(ref _now, value);
    }

    public EditorDraft? Draft
    {
        get => _draft;
        private set => Set(ref _draft, value);
    }

    public bool NotificationsBlocked
    {
        get => _notificationsBlocked;
        set => Set(ref _notificationsBlocked, value);
    }

    public TimerItem? Timer(Guid id)
    {
        var index = IndexOf(id);
        return index < 0 ? null : _timers[index];
    }

    public int IndexOf(Guid id)
    {
        for (var index = 0; index < _timers.Count; index++)
        {
            if (_timers[index].Id == id)
            {
                return index;
            }
        }

        return -1;
    }

    public void Restart(Guid id)
    {
        if (IndexOf(id) < 0)
        {
            return;
        }

        Now = _clock.GetUtcNow();
        ReplaceTimer(id, timer => timer with { FireDate = Now + TimeSpan.FromSeconds(timer.Countdown) });
        DismissAlert(id);
    }

    public void RestartAt(int index)
    {
        if (IsValidIndex(index))
        {
            Restart(_timers[index].Id);
        }
    }

    /// <summary>
    /// A timer at zero still has a fire date, so it counts as running and this stops it.
    /// </summary>
    public void ToggleAt(int index)
    {
        if (!IsValidIndex(index))
        {
            return;
        }

        var timer = _timers[index];
        if (timer.IsRunning)
        {
            Stop(timer.Id);
        }
        else
        {
            Restart(timer.Id);
        }
    }

    public void Stop(Guid id)
    {
        if (IndexOf(id) < 0)
        {
            return;
        }

        ReplaceTimer(id, timer => timer with { FireDate = null });
        DismissAlert(id);
    }

    public void Remove(Guid id)
    {
        var index = IndexOf(id);
        if (index < 0)
        {
            return;
        }

        _timers.RemoveAt(index);
        TimersChanged();
        DismissAlert(id);
    }

    public void Move(Guid id, int offset)
    {
        var from = IndexOf(id);
        var to = from + offset;
        if (from < 0 || offset == 0 || !IsValidIndex(to))
        {
            return;
        }

        (_timers[from], _timers[to]) = (_timers[to], _timers[from]);
        TimersChanged();
    }

    public void SetOpacity(Guid id, double opacity)
    {
        var value = Math.Clamp(opacity, TimerItem.MinOpacity, TimerItem.MaxOpacity);
        if (Timer(id) is { } timer && timer.Opacity != value)
        {
            ReplaceTimer(id, current => current with { Opacity = value });
        }
    }

    public void SetFrame(Guid id, OverlayFrame frame)
    {
        var timer = Timer(id);
        if (timer is null || timer.Frame == frame)
        {
            return;
        }

        ReplaceTimer(id, current => current with { Frame = frame });
    }

    public void BeginNew(string name) =>
        Draft = new EditorDraft(new TimerItem { Name = name, Frame = _defaultFrame(_timers.Count) }, IsNew: true);

    public void BeginEdit(Guid id)
    {
        var timer = Timer(id);
        if (timer is not null)
        {
            Draft = new EditorDraft(timer, IsNew: false);
        }
    }

    public void CancelDraft() => Draft = null;

    /// <summary>
    /// A timer removed while its editor was open is not added back: the edit has nothing to save into.
    /// </summary>
    public void Commit(EditorDraft draft)
    {
        if (draft.IsNew)
        {
            _timers.Add(draft.Item);
            TimersChanged();
        }
        else
        {
            // The countdown and the overlay position belong to the running timer, not to the editor's copy.
            ReplaceTimer(draft.Id, current => draft.Item with { FireDate = current.FireDate, Frame = current.Frame });
        }

        Draft = null;
    }

    /// <summary>
    /// Saves a pending change once its delay has passed, then alerts each timer that has just hit zero.
    /// </summary>
    public void Tick()
    {
        var now = _clock.GetUtcNow();
        if (_saveDueAt is { } due && now >= due)
        {
            SaveNow();
        }

        if (!_timers.Any(timer => timer.IsRunning))
        {
            return;
        }

        Now = now;

        // A snapshot, because a TimeUp handler may change the list (for example by restarting the timer).
        foreach (var timer in _timers.ToArray())
        {
            if (timer.IsTimeUp(now) && _alertedTimerIds.Add(timer.Id))
            {
                TimeUp?.Invoke(timer);
            }
        }
    }

    public bool SaveNow()
    {
        _saveDueAt = null;
        if (_storage.Save(_timers))
        {
            return true;
        }

        // Keep a due time so a later Tick retries the write; dropping it would lose the change until the next edit.
        _saveDueAt = _clock.GetUtcNow() + _saveDelay;
        SaveFailed?.Invoke();
        return false;
    }

    private bool IsValidIndex(int index) => index >= 0 && index < _timers.Count;

    private void ReplaceTimer(Guid id, Func<TimerItem, TimerItem> change)
    {
        var index = IndexOf(id);
        if (index < 0)
        {
            return;
        }

        _timers[index] = change(_timers[index]);
        TimersChanged();
    }

    private void TimersChanged()
    {
        // A newer change pushes the save later, so a burst of changes is written once.
        _saveDueAt = _clock.GetUtcNow() + _saveDelay;
        Changed?.Invoke();
    }

    private void DismissAlert(Guid id)
    {
        _alertedTimerIds.Remove(id);
        AlertDismissed?.Invoke(id);
    }

    private bool Set<T>(ref T field, T value, [CallerMemberName] string? propertyName = null)
    {
        if (EqualityComparer<T>.Default.Equals(field, value))
        {
            return false;
        }

        field = value;
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(propertyName));
        return true;
    }
}
