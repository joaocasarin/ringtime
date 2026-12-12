namespace Ringtime.Store;

/// <summary>
/// A shortcut that won't reach Ringtime because Windows or another app takes it first.
/// Windows does not say which one, so there is no owner to report.
/// </summary>
public sealed record ShortcutProblem(string Keys, int TimerIndex);
