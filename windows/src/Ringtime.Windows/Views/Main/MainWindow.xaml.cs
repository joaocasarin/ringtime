using System.ComponentModel;
using System.Windows;
using Ringtime.Localization;
using Ringtime.Mirror;
using Ringtime.Store;
using Ringtime.Views.Editor;

namespace Ringtime.Views.Main;

public partial class MainWindow : Window
{
    private readonly TimerStore _store = RingtimeApp.Current.Store;

    // Rows are kept and updated in place, not rebuilt: rebuilding would end a slider drag in progress.
    private readonly Dictionary<Guid, TimerRow> _rows = [];
    private readonly Dictionary<MirrorWindow, MirrorRow> _mirrorRows = [];

    public MainWindow()
    {
        InitializeComponent();
        DataContext = _store;
        _store.Changed += RefreshList;
        _store.PropertyChanged += OnStorePropertyChanged;
        RingtimeApp.Current.Shortcuts.Changed += RefreshShortcutsHint;
        RefreshShortcutsHint();
        RefreshList();
        RingtimeApp.Current.Mirrors.Changed += RefreshMirrors;
        _store.Changed += RefreshMirrors;
        RefreshMirrors();
        // Read on every activation, since Task Manager can turn it off while Ringtime runs.
        Activated += (_, _) => OpenAtLoginBox.IsChecked = RingtimeApp.Current.StartAtLogin.IsOn;
    }

    /// <summary>A null id adds a new timer.</summary>
    public void OpenEditor(Guid? id)
    {
        if (id is { } timerId)
        {
            _store.BeginEdit(timerId);
        }
        else
        {
            _store.BeginNew(TrExtension.Get(L10n.NewTimerName));
        }

        if (_store.Draft is { } draft)
        {
            new TimerEditorWindow(_store, draft) { Owner = this }.ShowDialog();
        }
    }

    // Each add button opens the tab of what it adds, so the new item is in view.
    private void OnAddClick(object sender, RoutedEventArgs e)
    {
        Tabs.SelectedItem = TimersTab;
        OpenEditor(null);
    }

    private void OnMirrorClick(object sender, RoutedEventArgs e)
    {
        Tabs.SelectedItem = MirrorsTab;
        RingtimeApp.Current.Mirrors.Add(this);
    }

    private void RefreshMirrors()
    {
        var mirrors = RingtimeApp.Current.Mirrors.Mirrors;
        foreach (var gone in _mirrorRows.Keys.Where(mirror => !mirrors.Contains(mirror)).ToList())
        {
            MirrorPanel.Children.Remove(_mirrorRows[gone]);
            _mirrorRows.Remove(gone);
        }

        for (var index = 0; index < mirrors.Count; index++)
        {
            if (!_mirrorRows.TryGetValue(mirrors[index], out var row))
            {
                row = new MirrorRow(mirrors[index]);
                _mirrorRows[mirrors[index]] = row;
                MirrorPanel.Children.Add(row);
            }

            row.Update(index, _store.EditMode);
        }

        MirrorEmptyState.Visibility = mirrors.Count == 0 ? Visibility.Visible : Visibility.Collapsed;
        MirrorScroll.Visibility = mirrors.Count == 0 ? Visibility.Collapsed : Visibility.Visible;
    }

    private void OnOpenAtLoginClick(object sender, RoutedEventArgs e) =>
        RingtimeApp.Current.StartAtLogin.Set(OpenAtLoginBox.IsChecked == true);

    private void RefreshList()
    {
        var timers = _store.Timers;
        var present = timers.Select(timer => timer.Id).ToHashSet();
        foreach (var id in _rows.Keys.Where(id => !present.Contains(id)).ToList())
        {
            TimerPanel.Children.Remove(_rows[id]);
            _rows.Remove(id);
        }

        for (var index = 0; index < timers.Count; index++)
        {
            var timer = timers[index];
            if (!_rows.TryGetValue(timer.Id, out var row))
            {
                row = new TimerRow(timer, id => OpenEditor(id));
                _rows[timer.Id] = row;
            }

            if (TimerPanel.Children.Count <= index || !ReferenceEquals(TimerPanel.Children[index], row))
            {
                TimerPanel.Children.Remove(row);
                TimerPanel.Children.Insert(index, row);
            }

            row.Update(timer, index, _store.EditMode);
        }

        EmptyState.Visibility = timers.Count == 0 ? Visibility.Visible : Visibility.Collapsed;
        ListScroll.Visibility = timers.Count == 0 ? Visibility.Collapsed : Visibility.Visible;
        EditHint.Visibility = _store.EditMode ? Visibility.Visible : Visibility.Collapsed;
    }

    private void OnStorePropertyChanged(object? sender, PropertyChangedEventArgs e)
    {
        if (e.PropertyName == nameof(TimerStore.Now))
        {
            foreach (var row in _rows.Values)
            {
                row.RefreshTime(_store.Now);
            }
        }
    }

    private void RefreshShortcutsHint()
    {
        var shortcuts = RingtimeApp.Current.Shortcuts;
        ShortcutsHint.Text = TrExtension.Get(L10n.ShortcutsFooter, new Dictionary<string, string>
        {
            ["restart"] = shortcuts.Restart.Text + "+",
            ["toggle"] = shortcuts.Toggle.Text + "+",
        });
    }
}
