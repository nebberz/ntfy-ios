import AVFoundation
import Foundation

/// Plays a bundled tone at the user's media volume. Does not request critical-alert playback
/// and does not bypass the silent switch.
enum CriticalAlertSoundPreview {
    private static var player: AVAudioPlayer?

    static func play(_ sound: CriticalAlertSound) {
        stop()
        guard let url = sound.fileURL() else {
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            player.play()
            self.player = player
        } catch {
            Log.w("CriticalAlertSound", "Cannot preview tone", error)
        }
    }

    static func stop() {
        player?.stop()
        player = nil
    }
}
