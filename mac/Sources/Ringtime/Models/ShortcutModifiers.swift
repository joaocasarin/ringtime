import Carbon.HIToolbox

/// The modifier keys pressed together with a timer's number (1…9).
/// Symbols follow the order macOS uses: ⌃ ⌥ ⇧ ⌘.
enum ShortcutModifiers: String, CaseIterable, Identifiable {
    case shiftCommand, controlCommand, optionCommand
    case controlOption, controlShift, optionShift
    case controlOptionCommand, controlShiftCommand, optionShiftCommand

    var id: String { rawValue }

    var symbols: String {
        switch self {
        case .shiftCommand: "⇧⌘"
        case .controlCommand: "⌃⌘"
        case .optionCommand: "⌥⌘"
        case .controlOption: "⌃⌥"
        case .controlShift: "⌃⇧"
        case .optionShift: "⌥⇧"
        case .controlOptionCommand: "⌃⌥⌘"
        case .controlShiftCommand: "⌃⇧⌘"
        case .optionShiftCommand: "⌥⇧⌘"
        }
    }

    var carbonFlags: Int {
        switch self {
        case .shiftCommand: shiftKey | cmdKey
        case .controlCommand: controlKey | cmdKey
        case .optionCommand: optionKey | cmdKey
        case .controlOption: controlKey | optionKey
        case .controlShift: controlKey | shiftKey
        case .optionShift: optionKey | shiftKey
        case .controlOptionCommand: controlKey | optionKey | cmdKey
        case .controlShiftCommand: controlKey | shiftKey | cmdKey
        case .optionShiftCommand: optionKey | shiftKey | cmdKey
        }
    }
}
