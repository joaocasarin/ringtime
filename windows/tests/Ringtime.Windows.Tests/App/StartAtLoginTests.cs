using Microsoft.Win32;
using Ringtime.App;
using Xunit;

namespace Ringtime.Tests.App;

// Uses its own value name, so the real Ringtime entry is never read or changed.
public sealed class StartAtLoginTests : IDisposable
{
    private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
    private const string ApprovedKey = @"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run";

    private readonly string _name = $"Ringtime-Tests-{Guid.NewGuid():N}";
    private readonly StartAtLogin _startAtLogin;

    public StartAtLoginTests()
    {
        _startAtLogin = new StartAtLogin(_name);
    }

    private static string Command => $"\"{Environment.ProcessPath}\" --background";

    [Fact]
    public void TurningOnOpensThisCopyInTheTray()
    {
        _startAtLogin.Set(true);

        Assert.True(_startAtLogin.IsOn);
        Assert.Equal(Command, Read(RunKey));
    }

    [Fact]
    public void TurningOffRemovesTheEntry()
    {
        _startAtLogin.Set(true);

        _startAtLogin.Set(false);

        Assert.False(_startAtLogin.IsOn);
        Assert.Null(Read(RunKey));
    }

    [Fact]
    public void EntryLeftByAMovedCopyPointsHereAgain()
    {
        Write(RunKey, "\"C:\\Old place\\Ringtime.exe\" --background");

        _startAtLogin.UpdatePath();

        Assert.Equal(Command, Read(RunKey));
    }

    [Fact]
    public void UpdatingThePathNeverTurnsItOn()
    {
        _startAtLogin.UpdatePath();

        Assert.Null(Read(RunKey));
    }

    [Fact]
    public void TurnedOffInTaskManagerShowsAsOffUntilTurnedOnHere()
    {
        _startAtLogin.Set(true);
        Write(ApprovedKey, new byte[] { 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 });

        Assert.False(_startAtLogin.IsOn);
        _startAtLogin.Set(true);
        Assert.True(_startAtLogin.IsOn);
    }

    public void Dispose()
    {
        foreach (var key in new[] { RunKey, ApprovedKey })
        {
            using var opened = Registry.CurrentUser.OpenSubKey(key, writable: true);
            opened?.DeleteValue(_name, throwOnMissingValue: false);
        }
    }

    private string? Read(string key)
    {
        using var opened = Registry.CurrentUser.OpenSubKey(key);
        return opened?.GetValue(_name) as string;
    }

    private void Write(string key, object value)
    {
        using var opened = Registry.CurrentUser.CreateSubKey(key);
        opened.SetValue(_name, value);
    }
}
