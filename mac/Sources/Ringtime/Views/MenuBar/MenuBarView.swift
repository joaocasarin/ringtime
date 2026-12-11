import SwiftUI

struct MenuBarView: View {
    @Environment(TimerStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        @Bindable var store = store

        Button(tr(.openApp)) { MainWindow.open(openWindow) }
        Divider()

        if store.timers.isEmpty {
            Text(tr(.noTimers))
        }
        ForEach(Array(store.timers.enumerated()), id: \.element.id) { index, timer in
            TimerMenu(timer: timer, index: index)
        }

        Divider()
        Button(tr(.addTimerMenu)) {
            store.beginNew()
            MainWindow.open(openWindow)
        }
        Toggle(tr(.editOverlays), isOn: $store.editMode)
        Divider()
        Button(tr(.settingsMenu)) { SettingsWindow.open(openSettings) }
        Button(tr(.aboutMenu)) { AboutPanel.show() }
        Button(tr(.quit)) { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
