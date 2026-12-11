import AppKit
import OSLog

/// Restarts Ringtime after a language change: macOS only draws its own menus
/// (Hide, Quit, Edit…) in a new language when the app launches.
enum Relaunch {
    /// Passed to the new instance so it reopens Settings, where the user was.
    static let flag = "--relaunched"
    static let happened = CommandLine.arguments.contains(flag)
    static var hasReopenedSettings = false

    static func now() {
        // Waits for this process to exit, so the global shortcuts are free for the new one.
        let pid = ProcessInfo.processInfo.processIdentifier
        let shell = Process()
        shell.executableURL = URL(fileURLWithPath: "/bin/sh")
        shell.arguments = [
            "-c", "while kill -0 \(pid) 2>/dev/null; do sleep 0.1; done; open \"$0\" --args \(flag)",
            Bundle.main.bundlePath,
        ]
        do {
            try shell.run()
            NSApp.terminate(nil)
        } catch {
            logger.error("Relaunch failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
