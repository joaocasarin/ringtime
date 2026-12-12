using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;
using Ringtime.Models;

namespace Ringtime.Store;

/// <summary>
/// There is deliberately no constructor without a folder:
/// the app passes %APPDATA%\Ringtime and tests pass a temporary folder, so tests can never touch real data.
/// </summary>
public sealed class TimerStorage
{
    private const string FileName = "timers.json";
    private const string TempFileName = "timers.json.tmp";
    private const string UnreadablePrefix = "timers-unreadable-";

    private readonly string _folder;

    // Not a source-generated context: it would set every init-only property it can't find in the file
    // to 0 or null, instead of leaving TimerItem's default.
    private static readonly JsonSerializerOptions Options = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
        Converters = { new UpperCaseGuidConverter(), new WholeSecondDateConverter() },
    };

    public TimerStorage(string folder)
    {
        Directory.CreateDirectory(folder);
        _folder = folder;
        FilePath = Path.Combine(folder, FileName);
    }

    public string FilePath { get; }

    public IReadOnlyList<TimerItem> Load()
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
            // The next Save overwrites timers.json, so keep a copy the user can recover.
            // Colons are not allowed in Windows file names, so the time uses dashes.
            var stamp = DateTime.UtcNow.ToString("yyyy-MM-dd'T'HH-mm-ss'Z'", CultureInfo.InvariantCulture);
            File.Copy(FilePath, Path.Combine(_folder, $"{UnreadablePrefix}{stamp}.json"), overwrite: true);
            return [];
        }
    }

    public bool Save(IReadOnlyList<TimerItem> timers)
    {
        var tempPath = Path.Combine(_folder, TempFileName);
        try
        {
            var json = JsonSerializer.Serialize(timers, Options);
            File.WriteAllText(tempPath, json);

            // A write cut off halfway leaves only the temp file, so the good timers.json is never replaced by a partial one.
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

    private static List<TimerItem> Parse(string text)
    {
        var timers = JsonSerializer.Deserialize<List<TimerItem>>(text, Options)
            ?? throw new JsonException("timers.json holds no array.");

        // A null entry such as [null] is not a timer; treat the whole file as unreadable.
        if (timers.Any(timer => timer is null))
        {
            throw new JsonException("timers.json holds a null timer.");
        }

        return timers;
    }

    private sealed class UpperCaseGuidConverter : JsonConverter<Guid>
    {
        public override Guid Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
        {
            if (reader.TokenType != JsonTokenType.String || !Guid.TryParse(reader.GetString(), out var id))
            {
                throw new JsonException("id must be a GUID string.");
            }

            return id;
        }

        public override void Write(Utf8JsonWriter writer, Guid value, JsonSerializerOptions options) =>
            writer.WriteStringValue(value.ToString("D").ToUpperInvariant());
    }

    private sealed class WholeSecondDateConverter : JsonConverter<DateTimeOffset>
    {
        public override DateTimeOffset Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
        {
            if (reader.TokenType != JsonTokenType.String || !DateTimeOffset.TryParse(
                    reader.GetString(),
                    CultureInfo.InvariantCulture,
                    DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal,
                    out var date))
            {
                throw new JsonException("fireDate must be an ISO 8601 date.");
            }

            return date;
        }

        public override void Write(Utf8JsonWriter writer, DateTimeOffset value, JsonSerializerOptions options)
        {
            // Whole seconds, truncated, to match the macOS app's timers.json.
            var utc = value.ToUniversalTime();
            var wholeSeconds = new DateTimeOffset(utc.Ticks - utc.Ticks % TimeSpan.TicksPerSecond, TimeSpan.Zero);
            writer.WriteStringValue(wholeSeconds.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", CultureInfo.InvariantCulture));
        }
    }
}
