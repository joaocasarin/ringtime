using System.IO;

namespace Ringtime.Support;

/// <summary>
/// The Windows sound for each macOS sound name the timers file stores. The alarm and ring sounds are the ones
/// Windows ships for alerts, and every Windows 11 install has them.
/// </summary>
public static class SoundFiles
{
    private static readonly Dictionary<string, Sound> Sounds = new()
    {
        ["Glass"] = Media("Alarm01", "Alarm 1"),
        ["Hero"] = Media("Alarm02", "Alarm 2"),
        ["Ping"] = Media("Alarm03", "Alarm 3"),
        ["Submarine"] = Media("Alarm04", "Alarm 4"),
        ["Funk"] = Media("Alarm05", "Alarm 5"),
        ["Purr"] = Media("Alarm06", "Alarm 6"),
        ["Blow"] = Media("Alarm07", "Alarm 7"),
        ["Bottle"] = Media("Alarm08", "Alarm 8"),
        ["Frog"] = Media("Alarm09", "Alarm 9"),
        ["Pop"] = Media("Alarm10", "Alarm 10"),
        ["Sosumi"] = Media("Ring01", "Ring 1"),
        ["Tink"] = Media("Ring02", "Ring 2"),
        ["Basso"] = Media("Ring03", "Ring 3"),
        ["Morse"] = Media("Ring04", "Ring 4"),
    };

    public static IReadOnlyCollection<string> Names => Sounds.Keys;

    /// <summary>A name this version doesn't know, e.g. one added by a newer Mac version, gets the first sound.</summary>
    public static Sound For(string name) => Sounds.GetValueOrDefault(name, Sounds["Glass"]);

    private static Sound Media(string file, string name) =>
        new(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "Media", file + ".wav"), name);

    /// <param name="Name">What the editor shows; Windows' own sound names, so not translated.</param>
    public readonly record struct Sound(string Path, string Name);
}
