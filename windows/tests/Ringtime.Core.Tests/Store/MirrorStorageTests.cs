using System.Text.Json;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Tests.Support;
using Xunit;

namespace Ringtime.Tests.Store;

public sealed class MirrorStorageTests
{
    private static MirrorItem Ring() => new()
    {
        Program = "client",
        Title = "Tibia - Knight",
        Area = new MirrorArea(1200, 300, 32, 32),
        Frame = new OverlayFrame(-500, 40, 64, 64),
        Opacity = 0.6,
        OnlyWithSourceInFront = true,
    };

    [Fact]
    public void MissingFileLoadsEmptyAndConstructorCreatesFolder()
    {
        using var folder = new TemporaryFolder();
        var nested = Path.Combine(folder.Path, "nested");

        var storage = new MirrorStorage(nested);

        Assert.True(Directory.Exists(nested));
        Assert.Empty(storage.Load());
    }

    [Fact]
    public void SavedMirrorsReadBackEqual()
    {
        using var folder = new TemporaryFolder();
        var storage = new MirrorStorage(folder.Path);
        IReadOnlyList<MirrorItem> mirrors = [Ring(), Ring() with { Id = Guid.NewGuid(), Title = "Tibia - Druid" }];

        Assert.True(storage.Save(mirrors));

        Assert.Equal(mirrors, storage.Load());
        Assert.Equal(["mirrors.json"], folder.FileNames);
    }

    [Fact]
    public void IdIsWrittenUpperCase()
    {
        using var folder = new TemporaryFolder();
        var storage = new MirrorStorage(folder.Path);
        var mirror = Ring() with { Id = Guid.Parse("0a1b2c3d-4e5f-6a7b-8c9d-0e1f2a3b4c5d") };

        Assert.True(storage.Save([mirror]));

        using var document = JsonDocument.Parse(File.ReadAllText(storage.FilePath));
        Assert.Equal("0A1B2C3D-4E5F-6A7B-8C9D-0E1F2A3B4C5D", document.RootElement[0].GetProperty("id").GetString());
    }

    [Fact]
    public void FileWithoutTheFrontOptionShowsTheMirrorAllTheTime()
    {
        using var folder = new TemporaryFolder();
        File.WriteAllText(folder.File("mirrors.json"), """
            [{
              "id": "0A1B2C3D-4E5F-6A7B-8C9D-0E1F2A3B4C5D",
              "program": "client",
              "title": "Tibia",
              "area": { "x": 1, "y": 2, "width": 30, "height": 20 },
              "frame": { "x": 3, "y": 4, "width": 60, "height": 40 },
              "opacity": 0.5
            }]
            """);

        var mirror = Assert.Single(new MirrorStorage(folder.Path).Load());

        Assert.False(mirror.OnlyWithSourceInFront);
        Assert.Equal(new MirrorArea(1, 2, 30, 20), mirror.Area);
    }

    [Theory]
    [InlineData("not json")]
    [InlineData("[null]")]
    [InlineData("""[{ "program": "client", "title": "Tibia", "frame": { "x": 0, "y": 0, "width": 60, "height": 40 } }]""")]
    [InlineData("""[{ "program": "client", "title": "Tibia", "area": { "x": 0, "y": 0, "width": 0, "height": 20 }, "frame": { "x": 0, "y": 0, "width": 60, "height": 40 } }]""")]
    public void UnreadableFileIsKeptAsACopyAndLoadsEmpty(string contents)
    {
        using var folder = new TemporaryFolder();
        File.WriteAllText(folder.File("mirrors.json"), contents);

        Assert.Empty(new MirrorStorage(folder.Path).Load());

        var backup = Assert.Single(folder.FileNames, name => name.StartsWith("mirrors-unreadable-", StringComparison.Ordinal));
        Assert.Equal(contents, File.ReadAllText(folder.File(backup)));
    }

    [Fact]
    public void SaveReturnsFalseWhenTempPathIsDirectory()
    {
        using var folder = new TemporaryFolder();
        var storage = new MirrorStorage(folder.Path);
        Directory.CreateDirectory(folder.File("mirrors.json.tmp"));

        Assert.False(storage.Save([Ring()]));
        Assert.False(File.Exists(storage.FilePath));
    }
}
