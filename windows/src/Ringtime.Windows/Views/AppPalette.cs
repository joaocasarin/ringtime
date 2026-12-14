using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Input;
using System.Windows.Media;

namespace Ringtime.Views;

/// <summary>
/// Gives controls the icon's teal on hover and a hand cursor.
/// Done in code at startup, not in RingtimeApp.xaml: styles there are read before ThemeMode
/// adds the Fluent theme, so they end up based on the old Windows look.
/// </summary>
public static class AppPalette
{
    // See-through, so the same tint reads on the light and the dark theme.
    private static readonly Brush Hover = Frozen(Color.FromArgb(0x40, 0x32, 0xE0, 0xD1));
    private static readonly Brush Pressed = Frozen(Color.FromArgb(0x66, 0x32, 0xE0, 0xD1));
    private static readonly Brush Outline = Frozen(Color.FromArgb(0x99, 0x32, 0xE0, 0xD1));
    private static readonly Brush Teal = Frozen(Color.FromRgb(0x32, 0xE0, 0xD1));

    public static void Apply(Application app)
    {
        var resources = app.Resources;

        // Fluent's templates read their hover colors from these keys, so redefining them recolors every control.
        resources["ButtonBackgroundPointerOver"] = Hover;
        resources["ButtonBackgroundPressed"] = Pressed;
        resources["ButtonBorderBrushPointerOver"] = Outline;
        resources["ToggleButtonBackgroundPointerOver"] = Hover;
        resources["ToggleButtonBackgroundPressed"] = Pressed;
        resources["CheckBoxCheckBackgroundFillUncheckedPointerOver"] = Hover;
        resources["CheckBoxCheckBackgroundStrokeUncheckedPointerOver"] = Outline;
        resources["ComboBoxBackgroundPointerOver"] = Hover;
        resources["ComboBoxBorderBrushPointerOver"] = Outline;
        resources["ComboBoxItemBackgroundSelected"] = Hover;
        resources["MenuBarItemBackgroundSelected"] = Hover;
        resources["SliderThumbBackgroundPointerOver"] = Teal;

        resources["RingtimeOutlineBrush"] = Outline;

        // For a lone icon: no fill or border until hovered, and no text padding to clip the glyph.
        var glyphButton = new Style(typeof(Button), (Style)app.FindResource(typeof(Button)));
        glyphButton.Setters.Add(new Setter(Control.BackgroundProperty, Brushes.Transparent));
        glyphButton.Setters.Add(new Setter(Control.BorderBrushProperty, Brushes.Transparent));
        glyphButton.Setters.Add(new Setter(Control.PaddingProperty, new Thickness(7)));
        glyphButton.Setters.Add(new Setter(FrameworkElement.MinWidthProperty, 0.0));
        glyphButton.Setters.Add(new Setter(FrameworkElement.MinHeightProperty, 0.0));
        resources["GlyphButton"] = glyphButton;

        // A default value, not a style, so the Fluent styles stay as they are.
        foreach (var type in new[] { typeof(ButtonBase), typeof(Slider), typeof(ComboBox), typeof(ComboBoxItem), typeof(MenuItem) })
        {
            FrameworkElement.CursorProperty.OverrideMetadata(type, new FrameworkPropertyMetadata(Cursors.Hand));
        }
    }

    private static Brush Frozen(Color color)
    {
        var brush = new SolidColorBrush(color);
        brush.Freeze();
        return brush;
    }
}
