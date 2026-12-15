using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Mirror;

/// <summary>
/// One mirror as saved. The source is kept as a program and a window title, not a window handle, which dies
/// with the window: that is what lets a reopened program be mirrored again. Area is in the source window's
/// own pixels, measured from its top-left corner, so the mirror follows the window wherever it moves.
/// OnlyWithSourceInFront defaults to false so mirrors saved before it existed keep showing all the time.
/// </summary>
internal sealed record MirrorRecord(
    Guid Id, string Program, string Title, Native.RECT Area, OverlayFrame Frame, double Opacity, bool OnlyWithSourceInFront = false);
