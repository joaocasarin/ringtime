import SwiftUI

struct IconPicker: View {
    @Binding var selection: String

    private static let cellSize: CGFloat = 26
    private static let columns = Array(repeating: GridItem(.fixed(cellSize), spacing: 4), count: 8)

    var body: some View {
        LazyVGrid(columns: Self.columns, spacing: 4) {
            ForEach(TimerIcon.choices, id: \.self) { symbol in
                Button { selection = symbol } label: {
                    Image(systemName: symbol)
                        .frame(width: Self.cellSize, height: Self.cellSize)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(selection == symbol ? Color.accentColor.opacity(0.25) : .clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
