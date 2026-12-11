import Foundation
import Carbon.HIToolbox
import Testing
@testable import Ringtime

@MainActor
struct ShortcutModifiersTests {
    @Test("Every option is a distinct key combination with a distinct label")
    func distinct() {
        let all = ShortcutModifiers.allCases
        #expect(Set(all.map(\.symbols)).count == all.count)
        #expect(Set(all.map(\.carbonFlags)).count == all.count)
    }

    @Test("Every option uses at least two modifiers, so it can't clash with plain typing")
    func atLeastTwoModifiers() {
        for modifiers in ShortcutModifiers.allCases {
            let used = [shiftKey, controlKey, optionKey, cmdKey].filter { modifiers.carbonFlags & $0 != 0 }
            #expect(used.count >= 2, "\(modifiers.symbols)")
        }
    }

    @Test("Labels match the keys and follow the macOS order ⌃ ⌥ ⇧ ⌘")
    func labelsMatchKeys() {
        let order: [(symbol: Character, flag: Int)] = [("⌃", controlKey), ("⌥", optionKey), ("⇧", shiftKey), ("⌘", cmdKey)]
        for modifiers in ShortcutModifiers.allCases {
            let expected = String(order.filter { modifiers.carbonFlags & $0.flag != 0 }.map(\.symbol))
            #expect(modifiers.symbols == expected)
        }
    }

    @Test("The defaults are ⇧⌘ to restart and ⌃⌘ for on/off")
    func defaults() {
        #expect(ShortcutModifiers.shiftCommand.symbols == "⇧⌘")
        #expect(ShortcutModifiers.controlCommand.symbols == "⌃⌘")
    }
}
