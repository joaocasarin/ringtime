import SwiftUI

/// Shown above an overlay in edit mode: the timer's restart and on/off shortcuts.
/// Picks the widest version that fits the overlay.
struct ShortcutStrip: View {
    let timerIndex: Int?

    private static let toggleColor = Color(white: 0.25)

    var body: some View {
        Group {
            if let index = timerIndex, TimerShortcut.exists(forIndex: index) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) {
                        ShortcutChip(keys: TimerShortcut.restartKeys(forIndex: index), label: tr(.overlayRestart), color: .blue)
                        ShortcutChip(keys: TimerShortcut.toggleKeys(forIndex: index), label: tr(.overlayToggle), color: Self.toggleColor)
                    }
                    HStack(spacing: 2) {
                        ShortcutChip(keys: TimerShortcut.restartKeys(forIndex: index), color: .blue, isCompact: true)
                        ShortcutChip(keys: TimerShortcut.toggleKeys(forIndex: index), color: Self.toggleColor, isCompact: true)
                    }
                    ShortcutChip(keys: "#\(index + 1)", color: .blue, isCompact: true)
                }
            } else {
                ShortcutChip(keys: tr(.overlayNoShortcut), color: Self.toggleColor)
            }
        }
        .padding(.bottom, 3)
    }
}

/// A small capsule such as "⇧⌘1 restart".
private struct ShortcutChip: View {
    let keys: String
    var label: String?
    let color: Color
    var isCompact = false

    var body: some View {
        HStack(spacing: 3) {
            Text(keys).fontWeight(.bold)
            if let label { Text(label).opacity(0.85) }
        }
        .font(.system(size: isCompact ? 9 : 10, design: .rounded))
        .lineLimit(1)
        .fixedSize()
        .foregroundStyle(.white)
        .padding(.horizontal, isCompact ? 4 : 6)
        .padding(.vertical, 2)
        .background(Capsule().fill(color))
    }
}
