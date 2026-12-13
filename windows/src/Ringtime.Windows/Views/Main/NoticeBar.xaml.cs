using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using Ringtime.Store;

namespace Ringtime.Views.Main;

public partial class NoticeBar : UserControl
{
    private readonly TimerStore _store = RingtimeApp.Current.Store;

    public NoticeBar()
    {
        InitializeComponent();
        _store.PropertyChanged += OnStorePropertyChanged;
        UpdateVisibility();
    }

    private void UpdateVisibility() =>
        Visibility = _store.NotificationsBlocked ? Visibility.Visible : Visibility.Collapsed;

    private void OnStorePropertyChanged(object? sender, PropertyChangedEventArgs e)
    {
        if (e.PropertyName is null or nameof(TimerStore.NotificationsBlocked))
        {
            UpdateVisibility();
        }
    }

    private void OnOpenSettings(object sender, RoutedEventArgs e) =>
        Process.Start(new ProcessStartInfo("ms-settings:notifications") { UseShellExecute = true });
}
