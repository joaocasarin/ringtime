import AppKit
import SwiftUI

enum MainWindow {
    static let id = "main"

    /// Shows the Dock icon again and brings the main window to the front.
    static func open(_ openWindow: OpenWindowAction) {
        NSApp.setActivationPolicy(.regular)
        openWindow(id: id)
        NSApp.activate(ignoringOtherApps: true)
    }
}

extension NSWindow {
    /// The main and Settings windows; not overlays, menus, alerts or the About panel.
    var isAppWindow: Bool { styleMask.contains(.titled) && !(self is NSPanel) }
}

enum SettingsWindow {
    /// Brings Ringtime to the front first, since Settings may be opened from the menu bar.
    static func open(_ openSettings: OpenSettingsAction) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        openSettings()
    }
}

enum SystemSettings {
    static func openNotifications() {
        let bundleID = Bundle.main.bundleIdentifier ?? "dev.casarin.ringtime"
        open("x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(bundleID)")
    }

    static func openScreenRecording() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
    }

    static func openKeyboardShortcuts() {
        open("x-apple.systempreferences:com.apple.Keyboard-Settings.extension")
    }

    private static func open(_ address: String) {
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }
}

enum AboutPanel {
    private static let site = URL(string: "https://casarin.dev")!

    static func show() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    private static var credits: NSAttributedString {
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        let style: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: centered,
        ]
        var linkStyle = style
        linkStyle[.link] = site

        let credits = NSMutableAttributedString(string: tr(.aboutMadeBy) + " ", attributes: style)
        credits.append(NSAttributedString(string: "casarin.dev", attributes: linkStyle))
        return credits
    }
}
