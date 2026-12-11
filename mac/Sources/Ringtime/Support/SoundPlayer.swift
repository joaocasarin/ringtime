import AppKit

enum SoundPlayer {
    /// Plays a copy, so the same sound can play again while it is still playing.
    static func play(_ soundName: String) {
        (NSSound(named: soundName)?.copy() as? NSSound)?.play()
    }
}
