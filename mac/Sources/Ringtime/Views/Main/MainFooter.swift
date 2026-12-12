import ServiceManagement
import SwiftUI

struct MainFooter: View {
    var body: some View {
        HStack {
            LaunchAtLoginToggle()
            Spacer()
            Text(shortcutsHint).foregroundStyle(.secondary)
        }
        .font(.caption)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var shortcutsHint: String {
        let shortcuts = ShortcutSettings.shared
        return tr(.shortcutsFooter, ["restart": shortcuts.restart.symbols, "toggle": shortcuts.toggle.symbols])
    }
}

private struct LaunchAtLoginToggle: View {
    @State private var isEnabled = SMAppService.mainApp.status == .enabled

    var body: some View {
        Toggle(tr(.openAtLogin), isOn: $isEnabled)
            .toggleStyle(.checkbox)
            .onChange(of: isEnabled) { _, shouldLaunch in
                do {
                    if shouldLaunch {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                } catch {
                    // macOS refused: show the setting as it really is.
                    isEnabled = SMAppService.mainApp.status == .enabled
                }
            }
    }
}
