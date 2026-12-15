using System.Globalization;
using System.Text.Json;
using Ringtime.Models;

namespace Ringtime.Store;

/// <summary>
/// mirrors.json, next to timers.json and written the same way. There is deliberately no constructor without a
/// folder: the app passes %APPDATA%\Ringtime and tests pass a temporary folder, so tests can never touch real data.
/// </summary>
public sealed class MirrorStorage
{
    private const string FileName = "mirrors.json";
    private const string TempFileName = "mirrors.json.tmp";
    private const string UnreadablePrefix = "mirrors-unreadable-";

    private readonly string _folder;

    private static readonly JsonSerializerOptions Options = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        Converters = { new UpperCaseGuidConverter() },
    };

    public MirrorStorage(string folder)
    {
        Directory.CreateDirectory(folder);
        _folder = folder;
        FilePath = Path.Combine(folder, FileName);
    }

    public string FilePath { get; }

    public IReadOnlyList<MirrorItem> Load()
    {
        if (!File.Exists(FilePath))
        {
            return [];
        }

        try
        {
            return Parse(File.ReadAllText(FilePath));
        }
        catch (JsonException)
        {
            // The next Save overwrites mirrors.json, so keep a copy the user can recover.
            // Colons are not allowed in Windows file names, so the time uses dashes.
            var stamp = DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH-mm-ss'Z'", CultureInfo.InvariantCulture);
            File.Copy(FilePath, Path.Combine(_folder, $"{UnreadablePrefix}{stamp}.json"), overwrite: true);
            return [];
        }
    }

    public bool Save(IReadOnlyList<MirrorItem> mirrors)
    {
        var tempPath = Path.Combine(_folder, TempFileName);
        try
        {
            File.WriteAllText(tempPath, JsonSerializer.Serialize(mirrors, Options));

            // A write cut off halfway leaves only the temp file, so the good mirrors.json is never replaced by a partial one.
            File.Move(tempPath, FilePath, overwrite: true);
            return true;
        }
        catch (IOException)
        {
            return false;
        }
        catch (UnauthorizedAccessException)
        {
            return false;
        }
    }

    private static List<MirrorItem> Parse(string text)
    {
        var mirrors = JsonSerializer.Deserialize<List<MirrorItem>>(text, Options)
            ?? throw new JsonException("mirrors.json holds no array.");

        // A null entry such as [null] is not a mirror; treat the whole file as unreadable.
        if (mirrors.Any(mirror => mirror is null))
        {
            throw new JsonException("mirrors.json holds a null mirror.");
        }

        // An empty area has no shape to keep when resizing.
        if (mirrors.Any(mirror => mirror.Area.Width <= 0 || mirror.Area.Height <= 0))
        {
            throw new JsonException("mirrors.json holds a mirror with an empty area.");
        }

        return mirrors;
    }
}
