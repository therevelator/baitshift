import Foundation

// MARK: - Fishing Species

enum FishSpecies: String, CaseIterable, Codable {
    case trout      = "trout"
    case pike       = "pike"
    case perch      = "perch"
    case carp       = "carp"
    case bream      = "bream"
    case catfish    = "catfish"
    case chub       = "chub"
    case asp        = "asp"
    case zander     = "zander"
    case barbel     = "barbel"
    case other      = "other"

    var localizedKey: String { "species.\(rawValue)" }

    var predatory: Bool {
        switch self {
        case .trout, .pike, .perch, .asp, .zander, .catfish: return true
        default: return false
        }
    }
}

// MARK: - Water Types

enum WaterType: String, CaseIterable, Codable {
    case lake        = "lake"
    case reservoir   = "reservoir"
    case river       = "river"
    case stream      = "stream"
    case canal       = "canal"
    case delta       = "delta"

    var localizedKey: String { "water.\(rawValue)" }
}

// MARK: - Fishing Styles

enum FishingStyle: String, CaseIterable, Codable {
    case spinning    = "spinning"
    case feeder      = "feeder"
    case troutArea   = "trout_area"
    case carp        = "carp"
    case fly         = "fly"
    case jigging     = "jigging"
    case surfCasting = "surf_casting"
    case float       = "float"

    var localizedKey: String { "style.\(rawValue)" }
}

// MARK: - Lure Types

enum LureType: String, CaseIterable, Codable {
    case spoon       = "spoon"
    case spinner     = "spinner"
    case crankbait   = "crankbait"
    case softPlastic = "soft_plastic"
    case jerkbait    = "jerkbait"
    case popper      = "popper"
    case swimbait    = "swimbait"
    case jig         = "jig"
    case fly         = "fly"

    var localizedKey: String { "lure.\(rawValue)" }
}

// MARK: - Pressure Trend

enum PressureTrend: String, CaseIterable, Codable {
    case rapidDrop   = "rapid_drop"   // < -2 hPa/hour
    case drop        = "drop"         // -1 to -2 hPa/hour
    case stable      = "stable"       // -0.5 to +0.5 hPa/hour
    case rise        = "rise"         // +1 to +2 hPa/hour
    case rapidRise   = "rapid_rise"   // > +2 hPa/hour
    case unknown     = "unknown"

    var localizedKey: String { "pressure.trend.\(rawValue)" }

    var fishActivityImpact: FishActivityLevel {
        switch self {
        case .rapidDrop:  return .veryHigh    // Brief aggressive feeding window
        case .drop:       return .high         // Good feeding
        case .stable:     return .moderate     // Normal conditions
        case .rise:       return .low          // Fish slow down
        case .rapidRise:  return .veryLow      // Fish go deep, inactive
        case .unknown:    return .moderate
        }
    }

    var hPaPerHour: ClosedRange<Double> {
        switch self {
        case .rapidDrop:  return -10 ... -2.0
        case .drop:       return -2.0 ... -0.5
        case .stable:     return -0.5 ... 0.5
        case .rise:       return 0.5 ... 2.0
        case .rapidRise:  return 2.0 ... 10
        case .unknown:    return -10 ... 10
        }
    }
}

// MARK: - Fish Activity Level

enum FishActivityLevel: String, Codable {
    case veryHigh  = "very_high"
    case high      = "high"
    case moderate  = "moderate"
    case low       = "low"
    case veryLow   = "very_low"

    var localizedKey: String { "activity.\(rawValue)" }
    var sortOrder: Int {
        switch self {
        case .veryHigh: return 5
        case .high: return 4
        case .moderate: return 3
        case .low: return 2
        case .veryLow: return 1
        }
    }
}

// MARK: - Time of Day

enum TimeOfDay: String, CaseIterable {
    case dawn       = "dawn"       // 5-7
    case morning    = "morning"    // 7-10
    case midday     = "midday"     // 10-14
    case afternoon  = "afternoon"  // 14-18
    case evening    = "evening"    // 18-21
    case night      = "night"      // 21-5

    var localizedKey: String { "time.\(rawValue)" }

    static func current() -> TimeOfDay {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<7:   return .dawn
        case 7..<10:  return .morning
        case 10..<14: return .midday
        case 14..<18: return .afternoon
        case 18..<21: return .evening
        default:      return .night
        }
    }
}

// MARK: - Season

enum Season: String, CaseIterable {
    case spring = "spring"
    case summer = "summer"
    case autumn = "autumn"
    case winter = "winter"

    var localizedKey: String { "season.\(rawValue)" }

    static func current() -> Season {
        let month = Calendar.current.component(.month, from: Date())
        switch month {
        case 3...5:  return .spring
        case 6...8:  return .summer
        case 9...11: return .autumn
        default:     return .winter
        }
    }
}

// MARK: - Water Clarity

enum WaterClarity: String, CaseIterable, Codable {
    case clear  = "clear"
    case murky  = "murky"
    case turbid = "turbid"
    case colored = "colored"

    var localizedKey: String { "water.clarity.\(rawValue)" }

    var recommendedLureContrast: LureContrast {
        switch self {
        case .clear:   return .natural
        case .murky:   return .flashy
        case .turbid:  return .veryFlashy
        case .colored: return .contrast
        }
    }
}

// MARK: - Lure Contrast

enum LureContrast: String, Codable {
    case natural    = "natural"
    case flashy     = "flashy"
    case veryFlashy = "very_flashy"
    case contrast   = "contrast"

    var localizedKey: String { "lure.contrast.\(rawValue)" }
}

// MARK: - Recommendation Category

enum RecommendationCategory: String, CaseIterable, Codable {
    case lureChange    = "lure_change"
    case colorChange   = "color_change"
    case retrieveSpeed = "retrieve_speed"
    case depthChange   = "depth_change"
    case spotChange    = "spot_change"
    case rigChange     = "rig_change"
    case waitAndSee    = "wait_see"
    case pressureAlert = "pressure_alert"

    var iconName: String {
        switch self {
        case .lureChange:    return "arrow.triangle.2.circlepath"
        case .colorChange:   return "paintpalette.fill"
        case .retrieveSpeed: return "gauge.high"
        case .depthChange:   return "arrow.down.to.line"
        case .spotChange:    return "mappin.and.ellipse"
        case .rigChange:     return "wrench.and.screwdriver.fill"
        case .waitAndSee:    return "clock.fill"
        case .pressureAlert: return "barometer"
        }
    }

    var localizedKey: String { "rec.category.\(rawValue)" }
}

// MARK: - No Activity Duration

enum NoActivityDuration: Int {
    case thirtyMin = 30
    case oneHour   = 60
    case twoHours  = 120

    var localizedKey: String {
        switch self {
        case .thirtyMin: return "duration.30min"
        case .oneHour:   return "duration.1hr"
        case .twoHours:  return "duration.2hr"
        }
    }
}

// MARK: - Light Condition

enum LightCondition: String {
    case bright   = "bright"
    case moderate = "moderate"
    case dim      = "dim"
    case dark     = "dark"

    var localizedKey: String { "light.\(rawValue)" }

    static func estimate(timeOfDay: TimeOfDay, cloudiness: Int) -> LightCondition {
        let baseBrightness: Double
        switch timeOfDay {
        case .dawn:       baseBrightness = 0.3
        case .morning:    baseBrightness = 0.8
        case .midday:     baseBrightness = 1.0
        case .afternoon:  baseBrightness = 0.7
        case .evening:    baseBrightness = 0.4
        case .night:      baseBrightness = 0.0
        }
        let cloudFactor = 1.0 - (Double(cloudiness) / 100.0 * 0.6)
        let brightness = baseBrightness * cloudFactor

        switch brightness {
        case 0.8...:  return .bright
        case 0.5..<0.8: return .moderate
        case 0.2..<0.5: return .dim
        default:        return .dark
        }
    }
}

// MARK: - App Language

enum AppLanguage: String, CaseIterable, Codable {
    case romanian = "ro"
    case english  = "en"

    var displayName: String {
        switch self {
        case .romanian: return "Română"
        case .english:  return "English"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }
}
