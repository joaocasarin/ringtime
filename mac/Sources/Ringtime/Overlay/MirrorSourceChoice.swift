enum MirrorSourceChoice {
    /// The window a mirror reconnects to, from its app's windows front to back. The same title comes first, so
    /// with two game clients open each mirror goes back to its own character; otherwise the front window, so a
    /// single client is found again even after logging in with another character. `nil` when there is none.
    static func pick<Window>(_ windowsOfProgram: [(window: Window, title: String)], title: String) -> Window? {
        windowsOfProgram.first { $0.title == title }?.window ?? windowsOfProgram.first?.window
    }
}
