using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Threading;
using Ringtime.Models;
using Ringtime.Overlay;
using Ringtime.Store;
using Ringtime.Support;

namespace Ringtime.Mirror;

/// <summary>
/// The mirrors on screen, saved in mirrors.json. They follow the timers' edit mode, so one toggle edits every
/// overlay. A mirror whose window closed waits for its program to open a window again and reconnects by itself.
/// </summary>
internal sealed class MirrorManager
{
    private readonly TimerStore _store;
    private readonly MirrorStorage _storage;
    private readonly List<MirrorWindow> _windows = [];
    private readonly ForegroundWatcher _foreground = new();
    // A burst of changes, like dragging the opacity slider, is written once, as the timers are.
    private readonly DispatcherTimer _saveTimer = new(DispatcherPriority.Background) { Interval = TimeSpan.FromMilliseconds(500) };

    public MirrorManager(TimerStore store, string folder)
    {
        _store = store;
        _storage = new MirrorStorage(folder);
        store.Changed += SyncEditMode;
        _foreground.Changed += UpdateVisibility;
        _saveTimer.Tick += (_, _) => SaveNow();

        foreach (var item in _storage.Load())
        {
            var frame = ScreenInfo.IsOnAnyScreen(item.Frame) ? item.Frame : CenteredOnPrimary(item.Frame);
            Show(new MirrorWindow(item with { Frame = frame }));
        }

        Reconnect();
        // Once a second is quick enough for a game that takes seconds to open, and cheap: while a program
        // isn't running there is nothing to look through.
        new DispatcherTimer(TimeSpan.FromSeconds(1), DispatcherPriority.Background, (_, _) => Reconnect(), Dispatcher.CurrentDispatcher).Start();
        UpdateVisibility();
    }

    /// <summary>Raised after a mirror is added, removed, edited, or loses or finds its window.</summary>
    public event Action? Changed;

    public IReadOnlyList<MirrorWindow> Mirrors => _windows;

    /// <summary>The main window steps aside while picking, so the area behind it can be chosen.</summary>
    public void Add(Window mainWindow)
    {
        mainWindow.Hide();
        var area = AreaPicker.Pick();
        RingtimeApp.Current.ShowMainWindow();
        if (area is not { } screenArea)
        {
            return;
        }

        if (SourceWindow.Under(screenArea) is not { } source)
        {
            Log.Info("Mirror: no window under the picked area");
            return;
        }

        var window = new MirrorWindow(new MirrorItem
        {
            Program = source.Program,
            Title = source.Title,
            Area = source.Area,
            Frame = StartFrame(screenArea, source.Area),
        });
        window.Connect(source.Handle);
        Show(window);
        // Turned on so the new mirror can be dragged into place right away.
        _store.EditMode = true;
        UpdateVisibility();
        ScheduleSave();
    }

    public void Remove(MirrorWindow window)
    {
        _windows.Remove(window);
        window.Close();
        ScheduleSave();
    }

    public void SetOpacity(MirrorWindow window, double opacity)
    {
        window.MirrorOpacity = opacity;
        ScheduleSave();
    }

    public void SetOnlyWithSourceInFront(MirrorWindow window, bool onlyWithSourceInFront)
    {
        window.OnlyWithSourceInFront = onlyWithSourceInFront;
        UpdateVisibility();
        ScheduleSave();
    }

    private void Show(MirrorWindow window)
    {
        window.RemoveRequested += Remove;
        window.Changed += ScheduleSave;
        window.SetEditMode(_store.EditMode);
        _windows.Add(window);
        window.Show();
    }

    /// <summary>
    /// Writes a pending change at once; the app calls it on exit so the last change isn't lost. With nothing
    /// pending it writes nothing, so someone who never made a mirror gets no mirrors.json.
    /// </summary>
    public void SaveNow()
    {
        if (!_saveTimer.IsEnabled)
        {
            return;
        }

        _saveTimer.Stop();
        if (!_storage.Save(_windows.Select(window => window.Item).ToList()))
        {
            Log.Error("Could not save mirrors.json");
            // Tried again later, so a moment of a locked file doesn't lose the change until the next edit.
            _saveTimer.Start();
        }
    }

    private void ScheduleSave()
    {
        _saveTimer.Stop();
        _saveTimer.Start();
        Changed?.Invoke();
    }

    private void Reconnect()
    {
        var changed = false;
        foreach (var window in _windows.Where(window => !window.IsConnected))
        {
            var source = SourceWindow.Find(window.Program, window.SourceTitle);
            if (source != 0)
            {
                window.Connect(source);
                changed = true;
            }
            else if (window.HasSource)
            {
                window.Disconnect();
                changed = true;
            }
        }

        if (changed)
        {
            UpdateVisibility();
            Changed?.Invoke();
        }
    }

    private void SyncEditMode()
    {
        foreach (var window in _windows)
        {
            window.SetEditMode(_store.EditMode);
        }

        UpdateVisibility();
    }

    private void UpdateVisibility()
    {
        var front = ForegroundWatcher.FrontProcess();
        foreach (var window in _windows)
        {
            var shows = MirrorVisibility.Shows(
                _store.EditMode, front == Environment.ProcessId, window.OnlyWithSourceInFront, window.SourceIsInFront(front));
            window.Visibility = shows ? Visibility.Visible : Visibility.Hidden;
        }
    }

    // On the screen the area was picked on.
    private static OverlayFrame StartFrame(Native.RECT screenArea, MirrorArea picked)
    {
        var (work, scale) = WorkArea(Native.MonitorFromRect(ref screenArea, Native.MONITOR_DEFAULTTOPRIMARY));
        return MirrorMetrics.StartFrame(work, scale, picked);
    }

    // A saved mirror on a screen that is gone (a monitor was unplugged) comes back on the main screen.
    private static OverlayFrame CenteredOnPrimary(OverlayFrame frame)
    {
        var (work, scale) = WorkArea(Native.MonitorFromPoint(default, Native.MONITOR_DEFAULTTOPRIMARY));
        return MirrorMetrics.Centered(frame, work, scale);
    }

    private static (ScreenArea Work, double Scale) WorkArea(nint monitor)
    {
        var info = new Native.MONITORINFO { Size = Marshal.SizeOf<Native.MONITORINFO>() };
        Native.GetMonitorInfo(monitor, ref info);
        var scale = Native.GetDpiForMonitor(monitor, Native.MDT_EFFECTIVE_DPI, out var dpi, out _) == 0 ? dpi / 96.0 : 1;
        var work = info.Work;
        return (new ScreenArea(work.Left, work.Top, work.Right - work.Left, work.Bottom - work.Top), scale);
    }
}
