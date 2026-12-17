import Foundation

// MARK: - Pressure Trend Analyzer

/// Analyzes atmospheric pressure readings to determine fishing-relevant trends.
/// All logic is deterministic and offline.
struct PressureTrendAnalyzer {

    // MARK: - Trend Calculation

    /// Calculates the pressure trend over the last `window` minutes.
    func calculateTrend(from readings: [PressureReading], window: Int) -> PressureTrend {
        let cutoff = Date().addingTimeInterval(-Double(window) * 60)
        let recent = readings.filter { $0.timestamp >= cutoff }
        guard recent.count >= 3 else { return .unknown }

        guard let first = recent.first?.pressure,
              let last = recent.last?.pressure else { return .unknown }

        let durationHours = Double(window) / 60.0
        let changePerHour = (last - first) / max(durationHours, 0.1)

        return classifyTrend(changePerHour: changePerHour)
    }

    /// Classifies a hPa/hour rate into a PressureTrend.
    func classifyTrend(changePerHour: Double) -> PressureTrend {
        switch changePerHour {
        case ..<(-2.0):  return .rapidDrop
        case -2.0..<(-0.5): return .drop
        case -0.5...0.5: return .stable
        case 0.5...2.0:  return .rise
        default:         return .rapidRise
        }
    }

    // MARK: - Multi-Window Analysis

    struct TrendAnalysis {
        let trend30min: PressureTrend
        let trend1hour: PressureTrend
        let trend3hour: PressureTrend
        let trend6hour: PressureTrend
        let overallTrend: PressureTrend
        let changeRate30min: Double?   // hPa/hour
        let changeRate1hour: Double?
        let absolutePressure: Double?
        let pressureCategory: PressureCategory
    }

    enum PressureCategory {
        case veryLow    // < 990 hPa
        case low        // 990–1005
        case normal     // 1005–1020
        case high       // 1020–1035
        case veryHigh   // > 1035

        var localizedKey: String {
            switch self {
            case .veryLow:  return "pressure.cat.very_low"
            case .low:      return "pressure.cat.low"
            case .normal:   return "pressure.cat.normal"
            case .high:     return "pressure.cat.high"
            case .veryHigh: return "pressure.cat.very_high"
            }
        }

        var fishingImplication: String {
            switch self {
            case .veryLow:  return "pressure.impl.very_low"
            case .low:      return "pressure.impl.low"
            case .normal:   return "pressure.impl.normal"
            case .high:     return "pressure.impl.high"
            case .veryHigh: return "pressure.impl.very_high"
            }
        }
    }

    func fullAnalysis(from readings: [PressureReading]) -> TrendAnalysis {
        let trend30  = calculateTrend(from: readings, window: 30)
        let trend60  = calculateTrend(from: readings, window: 60)
        let trend180 = calculateTrend(from: readings, window: 180)
        let trend360 = calculateTrend(from: readings, window: 360)

        let overall = dominantTrend([trend30, trend60, trend180, trend360])
        let lastPressure = readings.last?.pressure

        let pressureCategory: PressureCategory
        if let p = lastPressure {
            switch p {
            case ..<990:    pressureCategory = .veryLow
            case 990..<1005: pressureCategory = .low
            case 1005..<1020: pressureCategory = .normal
            case 1020..<1035: pressureCategory = .high
            default:         pressureCategory = .veryHigh
            }
        } else {
            pressureCategory = .normal
        }

        return TrendAnalysis(
            trend30min: trend30,
            trend1hour: trend60,
            trend3hour: trend180,
            trend6hour: trend360,
            overallTrend: overall,
            changeRate30min: changeRate(from: readings, window: 30),
            changeRate1hour: changeRate(from: readings, window: 60),
            absolutePressure: lastPressure,
            pressureCategory: pressureCategory
        )
    }

    private func changeRate(from readings: [PressureReading], window: Int) -> Double? {
        let cutoff = Date().addingTimeInterval(-Double(window) * 60)
        let recent = readings.filter { $0.timestamp >= cutoff }
        guard recent.count >= 2,
              let first = recent.first?.pressure,
              let last = recent.last?.pressure else { return nil }
        let hours = Double(window) / 60.0
        return (last - first) / hours
    }

    private func dominantTrend(_ trends: [PressureTrend]) -> PressureTrend {
        let valid = trends.filter { $0 != .unknown }
        guard !valid.isEmpty else { return .unknown }

        var counts: [PressureTrend: Int] = [:]
        for t in valid { counts[t, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key ?? .stable
    }

    // MARK: - Alert Generation

    func generateAlerts(from readings: [PressureReading]) -> [PressureAlert] {
        var alerts: [PressureAlert] = []

        let windows: [(minutes: Int, window: PressureAlert.PressureWindow)] = [
            (30, .thirtyMin),
            (60, .oneHour),
            (180, .threeHour),
            (360, .sixHour)
        ]

        for (minutes, windowEnum) in windows {
            guard let rate = changeRate(from: readings, window: minutes) else { continue }
            let trend = classifyTrend(changePerHour: rate)
            guard trend != .stable && trend != .unknown else { continue }

            let messageKey: String
            let isUrgent: Bool

            switch trend {
            case .rapidDrop:
                messageKey = "alert.pressure.rapid_drop"
                isUrgent = true
            case .drop:
                messageKey = "alert.pressure.drop"
                isUrgent = false
            case .rise:
                messageKey = "alert.pressure.rise"
                isUrgent = false
            case .rapidRise:
                messageKey = "alert.pressure.rapid_rise"
                isUrgent = true
            default:
                continue
            }

            alerts.append(PressureAlert(
                timestamp: Date(),
                trend: trend,
                changeRate: rate,
                window: windowEnum,
                messageKey: messageKey,
                isUrgent: isUrgent
            ))
        }

        return alerts.sorted { $0.isUrgent && !$1.isUrgent }
    }
}
