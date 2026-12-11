import SwiftUI

/// The sheet to add or edit a timer. Changes are saved only when the user confirms.
struct TimerEditorView: View {
    @Environment(TimerStore.self) private var store
    @State private var draft: TimerItem
    let isNew: Bool

    init(draft: TimerItem, isNew: Bool) {
        _draft = State(initialValue: draft)
        self.isNew = isNew
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                TextField(tr(.nameLabel), text: $draft.name, prompt: Text(tr(.namePlaceholder)))

                LabeledContent(tr(.iconLabel)) {
                    IconPicker(selection: $draft.symbol)
                }

                LabeledContent(tr(.itemDurationLabel)) {
                    DurationField(duration: $draft.duration)
                }

                Stepper(value: $draft.warnBefore, in: 0...600, step: 5) {
                    LabeledContent(
                        tr(.zeroBeforeEndLabel),
                        value: tr(.secondsValue, ["seconds": "\(Int(draft.warnBefore))"])
                    )
                }

                LabeledContent(tr(.overlayCountsLabel), value: TimeFormat.string(draft.countdown))
                    .foregroundStyle(.secondary)

                SoundPicker(selection: $draft.sound)

                LabeledContent(tr(.opacityLabel)) {
                    HStack {
                        Slider(value: $draft.opacity, in: TimerItem.opacityRange)
                        Text(PercentFormat.string(draft.opacity))
                            .monospacedDigit()
                            .frame(width: 36, alignment: .trailing)
                    }
                }
            }
            .formStyle(.grouped)

            buttons
        }
        .frame(width: 420)
    }

    private var buttons: some View {
        HStack {
            if !isNew {
                Button(tr(.remove), role: .destructive) {
                    store.remove(draft.id)
                    store.draft = nil
                }
            }
            Spacer()
            Button(tr(.cancel)) { store.draft = nil }
                .keyboardShortcut(.cancelAction)
            Button(isNew ? tr(.add) : tr(.save)) { store.commit(EditorDraft(item: draft, isNew: isNew)) }
                .keyboardShortcut(.defaultAction)
                .disabled(!isValid)
        }
        .padding(14)
    }

    /// A name is required, and the timer must count at least one second.
    private var isValid: Bool {
        !draft.name.trimmingCharacters(in: .whitespaces).isEmpty && draft.duration > draft.warnBefore
    }
}
