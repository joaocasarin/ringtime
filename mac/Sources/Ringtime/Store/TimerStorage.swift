import Foundation
import OSLog

/// Reads and writes the timers file. The app uses `standard`; tests use a temporary folder.
struct TimerStorage {
    static let standard: TimerStorage = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return TimerStorage(
            folder: support.appendingPathComponent("Ringtime", isDirectory: true),
            legacyFile: support.appendingPathComponent("TibiaTimers/timers.json") // The app's previous name.
        )
    }()

    let fileURL: URL

    /// Creates `folder` if needed and, the first time, copies timers over from `legacyFile`.
    init(folder: URL, legacyFile: URL? = nil) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("timers.json")

        if let legacyFile, !fileManager.fileExists(atPath: fileURL.path), fileManager.fileExists(atPath: legacyFile.path) {
            try? fileManager.copyItem(at: legacyFile, to: fileURL)
        }
    }

    func load() -> [TimerItem] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode([TimerItem].self, from: data)
        } catch {
            // The next save would overwrite the file, so keep a copy the user can recover.
            logger.error("Could not read timers.json: \(error.localizedDescription, privacy: .public)")
            backUpUnreadableFile()
            return []
        }
    }

    func save(_ timers: [TimerItem]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        do {
            try encoder.encode(timers).write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Could not save timers.json: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func backUpUnreadableFile() {
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let backup = fileURL.deletingLastPathComponent().appendingPathComponent("timers-unreadable-\(stamp).json")
        try? FileManager.default.copyItem(at: fileURL, to: backup)
    }
}
