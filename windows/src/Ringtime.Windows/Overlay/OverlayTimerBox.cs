using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Media;
using System.Windows.Media.Effects;
using System.Windows.Shapes;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Overlay;

/// <summary>The icon and countdown shown on screen. Everything scales with the box's height.</summary>
internal sealed class OverlayTimerBox : Grid
{
    private const double StoppedOpacityFactor = 0.55;
    private static readonly Brush TimeUpBrush = Frozen(new SolidColorBrush(Color.FromRgb(255, 82, 77)));
    private static readonly Brush BlinkBrush = Frozen(new SolidColorBrush(Colors.Red));
    private static readonly Brush BackgroundBrush = Frozen(new SolidColorBrush(Color.FromArgb(128, 0, 0, 0)));

    private readonly Border _background = new() { Background = BackgroundBrush };
    private readonly StackPanel _content = new() { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center };
    private readonly TextBlock _icon = new() { VerticalAlignment = VerticalAlignment.Center };
    private readonly TextBlock _time = new()
    {
        FontFamily = new FontFamily("Segoe UI Variable Display, Segoe UI"),
        FontWeight = FontWeights.SemiBold,
        VerticalAlignment = VerticalAlignment.Center,
    };
    private readonly Border _blinkBorder = new() { BorderBrush = BlinkBrush };
    private readonly Rectangle _editOutline = new()
    {
        Stroke = Frozen(new SolidColorBrush(Color.FromArgb(230, 255, 255, 255))),
        StrokeThickness = 1.5,
        StrokeDashArray = [3, 2.5],
    };

    public OverlayTimerBox()
    {
        Typography.SetNumeralAlignment(_time, FontNumeralAlignment.Tabular);
        _content.Effect = new DropShadowEffect { Color = Colors.Black, Opacity = 0.6, BlurRadius = 3, ShadowDepth = 1, Direction = 270 };
        _content.Children.Add(_icon);
        _content.Children.Add(new Viewbox { StretchDirection = StretchDirection.DownOnly, Child = _time });

        var faded = new Grid();
        faded.Children.Add(_background);
        faded.Children.Add(_content);
        Children.Add(faded);
        // The red border stays at full strength whatever the timer's opacity, so the alert is always seen.
        Children.Add(_blinkBorder);
        Children.Add(_editOutline);
    }

    public void Render(TimerItem timer, DateTimeOffset now, bool editMode, double height)
    {
        var isTimeUp = timer.IsTimeUp(now);
        var radius = new CornerRadius(height * 0.28);
        var glyph = SymbolGlyphs.For(timer.Symbol);
        var foreground = isTimeUp ? TimeUpBrush : Brushes.White;

        _background.CornerRadius = radius;
        _content.Margin = new Thickness(height * 0.22, 0, height * 0.22, 0);
        _icon.FontFamily = new FontFamily(glyph.Font);
        _icon.Text = glyph.Text;
        _icon.FontSize = height * 0.5;
        _icon.Margin = new Thickness(0, 0, height * 0.14, 0);
        _icon.Foreground = foreground;
        _time.Text = TimeFormat.ToText(timer.Remaining(now));
        _time.FontSize = height * 0.5;
        _time.Foreground = foreground;
        ((UIElement)Children[0]).Opacity = timer.IsRunning ? timer.Opacity : timer.Opacity * StoppedOpacityFactor;

        _blinkBorder.CornerRadius = radius;
        _blinkBorder.BorderThickness = new Thickness(Math.Max(2.5, height * 0.07));
        _blinkBorder.Visibility = isTimeUp && IsBlinkOn(now) ? Visibility.Visible : Visibility.Hidden;

        _editOutline.RadiusX = _editOutline.RadiusY = radius.TopLeft;
        _editOutline.Visibility = editMode ? Visibility.Visible : Visibility.Hidden;
    }

    // Alternates twice per second.
    private static bool IsBlinkOn(DateTimeOffset now) => now.ToUnixTimeMilliseconds() / 500 % 2 == 0;

    private static T Frozen<T>(T freezable) where T : Freezable
    {
        freezable.Freeze();
        return freezable;
    }
}
