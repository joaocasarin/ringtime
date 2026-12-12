using System.Globalization;

namespace Ringtime.Support;

public static class TimeFormat
{
    /// <summary>
    /// Rounds partial seconds up, so a timer never shows 0:00 before it has really hit zero.
    /// </summary>
    public static string ToText(double seconds)
    {
        var total = (long)Math.Ceiling(seconds);
        var hours = total / 3600;
        var minutes = total % 3600 / 60;
        var secs = total % 60;

        return hours > 0
            ? FormattableString.Invariant($"{hours}:{minutes:00}:{secs:00}")
            : FormattableString.Invariant($"{minutes}:{secs:00}");
    }
}
