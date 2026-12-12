using System.Text.Json;

namespace Ringtime.Localization;

/// <summary>The contents of one shared/localization/*.json file.</summary>
public sealed record LanguageFile(LanguageFile.LanguageInfo Language, IReadOnlyDictionary<string, string> Strings)
{
    public sealed record LanguageInfo(string Code, string Name);

    private static readonly JsonSerializerOptions Options = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true,
    };

    /// <summary>The JSON key for a text, e.g. ZeroEarlySubtitle → "zeroEarlySubtitle".</summary>
    public static string KeyOf(L10n key)
    {
        var name = key.ToString();
        return char.ToLowerInvariant(name[0]) + name[1..];
    }

    /// <summary>
    /// The files are embedded from shared/ (see Ringtime.Core.csproj), so every app reads the same texts.
    /// A missing file is a build error, not a runtime condition the user can act on.
    /// </summary>
    public static LanguageFile Load(AppLanguage language)
    {
        using var stream = typeof(LanguageFile).Assembly
            .GetManifestResourceStream($"localization/{language.Code}.json")
            ?? throw new InvalidOperationException($"Language file {language.Code}.json is not embedded.");

        return JsonSerializer.Deserialize<LanguageFile>(stream, Options)
            ?? throw new InvalidOperationException($"Language file {language.Code}.json is empty.");
    }
}
