using System.IO;
using System.Text.Json;

namespace Ringtime.Mirror;

/// <summary>mirrors.json, next to timers.json. Written through a temp file, so a cut-off write never replaces a good file.</summary>
internal sealed class MirrorStorage(string folder)
{
    private static readonly JsonSerializerOptions Options = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        // The source area is a native RECT, whose values are fields.
        IncludeFields = true,
    };

    private readonly string _path = Path.Combine(folder, "mirrors.json");

    public IReadOnlyList<MirrorRecord> Load()
    {
        try
        {
            return File.Exists(_path)
                ? JsonSerializer.Deserialize<List<MirrorRecord>>(File.ReadAllText(_path), Options)?.OfType<MirrorRecord>().ToList() ?? []
                : [];
        }
        catch (Exception exception) when (exception is JsonException or IOException or UnauthorizedAccessException)
        {
            Support.Log.Error("Could not read mirrors.json", exception);
            return [];
        }
    }

    public void Save(IEnumerable<MirrorRecord> mirrors)
    {
        var tempPath = _path + ".tmp";
        try
        {
            File.WriteAllText(tempPath, JsonSerializer.Serialize(mirrors.ToList(), Options));
            File.Move(tempPath, _path, overwrite: true);
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            Support.Log.Error("Could not save mirrors.json", exception);
        }
    }
}
