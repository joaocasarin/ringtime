import SwiftUI

struct SettingsView: View {
    @Environment(TimerStore.self) private var store
    private let localizer = Localizer.shared
    private let shortcuts = ShortcutSettings.shared

    /// Width of the right-hand column, so long notes wrap instead of overflowing.
    private static let contentWidth: CGFloat = 280

    var body: some View {
        Form {
            Picker(tr(.settingsLanguageLabel), selection: language) {
                ForEach(AppLanguage.allCases) { language in
                    Text(localizer.name(of: language)).tag(language)
                }
            }
            .pickerStyle(.radioGroup)

            note(tr(.settingsLanguageNote))

            Divider().padding(.vertical, 8)

            Picker(tr(.settingsRestartShortcutLabel), selection: restartModifiers) { modifierOptions }
            Picker(tr(.settingsToggleShortcutLabel), selection: toggleModifiers) { modifierOptions }
            note(tr(.settingsShortcutsNote))

            ShortcutProblemList(problems: shortcuts.problems(timerCount: store.timers.count))
                .frame(width: Self.contentWidth, alignment: .leading)
        }
        .padding(20)
        .frame(width: 420)
    }

    private var modifierOptions: some View {
        ForEach(ShortcutModifiers.allCases) { modifiers in
            Text(modifiers.symbols + "1–9").tag(modifiers)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(width: Self.contentWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var language: Binding<AppLanguage> {
        Binding(get: { localizer.language }, set: { localizer.setLanguage($0) })
    }

    private var restartModifiers: Binding<ShortcutModifiers> {
        Binding(get: { shortcuts.restart }, set: { shortcuts.setRestart($0) })
    }

    private var toggleModifiers: Binding<ShortcutModifiers> {
        Binding(get: { shortcuts.toggle }, set: { shortcuts.setToggle($0) })
    }
}

/// Each shortcut that won't work, who takes it, and a way to the macOS settings when it's macOS.
private struct ShortcutProblemList: View {
    let problems: [ShortcutProblem]

    var body: some View {
        if !problems.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(problems, id: \.keys) { problem in
                    Label(message(for: problem), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                if problems.contains(where: { $0.owner == .macOS }) {
                    Button(tr(.openKeyboardSettings), action: SystemSettings.openKeyboardShortcuts)
                        .controlSize(.small)
                        .padding(.top, 4)
                }
            }
            .font(.caption)
            .padding(.top, 6)
        }
    }

    private func message(for problem: ShortcutProblem) -> String {
        switch problem.owner {
        case .macOS: tr(.shortcutTakenByMacOS, ["keys": problem.keys])
        case .otherApp: tr(.shortcutTakenByOtherApp, ["keys": problem.keys])
        }
    }
}
