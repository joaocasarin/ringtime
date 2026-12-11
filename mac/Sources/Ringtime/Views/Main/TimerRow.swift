import SwiftUI

struct TimerRow: View {
    @Environment(TimerStore.self) private var store
    let timer: TimerItem
    let index: Int

    var body: some View {
        let isTimeUp = timer.isTimeUp(at: store.now)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: timer.symbol)
                    .font(.title2)
                    .frame(width: 30)
                    .foregroundStyle(isTimeUp ? .red : .primary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(timer.name).font(.headline).lineLimit(1)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }

                Spacer()

                Text(TimeFormat.string(timer.remaining(at: store.now)))
                    .font(.system(.title3, design: .rounded).monospacedDigit())
                    .foregroundStyle(isTimeUp ? .red : timer.isRunning ? .primary : .secondary)

                TimerRowControls(timer: timer, index: index)
            }
            .buttonStyle(.borderless)

            if store.editMode {
                RowOpacitySlider(timer: timer)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isTimeUp ? AnyShapeStyle(.red.opacity(0.12)) : AnyShapeStyle(.quaternary.opacity(0.6)))
        )
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { store.beginEdit(timer.id) }
    }

    /// e.g. "⇧⌘1 / ⌃⌘1 · item 10:00 · zero 10s early"
    private var subtitle: String {
        var parts: [String] = []
        if TimerShortcut.exists(forIndex: index) {
            parts.append("\(TimerShortcut.restartKeys(forIndex: index)) / \(TimerShortcut.toggleKeys(forIndex: index))")
        }
        parts.append(tr(.itemDurationSubtitle, ["duration": TimeFormat.string(timer.duration)]))
        if timer.warnBefore > 0 {
            parts.append(tr(.zeroEarlySubtitle, ["seconds": "\(Int(timer.warnBefore))"]))
        }
        return parts.joined(separator: " · ")
    }
}

private struct TimerRowControls: View {
    @Environment(TimerStore.self) private var store
    let timer: TimerItem
    let index: Int

    var body: some View {
        Button { store.restart(timer.id) } label: {
            Image(systemName: timer.isRunning ? "arrow.clockwise" : "play.fill")
        }
        .help(timer.isRunning ? tr(.restart) : tr(.start))

        Button { store.stop(timer.id) } label: { Image(systemName: "stop.fill") }
            .help(tr(.stop))
            .disabled(!timer.isRunning)

        Menu {
            Button(tr(.edit)) { store.beginEdit(timer.id) }
            Button(tr(.moveUp)) { store.move(timer.id, by: -1) }
                .disabled(index == 0)
            Button(tr(.moveDown)) { store.move(timer.id, by: 1) }
                .disabled(index == store.timers.count - 1)
            Divider()
            Button(tr(.remove), role: .destructive) { store.remove(timer.id) }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

private struct RowOpacitySlider: View {
    @Environment(TimerStore.self) private var store
    let timer: TimerItem

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "circle.lefthalf.filled").foregroundStyle(.secondary)
            Slider(value: opacity, in: TimerItem.opacityRange)
            Text(PercentFormat.string(timer.opacity))
                .monospacedDigit()
                .frame(width: 36, alignment: .trailing)
                .foregroundStyle(.secondary)
        }
        .font(.caption)
    }

    private var opacity: Binding<Double> {
        Binding(
            get: { timer.opacity },
            set: { newOpacity in store.update(timer.id) { $0.opacity = newOpacity } }
        )
    }
}
