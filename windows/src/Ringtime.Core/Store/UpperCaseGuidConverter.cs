using System.Text.Json;
using System.Text.Json.Serialization;

namespace Ringtime.Store;

/// <summary>Ids are written upper case, the way the macOS app writes them.</summary>
internal sealed class UpperCaseGuidConverter : JsonConverter<Guid>
{
    public override Guid Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
    {
        if (reader.TokenType != JsonTokenType.String || !Guid.TryParse(reader.GetString(), out var id))
        {
            throw new JsonException("id must be a GUID string.");
        }

        return id;
    }

    public override void Write(Utf8JsonWriter writer, Guid value, JsonSerializerOptions options) =>
        writer.WriteStringValue(value.ToString("D").ToUpperInvariant());
}
