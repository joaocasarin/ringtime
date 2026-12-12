using System.Text.RegularExpressions;
using Ringtime.Localization;
using Ringtime.Store;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Localization;

public sealed class LocalizationTests
{
    private static readonly Regex PlaceholderPattern = new(@"\{(\w+)\}");

    [Fact]
    public void EveryLanguageFileNamesItsOwnCodeAndLanguage()
    {
        foreach (var language in AppLanguage.All)
        {
            var file = LanguageFile.Load(language);

            Assert.Equal(language.Code, file.Language.Code);
            Assert.False(string.IsNullOrWhiteSpace(file.Language.Name));
        }
    }

    [Fact]
    public void EveryLanguageHasExactlyTheTextsTheAppAsksFor()
    {
        var expected = Enum.GetValues<L10n>().Select(LanguageFile.KeyOf).ToHashSet();

        foreach (var language in AppLanguage.All)
        {
            var keys = LanguageFile.Load(language).Strings.Keys.ToHashSet();

            Assert.Empty(expected.Except(keys));
            Assert.Empty(keys.Except(expected));
        }
    }

    [Fact]
    public void TranslationsKeepTheSamePlaceholdersAsEnglish()
    {
        var english = LanguageFile.Load(AppLanguage.EnUS).Strings;

        foreach (var language in AppLanguage.All)
        {
            var strings = LanguageFile.Load(language).Strings;
            foreach (var (key, text) in english)
            {
                Assert.Equal(Placeholders(text), Placeholders(strings.GetValueOrDefault(key, "")));
            }
        }
    }

    [Fact]
    public void NoTextIsEmpty()
    {
        foreach (var language in AppLanguage.All)
        {
            var empty = LanguageFile.Load(language).Strings
                .Where(pair => string.IsNullOrWhiteSpace(pair.Value))
                .Select(pair => pair.Key);

            Assert.Empty(empty);
        }
    }

    [Fact]
    public void UsesTheSavedLanguageBeforeTheSystemLanguage()
    {
        using var folder = new TemporaryFolder();
        new SettingsStore(folder.Path).Language = AppLanguage.PtBR;

        var localizer = new Localizer(new SettingsStore(folder.Path), "en-US");

        Assert.Equal(AppLanguage.PtBR, localizer.Language);
        Assert.Equal("Temporizadores", localizer.Tr(L10n.MainTitle));
    }

    [Theory]
    [InlineData("pt-BR", "pt-BR")]
    [InlineData("pt-PT", "pt-BR")]
    [InlineData("pt", "pt-BR")]
    [InlineData("PT-br", "pt-BR")]
    [InlineData("en-US", "en-US")]
    [InlineData("es-ES", "en-US")]
    [InlineData("fr", "en-US")]
    [InlineData("", "en-US")]
    public void FollowsTheFirstPreferredLanguageWhenNothingIsSaved(string preferred, string expectedCode)
    {
        using var folder = new TemporaryFolder();

        var localizer = new Localizer(new SettingsStore(folder.Path), preferred);

        Assert.Equal(expectedCode, localizer.Language.Code);
    }

    [Fact]
    public void FillsInPlaceholders()
    {
        using var folder = new TemporaryFolder();
        var localizer = new Localizer(new SettingsStore(folder.Path), "en-US");

        Assert.Equal("zero 10s early", localizer.Tr(L10n.ZeroEarlySubtitle, new Dictionary<string, string> { ["seconds"] = "10" }));
        Assert.Equal(
            "Ctrl+Shift+1–9 restart · Ctrl+Alt+Shift+1–9 on/off",
            localizer.Tr(L10n.ShortcutsFooter, new Dictionary<string, string>
            {
                ["restart"] = "Ctrl+Shift+",
                ["toggle"] = "Ctrl+Alt+Shift+",
            }));
    }

    [Fact]
    public void LeavesAPlaceholderVisibleWithoutAValue()
    {
        using var folder = new TemporaryFolder();
        var localizer = new Localizer(new SettingsStore(folder.Path), "en-US");

        Assert.Equal("zero {seconds}s early", localizer.Tr(L10n.ZeroEarlySubtitle));
    }

    [Fact]
    public void SwitchingLanguageChangesTheTextsSavesTheChoiceAndNotifiesOnce()
    {
        using var folder = new TemporaryFolder();
        var localizer = new Localizer(new SettingsStore(folder.Path), "en-US");
        var notifications = 0;
        localizer.LanguageChanged += () => notifications++;

        localizer.SetLanguage(AppLanguage.PtBR);

        Assert.Equal(AppLanguage.PtBR, localizer.Language);
        Assert.Equal("Sair", localizer.Tr(L10n.Quit));
        Assert.Equal(AppLanguage.PtBR, new SettingsStore(folder.Path).Language);
        Assert.Equal(1, notifications);

        localizer.SetLanguage(AppLanguage.PtBR);
        Assert.Equal(1, notifications);
    }

    [Fact]
    public void NamesEachLanguageInThatLanguage()
    {
        using var folder = new TemporaryFolder();
        var localizer = new Localizer(new SettingsStore(folder.Path), "en-US");

        Assert.Equal("English (US)", localizer.LanguageName(AppLanguage.EnUS));
        Assert.Equal("Português (Brasil)", localizer.LanguageName(AppLanguage.PtBR));
    }

    [Fact]
    public void FromCodeAcceptsOnlyShippedLanguages()
    {
        Assert.Equal(AppLanguage.PtBR, AppLanguage.FromCode("pt-BR"));
        Assert.Null(AppLanguage.FromCode("fr"));
        Assert.Null(AppLanguage.FromCode(null));
    }

    private static List<string> Placeholders(string text) =>
        PlaceholderPattern.Matches(text).Select(match => match.Groups[1].Value).Order().ToList();
}
