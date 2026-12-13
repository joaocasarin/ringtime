using System.Diagnostics;

namespace Ringtime.App;

public static class Relaunch
{
    // Texts are read once at startup, so only a new process shows every window and menu in the new language.
    public static void Now()
    {
        Process.Start(new ProcessStartInfo(Environment.ProcessPath!, LaunchArguments.Relaunched));
        RingtimeApp.Current.Quit();
    }
}
