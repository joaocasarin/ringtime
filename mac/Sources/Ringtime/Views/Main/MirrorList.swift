import SwiftUI

struct MirrorList: View {
    @Environment(MirrorManager.self) private var mirrors

    var body: some View {
        if mirrors.mirrors.isEmpty {
            EmptyMirrorsView()
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(mirrors.mirrors.enumerated()), id: \.element.id) { index, mirror in
                        MirrorRow(mirror: mirror, index: index, isConnected: mirrors.connected.contains(mirror.id))
                    }
                }
                .padding(12)
            }
        }
    }
}

private struct EmptyMirrorsView: View {
    @Environment(MirrorManager.self) private var mirrors

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "rectangle.on.rectangle").font(.system(size: 34)).foregroundStyle(.tertiary)
            Text(tr(.mirrorEmptyState))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)
                .foregroundStyle(.secondary)
            Button(tr(.addMirrorButton)) { Task { await mirrors.add() } }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
