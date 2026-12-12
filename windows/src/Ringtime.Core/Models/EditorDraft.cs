namespace Ringtime.Models;

/// <summary>
/// A copy of a timer being edited; it is saved only when the edit is confirmed.
/// </summary>
public sealed record EditorDraft(TimerItem Item, bool IsNew)
{
    public Guid Id => Item.Id;
}
