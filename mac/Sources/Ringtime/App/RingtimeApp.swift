import SwiftUI

@main
struct RingtimeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Window("Ringtime", id: MainWindow.id) {
            MainView()
                .environment(delegate.store)
                .environment(delegate.mirrors)
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(tr(.aboutMenu)) { AboutPanel.show() }
            }
        }

        Settings {
            SettingsView()
                .environment(delegate.store)
        }

        MenuBarExtra("Ringtime", image: .menuBarIcon) {
            MenuBarView()
                .environment(delegate.store)
        }
    }
}
