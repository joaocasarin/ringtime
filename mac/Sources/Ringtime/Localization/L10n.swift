/// Every text shown to the user. Each case name is a key in the language JSON files,
/// e.g. `mainTitle` → `"mainTitle": "Timers"`. `{name}` in a text is a placeholder.
/// The "Check localization" build phase fails if a language file misses a key.
enum L10n: String, CaseIterable {
    // Main window
    case mainTitle, editOverlays, addTimerHelp, editModeHint
    case emptyState, addTimerButton, openAtLogin, openAtWindowsSignIn, shortcutsFooter

    // Timer actions (list, menu bar, notification)
    case start, restart, stop, edit, moveUp, moveDown, remove

    // Timer row
    case itemDurationSubtitle, zeroEarlySubtitle

    // Timer editor
    case newTimerName, nameLabel, namePlaceholder, iconLabel
    case itemDurationLabel, minutesUnit, secondsUnit
    case zeroBeforeEndLabel, secondsValue, overlayCountsLabel
    case soundLabel, previewSoundHelp, opacityLabel
    case cancel, add, save

    // Menu bar
    case openApp, noTimers, addTimerMenu, settingsMenu, aboutMenu, quit
    case stateTimeUp, stateStopped

    // Overlay (edit mode)
    case overlayRestart, overlayToggle, overlayNoShortcut

    // Notification
    case notificationBody, notificationsOffMessage, notificationsOffButton

    // About
    case aboutMadeBy

    // Settings
    case settingsLanguageLabel, settingsLanguageNote
    case settingsRestartShortcutLabel, settingsToggleShortcutLabel, settingsShortcutsNote
    case shortcutTakenByMacOS, shortcutTakenByOtherApp, shortcutTakenOnWindows, openKeyboardSettings

    // Shortcut warning (main window)
    case shortcutsBlockedMessage, shortcutsBlockedButton

    // Mirrors
    case timersTab, mirrorsTab, addMirrorHelp, addMirrorButton, mirrorEmptyState
    case mirrorName, mirrorWaiting, mirrorOnlyInFrontNote, mirrorOnlyInFront
    case mirrorStripWaiting, mirrorStripOpacity, removeMirror, mirrorPickHint, mirrorNoWindow

    // Mirrors on macOS
    case screenRecordingOffMessage, screenRecordingOffButton
}
