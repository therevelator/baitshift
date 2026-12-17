import SwiftUI
import CoreLocation

struct LiveSessionView: View {
    @EnvironmentObject private var sessionService: SessionService
    @EnvironmentObject private var pressureMonitor: PressureMonitor
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings
    @StateObject private var viewModel = LiveSessionViewModel()
    @State private var showAI = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                sessionHeader
                tabBar
                tabContent
                actionBar
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("live.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppTheme.Colors.surface, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showAI = true
                    } label: {
                        Image(systemName: "sparkles")
                            .foregroundColor(AppTheme.Colors.accent)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.showEndConfirm = true
                    } label: {
                        Text(LocalizedStringKey("session.end"))
                            .foregroundColor(AppTheme.Colors.danger)
                            .fontWeight(.semibold)
                    }
                }
            }
            .alert(LocalizedStringKey("session.end.confirm.title"), isPresented: $viewModel.showEndConfirm) {
                Button(LocalizedStringKey("session.end.confirm.yes"), role: .destructive) {
                    sessionService.endSession()
                }
                Button(LocalizedStringKey("action.cancel"), role: .cancel) {}
            } message: {
                Text(LocalizedStringKey("session.end.confirm.message"))
            }
            .sheet(isPresented: $viewModel.showLogCatch) {
                LogCatchView()
            }
            .sheet(isPresented: $viewModel.showWeatherInput) {
                WeatherInputView()
            }
            .sheet(isPresented: $showAI) {
                AIAssistantView(grounding: AIGroundingBuilder.build(
                    session: sessionService.activeSession,
                    pressureMonitor: pressureMonitor,
                    locationManager: locationManager,
                    language: appSettings.language
                ))
            }
            .onAppear {
                pressureMonitor.attachToSession(sessionService.activeSession?.id ?? UUID())
                refreshRecs()
            }
        }
    }

    // MARK: - Session Header

    private var sessionHeader: some View {
        HStack(spacing: AppTheme.Spacing.lg) {
            VStack(spacing: 2) {
                Text(sessionService.sessionDuration.formattedDuration)
                    .font(AppTheme.Typography.monoLarge)
                    .foregroundColor(AppTheme.Colors.accent)
                Text(LocalizedStringKey("live.duration"))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }

            Divider().frame(height: 40).background(AppTheme.Colors.border)

            VStack(spacing: 2) {
                Text("\(sessionService.activeSession?.totalCatches ?? 0)")
                    .font(AppTheme.Typography.monoLarge)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(LocalizedStringKey("live.catches"))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }

            Divider().frame(height: 40).background(AppTheme.Colors.border)

            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: pressureMonitor.pressureTrend.iconName)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(pressureMonitor.pressureTrend.color)
                    if let p = pressureMonitor.currentPressure {
                        Text(String(format: "%.0f", p))
                            .font(AppTheme.Typography.monoLarge)
                            .foregroundColor(pressureMonitor.pressureTrend.color)
                    } else {
                        Text("--")
                            .font(AppTheme.Typography.monoLarge)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
                Text("hPa")
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }

            Divider().frame(height: 40).background(AppTheme.Colors.border)

            VStack(spacing: 2) {
                Text("\(sessionService.minutesSinceLastActivity)")
                    .font(AppTheme.Typography.monoLarge)
                    .foregroundColor(noBiteColor)
                Text(LocalizedStringKey("live.no_bite_min"))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .padding(.horizontal, AppTheme.Spacing.md)
        .padding(.vertical, AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surface)
        .frame(maxWidth: .infinity)
    }

    private var noBiteColor: Color {
        let mins = sessionService.minutesSinceLastActivity
        if mins >= 60 { return AppTheme.Colors.danger }
        if mins >= 30 { return AppTheme.Colors.alert }
        return AppTheme.Colors.textPrimary
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(LiveSessionViewModel.LiveTab.allCases, id: \.rawValue) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.activeTab = tab
                    }
                    if tab == .recommendations { refreshRecs() }
                } label: {
                    VStack(spacing: 4) {
                        Text(LocalizedStringKey(tab.rawValue))
                            .font(AppTheme.Typography.callout)
                            .foregroundColor(viewModel.activeTab == tab ? AppTheme.Colors.accent : AppTheme.Colors.textSecondary)
                        Rectangle()
                            .fill(viewModel.activeTab == tab ? AppTheme.Colors.accent : Color.clear)
                            .frame(height: 2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppTheme.Spacing.sm)
                }
            }
        }
        .background(AppTheme.Colors.surface)
        .overlay(Rectangle().fill(AppTheme.Colors.border).frame(height: 1), alignment: .bottom)
    }

    // MARK: - Tab Content

    @ViewBuilder
    private var tabContent: some View {
        ScrollView {
            switch viewModel.activeTab {
            case .recommendations:
                recommendationsTab
            case .log:
                activityLogTab
            case .conditions:
                conditionsTab
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.activeTab)
    }

    // MARK: - Recommendations Tab

    private var recommendationsTab: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            if sessionService.minutesSinceLastActivity >= 30 {
                NoActivityBanner(minutes: sessionService.minutesSinceLastActivity)
                    .padding(.horizontal, AppTheme.Spacing.md)
                    .padding(.top, AppTheme.Spacing.md)
            }

            if let alert = pressureMonitor.latestAlert {
                PressureAlertBanner(alert: alert) {
                    pressureMonitor.latestAlert = nil
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .if(sessionService.minutesSinceLastActivity < 30) { $0.padding(.top, AppTheme.Spacing.md) }
            }

            if sessionService.currentRecommendations.isEmpty {
                emptyRecsView
            } else {
                ForEach(sessionService.currentRecommendations) { rec in
                    RecommendationCardView(
                        recommendation: rec,
                        isExpanded: viewModel.expandedRecId == rec.id,
                        onExpand: { viewModel.toggleExpand(rec.id) }
                    )
                    .padding(.horizontal, AppTheme.Spacing.md)
                }
            }
        }
        .padding(.bottom, AppTheme.Spacing.lg)
    }

    private var emptyRecsView: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.Colors.accent)
                .padding(.top, AppTheme.Spacing.xxl)
            Text(LocalizedStringKey("live.recs.empty.title"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)
                .multilineTextAlignment(.center)
            Text(LocalizedStringKey("live.recs.empty.subtitle"))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(AppTheme.Spacing.xl)
    }

    // MARK: - Activity Log Tab

    private var activityLogTab: some View {
        LazyVStack(spacing: 0) {
            ForEach(sessionService.activityLog) { entry in
                ActivityLogRow(entry: entry)
                Divider().background(AppTheme.Colors.border).padding(.leading, 56)
            }
        }
        .padding(.top, AppTheme.Spacing.md)
    }

    // MARK: - Conditions Tab

    private var conditionsTab: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            pressureSection
            if let weather = sessionService.activeSession?.lastWeatherInput {
                weatherSection(weather)
            } else {
                addWeatherSection
            }
        }
        .padding(AppTheme.Spacing.md)
    }

    private var pressureSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("conditions.pressure"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            PressureIndicatorView(
                pressure: pressureMonitor.currentPressure,
                trend: pressureMonitor.pressureTrend,
                changeRate: pressureMonitor.pressureChange(overMinutes: 60)
            )
            .frame(maxWidth: .infinity)

            if !pressureMonitor.pressureHistory.isEmpty {
                PressureChartView(
                    readings: Array(pressureMonitor.pressureHistory.suffix(120)),
                    height: 100
                )
            }

            pressureSummaryGrid
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private var pressureSummaryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
            pressureStat(label: "30 min", trend: pressureMonitor.trend(overMinutes: 30))
            pressureStat(label: "1 oră", trend: pressureMonitor.trend(overMinutes: 60))
            pressureStat(label: "3 ore", trend: pressureMonitor.trend(overMinutes: 180))
            pressureStat(label: "6 ore", trend: pressureMonitor.trend(overMinutes: 360))
        }
    }

    private func pressureStat(label: String, trend: PressureTrend) -> some View {
        HStack {
            Text(label)
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
            HStack(spacing: 4) {
                Image(systemName: trend.iconName)
                    .font(.system(size: 10, weight: .bold))
                Text(LocalizedStringKey(trend.localizedKey))
                    .font(AppTheme.Typography.caption)
            }
            .foregroundColor(trend.color)
        }
        .padding(AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surfaceElevated)
        .cornerRadius(AppTheme.CornerRadius.sm)
    }

    private func weatherSection(_ weather: WeatherInput) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Text(LocalizedStringKey("conditions.weather"))
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Button { viewModel.showWeatherInput = true } label: {
                    Text(LocalizedStringKey("action.update"))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
                weatherStatRow(icon: "cloud.fill", label: "weather.cloudiness", value: "\(weather.cloudiness)%")
                weatherStatRow(icon: "wind", label: "weather.wind", value: "Bf \(weather.windStrength)")
                weatherStatRow(icon: "eye.fill", label: "weather.water_clarity",
                               value: weather.waterClarity.localizedKey.localized(language: appSettings.language))
                if let temp = weather.waterTemp {
                    weatherStatRow(icon: "thermometer.medium", label: "weather.water_temp",
                                   value: temp.formattedTemp)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private func weatherStatRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: AppTheme.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.Colors.textSecondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(LocalizedStringKey(label))
                    .font(AppTheme.Typography.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(value)
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
            }
            Spacer()
        }
        .padding(AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surfaceElevated)
        .cornerRadius(AppTheme.CornerRadius.sm)
    }

    private var addWeatherSection: some View {
        Button { viewModel.showWeatherInput = true } label: {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .foregroundColor(AppTheme.Colors.accent)
                Text(LocalizedStringKey("conditions.add_weather"))
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            .padding(AppTheme.Spacing.md)
            .cardStyle()
        }
    }

    // MARK: - Action Bar

    private var actionBar: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            actionButton(icon: "exclamationmark.circle.fill",
                         label: "live.action.bite",
                         color: AppTheme.Colors.alertLight) {
                sessionService.reportBite(language: appSettings.language)
                refreshRecs()
            }

            actionButton(icon: "fish.fill",
                         label: "live.action.catch",
                         color: AppTheme.Colors.accent,
                         prominent: true) {
                viewModel.showLogCatch = true
            }

            actionButton(icon: "minus.circle.fill",
                         label: "live.action.no_activity",
                         color: AppTheme.Colors.textSecondary) {
                sessionService.reportNoActivity()
            }

            actionButton(icon: "arrow.triangle.2.circlepath",
                         label: "live.action.refresh",
                         color: AppTheme.Colors.waterLight) {
                refreshRecs()
            }
        }
        .padding(.horizontal, AppTheme.Spacing.md)
        .padding(.vertical, AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surface.ignoresSafeArea(edges: .bottom))
        .overlay(Rectangle().fill(AppTheme.Colors.border).frame(height: 1), alignment: .top)
    }

    private func actionButton(icon: String, label: String, color: Color,
                               prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(prominent ? color : color.opacity(0.15))
                        .frame(width: prominent ? 52 : 44, height: prominent ? 52 : 44)
                    Image(systemName: icon)
                        .font(.system(size: prominent ? 22 : 18, weight: .semibold))
                        .foregroundColor(prominent ? .white : color)
                }
                Text(LocalizedStringKey(label))
                    .font(AppTheme.Typography.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Helpers

    private func refreshRecs() {
        sessionService.refreshRecommendations(pressureMonitor: pressureMonitor, language: appSettings.language)
    }
}

// MARK: - Activity Log Row

struct ActivityLogRow: View {
    let entry: ActivityLogEntry

    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: entry.type.iconName)
                    .font(.system(size: 14))
                    .foregroundColor(iconColor)
            }
            .padding(.leading, AppTheme.Spacing.md)

            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(entry.type.localizedKey))
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(entry.timestamp.formattedTime())
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
        }
        .padding(.vertical, AppTheme.Spacing.sm)
    }

    private var iconColor: Color {
        switch entry.type {
        case .bite:           return AppTheme.Colors.alertLight
        case .catch:          return AppTheme.Colors.accent
        case .recommendation: return AppTheme.Colors.waterLight
        case .sessionStarted: return AppTheme.Colors.success
        case .sessionEnded:   return AppTheme.Colors.danger
        default:              return AppTheme.Colors.textSecondary
        }
    }
}

// MARK: - Log Catch View

struct LogCatchView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sessionService: SessionService
    @EnvironmentObject private var pressureMonitor: PressureMonitor
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings

    @State private var species: FishSpecies = .pike
    @State private var lureUsed: String = ""
    @State private var lureColor: String = ""
    @State private var weight: String = ""
    @State private var length: String = ""
    @State private var notes: String = ""
    @State private var isPublic: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.md) {
                    speciesPicker
                    lureSection
                    metricsSection
                    notesSection
                    locationSection
                    shareToggle
                }
                .padding(AppTheme.Spacing.md)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("catch.log.title")))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { locationManager.startUpdating() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedStringKey("action.cancel")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedStringKey("catch.log.save")) {
                        saveCatch()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.Colors.accent)
                }
            }
        }
    }

    private var speciesPicker: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("catch.species"))
                .font(AppTheme.Typography.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Picker("", selection: $species) {
                ForEach(FishSpecies.allCases, id: \.self) { s in
                    Text("\(s.emoji) \(s.localizedKey.localized(language: appSettings.language))").tag(s)
                }
            }
            .pickerStyle(.wheel)
            .frame(height: 120)
            .clipped()
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var lureSection: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            fieldRow(label: "catch.lure_used", placeholder: "catch.lure_placeholder", text: $lureUsed)
            fieldRow(label: "catch.lure_color", placeholder: "catch.color_placeholder", text: $lureColor)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var metricsSection: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            VStack(alignment: .leading) {
                Text(LocalizedStringKey("catch.weight_kg"))
                    .font(AppTheme.Typography.caption).foregroundColor(AppTheme.Colors.textSecondary)
                TextField("0.0", text: $weight)
                    .keyboardType(.decimalPad)
                    .font(AppTheme.Typography.headline).foregroundColor(AppTheme.Colors.textPrimary)
            }
            Divider().frame(height: 40)
            VStack(alignment: .leading) {
                Text(LocalizedStringKey("catch.length_cm"))
                    .font(AppTheme.Typography.caption).foregroundColor(AppTheme.Colors.textSecondary)
                TextField("0.0", text: $length)
                    .keyboardType(.decimalPad)
                    .font(AppTheme.Typography.headline).foregroundColor(AppTheme.Colors.textPrimary)
            }
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text(LocalizedStringKey("catch.notes"))
                .font(AppTheme.Typography.caption).foregroundColor(AppTheme.Colors.textSecondary)
            TextField(LocalizedStringKey("catch.notes_placeholder"), text: $notes, axis: .vertical)
                .lineLimit(3...5)
                .font(AppTheme.Typography.body).foregroundColor(AppTheme.Colors.textPrimary)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var locationSection: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: locationManager.currentLocation != nil ? "mappin.circle.fill" : "mappin.slash.circle")
                .font(.system(size: 22))
                .foregroundColor(locationManager.currentLocation != nil ? AppTheme.Colors.accent : AppTheme.Colors.textSecondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey("catch.location"))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                if let loc = locationManager.currentLocation {
                    Text(locationManager.locationName ?? loc.coordinate.formattedCoordinate)
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                } else {
                    Text(LocalizedStringKey("catch.location.acquiring"))
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
            Spacer()
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var shareToggle: some View {
        Toggle(isOn: $isPublic) {
            Label(LocalizedStringKey("catch.share_public"), systemImage: "globe")
                .font(AppTheme.Typography.headline).foregroundColor(AppTheme.Colors.textPrimary)
        }
        .toggleStyle(SwitchToggleStyle(tint: AppTheme.Colors.accent))
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private func fieldRow(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringKey(label))
                .font(AppTheme.Typography.caption).foregroundColor(AppTheme.Colors.textSecondary)
            TextField(LocalizedStringKey(placeholder), text: text)
                .font(AppTheme.Typography.body).foregroundColor(AppTheme.Colors.textPrimary)
        }
    }

    private func saveCatch() {
        guard let sessionId = sessionService.activeSession?.id else { return }
        let entry = CatchEntry(
            species: species,
            lureUsed: lureUsed.isEmpty ? nil : lureUsed,
            lureColor: lureColor.isEmpty ? nil : lureColor,
            weightKg: Double(weight),
            lengthCm: Double(length),
            sessionId: sessionId,
            pressure: pressureMonitor.currentPressure,
            pressureTrend: pressureMonitor.pressureTrend,
            waterType: sessionService.activeSession?.waterType,
            cloudiness: sessionService.activeSession?.lastWeatherInput?.cloudiness,
            windStrength: sessionService.activeSession?.lastWeatherInput?.windStrength,
            waterClarity: sessionService.activeSession?.lastWeatherInput?.waterClarity,
            waterTemp: sessionService.activeSession?.lastWeatherInput?.waterTemp,
            notes: notes.isEmpty ? nil : notes,
            isPublic: isPublic,
            latitude: locationManager.currentLocation?.coordinate.latitude,
            longitude: locationManager.currentLocation?.coordinate.longitude,
            locationName: locationManager.locationName
        )
        sessionService.reportCatch(entry: entry, language: appSettings.language)
    }
}
