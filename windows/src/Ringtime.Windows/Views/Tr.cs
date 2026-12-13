using System.Windows.Markup;
using Ringtime.Localization;

namespace Ringtime.Views;

/// <summary>Lets XAML write <c>{v:Tr MainTitle}</c>. Language changes restart the app, so the text never needs to update.</summary>
public sealed class TrExtension(L10n key) : MarkupExtension
{
    public override object ProvideValue(IServiceProvider serviceProvider) => Get(key);

    public static string Get(L10n key, IReadOnlyDictionary<string, string>? values = null) =>
        RingtimeApp.Current.Localizer.Tr(key, values);
}
