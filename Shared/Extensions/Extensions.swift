import Foundation
import SwiftUI

// MARK: - Date Extensions

extension Date {
    func formatted(style: DateFormatter.Style) -> String {
        let fmt = DateFormatter()
        fmt.dateStyle = style
        fmt.timeStyle = .none
        return fmt.string(from: self)
    }

    func formattedTime() -> String {
        let fmt = DateFormatter()
        fmt.dateStyle = .none
        fmt.timeStyle = .short
        return fmt.string(from: self)
    }

    func formattedDateTime() -> String {
        let fmt = DateFormatter()
        fmt.dateStyle = .medium
        fmt.timeStyle = .short
        return fmt.string(from: self)
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(self)
    }

    var daysAgo: Int {
        Calendar.current.dateComponents([.day], from: self, to: Date()).day ?? 0
    }
}

// MARK: - TimeInterval Extensions

extension TimeInterval {
    var formattedDuration: String {
        let hours = Int(self) / 3600
        let minutes = (Int(self) % 3600) / 60
        let seconds = Int(self) % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var formattedShort: String {
        let hours = Int(self) / 3600
        let minutes = (Int(self) % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}

// MARK: - Double Extensions

extension Double {
    var formattedPressure: String {
        String(format: "%.1f hPa", self)
    }

    var formattedTemp: String {
        String(format: "%.1f°C", self)
    }

    var formattedChangeRate: String {
        let sign = self >= 0 ? "+" : ""
        return String(format: "%@%.2f hPa/h", sign, self)
    }
}

// MARK: - String Localization Helper

extension String {
    func localized(language: AppLanguage? = nil) -> String {
        if let lang = language {
            let path = Bundle.main.path(forResource: lang.rawValue, ofType: "lproj")
            let bundle = path.flatMap { Bundle(path: $0) } ?? Bundle.main
            return NSLocalizedString(self, bundle: bundle, comment: "")
        }
        return NSLocalizedString(self, comment: "")
    }
}

// MARK: - View Extensions

extension View {
    func glowEffect(color: Color, radius: CGFloat = 8) -> some View {
        self.shadow(color: color.opacity(0.5), radius: radius)
    }

    func pressureGlow(trend: PressureTrend) -> some View {
        self.glowEffect(color: trend.color, radius: 6)
    }
}

// MARK: - FishSpecies Display

extension FishSpecies {
    var emoji: String {
        switch self {
        case .trout:   return "🐟"
        case .pike:    return "🐠"
        case .perch:   return "🐡"
        case .carp:    return "🫧"
        case .bream:   return "🐟"
        case .catfish: return "🦈"
        case .chub:    return "🐟"
        case .asp:     return "🐠"
        case .zander:  return "🐡"
        case .barbel:  return "🐟"
        case .other:   return "🎣"
        }
    }
}

// MARK: - WaterType Display

extension WaterType {
    var iconName: String {
        switch self {
        case .lake:      return "drop.fill"
        case .reservoir: return "water.waves"
        case .river:     return "waveform.path"
        case .stream:    return "waveform"
        case .canal:     return "arrow.left.and.right"
        case .delta:     return "arrow.triangle.2.circlepath"
        }
    }
}

// MARK: - Beaufort Wind Scale

extension Int {
    var beaufortDescription: String {
        switch self {
        case 0: return "calm"
        case 1...2: return "light_breeze"
        case 3...4: return "moderate_breeze"
        case 5...6: return "strong_breeze"
        case 7...9: return "gale"
        default: return "storm"
        }
    }
}

// MARK: - Safe Collection Subscript

extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Conditional Modifier

extension View {
    @ViewBuilder
    func `if`<Transform: View>(_ condition: Bool, transform: (Self) -> Transform) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}
