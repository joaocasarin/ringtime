import Carbon.HIToolbox
import OSLog

/// System-wide shortcuts that work even while the game is in front:
/// one restarts timer N, the other turns it on or off (⇧⌘N and ⌃⌘N by default).
/// Uses the Carbon hot key API, which needs no Accessibility permission.
@MainActor
final class HotKeyManager {
    nonisolated enum Action { case restart, toggle }

    private static let numberKeys = [
        kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
        kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9,
    ]
    private static let signature = OSType(0x5454_4D52) // "TTMR"
    /// Hot key ids are the timer number (1…9), plus this offset for the toggle shortcuts.
    private nonisolated static let toggleIDOffset: UInt32 = 100

    /// Carbon calls back through a C function, which can't capture `self`.
    nonisolated(unsafe) private static var onPress: ((Action, Int) -> Void)?

    private var registeredHotKeys: [EventHotKeyRef] = []

    isolated deinit {
        registeredHotKeys.forEach { UnregisterEventHotKey($0) }
    }

    /// Starts listening; `onPress` gets the action and the zero-based index of the timer.
    func start(onPress: @escaping (Action, _ timerIndex: Int) -> Void) {
        Self.onPress = onPress
        installEventHandler()
    }

    /// Replaces the registered shortcuts and returns the ones that can't reach Ringtime.
    func register(restart: ShortcutModifiers, toggle: ShortcutModifiers) -> [ShortcutProblem] {
        registeredHotKeys.forEach { UnregisterEventHotKey($0) }
        registeredHotKeys.removeAll()

        let macOSShortcuts = MacOSShortcuts.enabled()
        var problems: [ShortcutProblem] = []
        for (index, key) in Self.numberKeys.prefix(TimerShortcut.count).enumerated() {
            for (action, modifiers) in [(Action.restart, restart), (.toggle, toggle)] {
                let keys = modifiers.symbols + "\(index + 1)"
                let id = Self.hotKeyID(for: action, timerIndex: index)
                if let owner = add(key: key, modifiers: modifiers.carbonFlags, id: id, keys: keys, macOSShortcuts: macOSShortcuts) {
                    problems.append(ShortcutProblem(keys: keys, timerIndex: index, owner: owner))
                }
            }
        }
        return problems
    }

    nonisolated static func hotKeyID(for action: Action, timerIndex: Int) -> UInt32 {
        let number = UInt32(timerIndex + 1)
        return action == .toggle ? toggleIDOffset + number : number
    }

    nonisolated static func decode(hotKeyID id: UInt32) -> (action: Action, timerIndex: Int) {
        id > toggleIDOffset
            ? (.toggle, Int(id - toggleIDOffset) - 1)
            : (.restart, Int(id) - 1)
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID
            )
            let (action, timerIndex) = HotKeyManager.decode(hotKeyID: hotKeyID.id)
            DispatchQueue.main.async { HotKeyManager.onPress?(action, timerIndex) }
            return noErr
        }, 1, &eventType, nil, nil)
        if status != noErr {
            logger.error("Global shortcuts are unavailable (error \(status))")
        }
    }

    /// Registers one shortcut; returns who else takes it, if anyone.
    private func add(key: Int, modifiers: Int, id: UInt32, keys: String, macOSShortcuts: [MacOSShortcuts.Shortcut]) -> ShortcutProblem.Owner? {
        var hotKey: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)
        let status = RegisterEventHotKey(UInt32(key), UInt32(modifiers), hotKeyID, GetApplicationEventTarget(), 0, &hotKey)
        if status == noErr, let hotKey {
            registeredHotKeys.append(hotKey)
        } else {
            logger.error("Could not register \(keys, privacy: .public) (error \(status)); another app may be using it.")
            return .otherApp
        }

        if macOSShortcuts.contains(MacOSShortcuts.Shortcut(keyCode: key, carbonModifiers: modifiers)) {
            logger.warning("\(keys, privacy: .public) is also a macOS shortcut, which macOS handles first.")
            return .macOS
        }
        return nil
    }
}

/// Keyboard shortcuts that macOS itself handles before any app sees them,
/// as set in System Settings › Keyboard › Keyboard Shortcuts.
enum MacOSShortcuts {
    struct Shortcut: Equatable {
        let keyCode: Int
        /// NSEvent-style flags, limited to ⇧ ⌃ ⌥ ⌘.
        let modifiers: Int

        init(keyCode: Int, modifiers: Int) {
            self.keyCode = keyCode
            self.modifiers = modifiers & MacOSShortcuts.modifierMask
        }

        init(keyCode: Int, carbonModifiers: Int) {
            var modifiers = 0
            if carbonModifiers & shiftKey != 0 { modifiers |= MacOSShortcuts.shift }
            if carbonModifiers & controlKey != 0 { modifiers |= MacOSShortcuts.control }
            if carbonModifiers & optionKey != 0 { modifiers |= MacOSShortcuts.option }
            if carbonModifiers & cmdKey != 0 { modifiers |= MacOSShortcuts.command }
            self.init(keyCode: keyCode, modifiers: modifiers)
        }
    }

    private static let shift = 1 << 17
    private static let control = 1 << 18
    private static let option = 1 << 19
    private static let command = 1 << 20
    private static let modifierMask = shift | control | option | command

    /// The screenshot shortcuts, on by default. macOS only saves an entry once the user changes it.
    private static let defaults: [String: Shortcut] = [
        "28": Shortcut(keyCode: kVK_ANSI_3, modifiers: shift | command),
        "30": Shortcut(keyCode: kVK_ANSI_4, modifiers: shift | command),
        "184": Shortcut(keyCode: kVK_ANSI_5, modifiers: shift | command),
    ]

    static func enabled() -> [Shortcut] {
        let saved = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, "com.apple.symbolichotkeys" as CFString)
        return enabled(from: saved as? [String: [String: Any]] ?? [:])
    }

    /// `saved` is the AppleSymbolicHotKeys dictionary: id → ["enabled": Bool, "value": ["parameters": [ascii, keyCode, flags]]].
    static func enabled(from saved: [String: [String: Any]]) -> [Shortcut] {
        var shortcuts = defaults.filter { saved[$0.key] == nil }.map(\.value)
        for entry in saved.values where entry["enabled"] as? Bool == true {
            guard
                let parameters = (entry["value"] as? [String: Any])?["parameters"] as? [Int],
                parameters.count == 3
            else { continue }
            shortcuts.append(Shortcut(keyCode: parameters[1], modifiers: parameters[2]))
        }
        return shortcuts
    }
}
