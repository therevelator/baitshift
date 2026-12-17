import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var sessionService: SessionService
    @EnvironmentObject private var pressureMonitor: PressureMonitor
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings
    @EnvironmentObject private var aiAssistant: AIAssistant
    @StateObject private var viewModel = HomeViewModel()
    @State private var showStartSession = false
    @State private var showWeatherInput = false
    @State private var showAI = false
    @State private var showSpots = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    headerSection
                    conditionsCard
                    quickStartSection
                    if !viewModel.recentSessions.isEmpty {
                        recentSessionsSection
                    }
                    if !viewModel.topLures.isEmpty {
                        topLuresSection
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.bottom, 80)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.home")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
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
                        showSpots = true
                    } label: {
                        Image(systemName: "mappin.and.ellipse")
                            .foregroundColor(AppTheme.Colors.accent)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showWeatherInput = true
                    } label: {
                        Image(systemName: "cloud.sun.fill")
                            .foregroundColor(AppTheme.Colors.accent)
                    }
                }
            }
            .onAppear { viewModel.loadData() }
            .sheet(isPresented: $showStartSession) {
                StartSessionView()
            }
            .sheet(isPresented: $showWeatherInput) {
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
            .sheet(isPresented: $showSpots) {
                SpotsView()
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            HStack {
                VStack(alignment: .leading) {
                    Text(LocalizedStringKey("home.greeting"))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("BaitShift")
                        .font(AppTheme.Typography.largeTitle)
                        .foregroundColor(AppTheme.Colors.accent)
                }
                Spacer()
                if let name = locationManager.locationName {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.caption)
                        Text(name)
                            .font(AppTheme.Typography.caption)
                    }
                    .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
        }
        .padding(.top, AppTheme.Spacing.sm)
    }

    // MARK: - Conditions Card

    private var conditionsCard: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            HStack {
                Text(LocalizedStringKey("home.conditions"))
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Text(TimeOfDay.current().localizedKey.localized(language: appSettings.language))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }

            HStack(spacing: AppTheme.Spacing.md) {
                PressureIndicatorView(
                    pressure: pressureMonitor.currentPressure,
                    trend: pressureMonitor.pressureTrend,
                    changeRate: pressureMonitor.pressureChange(overMinutes: 60)
                )
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 4) {
                    Label {
                        Text(Season.current().localizedKey.localized(language: appSettings.language))
                            .font(AppTheme.Typography.callout)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                    } icon: {
                        Image(systemName: "leaf.fill")
                            .foregroundColor(AppTheme.Colors.accent)
                    }

                    if let sunrise = locationManager.sunriseTime {
                        Label {
                            Text(sunrise.formattedTime())
                                .font(AppTheme.Typography.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        } icon: {
                            Image(systemName: "sunrise.fill")
                                .foregroundColor(AppTheme.Colors.alertLight)
                                .font(.caption)
                        }
                    }

                    if let sunset = locationManager.sunsetTime {
                        Label {
                            Text(sunset.formattedTime())
                                .font(AppTheme.Typography.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        } icon: {
                            Image(systemName: "sunset.fill")
                                .foregroundColor(AppTheme.Colors.water)
                                .font(.caption)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !pressureMonitor.pressureHistory.isEmpty {
                PressureChartView(
                    readings: Array(pressureMonitor.pressureHistory.suffix(60)),
                    height: 60
                )
            }

            if let alert = pressureMonitor.latestAlert {
                PressureAlertBanner(alert: alert) {
                    pressureMonitor.latestAlert = nil
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Quick Start

    private var quickStartSection: some View {
        Button {
            showStartSession = true
        } label: {
            HStack {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 24))
                Text(LocalizedStringKey("home.start_session"))
                    .font(AppTheme.Typography.title2)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(AppTheme.Spacing.md)
            .background(
                LinearGradient(
                    colors: [AppTheme.Colors.accentDark, AppTheme.Colors.accent],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(AppTheme.CornerRadius.lg)
            .shadow(color: AppTheme.Colors.accent.opacity(0.3), radius: 10, x: 0, y: 4)
        }
    }

    // MARK: - Recent Sessions

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("home.recent_sessions"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            ForEach(viewModel.recentSessions.prefix(3)) { session in
                SessionRowView(session: session)
            }
        }
    }

    // MARK: - Top Lures

    private var topLuresSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("home.top_lures"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
                ForEach(viewModel.topLures.prefix(4), id: \.lure) { item in
                    HStack {
                        Image(systemName: "target")
                            .foregroundColor(AppTheme.Colors.accent)
                        VStack(alignment: .leading) {
                            Text(item.lure)
                                .font(AppTheme.Typography.callout)
                                .foregroundColor(AppTheme.Colors.textPrimary)
                            Text("\(item.count) \(NSLocalizedString("home.catches", comment: ""))")
                                .font(AppTheme.Typography.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(AppTheme.Spacing.sm)
                    .cardStyle()
                }
            }
        }
    }
}

// MARK: - Session Row

struct SessionRowView: View {
    let session: FishingSession

    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm)
                    .fill(AppTheme.Colors.accent.opacity(0.15))
                    .frame(width: 40, height: 40)
                Text(session.targetSpecies.emoji)
                    .font(.system(size: 22))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(session.targetSpecies.localizedKey.localized())
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                HStack(spacing: 4) {
                    Text(session.startTime.formatted(style: .medium))
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    if let dur = session.duration {
                        Text("•")
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Text(dur.formattedShort)
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text("\(session.totalCatches)")
                    .font(AppTheme.Typography.title2)
                    .foregroundColor(AppTheme.Colors.accent)
                Text(LocalizedStringKey("home.catches"))
                    .font(AppTheme.Typography.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .padding(AppTheme.Spacing.sm)
        .cardStyle()
    }
}

// MARK: - Weather Input View (manual offline input)

struct WeatherInputView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sessionService: SessionService
    @State private var cloudiness: Double = 50
    @State private var windStrength: Double = 2
    @State private var waterClarity: WaterClarity = .clear
    @State private var waterTemp: String = ""
    @State private var recentRain: Bool = false
    @State private var waterLevel: WeatherInput.WaterLevel = .normal

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    cloudinessSection
                    windSection
                    waterClaritySection
                    waterTempSection
                    rainSection
                    waterLevelSection
                }
                .padding(AppTheme.Spacing.md)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("weather.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedStringKey("action.cancel")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedStringKey("action.save")) {
                        saveInput()
                        dismiss()
                    }
                    .foregroundColor(AppTheme.Colors.accent)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var cloudinessSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Label {
                Text(LocalizedStringKey("weather.cloudiness")) +
                Text(" \(Int(cloudiness))%").foregroundColor(AppTheme.Colors.accent)
            } icon: {
                Image(systemName: "cloud.fill").foregroundColor(AppTheme.Colors.textSecondary)
            }
            .font(AppTheme.Typography.headline)
            .foregroundColor(AppTheme.Colors.textPrimary)

            Slider(value: $cloudiness, in: 0...100, step: 5)
                .accentColor(AppTheme.Colors.accent)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var windSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Label {
                Text(LocalizedStringKey("weather.wind")) +
                Text(" Bf \(Int(windStrength))").foregroundColor(AppTheme.Colors.accent)
            } icon: {
                Image(systemName: "wind").foregroundColor(AppTheme.Colors.textSecondary)
            }
            .font(AppTheme.Typography.headline)
            .foregroundColor(AppTheme.Colors.textPrimary)

            Slider(value: $windStrength, in: 0...12, step: 1)
                .accentColor(AppTheme.Colors.accent)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var waterClaritySection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("weather.water_clarity"))
                .font(AppTheme.Typography.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)

            Picker("", selection: $waterClarity) {
                ForEach(WaterClarity.allCases, id: \.self) { clarity in
                    Text(LocalizedStringKey(clarity.localizedKey)).tag(clarity)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var waterTempSection: some View {
        HStack {
            Label(LocalizedStringKey("weather.water_temp"), systemImage: "thermometer.medium")
                .font(AppTheme.Typography.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            TextField("°C", text: $waterTemp)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(AppTheme.Typography.headline)
                .foregroundColor(AppTheme.Colors.accent)
                .frame(width: 60)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var rainSection: some View {
        Toggle(isOn: $recentRain) {
            Label(LocalizedStringKey("weather.recent_rain"), systemImage: "cloud.rain.fill")
                .font(AppTheme.Typography.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
        }
        .toggleStyle(SwitchToggleStyle(tint: AppTheme.Colors.accent))
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var waterLevelSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("weather.water_level"))
                .font(AppTheme.Typography.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)

            Picker("", selection: $waterLevel) {
                ForEach(WeatherInput.WaterLevel.allCases, id: \.self) { level in
                    Text(LocalizedStringKey(level.localizedKey)).tag(level)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private func saveInput() {
        let input = WeatherInput(
            cloudiness: Int(cloudiness),
            windStrength: Int(windStrength),
            waterClarity: waterClarity,
            waterTemp: Double(waterTemp),
            recentRain: recentRain,
            waterLevel: waterLevel,
            sessionId: sessionService.activeSession?.id
        )
        sessionService.updateWeatherInput(input)
    }
}
