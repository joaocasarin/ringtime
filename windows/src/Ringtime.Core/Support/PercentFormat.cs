namespace Ringtime.Support;

public static class PercentFormat
{
    /// <summary>Truncates rather than rounds, so 0.761 reads as 76%.</summary>
    public static string ToText(double fraction) =>
        FormattableString.Invariant($"{(int)(fraction * 100)}%");
}
