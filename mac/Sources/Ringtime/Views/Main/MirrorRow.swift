import SwiftUI

struct MirrorRow: View {
    @Environment(TimerStore.self) private var store
    @Environment(MirrorManager.self) private var mirrors
    let mirror: MirrorItem
    let index: Int
    let isConnected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.on.rectangle")
                    .font(.title2)
                    .frame(width: 30)
                    .foregroundStyle(isConnected ? .primary : .secondary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(tr(.mirrorName, ["number": "\(index + 1)"])).font(.headline).lineLimit(1)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }

                Spacer()

                Button { mirrors.remove(mirror.id) } label: { Image(systemName: "trash") }
                    .help(tr(.removeMirror))
            }
            .buttonStyle(.borderless)

            if store.editMode {
                MirrorOpacitySlider(mirror: mirror)
                Toggle(tr(.mirrorOnlyInFront, ["program": appName]), isOn: onlyWithSourceInFront)
                    .toggleStyle(.checkbox)
                    .font(.caption)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.quaternary.opacity(0.6)))
    }

    private var appName: String { MirrorManager.appName(mirror.program) }

    /// e.g. "Tibia - Knight · 32 × 32 · waiting for Tibia to open"
    private var subtitle: String {
        var parts = [mirror.title.isEmpty ? appName : mirror.title, "\(Int(mirror.area.width)) × \(Int(mirror.area.height))"]
        if !isConnected {
            parts.append(tr(.mirrorWaiting, ["program": appName]))
        }
        if mirror.onlyWithSourceInFront {
            parts.append(tr(.mirrorOnlyInFrontNote, ["program": appName]))
        }
        return parts.joined(separator: " · ")
    }

    private var onlyWithSourceInFront: Binding<Bool> {
        Binding(
            get: { mirror.onlyWithSourceInFront },
            set: { mirrors.setOnlyWithSourceInFront(mirror.id, $0) }
        )
    }
}

private struct MirrorOpacitySlider: View {
    @Environment(MirrorManager.self) private var mirrors
    let mirror: MirrorItem

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "circle.lefthalf.filled").foregroundStyle(.secondary)
            Slider(value: opacity, in: MirrorItem.opacityRange)
            Text(PercentFormat.string(mirror.opacity))
                .monospacedDigit()
                .frame(width: 36, alignment: .trailing)
                .foregroundStyle(.secondary)
        }
        .font(.caption)
    }

    private var opacity: Binding<Double> {
        Binding(get: { mirror.opacity }, set: { mirrors.setOpacity(mirror.id, $0) })
    }
}
