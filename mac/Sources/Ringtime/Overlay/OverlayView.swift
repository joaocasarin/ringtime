import SwiftUI

/// The content of an overlay panel: the timer, plus its shortcuts above it in edit mode.
struct OverlayView: View {
    @Environment(TimerStore.self) private var store
    let timerID: UUID

    var body: some View {
        if let timer = store.timer(timerID) {
            GeometryReader { geometry in
                if store.editMode {
                    VStack(spacing: 0) {
                        ShortcutStrip(timerIndex: store.index(of: timerID))
                            .frame(
                                width: geometry.size.width,
                                height: OverlayMetrics.editStripHeight,
                                alignment: .bottomLeading
                            )
                        OverlayTimerBox(timer: timer, size: timerBoxSize(in: geometry.size))
                    }
                } else {
                    OverlayTimerBox(timer: timer, size: geometry.size)
                }
            }
        }
    }

    private func timerBoxSize(in panelSize: CGSize) -> CGSize {
        CGSize(width: panelSize.width, height: max(1, panelSize.height - OverlayMetrics.editStripHeight))
    }
}
