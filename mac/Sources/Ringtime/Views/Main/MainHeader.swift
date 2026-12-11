import SwiftUI

struct MainHeader: View {
    @Environment(TimerStore.self) private var store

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
                Button { store.beginNew() } label: {
                    Image(systemName: "plus").frame(width: 16, height: 16)
                }
                .help(tr(.addTimerHelp))
            }
            if store.editMode {
                Text(tr(.editModeHint))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
    }
}
