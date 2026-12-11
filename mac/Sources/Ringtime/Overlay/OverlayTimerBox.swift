import SwiftUI

/// The icon and countdown shown on screen. Everything scales with the box's height.
struct OverlayTimerBox: View {
    @Environment(TimerStore.self) private var store
    let timer: TimerItem
    let size: CGSize

    private static let timeUpColor = Color(red: 1, green: 0.32, blue: 0.3)
    private static let stoppedOpacityFactor = 0.55

    var body: some View {
        let height = size.height
        let isTimeUp = timer.isTimeUp(at: store.now)
        let shape = RoundedRectangle(cornerRadius: height * 0.28, style: .continuous)

        HStack(spacing: height * 0.14) {
            Image(systemName: timer.symbol)
                .resizable()
                .scaledToFit()
                .frame(width: height * 0.5, height: height * 0.5)
            Text(TimeFormat.string(timer.remaining(at: store.now)))
                .font(.system(size: height * 0.5, weight: .semibold, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.3)
        }
        .foregroundStyle(isTimeUp ? Self.timeUpColor : .white)
        .shadow(color: .black.opacity(0.6), radius: 1.5, y: 1)
        .padding(.horizontal, height * 0.22)
        .frame(width: size.width, height: size.height)
        .background(shape.fill(.black.opacity(0.5)))
        .opacity(timer.isRunning ? timer.opacity : timer.opacity * Self.stoppedOpacityFactor)
        .overlay(
            shape.strokeBorder(Color.red, lineWidth: max(2.5, height * 0.07))
                .opacity(isTimeUp && isBlinkOn ? 1 : 0)
        )
        .overlay(alignment: .bottomTrailing) {
            if store.editMode { resizeGripIcon }
        }
        .overlay {
            if store.editMode {
                shape.strokeBorder(.white.opacity(0.9), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
        }
    }

    /// Alternates twice per second.
    private var isBlinkOn: Bool {
        Int(store.now.timeIntervalSinceReferenceDate * 2) % 2 == 0
    }

    private var resizeGripIcon: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .padding(4)
    }
}
