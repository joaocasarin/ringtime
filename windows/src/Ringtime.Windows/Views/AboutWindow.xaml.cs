using System.ComponentModel;
using System.Diagnostics;
using System.Reflection;
using System.Windows;
using System.Windows.Navigation;

namespace Ringtime.Views;

/// <summary>Reused, so closing only hides it. Not tracked by AppWindows: About doesn't count as a window.</summary>
public partial class AboutWindow : Window
{
    public AboutWindow()
    {
        InitializeComponent();
        var version = Assembly.GetEntryAssembly()!.GetName().Version!;
        VersionText.Text = $"{version.Major}.{version.Minor}.{version.Build}";
        Closing += OnClosing;
    }

    private void OnClosing(object? sender, CancelEventArgs e)
    {
        if (!RingtimeApp.Current.Quitting)
        {
            e.Cancel = true;
            Hide();
        }
    }

    private void OnRequestNavigate(object sender, RequestNavigateEventArgs e)
    {
        Process.Start(new ProcessStartInfo(e.Uri.AbsoluteUri) { UseShellExecute = true });
        e.Handled = true;
    }
}
