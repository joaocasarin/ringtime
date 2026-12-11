import Foundation
import Testing
@testable import Ringtime

@MainActor
struct TimerStorageTests {
    let folder = TemporaryFolder()

    @Test("With no file yet, there are no timers")
    func noFile() {
        #expect(TimerStorage(folder: folder.url).load().isEmpty)
    }

    @Test("Saved timers are read back the same")
    func roundTrip() {
        let storage = TimerStorage(folder: folder.url)
        let timers = [
            TimerItem.sample(name: "Ring", fireDate: Date(timeIntervalSince1970: 1_800_000_000)),
            TimerItem.sample(name: "Amulet", frame: nil),
        ]
        storage.save(timers)
        #expect(storage.load() == timers)
    }

    @Test("An unreadable file is backed up before anything can overwrite it")
    func backsUpUnreadableFile() throws {
        let storage = TimerStorage(folder: folder.url)
        let garbage = Data("not json".utf8)
        try garbage.write(to: storage.fileURL)

        #expect(storage.load().isEmpty)

        let backup = try #require(folder.fileNames.first { $0.hasPrefix("timers-unreadable-") })
        #expect(try Data(contentsOf: folder.file(backup)) == garbage)
        #expect(try Data(contentsOf: storage.fileURL) == garbage, "the original file is left as it was")
    }

    @Test("Timers from the app's previous name are carried over the first time")
    func migratesLegacyFile() throws {
        let legacy = folder.file("legacy.json")
        TimerStorage(folder: folder.file("old")).save([.sample(name: "From before")])
        try FileManager.default.moveItem(at: folder.file("old/timers.json"), to: legacy)

        let storage = TimerStorage(folder: folder.file("new"), legacyFile: legacy)
        #expect(storage.load().map(\.name) == ["From before"])
    }

    @Test("An existing file is never replaced by the old one")
    func keepsCurrentFileOverLegacy() throws {
        let legacy = folder.file("legacy.json")
        TimerStorage(folder: folder.file("old")).save([.sample(name: "Old")])
        try FileManager.default.moveItem(at: folder.file("old/timers.json"), to: legacy)
        TimerStorage(folder: folder.file("new")).save([.sample(name: "Current")])

        let storage = TimerStorage(folder: folder.file("new"), legacyFile: legacy)
        #expect(storage.load().map(\.name) == ["Current"])
    }
}
