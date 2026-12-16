import Foundation
import OSLog

/// Reads and writes mirrors.json, next to timers.json. The app uses `standard`; tests use a temporary folder.
struct MirrorStorage {
    static let standard = MirrorStorage(folder: TimerStorage.standard.fileURL.deletingLastPathComponent())

    let fileURL: URL

    init(folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("mirrors.json")
    }

    func load() -> [MirrorItem] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        do {
            return try JSONDecoder().decode([MirrorItem].self, from: data)
        } catch {
            // The next save would overwrite the file, so keep a copy the user can recover.
            logger.error("Could not read mirrors.json: \(error.localizedDescription, privacy: .public)")
            backUpUnreadableFile()
            return []
        }
    }

    func save(_ mirrors: [MirrorItem]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try encoder.encode(mirrors).write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Could not save mirrors.json: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func backUpUnreadableFile() {
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let backup = fileURL.deletingLastPathComponent().appendingPathComponent("mirrors-unreadable-\(stamp).json")
        try? FileManager.default.copyItem(at: fileURL, to: backup)
    }
}
