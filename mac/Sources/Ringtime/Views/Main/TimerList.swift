import SwiftUI

struct TimerList: View {
    @Environment(TimerStore.self) private var store

    var body: some View {
        if store.timers.isEmpty {
            EmptyTimersView()
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(store.timers.enumerated()), id: \.element.id) { index, timer in
                        TimerRow(timer: timer, index: index)
                    }
                }
                .padding(12)
            }
        }
    }
}

private struct EmptyTimersView: View {
    @Environment(TimerStore.self) private var store

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "timer").font(.system(size: 34)).foregroundStyle(.tertiary)
            Text(tr(.emptyState)).foregroundStyle(.secondary)
            Button(tr(.addTimerButton)) { store.beginNew() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
