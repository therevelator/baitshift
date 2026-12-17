import Foundation
import SwiftUI
import CoreLocation

// MARK: - Coordinate Extensions

enum MapProvider: String, CaseIterable, Identifiable {
    case apple
    case google
    case waze

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .apple:  return "Apple Maps"
        case .google: return "Google Maps"
        case .waze:   return "Waze"
        }
    }

    var iconName: String {
        switch self {
        case .apple:  return "map.fill"
        case .google: return "mappin.and.ellipse"
        case .waze:   return "car.fill"
        }
    }
}

extension CLLocationCoordinate2D {
    /// Human-readable degrees, e.g. "45.9432, 24.9668".
    var formattedCoordinate: String {
        String(format: "%.4f, %.4f", latitude, longitude)
    }

    /// Universal https links — open the app if installed, otherwise the web version.
    /// No `LSApplicationQueriesSchemes` needed.
    func url(for provider: MapProvider, label: String? = nil) -> URL? {
        let q = (label ?? "").addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        switch provider {
        case .apple:
            return URL(string: "http://maps.apple.com/?ll=\(latitude),\(longitude)&q=\(q.isEmpty ? "Spot" : q)")
        case .google:
            return URL(string: "https://www.google.com/maps/search/?api=1&query=\(latitude),\(longitude)")
        case .waze:
            return URL(string: "https://waze.com/ul?ll=\(latitude),\(longitude)&navigate=yes")
        }
    }

    func open(with provider: MapProvider, label: String? = nil) {
        guard let url = url(for: provider, label: label) else { return }
        #if canImport(UIKit)
        UIApplication.shared.open(url)
        #endif
    }
}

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
            if let path = Bundle.main.path(forResource: lang.rawValue, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return NSLocalizedString(self, bundle: bundle, comment: "")
            }
        }
        return NSLocalizedString(self, comment: "")
    }
}

/// Helper to get localized bundle for a specific language
extension Bundle {
    static func localizedBundle(for language: AppLanguage) -> Bundle {
        if let path = Bundle.main.path(forResource: language.rawValue, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return Bundle.main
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
