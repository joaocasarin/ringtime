import CoreMedia
import IOSurface
import OSLog
import ScreenCaptureKit

/// Captures one area of one window with ScreenCaptureKit. Frames arrive as IOSurfaces in GPU memory and go
/// straight into a layer, so no pixel is ever copied or read by Ringtime.
/// Frames are delivered on the main queue, so receiving them is main-actor work; a stop can come from any queue.
final class MirrorStream: NSObject, @MainActor SCStreamOutput, SCStreamDelegate {
    /// The number on a ring changes once a second; 30 frames a second keeps the mirror smooth at half the cost of 60.
    private static let framesPerSecond: Int32 = 30

    private var stream: SCStream?
    /// Counts starts, so a start that finishes after a `stop` or a newer start doesn't leave a stream running.
    private var generation = 0
    private let onFrame: (IOSurface) -> Void
    private let onStop: () -> Void

    init(onFrame: @escaping (IOSurface) -> Void, onStop: @escaping () -> Void) {
        self.onFrame = onFrame
        self.onStop = onStop
    }

    /// `area` is in points from the window's top-left corner; `scale` is the backing scale the mirror is shown at.
    func start(windowID: CGWindowID, area: MirrorArea, scale: CGFloat) {
        stop()
        let started = generation
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
                guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
                    onStop()
                    return
                }
                let stream = SCStream(
                    filter: SCContentFilter(desktopIndependentWindow: window),
                    configuration: Self.configuration(area: area, scale: scale),
                    delegate: self
                )
                // Frames are handed to the main queue, where the layer lives; assigning a surface is cheap.
                try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
                try await stream.startCapture()
                guard generation == started else {
                    try? await stream.stopCapture()
                    return
                }
                self.stream = stream
            } catch {
                logger.error("Mirror capture did not start: \(error.localizedDescription, privacy: .public)")
                onStop()
            }
        }
    }

    func stop() {
        generation += 1
        guard let stream else { return }
        self.stream = nil
        stream.stopCapture { _ in }
    }

    private static func configuration(area: MirrorArea, scale: CGFloat) -> SCStreamConfiguration {
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = area.rect
        configuration.width = Int((area.width * scale).rounded())
        configuration.height = Int((area.height * scale).rounded())
        configuration.showsCursor = false
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: framesPerSecond)
        configuration.queueDepth = 3
        configuration.ignoreShadowsSingleWindow = true
        return configuration
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        // Only complete frames carry a new picture; the others (nothing changed, window hidden) are skipped so
        // the mirror keeps its last picture instead of blinking.
        guard type == .screen,
              Self.isComplete(sampleBuffer),
              let pixelBuffer = sampleBuffer.imageBuffer,
              let surface = CVPixelBufferGetIOSurface(pixelBuffer)?.takeUnretainedValue()
        else { return }
        onFrame(surface)
    }

    nonisolated func stream(_ stream: SCStream, didStopWithError error: any Error) {
        // Most often the window was closed. A stream stopped on purpose and replaced since is not this one.
        let stopped = ObjectIdentifier(stream)
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let current = self.stream, ObjectIdentifier(current) == stopped else { return }
                self.stream = nil
                self.onStop()
            }
        }
    }

    private nonisolated static func isComplete(_ sampleBuffer: CMSampleBuffer) -> Bool {
        guard let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
                as? [[SCStreamFrameInfo: Any]],
              let rawStatus = attachments.first?[.status] as? Int,
              let status = SCFrameStatus(rawValue: rawStatus)
        else { return false }
        return status == .complete
    }
}
