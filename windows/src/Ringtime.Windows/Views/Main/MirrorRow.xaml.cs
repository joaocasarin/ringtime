using System.Windows;
using System.Windows.Controls;
using Ringtime.Localization;
using Ringtime.Mirror;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Views.Main;

public partial class MirrorRow : UserControl
{
    private readonly MirrorManager _mirrors = RingtimeApp.Current.Mirrors;
    private readonly MirrorWindow _mirror;
    private bool _syncingOpacity;

    internal MirrorRow(MirrorWindow mirror)
    {
        InitializeComponent();
        _mirror = mirror;
        // Setting the range moves the slider's value, which must not count as the user picking an opacity.
        _syncingOpacity = true;
        OpacitySlider.Minimum = MirrorItem.MinOpacity;
        OpacitySlider.Maximum = MirrorItem.MaxOpacity;
        _syncingOpacity = false;
    }

    public void Update(int index, bool editMode)
    {
        var program = new Dictionary<string, string> { ["program"] = _mirror.Program };
        NameText.Text = TrExtension.Get(L10n.MirrorName, new Dictionary<string, string> { ["number"] = $"{index + 1}" });
        var area = _mirror.Area;
        var parts = new List<string>
        {
            _mirror.SourceTitle.Length > 0 ? _mirror.SourceTitle : _mirror.Program,
            $"{area.Width} × {area.Height} px",
        };
        if (!_mirror.IsConnected)
        {
            parts.Add(TrExtension.Get(L10n.MirrorWaiting, program));
        }

        if (_mirror.OnlyWithSourceInFront)
        {
            parts.Add(TrExtension.Get(L10n.MirrorOnlyInFrontNote, program));
        }

        Subtitle.Text = string.Join(" · ", parts);
        EditOptions.Visibility = editMode ? Visibility.Visible : Visibility.Collapsed;
        OnlyInFrontBox.Content = TrExtension.Get(L10n.MirrorOnlyInFront, program);
        OnlyInFrontBox.IsChecked = _mirror.OnlyWithSourceInFront;
        _syncingOpacity = true;
        OpacitySlider.Value = _mirror.MirrorOpacity;
        _syncingOpacity = false;
        OpacityValue.Text = PercentFormat.ToText(_mirror.MirrorOpacity);
    }

    private void OnRemove(object sender, RoutedEventArgs e) => _mirrors.Remove(_mirror);

    private void OnOnlyInFrontClick(object sender, RoutedEventArgs e) =>
        _mirrors.SetOnlyWithSourceInFront(_mirror, OnlyInFrontBox.IsChecked == true);

    private void OnOpacityChanged(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        OpacityValue.Text = PercentFormat.ToText(e.NewValue);
        if (!_syncingOpacity)
        {
            _mirrors.SetOpacity(_mirror, e.NewValue);
        }
    }
}
