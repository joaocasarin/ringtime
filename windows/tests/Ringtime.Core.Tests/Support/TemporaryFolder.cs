namespace Ringtime.Tests.Support;

public sealed class TemporaryFolder : IDisposable
{
    public TemporaryFolder()
    {
        Path = Directory.CreateTempSubdirectory("ringtime-tests-").FullName;
    }

    public string Path { get; }

    public IReadOnlyList<string> FileNames =>
        Directory.GetFiles(Path)
            .Select(file => System.IO.Path.GetFileName(file)!)
            .Order(StringComparer.Ordinal)
            .ToList();

    public string File(string name) => System.IO.Path.Combine(Path, name);

    public void Dispose()
    {
        if (Directory.Exists(Path))
        {
            Directory.Delete(Path, recursive: true);
        }
    }
}
