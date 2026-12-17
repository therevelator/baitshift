import Foundation
import Foundation
import Combine

// MARK: - Session Service
// Central service managing the active fishing session lifecycle.

final class SessionService: ObservableObject {
    @Published var isSessionActive: Bool = false
    @Published var activeSession: FishingSession?
    @Published var sessionDuration: TimeInterval = 0
    @Published var minutesSinceLastActivity: Int = 0
    @Published var currentRecommendations: [LocalizedRecommendation] = []
    @Published var activityLog: [ActivityLogEntry] = []
    @Published var noBiteAlertFired30: Bool = false
    @Published var noBiteAlertFired60: Bool = false
    @Published var noBiteAlertFired120: Bool = false

    private var sessionTimer: Timer?
    private var lastActivityDate: Date?
    private var cancellables = Set<AnyCancellable>()

    private let persistence = PersistenceController.shared
    let engine = RecommendationEngine()

    // MARK: - Session Lifecycle

    func startSession(
        species: FishSpecies,
        waterType: WaterType,
        style: FishingStyle,
        location: (lat: Double, lon: Double, name: String?),
        language: AppLanguage
    ) {
        let session = FishingSession(
            startTime: Date(),
            targetSpecies: species,
            waterType: waterType,
            fishingStyle: style,
            locationName: location.name,
            latitude: location.lat,
            longitude: location.lon
        )
        activeSession = session
        isSessionActive = true
        sessionDuration = 0
        lastActivityDate = Date()
        activityLog = []
        noBiteAlertFired30 = false
        noBiteAlertFired60 = false
        noBiteAlertFired120 = false

        persistence.saveFishingSession(session)
        logActivity(.sessionStarted, detail: nil)

        // Real notifications: ask once, then schedule no-bite alerts (fire while locked).
        Task { await NotificationService.shared.requestAuthorizationIfNeeded() }
        NotificationService.shared.rescheduleNoBiteAlerts()

        startTimer()
    }

    func endSession() {
        guard var session = activeSession else { return }
        session.endTime = Date()
        activeSession = session
        persistence.updateFishingSession(session)
        stopTimer()
        isSessionActive = false
        logActivity(.sessionEnded, detail: nil)

        NotificationService.shared.cancelNoBiteAlerts()
    }

    // MARK: - Activity Reporting

    func reportBite(language: AppLanguage) {
        guard var session = activeSession else { return }
        session.totalBites += 1
        activeSession = session
        lastActivityDate = Date()
        minutesSinceLastActivity = 0
        resetNoBiteAlerts()
        NotificationService.shared.rescheduleNoBiteAlerts()
        logActivity(.bite, detail: nil)
        persistence.updateFishingSession(session)
    }

    func reportCatch(entry: CatchEntry, language: AppLanguage) {
        guard var session = activeSession else { return }
        session.totalCatches += 1
        session.catches.append(entry)
        activeSession = session
        lastActivityDate = Date()
        minutesSinceLastActivity = 0
        resetNoBiteAlerts()
        NotificationService.shared.rescheduleNoBiteAlerts()
        logActivity(.catch, detail: entry.species.localizedKey)
        persistence.saveCatchEntry(entry)
        persistence.updateFishingSession(session)
    }

    func reportNoActivity() {
        logActivity(.noActivity, detail: nil)
    }

    func updateWeatherInput(_ input: WeatherInput) {
        guard var session = activeSession else { return }
        session.weatherInputs.append(input)
        activeSession = session
        logActivity(.weatherUpdated, detail: nil)
    }

    // MARK: - Recommendation Updates

    func refreshRecommendations(pressureMonitor: PressureMonitor, language: AppLanguage) {
        guard let session = activeSession else { return }
        let context = ContextBuilder.build(
            from: session,
            pressureMonitor: pressureMonitor,
            lastActivityDate: lastActivityDate
        )
        currentRecommendations = engine.evaluateWithHistory(context: context, language: language)
    }

    // MARK: - Timer

    private func startTimer() {
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            if let start = self.activeSession?.startTime {
                self.sessionDuration = Date().timeIntervalSince(start)
            }
            if let last = self.lastActivityDate {
                self.minutesSinceLastActivity = Int(Date().timeIntervalSince(last) / 60)
            }
            self.checkNoBiteAlerts()
        }
    }

    private func stopTimer() {
        sessionTimer?.invalidate()
        sessionTimer = nil
    }

    private func checkNoBiteAlerts() {
        if minutesSinceLastActivity >= 30 && !noBiteAlertFired30 {
            noBiteAlertFired30 = true
            logActivity(.recommendation, detail: "rec.30min_no_activity")
        }
        if minutesSinceLastActivity >= 60 && !noBiteAlertFired60 {
            noBiteAlertFired60 = true
            logActivity(.recommendation, detail: "rec.1hr_no_activity")
        }
        if minutesSinceLastActivity >= 120 && !noBiteAlertFired120 {
            noBiteAlertFired120 = true
            logActivity(.recommendation, detail: "rec.2hr_no_activity")
        }
    }

    private func resetNoBiteAlerts() {
        noBiteAlertFired30 = false
        noBiteAlertFired60 = false
        noBiteAlertFired120 = false
    }

    // MARK: - Activity Log

    private func logActivity(_ type: ActivityType, detail: String?) {
        let entry = ActivityLogEntry(id: UUID(), timestamp: Date(), type: type, detail: detail)
        activityLog.insert(entry, at: 0)
    }
}

// MARK: - Activity Log Entry

struct ActivityLogEntry: Identifiable {
    var id: UUID
    var timestamp: Date
    var type: ActivityType
    var detail: String?
}

enum ActivityType: String {
    case sessionStarted  = "session_started"
    case sessionEnded    = "session_ended"
    case bite            = "bite"
    case `catch`         = "catch"
    case noActivity      = "no_activity"
    case weatherUpdated  = "weather_updated"
    case recommendation  = "recommendation"
    case spotChanged     = "spot_changed"

    var iconName: String {
        switch self {
        case .sessionStarted:  return "play.fill"
        case .sessionEnded:    return "stop.fill"
        case .bite:            return "exclamationmark.circle.fill"
        case .catch:           return "fish.fill"
        case .noActivity:      return "minus.circle"
        case .weatherUpdated:  return "cloud.fill"
        case .recommendation:  return "lightbulb.fill"
        case .spotChanged:     return "mappin.circle.fill"
        }
    }

    var localizedKey: String { "activity.type.\(rawValue)" }
}

// MARK: - App Settings

final class AppSettings: ObservableObject {
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "appLanguage")
        }
    }

    @Published var noBiteAlertEnabled: Bool {
        didSet { UserDefaults.standard.set(noBiteAlertEnabled, forKey: "noBiteAlert") }
    }

    @Published var pressureAlertEnabled: Bool {
        didSet { UserDefaults.standard.set(pressureAlertEnabled, forKey: "pressureAlert") }
    }

    @Published var noBiteThresholdMinutes: Int {
        didSet { UserDefaults.standard.set(noBiteThresholdMinutes, forKey: "noBiteThreshold") }
    }

    init() {
        let savedLang = UserDefaults.standard.string(forKey: "appLanguage") ?? "ro"
        language = AppLanguage(rawValue: savedLang) ?? .romanian
        noBiteAlertEnabled = UserDefaults.standard.object(forKey: "noBiteAlert") as? Bool ?? true
        pressureAlertEnabled = UserDefaults.standard.object(forKey: "pressureAlert") as? Bool ?? true
        noBiteThresholdMinutes = UserDefaults.standard.object(forKey: "noBiteThreshold") as? Int ?? 30
    }

    var locale: Locale { language.locale }
}
