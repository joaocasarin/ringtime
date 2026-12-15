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
    // Ring and amulet slots are tiny, so a new mirror starts larger than the area it shows.
    private const double StartZoom = 2;

    private readonly TimerStore _store;
    private readonly MirrorStorage _storage;
    private readonly List<MirrorWindow> _windows = [];
    private readonly ForegroundWatcher _foreground = new();

    public MirrorManager(TimerStore store, string folder)
    {
        _store = store;
        _storage = new MirrorStorage(folder);
        store.Changed += SyncEditMode;
        _foreground.Changed += UpdateVisibility;

        foreach (var record in _storage.Load())
        {
            var frame = ScreenInfo.IsOnAnyScreen(record.Frame) ? record.Frame : CenteredOnPrimary(record.Frame);
            Show(new MirrorWindow(record with { Frame = frame }));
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

        var window = new MirrorWindow(new MirrorRecord(Guid.NewGuid(), source.Program, source.Title, source.Area, StartFrame(screenArea), 1));
        window.Connect(source.Handle);
        Show(window);
        // Turned on so the new mirror can be dragged into place right away.
        _store.EditMode = true;
        UpdateVisibility();
        Save();
    }

    public void Remove(MirrorWindow window)
    {
        _windows.Remove(window);
        window.Close();
        Save();
    }

    public void SetOpacity(MirrorWindow window, double opacity)
    {
        window.MirrorOpacity = opacity;
        Save();
    }

    public void SetOnlyWithSourceInFront(MirrorWindow window, bool onlyWithSourceInFront)
    {
        window.OnlyWithSourceInFront = onlyWithSourceInFront;
        UpdateVisibility();
        Save();
    }

    private void Show(MirrorWindow window)
    {
        window.RemoveRequested += Remove;
        window.Changed += Save;
        window.SetEditMode(_store.EditMode);
        _windows.Add(window);
        window.Show();
    }

    private void Save()
    {
        _storage.Save(_windows.Select(window => window.Record));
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

    // Every mirror shows while editing, and with Ringtime itself in front, so clicking into the app to change
    // a mirror never hides it.
    private void UpdateVisibility()
    {
        var front = ForegroundWatcher.FrontProcess();
        var showAll = _store.EditMode || front == Environment.ProcessId;
        foreach (var window in _windows)
        {
            var shows = showAll || !window.OnlyWithSourceInFront || window.SourceIsInFront(front);
            window.Visibility = shows ? Visibility.Visible : Visibility.Hidden;
        }
    }

    // Centered on the screen the area was picked on.
    private static OverlayFrame StartFrame(Native.RECT area)
    {
        var monitor = Native.MonitorFromRect(ref area, Native.MONITOR_DEFAULTTOPRIMARY);
        var (work, scale) = WorkArea(monitor);
        var widthPixels = (area.Right - area.Left) * StartZoom;
        var heightPixels = (area.Bottom - area.Top) * StartZoom;
        return new OverlayFrame(
            (int)((work.Left + work.Right - widthPixels) / 2),
            (int)((work.Top + work.Bottom - heightPixels) / 2),
            (int)Math.Round(widthPixels / scale),
            (int)Math.Round(heightPixels / scale));
    }

    // A saved mirror on a screen that is gone (a monitor was unplugged) comes back on the main screen.
    private static OverlayFrame CenteredOnPrimary(OverlayFrame frame)
    {
        var (work, scale) = WorkArea(Native.MonitorFromPoint(default, Native.MONITOR_DEFAULTTOPRIMARY));
        return frame with
        {
            X = (int)((work.Left + work.Right - frame.Width * scale) / 2),
            Y = (int)((work.Top + work.Bottom - frame.Height * scale) / 2),
        };
    }

    private static (Native.RECT Work, double Scale) WorkArea(nint monitor)
    {
        var info = new Native.MONITORINFO { Size = Marshal.SizeOf<Native.MONITORINFO>() };
        Native.GetMonitorInfo(monitor, ref info);
        var scale = Native.GetDpiForMonitor(monitor, Native.MDT_EFFECTIVE_DPI, out var dpi, out _) == 0 ? dpi / 96.0 : 1;
        return (info.Work, scale);
    }
}
