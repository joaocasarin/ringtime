using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;

namespace Ringtime.Views.Editor;

public partial class DurationField : UserControl
{
    private const int MaxMinutes = 99_999;

    private double _duration;

    // Set while the boxes are written, so the change they cause doesn't count as the user's edit.
    private bool _writing;

    public DurationField()
    {
        InitializeComponent();
    }

    public event Action? DurationChanged;

    public double Duration
    {
        get => _duration;
        set
        {
            _duration = value;
            _writing = true;
            MinutesBox.Text = ((int)value / 60).ToString(CultureInfo.InvariantCulture);
            SecondsBox.Text = ((int)value % 60).ToString(CultureInfo.InvariantCulture);
            _writing = false;
        }
    }

    private void OnPreviewTextInput(object sender, TextCompositionEventArgs e) =>
        e.Handled = !e.Text.All(char.IsAsciiDigit);

    private void OnTextChanged(object sender, TextChangedEventArgs e)
    {
        if (_writing
            || !int.TryParse(MinutesBox.Text, out var minutes)
            || !int.TryParse(SecondsBox.Text, out var seconds))
        {
            return;
        }

        _duration = Math.Clamp(minutes, 0, MaxMinutes) * 60 + Math.Clamp(seconds, 0, 59);
        DurationChanged?.Invoke();
    }

    // Typing replaces the value, like the Mac's field, instead of adding digits to it.
    private void OnGotKeyboardFocus(object sender, KeyboardFocusChangedEventArgs e) => ((TextBox)sender).SelectAll();

    // Otherwise the click that focuses the box places the caret and drops that selection.
    private void OnPreviewMouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        var box = (TextBox)sender;
        if (!box.IsKeyboardFocusWithin)
        {
            box.Focus();
            e.Handled = true;
        }
    }

    // Out-of-range or emptied values are replaced by the clamped duration when the user leaves the box.
    private void OnLostFocus(object sender, RoutedEventArgs e) => Duration = _duration;
}
