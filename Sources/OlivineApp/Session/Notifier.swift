import AppKit
import OlivineCore
import UserNotifications

/// Schedules the one notification each stage needs, at its exact end time, so it arrives
/// even if the Mac was asleep. Uses the Active interruption level: never Time Sensitive.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private(set) var isAuthorized = false
    private static let requestID = "olivine.stage-end"

    /// Notifications need a bundle; `swift run` builds skip them.
    private var center: UNUserNotificationCenter? {
        Bundle.main.bundleURL.pathExtension == "app" ? .current() : nil
    }

    func configure() {
        guard let center else { return }
        center.delegate = self
        center.getNotificationSettings { settings in
            let authorized = settings.authorizationStatus == .authorized
            Task { @MainActor in self.isAuthorized = authorized }
        }
    }

    func requestAuthorization() async {
        guard let center, !isAuthorized else { return }
        isAuthorized = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func reschedule(for state: TimerState, chimes: Bool) {
        guard let center else { return }
        center.removePendingNotificationRequests(withIdentifiers: [Self.requestID])
        guard let end = state.stageEnd, end.timeIntervalSinceNow > 1 else { return }

        let content = UNMutableNotificationContent()
        switch state.stage {
        case .focus where state.mode == .strict:
            content.title = "Time for a break"
            content.body = "Block complete. Your earned break is starting."
        case .rest:
            content.title = "Break’s over"
            content.body = "Ready when you are."
        default:
            // Flow mode never interrupts at the planned end; the face shifts quietly instead.
            return
        }
        content.interruptionLevel = .active
        content.sound = chimes ? .default : nil
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: end.timeIntervalSinceNow, repeats: false)
        center.add(UNNotificationRequest(identifier: Self.requestID, content: content, trigger: trigger), withCompletionHandler: nil)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

@MainActor
enum Chime {
    /// A barely-there tick at the planned end in flow mode.
    static func horizon() {
        play("Tink", volume: 0.3)
    }

    /// Used only when notifications are off, so the end of a break is still audible.
    static func breakOver() {
        play("Glass", volume: 0.6)
    }

    private static func play(_ name: String, volume: Float) {
        guard let sound = NSSound(named: NSSound.Name(name)) else { return }
        sound.volume = volume
        sound.play()
    }
}
