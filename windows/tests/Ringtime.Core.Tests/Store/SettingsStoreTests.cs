using System.Text.Json;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Store;

public sealed class SettingsStoreTests
{
    [Fact]
    public void MissingFileReadsAsNoChoicesAndCreatesNothing()
    {
        using var folder = new TemporaryFolder();

        var store = new SettingsStore(folder.Path);

        Assert.Null(store.Language);
        Assert.Null(store.RestartModifiers);
        Assert.Null(store.ToggleModifiers);
        Assert.Empty(folder.FileNames);
    }

    [Fact]
    public void ChoicesWrittenAreReadBackByANewStore()
    {
        using var folder = new TemporaryFolder();
        var store = new SettingsStore(folder.Path);

        store.Language = AppLanguage.PtBR;
        store.RestartModifiers = ShortcutModifiers.AltShift;
        store.ToggleModifiers = ShortcutModifiers.ControlAltShift;

        var reopened = new SettingsStore(folder.Path);
        Assert.Equal(AppLanguage.PtBR, reopened.Language);
        Assert.Equal(ShortcutModifiers.AltShift, reopened.RestartModifiers);
        Assert.Equal(ShortcutModifiers.ControlAltShift, reopened.ToggleModifiers);
        Assert.Equal(["settings.json"], folder.FileNames);
    }

    [Fact]
    public void FileUsesTheDocumentedKeysAndIds()
    {
        using var folder = new TemporaryFolder();
        var store = new SettingsStore(folder.Path);

        store.Language = AppLanguage.PtBR;
        store.RestartModifiers = ShortcutModifiers.ControlShift;
        store.ToggleModifiers = ShortcutModifiers.ControlAltShift;

        using var document = JsonDocument.Parse(File.ReadAllText(folder.File("settings.json")));
        Assert.Equal("pt-BR", document.RootElement.GetProperty("language").GetString());
        Assert.Equal("controlShift", document.RootElement.GetProperty("restartModifiers").GetString());
        Assert.Equal("controlAltShift", document.RootElement.GetProperty("toggleModifiers").GetString());
    }

    [Fact]
    public void UnreadableFileReadsAsNoChoices()
    {
        using var folder = new TemporaryFolder();
        File.WriteAllText(folder.File("settings.json"), "{ not json");

        var store = new SettingsStore(folder.Path);

        Assert.Null(store.Language);
        Assert.Null(store.RestartModifiers);
        Assert.Null(store.ToggleModifiers);
    }

    [Fact]
    public void FailedWriteKeepsTheChoiceInMemoryWithoutThrowing()
    {
        using var folder = new TemporaryFolder();
        Directory.CreateDirectory(folder.File("settings.json.tmp"));
        var store = new SettingsStore(folder.Path);

        store.Language = AppLanguage.PtBR;

        Assert.Equal(AppLanguage.PtBR, store.Language);
        Assert.False(File.Exists(folder.File("settings.json")));
    }

    [Fact]
    public void UnknownValuesReadAsNullWhileKnownOnesStillLoad()
    {
        using var folder = new TemporaryFolder();
        File.WriteAllText(
            folder.File("settings.json"),
            """{ "language": "fr", "restartModifiers": "hyperKey", "toggleModifiers": "altShift" }""");

        var store = new SettingsStore(folder.Path);

        Assert.Null(store.Language);
        Assert.Null(store.RestartModifiers);
        Assert.Equal(ShortcutModifiers.AltShift, store.ToggleModifiers);
    }
}
