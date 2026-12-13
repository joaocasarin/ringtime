using System.Windows.Controls;
using System.Windows.Media.Imaging;
using H.NotifyIcon;
using Microsoft.Win32;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Tray;

public sealed class TrayIcon : IDisposable
{
    private readonly RingtimeApp _app;
    private readonly ContextMenu _menu = new();
    private readonly TaskbarIcon _icon;

    public TrayIcon(RingtimeApp app)
    {
        _app = app;
        BuildMenu();

        _icon = new TaskbarIcon { ToolTipText = "Ringtime", ContextMenu = _menu, IconSource = IconForTaskbar() };
        // The timer titles show the time left, so the menu is rebuilt just before it opens on the button's release.
        _icon.TrayRightMouseDown += (_, _) => BuildMenu();
        _icon.TrayLeftMouseUp += (_, _) => app.ShowMainWindow();

        // Efficiency mode would slow down the clock that counts the timers down while Ringtime sits in the tray.
        _icon.ForceCreate(false);
        SystemEvents.UserPreferenceChanged += OnUserPreferenceChanged;
    }

    public void Dispose()
    {
        SystemEvents.UserPreferenceChanged -= OnUserPreferenceChanged;
        _icon.Dispose();
    }

    private void BuildMenu()
    {
        _menu.Items.Clear();
        _menu.Items.Add(Item(Tr(L10n.OpenApp), _app.ShowMainWindow));
        _menu.Items.Add(new Separator());
        AddTimers();
        _menu.Items.Add(new Separator());
        _menu.Items.Add(Item(Tr(L10n.AddTimerMenu), () => _app.OpenEditor(null)));
        _menu.Items.Add(EditOverlaysItem());
        _menu.Items.Add(new Separator());
        _menu.Items.Add(Item(Tr(L10n.SettingsMenu), _app.ShowSettings));
        _menu.Items.Add(Item(Tr(L10n.AboutMenu), _app.ShowAbout));
        _menu.Items.Add(new Separator());
        _menu.Items.Add(Item(Tr(L10n.Quit), _app.Quit));
    }

    private void AddTimers()
    {
        var timers = _app.Store.Timers;
        if (timers.Count == 0)
        {
            _menu.Items.Add(new MenuItem { Header = Tr(L10n.NoTimers), IsEnabled = false });
            return;
        }

        for (var index = 0; index < timers.Count; index++)
        {
            _menu.Items.Add(TimerMenu(timers[index], index));
        }
    }

    private MenuItem TimerMenu(TimerItem timer, int index)
    {
        var store = _app.Store;
        var menu = new MenuItem { Header = TimerTitle(timer, index) };
        menu.Items.Add(Item(Tr(timer.IsRunning ? L10n.Restart : L10n.Start), () => store.Restart(timer.Id)));
        menu.Items.Add(Item(Tr(L10n.Stop), () => store.Stop(timer.Id), timer.IsRunning));
        menu.Items.Add(new Separator());
        menu.Items.Add(Item(Tr(L10n.Edit), () => _app.OpenEditor(timer.Id)));
        menu.Items.Add(Item(Tr(L10n.Remove), () => store.Remove(timer.Id)));
        return menu;
    }

    // Like the Mac's title: the shortcut for the first nine timers, then the name and the time left.
    private string TimerTitle(TimerItem timer, int index)
    {
        var shortcut = TimerShortcut.Has(index) ? TimerShortcut.Text(_app.Shortcuts.Restart, index) + "  " : "";
        return $"{shortcut}{timer.Name} — {TimerState(timer)}";
    }

    private string TimerState(TimerItem timer)
    {
        var now = _app.Store.Now;
        if (timer.IsTimeUp(now))
        {
            return Tr(L10n.StateTimeUp);
        }

        return timer.IsRunning ? TimeFormat.ToText(timer.Remaining(now)) : Tr(L10n.StateStopped);
    }

    private MenuItem EditOverlaysItem()
    {
        var store = _app.Store;
        var item = new MenuItem { Header = Tr(L10n.EditOverlays), IsCheckable = true, IsChecked = store.EditMode };
        item.Click += (_, _) => store.EditMode = item.IsChecked;
        return item;
    }

    private string Tr(L10n key) => _app.Localizer.Tr(key);

    private static MenuItem Item(string header, Action action, bool isEnabled = true)
    {
        var item = new MenuItem { Header = header, IsEnabled = isEnabled };
        item.Click += (_, _) => action();
        return item;
    }

    // White on a dark taskbar, black on a light one.
    private static BitmapImage IconForTaskbar()
    {
        var light = Registry.GetValue(
            @"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemUsesLightTheme", 0) is 1;
        return new BitmapImage(new Uri($"pack://application:,,,/Resources/tray-{(light ? "black" : "white")}.ico"));
    }

    private void OnUserPreferenceChanged(object sender, UserPreferenceChangedEventArgs e)
    {
        if (e.Category == UserPreferenceCategory.General)
        {
            _icon.Dispatcher.BeginInvoke(() => _icon.IconSource = IconForTaskbar());
        }
    }
}
