import SwiftUI

// MARK: - Pressure Chart View

struct PressureChartView: View {
    let readings: [PressureReading]
    var showTrendLine: Bool = true
    var height: CGFloat = 80

    private var minPressure: Double {
        (readings.map(\.pressure).min() ?? 1010) - 2
    }

    private var maxPressure: Double {
        (readings.map(\.pressure).max() ?? 1015) + 2
    }

    private var pressureRange: Double {
        maxPressure - minPressure
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                gradientArea(width: geo.size.width, height: height)
                lineLayer(width: geo.size.width, height: height)
                axisLabels(width: geo.size.width, height: height)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm))
    }

    // MARK: - Gradient Fill

    private func gradientArea(width: CGFloat, height: CGFloat) -> some View {
        let points = chartPoints(width: width, height: height)
        guard points.count >= 2 else { return AnyView(Color.clear) }

        var gradientPath = Path()
        gradientPath.move(to: CGPoint(x: points[0].x, y: height))
        gradientPath.addLine(to: points[0])
        for pt in points.dropFirst() {
            gradientPath.addLine(to: pt)
        }
        gradientPath.addLine(to: CGPoint(x: points.last!.x, y: height))
        gradientPath.closeSubpath()

        return AnyView(
            gradientPath.fill(
                LinearGradient(
                    gradient: Gradient(colors: [trendColor().opacity(0.3), Color.clear]),
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        )
    }

    // MARK: - Line Layer

    private func lineLayer(width: CGFloat, height: CGFloat) -> some View {
        let points = chartPoints(width: width, height: height)
        guard points.count >= 2 else { return AnyView(Color.clear) }

        var linePath = Path()
        linePath.move(to: points[0])
        for pt in points.dropFirst() {
            linePath.addLine(to: pt)
        }

        return AnyView(
            linePath.stroke(trendColor(), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        )
    }

    // MARK: - Axis Labels

    private func axisLabels(width: CGFloat, height: CGFloat) -> some View {
        let lastPressure = readings.last?.pressure
        return Group {
            if let p = lastPressure {
                HStack {
                    Spacer()
                    Text(p.formattedPressure)
                        .font(AppTheme.Typography.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .padding(.trailing, 4)
                        .padding(.bottom, 2)
                }
            }
        }
    }

    // MARK: - Helpers

    private func chartPoints(width: CGFloat, height: CGFloat) -> [CGPoint] {
        guard readings.count >= 2, pressureRange > 0 else { return [] }
        let sorted = readings.sorted { $0.timestamp < $1.timestamp }
        let step = width / CGFloat(max(sorted.count - 1, 1))

        return sorted.enumerated().map { idx, reading in
            let x = CGFloat(idx) * step
            let normalized = (reading.pressure - minPressure) / pressureRange
            let y = height - CGFloat(normalized) * height * 0.85
            return CGPoint(x: x, y: y)
        }
    }

    private func trendColor() -> Color {
        guard readings.count >= 2,
              let first = readings.first?.pressure,
              let last = readings.last?.pressure else { return AppTheme.Colors.accent }
        let delta = last - first
        if delta > 1 { return AppTheme.Colors.pressureRise }
        if delta < -1 { return AppTheme.Colors.pressureDrop }
        return AppTheme.Colors.pressureStable
    }
}

// MARK: - Compact Pressure Indicator

struct PressureIndicatorView: View {
    let pressure: Double?
    let trend: PressureTrend
    let changeRate: Double?

    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(trend.color.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: trend.iconName)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(trend.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                if let p = pressure {
                    Text(p.formattedPressure)
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
                HStack(spacing: 4) {
                    if let rate = changeRate {
                        Text(rate.formattedChangeRate)
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(trend.color)
                    }
                    Text(LocalizedStringKey(trend.localizedKey))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
        }
        .padding(AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.CornerRadius.md)
    }
}

// MARK: - Pressure Alert Banner

struct PressureAlertBanner: View {
    let alert: PressureAlert
    var onDismiss: (() -> Void)?

    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "barometer")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(alert.isUrgent ? AppTheme.Colors.alert : AppTheme.Colors.alertLight)

            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(alert.messageKey))
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(alert.changeRate.formattedChangeRate)
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()

            if let dismiss = onDismiss {
                Button(action: dismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(
            (alert.isUrgent ? AppTheme.Colors.alert : AppTheme.Colors.alertLight).opacity(0.12)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                .stroke(
                    (alert.isUrgent ? AppTheme.Colors.alert : AppTheme.Colors.alertLight).opacity(0.4),
                    lineWidth: 1
                )
        )
        .cornerRadius(AppTheme.CornerRadius.md)
    }
}
