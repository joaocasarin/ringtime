import SwiftUI

/// Shown above a mirror in edit mode, like a timer's shortcut strip: what it is, and a button to remove it.
struct MirrorStrip: View {
    let title: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .fontWeight(.bold)
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color(white: 0.25)))
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .fontWeight(.bold)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.red))
            }
            .buttonStyle(.plain)
            .help(tr(.removeMirror))
        }
        .font(.system(size: 10, design: .rounded))
        .foregroundStyle(.white)
        .fixedSize()
        .padding(.bottom, 3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }
}
