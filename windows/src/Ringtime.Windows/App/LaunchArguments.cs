namespace Ringtime.App;

public static class LaunchArguments
{
    /// <summary>Opening at login: stay in the tray without showing the main window.</summary>
    public const string Background = "--background";

    /// <summary>Ringtime restarted itself, so the previous copy may still be quitting.</summary>
    public const string Relaunched = "--relaunched";
}
