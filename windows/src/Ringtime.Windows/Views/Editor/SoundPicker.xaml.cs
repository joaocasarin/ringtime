using System.Windows;
using System.Windows.Controls;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Views.Editor;

public partial class SoundPicker : UserControl
{
    public SoundPicker()
    {
        InitializeComponent();
        Combo.ItemsSource = TimerOptions.Sounds
            .Select(name => new KeyValuePair<string, string>(name, SoundFiles.For(name).Name))
            .ToList();
        Combo.SelectionChanged += (_, _) =>
        {
            if (Combo.SelectedValue is string name)
            {
                SelectionChanged?.Invoke(name);
            }
        };
    }

    /// <summary>The macOS sound name the timer stores, e.g. "Glass".</summary>
    public string Selection
    {
        get => (string?)Combo.SelectedValue ?? TimerOptions.Sounds[0];
        set => Combo.SelectedValue = value;
    }

    public event Action<string>? SelectionChanged;

    private void OnPreview(object sender, RoutedEventArgs e) => SoundPlayer.Play(Selection);
}
