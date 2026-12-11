import SwiftUI

struct SoundPicker: View {
    @Binding var selection: String

    var body: some View {
        HStack {
            Picker(tr(.soundLabel), selection: $selection) {
                ForEach(TimerSound.choices, id: \.self) { Text($0).tag($0) }
            }
            Button { SoundPlayer.play(selection) } label: {
                Image(systemName: "speaker.wave.2.fill")
            }
            .buttonStyle(.borderless)
            .help(tr(.previewSoundHelp))
        }
    }
}
