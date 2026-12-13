using System.Windows.Controls;
using System.Windows.Media.Imaging;
using H.NotifyIcon;
using Microsoft.Win32;
using Ringtime.Localization;
using Ringtime.Store;

namespace Ringtime.Tray;

public sealed class TrayIcon : IDisposable
{
    private readonly TaskbarIcon _icon;

    public TrayIcon(TimerStore store, Localizer localizer, Action open, Action quit)
    {
        var editOverlays = new MenuItem { Header = localizer.Tr(L10n.EditOverlays), IsCheckable = true };
        editOverlays.Click += (_, _) => store.EditMode = editOverlays.IsChecked;
        var menu = new ContextMenu();
        menu.Opened += (_, _) => editOverlays.IsChecked = store.EditMode;
        menu.Items.Add(Item(localizer.Tr(L10n.OpenApp), open));
        menu.Items.Add(editOverlays);
        menu.Items.Add(new Separator());
        menu.Items.Add(Item(localizer.Tr(L10n.Quit), quit));

        _icon = new TaskbarIcon { ToolTipText = "Ringtime", ContextMenu = menu, IconSource = IconForTaskbar() };
        _icon.TrayLeftMouseUp += (_, _) => open();

        // Efficiency mode would slow down the clock that counts the timers down while Ringtime sits in the tray.
        _icon.ForceCreate(false);
        SystemEvents.UserPreferenceChanged += OnUserPreferenceChanged;
    }

    public void Dispose()
    {
        SystemEvents.UserPreferenceChanged -= OnUserPreferenceChanged;
        _icon.Dispose();
    }

    private static MenuItem Item(string header, Action action)
    {
        var item = new MenuItem { Header = header };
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
