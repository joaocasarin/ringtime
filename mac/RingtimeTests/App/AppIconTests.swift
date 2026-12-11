import AppKit
import Foundation
import Testing
@testable import Ringtime

@MainActor
struct AppIconTests {
    @Test("The app ships its own icon, for the current macOS look and the older one")
    func appIcon() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleIconName") as? String == "AppIcon")
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") as? String == "AppIcon")
        #expect(Bundle.main.url(forResource: "AppIcon", withExtension: "icns") != nil)
    }

    @Test("The menu bar icon is a template image, so macOS paints it to match the menu bar")
    func menuBarIcon() {
        let image = NSImage(resource: .menuBarIcon)
        #expect(image.isTemplate)
        #expect(image.size == NSSize(width: 18, height: 18))
        #expect(image.representations.contains { $0.pixelsWide == 36 }, "has a sharp version for Retina screens")
    }
}
