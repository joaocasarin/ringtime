using System.Text.Json.Serialization;
using Ringtime.Overlay;

namespace Ringtime.Models;

public sealed record TimerItem
{
    // Defaults let a timers file written by an older version load with missing fields.
    public Guid Id { get; init; } = Guid.NewGuid();
    public string Name { get; init; } = "New timer";
    public string Symbol { get; init; } = TimerOptions.Symbols[0];
    public double Duration { get; init; } = 600;
    public double WarnBefore { get; init; }
    public string Sound { get; init; } = TimerOptions.Sounds[0];
    public double Opacity { get; init; } = 0.8;
    public OverlayFrame? Frame { get; init; }

    /// <summary>Null means the timer is stopped.</summary>
    public DateTimeOffset? FireDate { get; init; }

    public const double MinOpacity = 0.15;
    public const double MaxOpacity = 1;

    public static OverlaySize DefaultOverlaySize { get; } = new(170, 56);

    /// <summary>At least 1 second, even when the warning is longer than the item.</summary>
    [JsonIgnore]
    public double Countdown => Math.Max(1, Duration - WarnBefore);

    [JsonIgnore]
    public bool IsRunning => FireDate is not null;

    public double Remaining(DateTimeOffset now) =>
        FireDate is { } fireDate ? Math.Max(0, (fireDate - now).TotalSeconds) : Countdown;

    public bool IsTimeUp(DateTimeOffset now) => FireDate is not null && FireDate <= now;
}
