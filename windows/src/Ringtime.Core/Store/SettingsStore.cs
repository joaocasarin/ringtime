using System.Text.Json;
using System.Text.Json.Serialization;
using Ringtime.Localization;
using Ringtime.Models;

namespace Ringtime.Store;

/// <summary>
/// There is deliberately no constructor without a folder:
/// the app passes %APPDATA%\Ringtime and tests pass a temporary folder, so tests can never touch real settings.
/// </summary>
public sealed class SettingsStore(string folder)
{
    private const string FileName = "settings.json";
    private const string TempFileName = "settings.json.tmp";

    private static readonly JsonSerializerOptions Options = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
    };

    private readonly string _path = Path.Combine(folder, FileName);
    private readonly string _tempPath = Path.Combine(folder, TempFileName);
    private Saved _saved = Read(Path.Combine(folder, FileName));

    public AppLanguage? Language
    {
        get => AppLanguage.FromCode(_saved.Language);
        set => Update(_saved with { Language = value?.Code });
    }

    public ShortcutModifiers? RestartModifiers
    {
        get => ShortcutModifiers.FromId(_saved.RestartModifiers);
        set => Update(_saved with { RestartModifiers = value?.Id });
    }

    public ShortcutModifiers? ToggleModifiers
    {
        get => ShortcutModifiers.FromId(_saved.ToggleModifiers);
        set => Update(_saved with { ToggleModifiers = value?.Id });
    }

    private void Update(Saved saved)
    {
        _saved = saved;
        Save();
    }

    // A missing or broken file means no saved choices. Nothing is lost: the choices can be made again.
    private static Saved Read(string path)
    {
        try
        {
            return File.Exists(path)
                ? JsonSerializer.Deserialize<Saved>(File.ReadAllText(path), Options) ?? new Saved()
                : new Saved();
        }
        catch (Exception exception) when (exception is JsonException or IOException or UnauthorizedAccessException)
        {
            return new Saved();
        }
    }

    private void Save()
    {
        var json = JsonSerializer.Serialize(_saved, Options);
        try
        {
            Directory.CreateDirectory(folder);
            // Writing a temp file first means a cut-off write never replaces a good settings.json with a partial one.
            File.WriteAllText(_tempPath, json);
            File.Move(_tempPath, _path, overwrite: true);
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            // Not worth interrupting the app: the choice stays in memory and is made again next launch if lost.
        }
    }

    private sealed record Saved(string? Language = null, string? RestartModifiers = null, string? ToggleModifiers = null);
}
