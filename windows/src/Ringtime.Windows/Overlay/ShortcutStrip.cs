using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Media;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;

namespace Ringtime.Overlay;

/// <summary>Shown above an overlay in edit mode: the timer's shortcuts, in the widest form that fits the overlay.</summary>
internal sealed class ShortcutStrip : Grid
{
    private static readonly Brush RestartBrush = Frozen(new SolidColorBrush(Color.FromRgb(0, 120, 215)));
    private static readonly Brush ToggleBrush = Frozen(new SolidColorBrush(Color.FromRgb(64, 64, 64)));

    public ShortcutStrip()
    {
        Height = OverlayMetrics.EditStripHeight;
    }

    public void Render(int timerIndex, double width, ShortcutSettings shortcuts, Localizer localizer)
    {
        Children.Clear();
        Children.Add(Fitting(Forms(timerIndex, shortcuts, localizer), width));
    }

    private static IEnumerable<StackPanel> Forms(int timerIndex, ShortcutSettings shortcuts, Localizer localizer)
    {
        if (!TimerShortcut.Has(timerIndex))
        {
            yield return Row(0, Chip(localizer.Tr(L10n.OverlayNoShortcut), null, ToggleBrush, isCompact: false));
            yield break;
        }

        var restart = TimerShortcut.Text(shortcuts.Restart, timerIndex);
        var toggle = TimerShortcut.Text(shortcuts.Toggle, timerIndex);
        yield return Row(4,
            Chip(restart, localizer.Tr(L10n.OverlayRestart), RestartBrush, isCompact: false),
            Chip(toggle, localizer.Tr(L10n.OverlayToggle), ToggleBrush, isCompact: false));
        yield return Row(2, Chip(restart, null, RestartBrush, isCompact: true), Chip(toggle, null, ToggleBrush, isCompact: true));
        yield return Row(0, Chip($"#{timerIndex + 1}", null, RestartBrush, isCompact: true));
    }

    // The last form is used even when nothing fits, so the timer can always be told apart.
    private static StackPanel Fitting(IEnumerable<StackPanel> forms, double width)
    {
        StackPanel? last = null;
        foreach (var form in forms)
        {
            form.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            if (form.DesiredSize.Width <= width)
            {
                return form;
            }

            last = form;
        }

        return last!;
    }

    private static StackPanel Row(double spacing, params Border[] chips)
    {
        var row = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            HorizontalAlignment = HorizontalAlignment.Left,
            VerticalAlignment = VerticalAlignment.Bottom,
            Margin = new Thickness(0, 0, 0, 3),
        };
        foreach (var chip in chips)
        {
            chip.Margin = new Thickness(row.Children.Count == 0 ? 0 : spacing, 0, 0, 0);
            row.Children.Add(chip);
        }

        return row;
    }

    private static Border Chip(string keys, string? label, Brush background, bool isCompact)
    {
        var text = new TextBlock
        {
            FontFamily = new FontFamily("Segoe UI"),
            FontSize = isCompact ? 10 : 11,
            Foreground = Brushes.White,
        };
        text.Inlines.Add(new Run(keys) { FontWeight = FontWeights.Bold });
        if (label is not null)
        {
            text.Inlines.Add(new Run(" " + label) { Foreground = new SolidColorBrush(Color.FromArgb(217, 255, 255, 255)) });
        }

        return new Border
        {
            Background = background,
            CornerRadius = new CornerRadius(8),
            Padding = new Thickness(isCompact ? 4 : 6, 1, isCompact ? 4 : 6, 1),
            Child = text,
        };
    }

    private static T Frozen<T>(T freezable) where T : Freezable
    {
        freezable.Freeze();
        return freezable;
    }
}
