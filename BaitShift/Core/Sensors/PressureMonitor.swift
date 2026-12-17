import Foundation
import CoreMotion
import Combine

// MARK: - Pressure Monitor

/// Reads atmospheric pressure from the iPhone barometer (CMAltimeter).
/// Stores a rolling history and publishes trend analysis.
final class PressureMonitor: ObservableObject {
    @Published var currentPressure: Double?         // hPa
    @Published var pressureTrend: PressureTrend = .unknown
    @Published var pressureHistory: [PressureReading] = []
    @Published var latestAlert: PressureAlert?
    @Published var isAvailable: Bool = false

    private let altimeter = CMAltimeter()
    private let queue = OperationQueue()
    private let maxHistoryCount = 720           // 6 hours at 30-second intervals
    private let readingInterval: TimeInterval = 30
    private var timer: Timer?
    private var sessionId: UUID?

    private let persistence = PersistenceController.shared
    private let trendAnalyzer = PressureTrendAnalyzer()

    init() {
        isAvailable = CMAltimeter.isRelativeAltitudeAvailable()
    }

    // MARK: - Start/Stop

    func startMonitoring(forSession id: UUID? = nil) {
        self.sessionId = id
        guard CMAltimeter.isRelativeAltitudeAvailable() else {
            isAvailable = false
            return
        }
        isAvailable = true

        altimeter.startRelativeAltitudeUpdates(to: queue) { [weak self] data, error in
            guard let self, let data, error == nil else { return }
            // CMAltimeter gives relative altitude; pressure is in kPa – convert to hPa
            let pressureHPa = data.pressure.doubleValue * 10.0
            DispatchQueue.main.async {
                self.recordReading(pressureHPa)
            }
        }

        timer = Timer.scheduledTimer(withTimeInterval: readingInterval, repeats: true) { [weak self] _ in
            self?.analyzeAndAlert()
        }
    }

    func stopMonitoring() {
        altimeter.stopRelativeAltitudeUpdates()
        timer?.invalidate()
        timer = nil
    }

    func attachToSession(_ id: UUID) {
        sessionId = id
    }

    // MARK: - Recording

    private func recordReading(_ pressure: Double) {
        let reading = PressureReading(
            id: UUID(),
            timestamp: Date(),
            pressure: pressure,
            sessionId: sessionId
        )
        currentPressure = pressure
        pressureHistory.append(reading)
        if pressureHistory.count > maxHistoryCount {
            pressureHistory.removeFirst()
        }

        persistence.savePressureReading(reading)

        let newTrend = trendAnalyzer.calculateTrend(from: pressureHistory, window: 60)
        if newTrend != pressureTrend {
            pressureTrend = newTrend
        }
    }

    // MARK: - Trend Analysis

    private func analyzeAndAlert() {
        let alerts = trendAnalyzer.generateAlerts(from: pressureHistory)
        if let topAlert = alerts.first {
            let isNewTrend = latestAlert == nil || latestAlert?.trend != topAlert.trend
            if isNewTrend {
                latestAlert = topAlert
                // Only push a real notification during an active session, and only
                // for a genuinely new trend, to avoid spamming the lock screen.
                if sessionId != nil {
                    NotificationService.shared.firePressureAlert(topAlert)
                }
            }
        }
    }

    // MARK: - History Queries

    func readings(inLastMinutes minutes: Int) -> [PressureReading] {
        let cutoff = Date().addingTimeInterval(-Double(minutes) * 60)
        return pressureHistory.filter { $0.timestamp >= cutoff }
    }

    func averagePressure(inLastMinutes minutes: Int) -> Double? {
        let readings = readings(inLastMinutes: minutes)
        guard !readings.isEmpty else { return nil }
        return readings.map(\.pressure).reduce(0, +) / Double(readings.count)
    }

    func pressureChange(overMinutes minutes: Int) -> Double? {
        let history = readings(inLastMinutes: minutes)
        guard history.count >= 2,
              let first = history.first?.pressure,
              let last = history.last?.pressure else { return nil }
        return last - first
    }

    func trend(overMinutes minutes: Int) -> PressureTrend {
        trendAnalyzer.calculateTrend(from: pressureHistory, window: minutes)
    }

    // MARK: - Load history from persistence

    func loadHistoryFromStorage(since date: Date) {
        let stored = persistence.fetchPressureReadings(since: date, sessionId: sessionId)
        pressureHistory = stored
        if let last = stored.last {
            currentPressure = last.pressure
        }
        pressureTrend = trendAnalyzer.calculateTrend(from: pressureHistory, window: 60)
    }
}
