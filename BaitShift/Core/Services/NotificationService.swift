import Foundation
import Combine
import UserNotifications
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Notification Service
// Real local notifications that fire even when the phone is locked or the app is
// closed. No-bite alerts are SCHEDULED ahead of time (guaranteed delivery while
// locked); pressure alerts are delivered immediately while monitoring is running.

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    enum AuthState: Equatable { case unknown, authorized, denied, notRequested }
    @Published var authState: AuthState = .unknown

    private let center = UNUserNotificationCenter.current()
    private var scheduledNoBiteIDs: [String] = []

    private enum ID {
        static let noBitePrefix = "nobite."
        static func noBite(_ minutes: Int) -> String { "\(noBitePrefix)\(minutes)" }
        static let pressurePrefix = "pressure."
    }

    // Settings read straight from UserDefaults so this service stays decoupled.
    private var noBiteEnabled: Bool { UserDefaults.standard.object(forKey: "noBiteAlert") as? Bool ?? true }
    private var pressureEnabled: Bool { UserDefaults.standard.object(forKey: "pressureAlert") as? Bool ?? true }
    private var thresholdMinutes: Int { UserDefaults.standard.object(forKey: "noBiteThreshold") as? Int ?? 30 }
    private var language: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "appLanguage") ?? "ro") ?? .romanian
    }

    private init() {}

    // MARK: - Authorization

    func refreshAuthState() {
        center.getNotificationSettings { settings in
            Task { @MainActor in
                switch settings.authorizationStatus {
                case .authorized, .provisional, .ephemeral: self.authState = .authorized
                case .denied:        self.authState = .denied
                case .notDetermined: self.authState = .notRequested
                @unknown default:    self.authState = .unknown
                }
            }
        }
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            authState = granted ? .authorized : .denied
            return granted
        } catch {
            authState = .denied
            return false
        }
    }

    /// Requests permission the first time only; safe to call on every session start.
    func requestAuthorizationIfNeeded() async {
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            await requestAuthorization()
        } else {
            refreshAuthState()
        }
    }

    func openSystemSettings() {
        #if canImport(UIKit)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }

    // MARK: - No-bite alerts (scheduled — fire while locked)

    /// (Re)schedules no-bite notifications relative to now, at 1×, 2× and 3× the
    /// configured threshold. Call whenever activity resets the timer.
    func rescheduleNoBiteAlerts() {
        cancelNoBiteAlerts()
        guard noBiteEnabled else { return }
        let t = thresholdMinutes
        let ro = language == .romanian
        var ids: [String] = []
        for minutes in [t, t * 2, t * 3] where minutes > 0 {
            let content = UNMutableNotificationContent()
            content.title = ro ? "Fără activitate 🎣" : "No activity 🎣"
            content.body = String(
                format: ro ? "%d min fără mușcătură. Schimbă nada, culoarea sau mută-te."
                           : "%d min without a bite. Change lure, colour, or move spot.",
                minutes
            )
            content.sound = .default
            content.interruptionLevel = .timeSensitive
            let id = ID.noBite(minutes)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Double(minutes) * 60, repeats: false)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            ids.append(id)
        }
        scheduledNoBiteIDs = ids
    }

    func cancelNoBiteAlerts() {
        // Remove the ones we tracked, plus a superset covering any threshold a prior
        // run may have scheduled (survives app relaunch losing in-memory state).
        var ids = Set(scheduledNoBiteIDs)
        for minutes in stride(from: 15, through: 360, by: 15) { ids.insert(ID.noBite(minutes)) }
        center.removePendingNotificationRequests(withIdentifiers: Array(ids))
        scheduledNoBiteIDs = []
    }

    // MARK: - Pressure alerts (immediate)

    /// Delivers a pressure-change notification now. Fires on the lock screen as long
    /// as the app is running (foreground or kept alive in the background).
    func firePressureAlert(_ alert: PressureAlert) {
        guard pressureEnabled else { return }
        let ro = language == .romanian
        let content = UNMutableNotificationContent()
        content.title = ro ? "Schimbare de presiune" : "Pressure change"
        content.body = alert.messageKey.localized(language: language)
        content.sound = .default
        content.interruptionLevel = alert.isUrgent ? .timeSensitive : .active
        center.add(UNNotificationRequest(
            identifier: ID.pressurePrefix + UUID().uuidString,
            content: content,
            trigger: nil   // nil trigger = deliver immediately
        ))
    }

    // MARK: - Teardown

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }
}
