import SwiftUI

struct MainHeader: View {
    @Environment(TimerStore.self) private var store
    @Environment(MirrorManager.self) private var mirrors
    @Binding var tab: MainTab

    var body: some View {
        @Bindable var store = store

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(tr(.mainTitle)).font(.title3.weight(.semibold))
                Spacer()
                Toggle(isOn: $store.editMode) {
                    Label(tr(.editOverlays), systemImage: "rectangle.dashed")
                }
                .toggleStyle(.button)
                Button {
                    tab = .timers
                    store.beginNew()
                } label: {
                    Image(systemName: "plus").frame(width: 16, height: 16)
                }
                .help(tr(.addTimerHelp))
                Button {
                    tab = .mirrors
                    Task { await mirrors.add() }
                } label: {
                    Image(systemName: "rectangle.on.rectangle").frame(width: 16, height: 16)
                }
                .help(tr(.addMirrorHelp))
            }
            if store.editMode {
                Text(tr(.editModeHint))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Picker(selection: $tab) {
                Text(tr(.timersTab)).tag(MainTab.timers)
                Text(tr(.mirrorsTab)).tag(MainTab.mirrors)
            } label: {
                EmptyView()
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(14)
    }
}
