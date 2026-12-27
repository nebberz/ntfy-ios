import Foundation
import UserNotifications

/// Bundled critical alert tones. The stored identifier `"default"` (or a missing preference)
/// keeps `UNNotificationSound.defaultCritical`, so existing users hear no change.
enum CriticalAlertSound: String, CaseIterable, Identifiable {
    case `default` = "default"
    case chime = "chime"
    case alarm = "alarm"
    case pulse = "pulse"
    case siren = "siren"
    case bell = "bell"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .default: return "Default"
        case .chime: return "Chime"
        case .alarm: return "Alarm"
        case .pulse: return "Pulse"
        case .siren: return "Siren"
        case .bell: return "Bell"
        }
    }

    /// CAF file name in the app and NSE bundles. `nil` for the system default critical sound.
    var fileName: String? {
        switch self {
        case .default: return nil
        default: return "ntfy-\(rawValue).caf"
        }
    }

    /// Maps a stored identifier to a known tone. Unknown or empty values become `.default`.
    static func resolved(from identifier: String?) -> CriticalAlertSound {
        guard let identifier, !identifier.isEmpty, let sound = CriticalAlertSound(rawValue: identifier) else {
            return .default
        }
        return sound
    }

    func fileURL(in bundle: Bundle = .main) -> URL? {
        guard let fileName else { return nil }
        let resource = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        return bundle.url(forResource: resource, withExtension: ext)
    }

    /// Public `UserNotifications` critical-sound API only. Missing files fall back to the system default.
    func notificationSound(in bundle: Bundle = .main) -> UNNotificationSound {
        notificationSound { fileName in
            let resource = (fileName as NSString).deletingPathExtension
            let ext = (fileName as NSString).pathExtension
            return bundle.url(forResource: resource, withExtension: ext) != nil
        }
    }

    func notificationSound(fileExists: (String) -> Bool) -> UNNotificationSound {
        guard let fileName else {
            return .defaultCritical
        }
        guard fileExists(fileName) else {
            return .defaultCritical
        }
        return UNNotificationSound.criticalSoundNamed(UNNotificationSoundName(rawValue: fileName))
    }
}
