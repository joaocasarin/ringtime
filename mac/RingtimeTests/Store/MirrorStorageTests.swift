import CoreGraphics
import Foundation
import Testing
@testable import Ringtime

@MainActor
struct MirrorStorageTests {
    let folder = TemporaryFolder()

    private func ring(title: String = "Tibia - Knight") -> MirrorItem {
        MirrorItem(
            program: "com.tibia.client",
            title: title,
            area: MirrorArea(x: 1200, y: 300, width: 32, height: 32),
            frame: OverlayFrame(CGRect(x: -500, y: 40, width: 64, height: 64)),
            opacity: 0.6,
            onlyWithSourceInFront: true
        )
    }

    @Test("With no file yet, there are no mirrors")
    func noFile() {
        #expect(MirrorStorage(folder: folder.url).load().isEmpty)
    }

    @Test("Saved mirrors are read back the same, next to nothing else")
    func roundTrip() {
        let storage = MirrorStorage(folder: folder.url)
        let mirrors = [ring(), ring(title: "Tibia - Druid")]
        storage.save(mirrors)
        #expect(storage.load() == mirrors)
        #expect(folder.fileNames == ["mirrors.json"])
    }

    @Test("A file without the front option shows the mirror all the time")
    func missingOption() throws {
        let storage = MirrorStorage(folder: folder.url)
        try Data("""
            [{
              "id": "0A1B2C3D-4E5F-6A7B-8C9D-0E1F2A3B4C5D",
              "program": "com.tibia.client",
              "title": "Tibia",
              "area": { "x": 1, "y": 2, "width": 30, "height": 20 },
              "frame": { "x": 3, "y": 4, "width": 60, "height": 40 }
            }]
            """.utf8).write(to: storage.fileURL)

        let mirror = try #require(storage.load().first)
        #expect(!mirror.onlyWithSourceInFront)
        #expect(mirror.opacity == 1)
        #expect(mirror.area == MirrorArea(x: 1, y: 2, width: 30, height: 20))
    }

    @Test(
        "An unreadable file is backed up and loads empty",
        arguments: [
            "not json",
            "[null]",
            #"[{ "program": "a", "title": "b", "frame": { "x": 0, "y": 0, "width": 60, "height": 40 } }]"#,
            #"[{ "program": "a", "title": "b", "area": { "x": 0, "y": 0, "width": 0, "height": 20 }, "frame": { "x": 0, "y": 0, "width": 60, "height": 40 } }]"#,
        ]
    )
    func backsUpUnreadableFile(contents: String) throws {
        let storage = MirrorStorage(folder: folder.url)
        try Data(contents.utf8).write(to: storage.fileURL)

        #expect(storage.load().isEmpty)

        let backup = try #require(folder.fileNames.first { $0.hasPrefix("mirrors-unreadable-") })
        #expect(try Data(contentsOf: folder.file(backup)) == Data(contents.utf8))
    }
}
