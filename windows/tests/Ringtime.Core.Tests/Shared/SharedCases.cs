using System.Text.Json;

namespace Ringtime.Tests.Shared;

public static class SharedCases
{
    public static T Load<T>(string file)
    {
        var path = Path.Combine(AppContext.BaseDirectory, "shared-test-cases", file);
        return JsonSerializer.Deserialize<T>(File.ReadAllText(path), JsonSerializerOptions.Web)!;
    }

    public sealed record Rect(double Left, double Top, double Width, double Height);
}
