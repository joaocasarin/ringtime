import AppKit
import CoreGraphics

/// The system captures windows, not screen areas, so a picked area becomes the window under its center plus
/// the area in that window's own coordinates. The mirror then follows the window even when something covers it.
struct SourceWindow: Equatable {
    let id: CGWindowID
    let processID: pid_t
    /// In points from the window's top-left corner.
    let area: MirrorArea
    /// The app's bundle identifier.
    let program: String
    let title: String

    /// The front window under the center of `screenArea`, given in AppKit screen coordinates.
    static func under(_ screenArea: CGRect) -> SourceWindow? {
        let picked = ScreenCoordinates.topLeft(screenArea)
        let center = CGPoint(x: picked.midX, y: picked.midY)
        guard let window = windows().first(where: { $0.bounds.contains(center) }),
              let program = NSRunningApplication(processIdentifier: window.processID)?.bundleIdentifier
        else { return nil }
        let area = MirrorArea(
            x: picked.minX - window.bounds.minX,
            y: picked.minY - window.bounds.minY,
            width: picked.width,
            height: picked.height
        )
        return SourceWindow(id: window.id, processID: window.processID, area: area, program: program, title: window.title)
    }

    /// The window a mirror reconnects to (see `MirrorSourceChoice`); `nil` while the app isn't running.
    static func find(program: String, title: String) -> (id: CGWindowID, processID: pid_t)? {
        let processIDs = Set(NSRunningApplication.runningApplications(withBundleIdentifier: program).map(\.processIdentifier))
        guard !processIDs.isEmpty else { return nil }
        let windowsOfProgram = windows()
            .filter { processIDs.contains($0.processID) }
            .map { (window: (id: $0.id, processID: $0.processID), title: $0.title) }
        return MirrorSourceChoice.pick(windowsOfProgram, title: title)
    }

    /// Whether the window is on screen now; a minimized window or one on another Space is not.
    static func isOnScreen(_ id: CGWindowID) -> Bool {
        info(id)?[kCGWindowIsOnscreen as String] as? Bool ?? false
    }

    /// Whether the window still exists, on screen or not.
    static func exists(_ id: CGWindowID) -> Bool { info(id) != nil }

    private static func info(_ id: CGWindowID) -> [String: Any]? {
        (CGWindowListCopyWindowInfo([.optionIncludingWindow], id) as? [[String: Any]])?.first
    }

    private struct Listed {
        let id: CGWindowID
        let processID: pid_t
        let bounds: CGRect
        let title: String
    }

    /// Ordinary windows of other apps, front to back. Ringtime's own windows are skipped, and so are menus,
    /// the Dock and floating panels, which sit above the game without being what the user meant.
    private static func windows() -> [Listed] {
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let ownProcess = ProcessInfo.processInfo.processIdentifier
        return info.compactMap { entry in
            guard entry[kCGWindowLayer as String] as? Int == 0,
                  let processID = entry[kCGWindowOwnerPID as String] as? pid_t, processID != ownProcess,
                  let id = entry[kCGWindowNumber as String] as? CGWindowID,
                  let boundsInfo = entry[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsInfo)
            else { return nil }
            // Titles of other apps' windows need the Screen Recording permission; without it they are empty.
            return Listed(id: id, processID: processID, bounds: bounds, title: entry[kCGWindowName as String] as? String ?? "")
        }
    }
}
