import Foundation
import Testing
import UserNotifications
@testable import ntfy

struct CriticalAlertSoundTests {
    @Test func defaultIdentifierResolvesToSystemDefault() {
        #expect(CriticalAlertSound.resolved(from: nil) == .default)
        #expect(CriticalAlertSound.resolved(from: "") == .default)
        #expect(CriticalAlertSound.resolved(from: "default") == .default)
        #expect(CriticalAlertSound.default.notificationSound() == .defaultCritical)
    }

    @Test(arguments: CriticalAlertSound.allCases.filter { $0 != .default })
    func bundledToneUsesCriticalSoundNamedWhenFileExists(sound: CriticalAlertSound) throws {
        let fileName = try #require(sound.fileName)
        #expect(sound.fileURL() != nil)
        let resolved = sound.notificationSound(fileExists: { $0 == fileName })
        #expect(resolved == UNNotificationSound.criticalSoundNamed(UNNotificationSoundName(rawValue: fileName)))
    }

    @Test func unknownIdentifierFallsBackToDefault() {
        #expect(CriticalAlertSound.resolved(from: "not-a-tone") == .default)
        #expect(CriticalAlertSound.resolved(from: "not-a-tone").notificationSound() == .defaultCritical)
    }

    @Test func missingSoundFileFallsBackToDefaultCritical() {
        #expect(CriticalAlertSound.chime.notificationSound(fileExists: { _ in false }) == .defaultCritical)
    }

    @Test func bundledToneFilesArePresentAndShort() throws {
        for sound in CriticalAlertSound.allCases where sound != .default {
            let url = try #require(sound.fileURL())
            let values = try url.resourceValues(forKeys: [.fileSizeKey])
            #expect((values.fileSize ?? 0) > 0)
            #expect(url.pathExtension == "caf")
        }
    }
}
