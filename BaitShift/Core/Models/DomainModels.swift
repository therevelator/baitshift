import Foundation
import CoreLocation

// MARK: - Fishing Session

struct FishingSession: Identifiable, Codable {
    var id: UUID = UUID()
    var startTime: Date
    var endTime: Date?
    var targetSpecies: FishSpecies
    var waterType: WaterType
    var fishingStyle: FishingStyle
    var locationName: String?
    var latitude: Double
    var longitude: Double
    var notes: String?
    var totalCatches: Int = 0
    var totalBites: Int = 0
    var catches: [CatchEntry] = []
    var weatherInputs: [WeatherInput] = []
    var pressureReadings: [PressureReading] = []

    var duration: TimeInterval? {
        guard let end = endTime else { return nil }
        return end.timeIntervalSince(startTime)
    }

    var isActive: Bool { endTime == nil }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var lastWeatherInput: WeatherInput? {
        weatherInputs.sorted { $0.timestamp > $1.timestamp }.first
    }
}

// MARK: - Catch Entry

struct CatchEntry: Identifiable, Codable {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var species: FishSpecies
    var lureUsed: String?
    var lureType: LureType?
    var lureColor: String?
    var lureSize: String?
    var weightKg: Double?
    var lengthCm: Double?
    var photoData: Data?
    var sessionId: UUID
    var pressure: Double?
    var pressureTrend: PressureTrend?
    var waterType: WaterType?
    var cloudiness: Int?
    var windStrength: Int?
    var waterClarity: WaterClarity?
    var waterTemp: Double?
    var notes: String?
    var isPublic: Bool = false
    var latitude: Double?
    var longitude: Double?
    var locationName: String?

    /// Coordinate of the exact spot where this fish was caught, if recorded.
    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var hasLocation: Bool { latitude != nil && longitude != nil }

    var formattedWeight: String? {
        guard let w = weightKg else { return nil }
        return String(format: "%.2f kg", w)
    }

    var formattedLength: String? {
        guard let l = lengthCm else { return nil }
        return String(format: "%.1f cm", l)
    }
}

// MARK: - Pressure Reading

struct PressureReading: Identifiable, Codable {
    var id: UUID = UUID()
    var timestamp: Date
    var pressure: Double  // in hPa
    var sessionId: UUID?

    static let standardPressure: Double = 1013.25
}

// MARK: - Weather Input (Manual offline entry)

struct WeatherInput: Identifiable, Codable {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var cloudiness: Int       // 0–100 %
    var windStrength: Int     // Beaufort 0–12
    var waterClarity: WaterClarity
    var waterTemp: Double?    // Celsius
    var recentRain: Bool
    var waterLevel: WaterLevel
    var sessionId: UUID?

    enum WaterLevel: String, CaseIterable, Codable {
        case low    = "low"
        case normal = "normal"
        case high   = "high"
        case flood  = "flood"

        var localizedKey: String { "water.level.\(rawValue)" }
    }
}

// MARK: - Favorite Spot

struct FavoriteSpot: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var latitude: Double
    var longitude: Double
    var waterType: WaterType
    var notes: String?
    var lastVisited: Date?
    var catchCount: Int = 0

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

// MARK: - Recommendation

struct Recommendation: Identifiable, Codable {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var category: RecommendationCategory
    var titleKey: String
    var actionKey: String
    var reasonKey: String
    var triggeredBy: [TriggerFactor]
    var priority: RecommendationPriority
    var expectedFishBehavior: String?

    enum RecommendationPriority: Int, Codable, Comparable {
        case low     = 1
        case medium  = 2
        case high    = 3
        case urgent  = 4

        static func < (lhs: RecommendationPriority, rhs: RecommendationPriority) -> Bool {
            lhs.rawValue < rhs.rawValue
        }

        var localizedKey: String {
            switch self {
            case .low:    return "priority.low"
            case .medium: return "priority.medium"
            case .high:   return "priority.high"
            case .urgent: return "priority.urgent"
            }
        }
    }
}

// MARK: - Trigger Factor (explains why recommendation was made)

struct TriggerFactor: Codable {
    var type: TriggerType
    var value: String
    var explanationKey: String

    enum TriggerType: String, Codable {
        case pressureTrend     = "pressure_trend"
        case pressureAbsolute  = "pressure_absolute"
        case timeOfDay         = "time_of_day"
        case season            = "season"
        case lightCondition    = "light_condition"
        case noActivity        = "no_activity"
        case waterClarity      = "water_clarity"
        case waterTemp         = "water_temp"
        case wind              = "wind"
        case cloudiness        = "cloudiness"
        case userHistory       = "user_history"
    }
}

// MARK: - Pressure Alert

struct PressureAlert: Identifiable {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var trend: PressureTrend
    var changeRate: Double   // hPa/hour
    var window: PressureWindow
    var messageKey: String
    var isUrgent: Bool

    enum PressureWindow: Int {
        case thirtyMin = 30
        case oneHour   = 60
        case threeHour = 180
        case sixHour   = 360
    }
}

// MARK: - Lure Analysis Result (Vision)

struct LureAnalysisResult: Identifiable {
    var id: UUID = UUID()
    var timestamp: Date = Date()
    var detectedLureType: LureType?
    var estimatedColors: [String]
    var estimatedSize: LureSize
    var flashiness: Flashiness
    var presentation: LurePresentation
    var recommendations: [Recommendation]

    enum LureSize: String {
        case micro  = "micro"   // < 3cm
        case small  = "small"   // 3–6cm
        case medium = "medium"  // 6–10cm
        case large  = "large"   // 10–15cm
        case xl     = "xl"      // > 15cm
    }

    enum Flashiness: String {
        case matte    = "matte"
        case moderate = "moderate"
        case flashy   = "flashy"
    }

    enum LurePresentation: String {
        case natural    = "natural"
        case aggressive = "aggressive"
    }
}

// MARK: - Session Context (used by recommendation engine)

struct SessionContext {
    var targetSpecies: FishSpecies
    var waterType: WaterType
    var fishingStyle: FishingStyle
    var pressureTrend: PressureTrend
    var currentPressure: Double?
    var timeOfDay: TimeOfDay
    var season: Season
    var lightCondition: LightCondition
    var minutesSinceLastActivity: Int
    var weatherInput: WeatherInput?
    var recentCatches: [CatchEntry]
    var sessionDurationMinutes: Int
}
