import CoreGraphics
import Foundation
@testable import Ringtime

/// A folder in the system's temporary directory, deleted when the test that owns it ends.
final class TemporaryFolder {
    let url: URL

    init() {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("RingtimeTests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func file(_ name: String) -> URL { url.appendingPathComponent(name) }

    var fileNames: [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: url.path))?.sorted() ?? []
    }
}

/// Settings kept in memory, so tests never read or change Ringtime's real preferences.
final class InMemoryPreferences: PreferenceStore {
    private(set) var values: [String: Any] = [:]

    func string(forKey key: String) -> String? { values[key] as? String }

    func set(_ value: Any?, forKey key: String) { values[key] = value }
}

extension TimerItem {
    /// A timer with readable defaults for tests: 10 minutes, hitting zero 10 seconds early.
    static func sample(
        name: String = "Ring",
        duration: TimeInterval = 600,
        warnBefore: TimeInterval = 10,
        fireDate: Date? = nil,
        frame: OverlayFrame? = OverlayFrame(CGRect(x: 10, y: 20, width: 170, height: 56))
    ) -> TimerItem {
        TimerItem(name: name, duration: duration, warnBefore: warnBefore, frame: frame, fireDate: fireDate)
    }
}

extension JSONDecoder {
    static var timers: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
