import Testing
@testable import Ringtime

@MainActor
struct MirrorVisibilityTests {
    @Test("Edit mode always shows")
    func editMode() {
        #expect(MirrorVisibility.shows(editMode: true, ringtimeInFront: false, onlyWithSourceInFront: true, sourceInFront: false))
    }

    @Test("Ringtime in front always shows")
    func ringtimeInFront() {
        #expect(MirrorVisibility.shows(editMode: false, ringtimeInFront: true, onlyWithSourceInFront: true, sourceInFront: false))
    }

    @Test("Without the option, always shows")
    func withoutOption() {
        #expect(MirrorVisibility.shows(editMode: false, ringtimeInFront: false, onlyWithSourceInFront: false, sourceInFront: false))
    }

    @Test("With the option, shows only with the source in front", arguments: [true, false])
    func withOption(sourceInFront: Bool) {
        #expect(
            MirrorVisibility.shows(editMode: false, ringtimeInFront: false, onlyWithSourceInFront: true, sourceInFront: sourceInFront)
                == sourceInFront
        )
    }
}
