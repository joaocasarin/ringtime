using System.Text.RegularExpressions;
using Ringtime.Store;

namespace Ringtime.Localization;

public sealed class Localizer
{
    private static readonly Regex Placeholder = new(@"\{(\w+)\}");

    private readonly SettingsStore _settings;
    // English is always loaded: keys missing from the selected language fall back to it.
    private readonly LanguageFile _english;
    private LanguageFile _current;

    public Localizer(SettingsStore settings, string firstPreferredLanguage)
    {
        _settings = settings;
        Language = settings.Language ?? AppLanguage.Default(firstPreferredLanguage);
        _english = LanguageFile.Load(AppLanguage.EnUS);
        _current = Language == AppLanguage.EnUS ? _english : LanguageFile.Load(Language);
    }

    public AppLanguage Language { get; private set; }

    public event Action? LanguageChanged;

    /// <summary>
    /// Fills {name} placeholders from <paramref name="values"/>. A placeholder without a value stays visible
    /// as {name}, so a missing value shows up on screen instead of silently disappearing.
    /// </summary>
    public string Tr(L10n key, IReadOnlyDictionary<string, string>? values = null)
    {
        var name = LanguageFile.KeyOf(key);
        var text = _current.Strings.TryGetValue(name, out var current) ? current
            : _english.Strings.TryGetValue(name, out var english) ? english
            : name;

        return Placeholder.Replace(text, match =>
            values is not null && values.TryGetValue(match.Groups[1].Value, out var value) ? value : match.Value);
    }

    public void SetLanguage(AppLanguage language)
    {
        if (language == Language)
        {
            return;
        }

        Language = language;
        _current = LanguageFile.Load(language);
        _settings.Language = language;
        LanguageChanged?.Invoke();
    }

    /// <summary>The language's name as its own file writes it, so each language is named in itself.</summary>
    public string LanguageName(AppLanguage language) => LanguageFile.Load(language).Language.Name;
}
