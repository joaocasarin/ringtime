namespace Ringtime.Overlay;

public static class MirrorVisibility
{
    /// <summary>
    /// Every mirror shows while editing and while Ringtime itself is in front, so clicking into the app to change
    /// a mirror never hides it.
    /// </summary>
    public static bool Shows(bool editMode, bool ringtimeInFront, bool onlyWithSourceInFront, bool sourceInFront) =>
        editMode || ringtimeInFront || !onlyWithSourceInFront || sourceInFront;
}
