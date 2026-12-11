import Foundation

/// A copy of a timer being edited in the editor sheet; saved only on commit.
struct EditorDraft: Identifiable {
    var item: TimerItem
    var isNew: Bool

    var id: UUID { item.id }
}
