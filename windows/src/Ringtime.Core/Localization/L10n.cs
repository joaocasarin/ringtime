namespace Ringtime.Localization;

/// <summary>
/// Every text the app shows. Each member is a key in shared/localization/*.json with the first letter
/// lowered (MainTitle → "mainTitle"); LanguageFile.KeyOf does that mapping. Same order as the macOS enum.
/// </summary>
public enum L10n
{
    // Main window
    MainTitle, EditOverlays, AddTimerHelp, EditModeHint,
    EmptyState, AddTimerButton, OpenAtLogin, OpenAtWindowsSignIn, ShortcutsFooter,

    // Timer actions (list, tray menu, notification)
    Start, Restart, Stop, Edit, MoveUp, MoveDown, Remove,

    // Timer row
    ItemDurationSubtitle, ZeroEarlySubtitle,

    // Timer editor
    NewTimerName, NameLabel, NamePlaceholder, IconLabel,
    ItemDurationLabel, MinutesUnit, SecondsUnit,
    ZeroBeforeEndLabel, SecondsValue, OverlayCountsLabel,
    SoundLabel, PreviewSoundHelp, OpacityLabel,
    Cancel, Add, Save,

    // Tray menu
    OpenApp, NoTimers, AddTimerMenu, SettingsMenu, AboutMenu, Quit,
    StateTimeUp, StateStopped,

    // Overlay (edit mode)
    OverlayRestart, OverlayToggle, OverlayNoShortcut,

    // Notification
    NotificationBody, NotificationsOffMessage, NotificationsOffButton,

    // About
    AboutMadeBy,

    // Settings
    SettingsLanguageLabel, SettingsLanguageNote,
    SettingsRestartShortcutLabel, SettingsToggleShortcutLabel, SettingsShortcutsNote,
    ShortcutTakenByMacOS, ShortcutTakenByOtherApp, ShortcutTakenOnWindows, OpenKeyboardSettings,

    // Shortcut warning (main window)
    ShortcutsBlockedMessage, ShortcutsBlockedButton,

    // Mirrors
    TimersTab, MirrorsTab, AddMirrorHelp, AddMirrorButton, MirrorEmptyState,
    MirrorName, MirrorWaiting, MirrorOnlyInFrontNote, MirrorOnlyInFront,
    MirrorStripWaiting, MirrorStripOpacity, RemoveMirror, MirrorPickHint, MirrorNoWindow,

    // Mirrors on macOS
    ScreenRecordingOffMessage, ScreenRecordingOffButton,
}
