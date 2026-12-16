import SwiftUI

struct MainView: View {
    @Environment(TimerStore.self) private var store
    @Environment(MirrorManager.self) private var mirrors
    @Environment(\.openSettings) private var openSettings
    @State private var tab = MainTab.timers

    var body: some View {
        @Bindable var store = store

        VStack(spacing: 0) {
            MainHeader(tab: $tab)
            if store.notificationsBlocked {
                NoticeBar(
                    icon: "bell.slash.fill",
                    message: tr(.notificationsOffMessage),
                    buttonTitle: tr(.notificationsOffButton),
                    action: SystemSettings.openNotifications
                )
            }
            if !blockedShortcuts.isEmpty {
                NoticeBar(
                    icon: "exclamationmark.triangle.fill",
                    message: tr(.shortcutsBlockedMessage, ["keys": blockedShortcuts.map(\.keys).joined(separator: ", ")]),
                    buttonTitle: tr(.shortcutsBlockedButton),
                    action: { SettingsWindow.open(openSettings) }
                )
            }
            if mirrors.needsScreenRecording {
                NoticeBar(
                    icon: "rectangle.dashed.badge.record",
                    message: tr(.screenRecordingOffMessage),
                    buttonTitle: tr(.screenRecordingOffButton),
                    action: SystemSettings.openScreenRecording
                )
            }
            Divider()
            switch tab {
            case .timers: TimerList()
            case .mirrors: MirrorList()
            }
            Divider()
            MainFooter()
        }
        .frame(width: 460)
        .frame(minHeight: 360, idealHeight: 460)
        .sheet(item: $store.draft) { draft in
            TimerEditorView(draft: draft.item, isNew: draft.isNew)
        }
        .task { reopenSettingsAfterRelaunch() }
    }

    private var blockedShortcuts: [ShortcutProblem] {
        ShortcutSettings.shared.problems(timerCount: store.timers.count)
    }

    private func reopenSettingsAfterRelaunch() {
        guard Relaunch.happened, !Relaunch.hasReopenedSettings else { return }
        Relaunch.hasReopenedSettings = true
        SettingsWindow.open(openSettings)
    }
}
