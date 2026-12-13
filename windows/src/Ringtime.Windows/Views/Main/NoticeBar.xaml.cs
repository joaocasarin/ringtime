using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using Ringtime.Localization;
using Ringtime.Store;

namespace Ringtime.Views.Main;

public partial class NoticeBar : UserControl
{
    private readonly TimerStore _store = RingtimeApp.Current.Store;
    private readonly ShortcutSettings _shortcuts = RingtimeApp.Current.Shortcuts;

    public NoticeBar()
    {
        InitializeComponent();
        _store.PropertyChanged += OnStorePropertyChanged;
        _store.Changed += UpdateShortcuts;
        _shortcuts.Changed += UpdateShortcuts;
        UpdateVisibility();
        UpdateShortcuts();
    }

    private void UpdateVisibility() =>
        NotificationsNotice.Visibility = _store.NotificationsBlocked ? Visibility.Visible : Visibility.Collapsed;

    private void UpdateShortcuts()
    {
        var keys = _shortcuts.ProblemsFor(_store.Timers.Count).Select(problem => problem.Keys).ToList();
        ShortcutsNotice.Visibility = keys.Count > 0 ? Visibility.Visible : Visibility.Collapsed;
        ShortcutsText.Text = TrExtension.Get(L10n.ShortcutsBlockedMessage, new Dictionary<string, string>
        {
            ["keys"] = string.Join(", ", keys),
        });
    }

    private void OnStorePropertyChanged(object? sender, PropertyChangedEventArgs e)
    {
        if (e.PropertyName is null or nameof(TimerStore.NotificationsBlocked))
        {
            UpdateVisibility();
        }
    }

    private void OnOpenSettings(object sender, RoutedEventArgs e) =>
        Process.Start(new ProcessStartInfo("ms-settings:notifications") { UseShellExecute = true });

    private void OnOpenShortcutSettings(object sender, RoutedEventArgs e) => RingtimeApp.Current.ShowSettings();
}
