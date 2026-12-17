import SwiftUI

// MARK: - Pressure Chart View

struct PressureChartView: View {
    let readings: [PressureReading]
    var showTrendLine: Bool = true
    var height: CGFloat = 80
    var showYAxis: Bool = false
    var showTimeAxis: Bool = false

    private var sorted: [PressureReading] {
        readings.sorted { $0.timestamp < $1.timestamp }
    }

    private var minPressure: Double {
        (sorted.map(\.pressure).min() ?? 1010) - 1
    }

    private var maxPressure: Double {
        (sorted.map(\.pressure).max() ?? 1015) + 1
    }

    private var pressureRange: Double {
        max(maxPressure - minPressure, 0.5)
    }

    private let yAxisWidth: CGFloat = 56

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let chartWidth = showYAxis ? geo.size.width - yAxisWidth : geo.size.width
                HStack(spacing: 0) {
                    if showYAxis {
                        yAxisLabels
                            .frame(width: yAxisWidth)
                    }
                    ZStack(alignment: .bottom) {
                        gridLines(width: chartWidth, height: height)
                        gradientArea(width: chartWidth, height: height)
                        lineLayer(width: chartWidth, height: height)
                        if !showYAxis {
                            inlineCurrentLabel(width: chartWidth, height: height)
                        }
                    }
                    .frame(width: chartWidth, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm))
                }
            }
            .frame(height: height)

            if showTimeAxis {
                timeAxisLabels
            }
        }
    }

    // MARK: - Y-Axis Labels

    private var yAxisLabels: some View {
        VStack(spacing: 0) {
            Text(maxPressure.formattedPressure)
                .font(AppTheme.Typography.caption2)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Spacer()
            let mid = (minPressure + maxPressure) / 2
            Text(mid.formattedPressure)
                .font(AppTheme.Typography.caption2)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Spacer()
            Text(minPressure.formattedPressure)
                .font(AppTheme.Typography.caption2)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.trailing, 4)
        .frame(height: height)
    }

    // MARK: - Time Axis Labels

    private var timeAxisLabels: some View {
        HStack {
            if let first = sorted.first {
                Text(first.timestamp.formattedTime())
                    .font(AppTheme.Typography.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            if sorted.count >= 3, let mid = sorted[safe: sorted.count / 2] {
                Text(mid.timestamp.formattedTime())
                    .font(AppTheme.Typography.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            if let last = sorted.last {
                Text(last.timestamp.formattedTime())
                    .font(AppTheme.Typography.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .padding(.horizontal, showYAxis ? yAxisWidth : 0)
    }

    // MARK: - Grid Lines

    private func gridLines(width: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { i in
                if i > 0 {
                    Rectangle()
                        .fill(AppTheme.Colors.border.opacity(0.5))
                        .frame(height: 1)
                }
                Spacer()
            }
        }
        .frame(width: width, height: height)
    }

    // MARK: - Gradient Fill

    private func gradientArea(width: CGFloat, height: CGFloat) -> some View {
        let points = chartPoints(width: width, height: height)
        guard points.count >= 2 else { return AnyView(Color.clear) }

        var path = Path()
        path.move(to: CGPoint(x: points[0].x, y: height))
        path.addLine(to: points[0])
        for pt in points.dropFirst() { path.addLine(to: pt) }
        path.addLine(to: CGPoint(x: points.last!.x, y: height))
        path.closeSubpath()

        return AnyView(
            path.fill(LinearGradient(
                gradient: Gradient(colors: [trendColor().opacity(0.25), Color.clear]),
                startPoint: .top, endPoint: .bottom
            ))
        )
    }

    // MARK: - Line Layer

    private func lineLayer(width: CGFloat, height: CGFloat) -> some View {
        let points = chartPoints(width: width, height: height)
        guard points.count >= 2 else { return AnyView(Color.clear) }

        var path = Path()
        path.move(to: points[0])
        for pt in points.dropFirst() { path.addLine(to: pt) }

        return AnyView(
            path.stroke(trendColor(), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        )
    }

    // MARK: - Inline Current Label (compact mode only)

    private func inlineCurrentLabel(width: CGFloat, height: CGFloat) -> some View {
        Group {
            if let p = sorted.last?.pressure {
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
        guard sorted.count >= 2 else { return [] }
        let step = width / CGFloat(max(sorted.count - 1, 1))
        return sorted.enumerated().map { idx, r in
            let x = CGFloat(idx) * step
            let normalized = (r.pressure - minPressure) / pressureRange
            let y = height - CGFloat(normalized) * height * 0.88
            return CGPoint(x: x, y: y)
        }
    }

    private func trendColor() -> Color {
        guard sorted.count >= 2,
              let first = sorted.first?.pressure,
              let last = sorted.last?.pressure else { return AppTheme.Colors.accent }
        let delta = last - first
        if delta > 1 { return AppTheme.Colors.pressureRise }
        if delta < -1 { return AppTheme.Colors.pressureDrop }
        return AppTheme.Colors.pressureStable
    }
}

// MARK: - Pressure Sensor Detail View

struct PressureSensorDetailView: View {

    enum TimeWindow: String, CaseIterable {
        case oneMin    = "1m"
        case fiveMin   = "5m"
        case fifteenMin = "15m"
        case thirtyMin = "30m"
        case oneHour   = "1h"
        case sixHours  = "6h"

        var minutes: Int {
            switch self {
            case .oneMin:     return 1
            case .fiveMin:    return 5
            case .fifteenMin: return 15
            case .thirtyMin:  return 30
            case .oneHour:    return 60
            case .sixHours:   return 360
            }
        }

        var label: String { rawValue }
    }

    @EnvironmentObject private var pressureMonitor: PressureMonitor
    @State private var selectedWindow: TimeWindow = .fifteenMin

    private var filteredReadings: [PressureReading] {
        pressureMonitor.readings(inLastMinutes: selectedWindow.minutes)
    }

    private var changeRate: Double? {
        pressureMonitor.pressureChange(overMinutes: selectedWindow.minutes)
    }

    private var deltaValue: Double? {
        let r = filteredReadings.sorted { $0.timestamp < $1.timestamp }
        guard let first = r.first?.pressure, let last = r.last?.pressure else { return nil }
        return last - first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    currentReadingHeader
                    windowPicker
                    chartCard
                    statsGrid
                    trendExplanation
                }
                .padding(AppTheme.Spacing.md)
                .padding(.bottom, AppTheme.Spacing.xl)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("settings.sensors.barometer")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
        }
    }

    // MARK: - Current Reading Header

    private var currentReadingHeader: some View {
        HStack(spacing: AppTheme.Spacing.lg) {
            ZStack {
                Circle()
                    .fill(pressureMonitor.pressureTrend.color.opacity(0.15))
                    .frame(width: 72, height: 72)
                Image(systemName: "barometer")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundColor(pressureMonitor.pressureTrend.color)
            }

            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                if let p = pressureMonitor.currentPressure {
                    Text(p.formattedPressure)
                        .font(AppTheme.Typography.largeTitle)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                } else {
                    Text("– hPa")
                        .font(AppTheme.Typography.largeTitle)
                        .foregroundColor(AppTheme.Colors.textDisabled)
                }

                HStack(spacing: AppTheme.Spacing.sm) {
                    Image(systemName: pressureMonitor.pressureTrend.iconName)
                        .foregroundColor(pressureMonitor.pressureTrend.color)
                        .font(.system(size: 14, weight: .bold))
                    Text(LocalizedStringKey(pressureMonitor.pressureTrend.localizedKey))
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(pressureMonitor.pressureTrend.color)
                }

                if let rate = pressureMonitor.pressureChange(overMinutes: 60) {
                    Text(rate.formattedChangeRate)
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }

            Spacer()

            availabilityBadge
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private var availabilityBadge: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(pressureMonitor.isAvailable ? AppTheme.Colors.success : AppTheme.Colors.danger)
                .frame(width: 10, height: 10)
            Text(pressureMonitor.isAvailable ?
                 NSLocalizedString("settings.sensor.available", comment: "") :
                 NSLocalizedString("settings.sensor.unavailable", comment: ""))
                .font(AppTheme.Typography.caption2)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Window Picker

    private var windowPicker: some View {
        HStack(spacing: AppTheme.Spacing.xs) {
            ForEach(TimeWindow.allCases, id: \.self) { w in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selectedWindow = w }
                } label: {
                    Text(w.label)
                        .font(AppTheme.Typography.callout)
                        .fontWeight(selectedWindow == w ? .bold : .regular)
                        .foregroundColor(selectedWindow == w ? AppTheme.Colors.background : AppTheme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm)
                                .fill(selectedWindow == w ? AppTheme.Colors.accent : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.CornerRadius.sm)
    }

    // MARK: - Chart Card

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Text(LocalizedStringKey("sensor.chart.title"))
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Text("\(filteredReadings.count) \(NSLocalizedString("sensor.readings.count", comment: ""))")
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }

            if filteredReadings.count >= 2 {
                PressureChartView(
                    readings: filteredReadings,
                    height: 180,
                    showYAxis: true,
                    showTimeAxis: true
                )
            } else {
                noDataPlaceholder
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private var noDataPlaceholder: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "chart.line.flattrend.xyaxis")
                .font(.system(size: 36))
                .foregroundColor(AppTheme.Colors.textDisabled)
            Text(LocalizedStringKey("sensor.chart.no_data"))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
    }

    // MARK: - Stats Grid

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
            statCard(
                icon: "arrow.up.arrow.down",
                color: AppTheme.Colors.waterLight,
                title: NSLocalizedString("sensor.stat.change", comment: ""),
                value: deltaString
            )
            statCard(
                icon: "clock.fill",
                color: AppTheme.Colors.alertLight,
                title: NSLocalizedString("sensor.stat.rate", comment: ""),
                value: rateString
            )
            statCard(
                icon: "arrow.down.circle.fill",
                color: AppTheme.Colors.pressureDrop,
                title: NSLocalizedString("sensor.stat.min", comment: ""),
                value: filteredReadings.map(\.pressure).min().map { $0.formattedPressure } ?? "–"
            )
            statCard(
                icon: "arrow.up.circle.fill",
                color: AppTheme.Colors.pressureRise,
                title: NSLocalizedString("sensor.stat.max", comment: ""),
                value: filteredReadings.map(\.pressure).max().map { $0.formattedPressure } ?? "–"
            )
        }
    }

    private var deltaString: String {
        guard let d = deltaValue else { return "–" }
        let sign = d >= 0 ? "+" : ""
        return String(format: "%@%.2f hPa", sign, d)
    }

    private var rateString: String {
        guard let r = changeRate else { return "–" }
        return r.formattedChangeRate
    }

    private func statCard(icon: String, color: Color, title: String, value: String) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm)
                    .fill(color.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(value)
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer()
        }
        .padding(AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.CornerRadius.md)
    }

    // MARK: - Trend Explanation

    private var trendExplanation: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: pressureMonitor.pressureTrend.iconName)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(pressureMonitor.pressureTrend.color)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text(LocalizedStringKey(pressureMonitor.pressureTrend.localizedKey))
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(LocalizedStringKey(pressureMonitor.pressureTrend.implicationKey))
                    .font(AppTheme.Typography.body)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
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
