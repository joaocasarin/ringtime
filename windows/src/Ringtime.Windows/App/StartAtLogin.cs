using Microsoft.Win32;

namespace Ringtime.App;

/// <summary>
/// The per-user Run entry that opens Ringtime in the tray when the user signs in.
/// </summary>
/// <param name="valueName">Tests pass their own name, so they never touch the real entry.</param>
public sealed class StartAtLogin(string valueName = "Ringtime")
{
    private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
    // Where Task Manager's Startup apps page records an entry the user turned off.
    private const string ApprovedKey = @"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run";

    private static string Command => $"\"{Environment.ProcessPath}\" {LaunchArguments.Background}";

    public bool IsOn
    {
        get
        {
            using var run = Registry.CurrentUser.OpenSubKey(RunKey);
            return run?.GetValue(valueName) is string && !IsTurnedOffInTaskManager();
        }
    }

    public void Set(bool on)
    {
        using var run = Registry.CurrentUser.CreateSubKey(RunKey);
        using var approved = Registry.CurrentUser.OpenSubKey(ApprovedKey, writable: true);
        // Dropping Task Manager's record too, so turning it on here really turns it on.
        approved?.DeleteValue(valueName, throwOnMissingValue: false);
        if (on)
        {
            run.SetValue(valueName, Command);
        }
        else
        {
            run.DeleteValue(valueName, throwOnMissingValue: false);
        }
    }

    /// <summary>Points the entry at this copy, in case Ringtime was moved or reinstalled elsewhere.</summary>
    public void UpdatePath()
    {
        using var run = Registry.CurrentUser.OpenSubKey(RunKey, writable: true);
        if (run?.GetValue(valueName) is string current && current != Command)
        {
            run.SetValue(valueName, Command);
        }
    }

    // The first byte is even while the entry is on and odd once the user turns it off.
    private bool IsTurnedOffInTaskManager()
    {
        using var approved = Registry.CurrentUser.OpenSubKey(ApprovedKey);
        return approved?.GetValue(valueName) is byte[] { Length: > 0 } state && state[0] % 2 == 1;
    }
}
