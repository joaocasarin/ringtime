import CoreGraphics

/// Mirroring captures another app's window, which macOS allows only with the Screen Recording permission.
enum ScreenRecording {
    static var isAllowed: Bool { CGPreflightScreenCaptureAccess() }

    /// Shows the system's request the first time; afterwards macOS only points to System Settings.
    /// Returns whether it is allowed now: a permission just given usually needs Ringtime reopened.
    static func ask() -> Bool { CGRequestScreenCaptureAccess() }
}
