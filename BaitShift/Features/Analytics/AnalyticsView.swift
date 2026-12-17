import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject private var appSettings: AppSettings
    @State private var catches: [CatchEntry] = []
    @State private var sessions: [FishingSession] = []
    @State private var topLures: [(lure: String, count: Int)] = []
    @State private var bestConditions: [(trend: PressureTrend, count: Int)] = []

    private let persistence = PersistenceController.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    summaryStats
                    speciesBreakdown
                    pressureSuccessSection
                    topLuresSection
                    timeOfDaySection
                    seasonSection
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.bottom, 80)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.analytics")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
            .onAppear { loadData() }
        }
    }

    // MARK: - Summary Stats

    private var summaryStats: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
            statCard(icon: "fish.fill", color: AppTheme.Colors.accent,
                     value: "\(catches.count)", labelKey: "analytics.total_catches")
            statCard(icon: "clock.fill", color: AppTheme.Colors.waterLight,
                     value: "\(sessions.count)", labelKey: "analytics.total_sessions")
            statCard(icon: "calendar", color: AppTheme.Colors.alertLight,
                     value: "\(sessionsThisMonth)", labelKey: "analytics.this_month")
            statCard(icon: "chart.line.uptrend.xyaxis", color: AppTheme.Colors.accent,
                     value: bestCatchRate, labelKey: "analytics.catch_rate")
        }
    }

    private var sessionsThisMonth: Int {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        return sessions.filter { $0.startTime >= start }.count
    }

    private var bestCatchRate: String {
        guard !sessions.isEmpty else { return "0.0" }
        let totalHours = sessions.compactMap { $0.duration }.reduce(0, +) / 3600
        guard totalHours > 0 else { return "0.0" }
        let rate = Double(catches.count) / totalHours
        return String(format: "%.1f/h", rate)
    }

    private func statCard(icon: String, color: Color, value: String, labelKey: String) -> some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            HStack {
                Image(systemName: icon).foregroundColor(color).font(.system(size: 20))
                Spacer()
            }
            HStack {
                Text(value)
                    .font(AppTheme.Typography.title)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
            }
            HStack {
                Text(LocalizedStringKey(labelKey))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Spacer()
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Species Breakdown

    private var speciesBreakdown: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("analytics.by_species"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            let speciesCounts = Dictionary(grouping: catches, by: \.species)
                .map { (species: $0.key, count: $0.value.count) }
                .sorted { $0.count > $1.count }

            ForEach(speciesCounts, id: \.species) { item in
                HStack(spacing: AppTheme.Spacing.sm) {
                    Text(item.species.emoji).font(.title3)
                    Text(item.species.localizedKey.localized(language: appSettings.language))
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Spacer()
                    progressBar(value: item.count, max: speciesCounts.first?.count ?? 1)
                    Text("\(item.count)")
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(AppTheme.Colors.accent)
                        .frame(width: 28, alignment: .trailing)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Pressure Success

    private var pressureSuccessSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("analytics.pressure_success"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(LocalizedStringKey("analytics.pressure_success.subtitle"))
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)

            let max = bestConditions.first?.count ?? 1
            ForEach(bestConditions, id: \.trend) { item in
                HStack(spacing: AppTheme.Spacing.sm) {
                    Image(systemName: item.trend.iconName)
                        .foregroundColor(item.trend.color)
                        .font(.system(size: 14))
                        .frame(width: 20)
                    Text(LocalizedStringKey(item.trend.localizedKey))
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Spacer()
                    progressBar(value: item.count, max: max, color: item.trend.color)
                    Text("\(item.count)")
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(item.trend.color)
                        .frame(width: 28, alignment: .trailing)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Top Lures

    private var topLuresSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("analytics.top_lures"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            let maxCount = topLures.first?.count ?? 1
            ForEach(Array(topLures.enumerated()), id: \.offset) { idx, item in
                HStack(spacing: AppTheme.Spacing.sm) {
                    Text("\(idx + 1)")
                        .font(AppTheme.Typography.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .frame(width: 16)
                    Image(systemName: "target")
                        .foregroundColor(AppTheme.Colors.alertLight)
                        .font(.system(size: 14))
                    Text(item.lure)
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Spacer()
                    progressBar(value: item.count, max: maxCount, color: AppTheme.Colors.alertLight)
                    Text("\(item.count)")
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(AppTheme.Colors.alertLight)
                        .frame(width: 28, alignment: .trailing)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Time of Day

    private var timeOfDaySection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("analytics.by_time"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            let grouped = groupCatchesByTimeOfDay()
            let max = grouped.max(by: { $0.count < $1.count })?.count ?? 1

            HStack(alignment: .bottom, spacing: AppTheme.Spacing.xs) {
                ForEach(grouped, id: \.period) { item in
                    VStack(spacing: 4) {
                        Text("\(item.count)")
                            .font(AppTheme.Typography.caption2)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(AppTheme.Colors.accent.opacity(0.7))
                            .frame(height: max > 0 ? CGFloat(item.count) / CGFloat(max) * 60 : 4)
                        Text(LocalizedStringKey(item.period.localizedKey))
                            .font(.system(size: 9))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 80)
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private func groupCatchesByTimeOfDay() -> [(period: TimeOfDay, count: Int)] {
        var counts: [TimeOfDay: Int] = [:]
        let cal = Calendar.current
        for c in catches {
            let hour = cal.component(.hour, from: c.timestamp)
            let tod: TimeOfDay
            switch hour {
            case 5..<7:   tod = .dawn
            case 7..<10:  tod = .morning
            case 10..<14: tod = .midday
            case 14..<18: tod = .afternoon
            case 18..<21: tod = .evening
            default:      tod = .night
            }
            counts[tod, default: 0] += 1
        }
        return TimeOfDay.allCases.map { (period: $0, count: counts[$0] ?? 0) }
    }

    // MARK: - Season

    private var seasonSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("analytics.by_season"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            let grouped = groupCatchesBySeason()
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
                ForEach(grouped, id: \.season) { item in
                    VStack(spacing: 4) {
                        Text(seasonEmoji(item.season)).font(.system(size: 28))
                        Text("\(item.count)")
                            .font(AppTheme.Typography.title2)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(LocalizedStringKey(item.season.localizedKey))
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.sm)
                    .background(AppTheme.Colors.surfaceElevated)
                    .cornerRadius(AppTheme.CornerRadius.sm)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private func groupCatchesBySeason() -> [(season: Season, count: Int)] {
        var counts: [Season: Int] = [:]
        let cal = Calendar.current
        for c in catches {
            let month = cal.component(.month, from: c.timestamp)
            let season: Season
            switch month {
            case 3...5:  season = .spring
            case 6...8:  season = .summer
            case 9...11: season = .autumn
            default:     season = .winter
            }
            counts[season, default: 0] += 1
        }
        return Season.allCases.map { (season: $0, count: counts[$0] ?? 0) }
    }

    private func seasonEmoji(_ s: Season) -> String {
        switch s {
        case .spring: return "🌸"
        case .summer: return "☀️"
        case .autumn: return "🍂"
        case .winter: return "❄️"
        }
    }

    // MARK: - Helpers

    private func progressBar(value: Int, max: Int, color: Color = AppTheme.Colors.accent) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(AppTheme.Colors.border)
                Capsule()
                    .fill(color.opacity(0.7))
                    .frame(width: max > 0 ? geo.size.width * CGFloat(value) / CGFloat(max) : 0)
            }
        }
        .frame(height: 6)
        .frame(maxWidth: 80)
    }

    private func loadData() {
        catches = persistence.fetchRecentCatches(limit: 500)
        sessions = persistence.fetchAllSessions()
        topLures = persistence.fetchSuccessfulLures()
        bestConditions = persistence.fetchConditionsForSuccessfulCatches()
    }
}
