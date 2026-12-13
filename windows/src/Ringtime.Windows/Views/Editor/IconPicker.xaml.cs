using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Views.Editor;

public partial class IconPicker : UserControl
{
    public IconPicker()
    {
        InitializeComponent();
        foreach (var symbol in TimerOptions.Symbols)
        {
            var glyph = SymbolGlyphs.For(symbol);
            var button = new Button
            {
                Width = 34,
                Height = 34,
                // Fluent buttons are padded for text, which clips a lone glyph.
                Padding = new Thickness(0),
                MinWidth = 0,
                MinHeight = 0,
                Margin = new Thickness(1),
                HorizontalAlignment = HorizontalAlignment.Center,
                Tag = symbol,
                Content = new TextBlock
                {
                    FontFamily = new FontFamily(glyph.Font),
                    Text = glyph.Text,
                    FontSize = 16,
                    HorizontalAlignment = HorizontalAlignment.Center,
                    VerticalAlignment = VerticalAlignment.Center,
                },
            };
            button.Click += (_, _) =>
            {
                Select(symbol);
                SelectionChanged?.Invoke(symbol);
            };
            Cells.Children.Add(button);
        }

        Select(TimerOptions.Symbols[0]);
    }

    public string Selection { get; private set; } = TimerOptions.Symbols[0];

    /// <summary>Raised when the user picks an icon, not when <see cref="Select"/> sets it in code.</summary>
    public event Action<string>? SelectionChanged;

    public void Select(string symbol)
    {
        Selection = symbol;
        foreach (var button in Cells.Children.OfType<Button>())
        {
            if (button.Tag as string == symbol)
            {
                button.SetResourceReference(BackgroundProperty, "SubtleFillColorSecondaryBrush");
            }
            else
            {
                button.Background = Brushes.Transparent;
            }
        }
    }
}
