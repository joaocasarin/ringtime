using System.IO;
using System.Media;
using System.Windows.Media;

namespace Ringtime.Support;

internal static class SoundPlayer
{
    // A player is dropped once it finishes; until then it is held here, or it could be collected mid-sound.
    private static readonly HashSet<MediaPlayer> Playing = [];

    /// <summary>A new player each time, so the same sound can play again while it is still playing.</summary>
    public static void Play(string soundName)
    {
        var path = SoundFiles.For(soundName).Path;
        if (!File.Exists(path))
        {
            Log.Info($"{path} is missing; playing the system sound instead");
            SystemSounds.Exclamation.Play();
            return;
        }

        var player = new MediaPlayer();
        player.MediaEnded += (_, _) => Stop(player);
        player.MediaFailed += (_, e) =>
        {
            Log.Error($"Could not play {path}", e.ErrorException);
            Stop(player);
        };
        Playing.Add(player);
        player.Open(new Uri(path));
        player.Play();
    }

    private static void Stop(MediaPlayer player)
    {
        player.Close();
        Playing.Remove(player);
    }
}
