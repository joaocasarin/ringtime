import SwiftUI

/// One timer's submenu in the menu bar, titled like "⇧⌘1  Ring — 6:00".
struct TimerMenu: View {
    @Environment(TimerStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    let timer: TimerItem
    let index: Int

    var body: some View {
        Menu(title) {
            Button(timer.isRunning ? tr(.restart) : tr(.start)) { store.restart(timer.id) }
            Button(tr(.stop)) { store.stop(timer.id) }
                .disabled(!timer.isRunning)
            Divider()
            Button(tr(.edit)) {
                store.beginEdit(timer.id)
                MainWindow.open(openWindow)
            }
            Button(tr(.remove)) { store.remove(timer.id) }
        }
    }

    private var title: String {
        let shortcut = TimerShortcut.exists(forIndex: index) ? "\(TimerShortcut.restartKeys(forIndex: index))  " : ""
        return "\(shortcut)\(timer.name) — \(state)"
    }

    private var state: String {
        let now = Date()
        if timer.isTimeUp(at: now) { return tr(.stateTimeUp) }
        if timer.isRunning { return TimeFormat.string(timer.remaining(at: now)) }
        return tr(.stateStopped)
    }
}
