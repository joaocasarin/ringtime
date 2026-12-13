using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Input;
using System.Windows.Media;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Support;

namespace Ringtime.Views.Main;

public partial class TimerRow : UserControl
{
    // Segoe Fluent Icons code points: play, refresh, and the ellipsis of the Mac's per-row menu.
    private const string PlayGlyph = "";
    private const string RefreshGlyph = "";

    private static readonly Brush AlertBackground = Frozen(new SolidColorBrush(Color.FromArgb(0x1F, 0xFF, 0x00, 0x00)));

    private readonly TimerStore _store = RingtimeApp.Current.Store;
    private readonly Action<Guid> _edit;
    private TimerItem _timer;
    private int _index;
    private bool _syncingOpacity;

    public TimerRow(TimerItem timer, Action<Guid> edit)
    {
        InitializeComponent();
        _timer = timer;
        _edit = edit;
        // Setting the range moves the slider's value, which must not count as the user picking an opacity.
        _syncingOpacity = true;
        OpacitySlider.Minimum = TimerItem.MinOpacity;
        OpacitySlider.Maximum = TimerItem.MaxOpacity;
        _syncingOpacity = false;
    }

    public void Update(TimerItem timer, int index, bool editMode)
    {
        _timer = timer;
        _index = index;

        var glyph = SymbolGlyphs.For(timer.Symbol);
        Icon.FontFamily = new FontFamily(glyph.Font);
        Icon.Text = glyph.Text;
        NameText.Text = timer.Name;
        Subtitle.Text = SubtitleText();

        RestartGlyph.Text = timer.IsRunning ? RefreshGlyph : PlayGlyph;
        RestartButton.ToolTip = TrExtension.Get(timer.IsRunning ? L10n.Restart : L10n.Start);
        StopButton.IsEnabled = timer.IsRunning;
        MoveUpItem.IsEnabled = index > 0;
        MoveDownItem.IsEnabled = index < _store.Timers.Count - 1;

        OpacityRow.Visibility = editMode ? Visibility.Visible : Visibility.Collapsed;
        _syncingOpacity = true;
        OpacitySlider.Value = timer.Opacity;
        _syncingOpacity = false;
        OpacityValue.Text = PercentFormat.ToText(timer.Opacity);

        RefreshTime(_store.Now);
    }

    // Called every 250 ms, so it touches only what the time changes.
    public void RefreshTime(DateTimeOffset now)
    {
        var isTimeUp = _timer.IsTimeUp(now);
        Remaining.Text = TimeFormat.ToText(_timer.Remaining(now));
        // Theme brushes, so the colors follow light and dark mode.
        SetBrush(Icon, TextBlock.ForegroundProperty, isTimeUp ? null : "TextFillColorPrimaryBrush", Brushes.Red);
        SetBrush(Remaining, TextBlock.ForegroundProperty,
            isTimeUp ? null : _timer.IsRunning ? "TextFillColorPrimaryBrush" : "TextFillColorSecondaryBrush", Brushes.Red);
        SetBrush(Card, Border.BackgroundProperty, isTimeUp ? null : "CardBackgroundFillColorDefaultBrush", AlertBackground);
    }

    private static void SetBrush(FrameworkElement element, DependencyProperty property, string? themeKey, Brush otherwise)
    {
        if (themeKey is null)
        {
            element.SetValue(property, otherwise);
        }
        else
        {
            element.SetResourceReference(property, themeKey);
        }
    }

    private static T Frozen<T>(T freezable) where T : Freezable
    {
        freezable.Freeze();
        return freezable;
    }

    private string SubtitleText()
    {
        var shortcuts = RingtimeApp.Current.Shortcuts;
        var parts = new List<string>();
        if (TimerShortcut.Has(_index))
        {
            parts.Add($"{TimerShortcut.Text(shortcuts.Restart, _index)} / {TimerShortcut.Text(shortcuts.Toggle, _index)}");
        }

        parts.Add(TrExtension.Get(L10n.ItemDurationSubtitle, new Dictionary<string, string>
        {
            ["duration"] = TimeFormat.ToText(_timer.Duration),
        }));
        if (_timer.WarnBefore > 0)
        {
            parts.Add(TrExtension.Get(L10n.ZeroEarlySubtitle, new Dictionary<string, string>
            {
                ["seconds"] = ((int)_timer.WarnBefore).ToString(),
            }));
        }

        return string.Join(" · ", parts);
    }

    private void OnRestart(object sender, RoutedEventArgs e) => _store.Restart(_timer.Id);

    private void OnStop(object sender, RoutedEventArgs e) => _store.Stop(_timer.Id);

    private void OnMenu(object sender, RoutedEventArgs e)
    {
        if (MenuButton.ContextMenu is { } menu)
        {
            menu.PlacementTarget = MenuButton;
            menu.IsOpen = true;
        }
    }

    private void OnEdit(object sender, RoutedEventArgs e) => _edit(_timer.Id);

    private void OnMoveUp(object sender, RoutedEventArgs e) => _store.Move(_timer.Id, -1);

    private void OnMoveDown(object sender, RoutedEventArgs e) => _store.Move(_timer.Id, 1);

    private void OnRemove(object sender, RoutedEventArgs e) => _store.Remove(_timer.Id);

    private void OnOpacityChanged(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        OpacityValue.Text = PercentFormat.ToText(e.NewValue);
        if (!_syncingOpacity)
        {
            _store.SetOpacity(_timer.Id, e.NewValue);
        }
    }

    private void OnMouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        if (e.ClickCount == 2 && !IsOnControl(e.OriginalSource as DependencyObject))
        {
            _edit(_timer.Id);
        }
    }

    // Buttons and the slider handle their own clicks, so a double click on them must not open the editor.
    private static bool IsOnControl(DependencyObject? source)
    {
        for (var element = source; element is not null; element = VisualTreeHelper.GetParent(element))
        {
            if (element is ButtonBase or Slider)
            {
                return true;
            }
        }

        return false;
    }
}
