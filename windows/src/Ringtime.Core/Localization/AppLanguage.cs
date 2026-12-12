namespace Ringtime.Localization;

/// <summary>A language Ringtime ships with. Its code is also the name of its file in shared/localization/.</summary>
public sealed record AppLanguage(string Code)
{
    public static AppLanguage EnUS { get; } = new("en-US");

    public static AppLanguage PtBR { get; } = new("pt-BR");

    public static IReadOnlyList<AppLanguage> All { get; } = [EnUS, PtBR];

    public static AppLanguage? FromCode(string? code) =>
        All.FirstOrDefault(language => language.Code == code);

    /// <summary>Used until the user picks a language: Portuguese if the PC prefers any Portuguese, otherwise English.</summary>
    public static AppLanguage Default(string firstPreferredLanguage) =>
        firstPreferredLanguage.Equals("pt", StringComparison.OrdinalIgnoreCase)
        || firstPreferredLanguage.StartsWith("pt-", StringComparison.OrdinalIgnoreCase)
            ? PtBR
            : EnUS;
}
