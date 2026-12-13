using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using Ringtime.App;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;

namespace Ringtime.Views.Settings;

public partial class SettingsWindow : Window
{
    private static readonly Brush WarningBrush = new SolidColorBrush(Color.FromRgb(0xFF, 0x95, 0x00));

    private readonly TimerStore _store = RingtimeApp.Current.Store;
    private readonly Localizer _localizer = RingtimeApp.Current.Localizer;
    private readonly ShortcutSettings _shortcuts = RingtimeApp.Current.Shortcuts;

    public SettingsWindow()
    {
        InitializeComponent();

        foreach (var language in AppLanguage.All)
        {
            LanguageBox.Items.Add(new ComboBoxItem { Content = _localizer.LanguageName(language), Tag = language });
        }

        LanguageBox.SelectedIndex = AppLanguage.All.ToList().IndexOf(_localizer.Language);
        RestartBox.ItemsSource = ShortcutModifiers.All;
        ToggleBox.ItemsSource = ShortcutModifiers.All;
        RefreshModifiers();
        RefreshProblems();

        _store.Changed += RefreshProblems;
        _shortcuts.Changed += OnShortcutsChanged;
    }

    private void OnLanguageSelected(object sender, SelectionChangedEventArgs e)
    {
        // Filling the box selects the current language too, which must not restart the app.
        if (LanguageBox.SelectedItem is ComboBoxItem { Tag: AppLanguage language } && language != _localizer.Language)
        {
            _localizer.SetLanguage(language);
            Relaunch.Now();
        }
    }

    private void OnRestartSelected(object sender, SelectionChangedEventArgs e)
    {
        if (RestartBox.SelectedItem is ShortcutModifiers modifiers)
        {
            _shortcuts.SetRestart(modifiers);
        }
    }

    private void OnToggleSelected(object sender, SelectionChangedEventArgs e)
    {
        if (ToggleBox.SelectedItem is ShortcutModifiers modifiers)
        {
            _shortcuts.SetToggle(modifiers);
        }
    }

    // Setting one shortcut can swap the other, so both boxes always show the saved pair.
    private void OnShortcutsChanged()
    {
        RefreshModifiers();
        RefreshProblems();
    }

    private void RefreshModifiers()
    {
        RestartBox.SelectedItem = _shortcuts.Restart;
        ToggleBox.SelectedItem = _shortcuts.Toggle;
    }

    private void RefreshProblems()
    {
        ProblemsPanel.Children.Clear();
        foreach (var problem in _shortcuts.ProblemsFor(_store.Timers.Count))
        {
            ProblemsPanel.Children.Add(new TextBlock
            {
                Text = TrExtension.Get(L10n.ShortcutTakenOnWindows, new Dictionary<string, string> { ["keys"] = problem.Keys }),
                Margin = new Thickness(0, 4, 0, 0),
                FontSize = 11,
                TextWrapping = TextWrapping.Wrap,
                Foreground = WarningBrush,
            });
        }
    }
}
