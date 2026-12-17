import SwiftUI

// MARK: - App Theme
// Dark mode premium outdoor tool aesthetic.

enum AppTheme {

    enum Colors {
        static let background     = Color(hex: "#121212")
        static let surface        = Color(hex: "#1E1E1E")
        static let surfaceElevated = Color(hex: "#2A2A2A")
        static let accent          = Color(hex: "#4CAF50")     // Forest green
        static let accentDark      = Color(hex: "#2E7D32")
        static let accentLight     = Color(hex: "#81C784")
        static let water           = Color(hex: "#1565C0")     // Deep blue
        static let waterLight      = Color(hex: "#42A5F5")
        static let alert           = Color(hex: "#FF6D00")     // Orange alert
        static let alertLight      = Color(hex: "#FFB74D")
        static let danger          = Color(hex: "#D32F2F")
        static let success         = Color(hex: "#388E3C")
        static let textPrimary     = Color(hex: "#F5F5F5")
        static let textSecondary   = Color(hex: "#9E9E9E")
        static let textDisabled    = Color(hex: "#616161")
        static let border          = Color(hex: "#2C2C2C")
        static let pressureRise    = Color(hex: "#1565C0")
        static let pressureDrop    = Color(hex: "#E65100")
        static let pressureStable  = Color(hex: "#388E3C")
    }

    enum Typography {
        static let largeTitle   = Font.system(size: 32, weight: .bold, design: .rounded)
        static let title        = Font.system(size: 22, weight: .bold, design: .rounded)
        static let title2       = Font.system(size: 18, weight: .semibold, design: .rounded)
        static let headline     = Font.system(size: 16, weight: .semibold)
        static let body         = Font.system(size: 15, weight: .regular)
        static let callout      = Font.system(size: 14, weight: .medium)
        static let caption      = Font.system(size: 12, weight: .regular)
        static let caption2     = Font.system(size: 11, weight: .medium)
        static let monoLarge    = Font.system(size: 28, weight: .bold, design: .monospaced)
        static let mono         = Font.system(size: 14, weight: .regular, design: .monospaced)
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    enum CornerRadius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let pill: CGFloat = 100
    }

    enum Shadow {
        static let soft = Color.black.opacity(0.3)
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Card Style

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
            .shadow(color: AppTheme.Shadow.soft, radius: 4, x: 0, y: 2)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }

    func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .textCase(.uppercase)
                .tracking(1.2)
            Spacer()
        }
        .padding(.horizontal, AppTheme.Spacing.md)
        .padding(.top, AppTheme.Spacing.sm)
    }
}

// MARK: - Pressure Trend Color

extension PressureTrend {
    var color: Color {
        switch self {
        case .rapidDrop:  return AppTheme.Colors.alert
        case .drop:       return AppTheme.Colors.alertLight
        case .stable:     return AppTheme.Colors.pressureStable
        case .rise:       return AppTheme.Colors.waterLight
        case .rapidRise:  return AppTheme.Colors.water
        case .unknown:    return AppTheme.Colors.textSecondary
        }
    }

    var iconName: String {
        switch self {
        case .rapidDrop:  return "arrow.down.forward"
        case .drop:       return "arrow.down"
        case .stable:     return "minus"
        case .rise:       return "arrow.up"
        case .rapidRise:  return "arrow.up.forward"
        case .unknown:    return "questionmark"
        }
    }

    var implicationKey: String {
        switch self {
        case .rapidDrop:  return "pressure.implication.rapid_drop"
        case .drop:       return "pressure.implication.drop"
        case .stable:     return "pressure.implication.stable"
        case .rise:       return "pressure.implication.rise"
        case .rapidRise:  return "pressure.implication.rapid_rise"
        case .unknown:    return "pressure.implication.unknown"
        }
    }
}

// MARK: - Priority Color

extension Recommendation.RecommendationPriority {
    var color: Color {
        switch self {
        case .low:    return AppTheme.Colors.textSecondary
        case .medium: return AppTheme.Colors.accent
        case .high:   return AppTheme.Colors.alertLight
        case .urgent: return AppTheme.Colors.alert
        }
    }
}
