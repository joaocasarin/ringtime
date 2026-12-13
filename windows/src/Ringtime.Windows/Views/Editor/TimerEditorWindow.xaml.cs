using System.Globalization;
using System.Windows;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Support;

namespace Ringtime.Views.Editor;

/// <summary>
/// Edits a copy of the draft's timer. Only Save or Add writes it back to the store; Cancel and closing discard it.
/// </summary>
public partial class TimerEditorWindow : Window
{
    private const int WarnStep = 5;
    private const int MaxWarnBefore = 600;

    private readonly TimerStore _store;
    private readonly EditorDraft _draft;
    private TimerItem _item;

    public TimerEditorWindow(TimerStore store, EditorDraft draft)
    {
        InitializeComponent();
        _store = store;
        _draft = draft;
        _item = draft.Item;

        Title = draft.IsNew ? TrExtension.Get(L10n.NewTimerName) : draft.Item.Name;
        SaveButton.Content = TrExtension.Get(draft.IsNew ? L10n.Add : L10n.Save);
        RemoveButton.Visibility = draft.IsNew ? Visibility.Collapsed : Visibility.Visible;

        NameBox.Text = _item.Name;
        Icons.Select(_item.Symbol);
        DurationInput.Duration = _item.Duration;
        SoundInput.Selection = _item.Sound;
        OpacitySlider.Minimum = TimerItem.MinOpacity;
        OpacitySlider.Maximum = TimerItem.MaxOpacity;
        OpacitySlider.Value = _item.Opacity;

        NameBox.TextChanged += (_, _) => Edit(_item with { Name = NameBox.Text });
        Icons.SelectionChanged += symbol => Edit(_item with { Symbol = symbol });
        DurationInput.DurationChanged += () => Edit(_item with { Duration = DurationInput.Duration });
        SoundInput.SelectionChanged += sound => Edit(_item with { Sound = sound });
        OpacitySlider.ValueChanged += (_, e) => Edit(_item with { Opacity = e.NewValue });
        Closed += (_, _) => _store.CancelDraft();

        Refresh();
    }

    private void Edit(TimerItem item)
    {
        _item = item;
        Refresh();
    }

    private void Refresh()
    {
        WarnValue.Text = TrExtension.Get(L10n.SecondsValue, new Dictionary<string, string>
        {
            ["seconds"] = ((int)_item.WarnBefore).ToString(CultureInfo.InvariantCulture),
        });
        CountdownValue.Text = TimeFormat.ToText(_item.Countdown);
        OpacityValue.Text = PercentFormat.ToText(_item.Opacity);

        // A name is required, and the timer must count at least one second.
        SaveButton.IsEnabled = !string.IsNullOrWhiteSpace(_item.Name) && _item.Duration > _item.WarnBefore;
    }

    private void OnWarnLess(object sender, RoutedEventArgs e) => StepWarn(-WarnStep);

    private void OnWarnMore(object sender, RoutedEventArgs e) => StepWarn(WarnStep);

    private void StepWarn(int delta) =>
        Edit(_item with { WarnBefore = Math.Clamp(_item.WarnBefore + delta, 0, MaxWarnBefore) });

    private void OnSave(object sender, RoutedEventArgs e)
    {
        _store.Commit(_draft with { Item = _item });
        Close();
    }

    private void OnRemove(object sender, RoutedEventArgs e)
    {
        _store.Remove(_draft.Id);
        Close();
    }
}
