import AppKit
import Foundation
import Testing
@testable import Ringtime

/// Closing the last app window leaves edit mode, so only real app windows may count.
@MainActor
struct AppWindowTests {
    let folder = TemporaryFolder()
    private let frame = NSRect(x: 0, y: 0, width: 200, height: 100)

    @Test("The main and Settings windows count as app windows")
    func titledWindow() {
        let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: true)
        #expect(window.isAppWindow)
    }

    @Test("A menu's window doesn't count, so closing the menu bar menu keeps edit mode on")
    func menuWindow() {
        // Menus draw in borderless windows, and closing one posts the same notification as a real window.
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: true)
        #expect(!window.isAppWindow)
    }

    @Test("Overlays and other panels don't count")
    func panels() {
        let panel = NSPanel(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: true)
        #expect(!panel.isAppWindow)
        let store = TimerStore(storage: TimerStorage(folder: folder.url))
        #expect(!OverlayPanel(timerID: UUID(), store: store, frame: frame).isAppWindow)
    }
}
