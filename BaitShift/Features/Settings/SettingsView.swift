import SwiftUI
import CoreLocation

struct SettingsView: View {
    @EnvironmentObject private var appSettings: AppSettings
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var pressureMonitor: PressureMonitor
    @EnvironmentObject private var aiAssistant: AIAssistant
    @EnvironmentObject private var notifications: NotificationService
    @State private var showAbout: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    languageSection
                    alertsSection
                    sessionSection
                    sensorSection
                    aiSection
                    dataSection
                    aboutSection
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.bottom, 80)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.settings")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
            .sheet(isPresented: $showAbout) {
                AboutView()
            }
        }
    }

    // MARK: - Language Section

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.language.section")

            VStack(spacing: 0) {
                ForEach(AppLanguage.allCases, id: \.self) { lang in
                    Button {
                        appSettings.language = lang
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.displayName)
                                    .font(AppTheme.Typography.body)
                                    .foregroundColor(AppTheme.Colors.textPrimary)
                                Text(lang.rawValue.uppercased())
                                    .font(AppTheme.Typography.caption2)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                            }
                            Spacer()
                            if appSettings.language == lang {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(AppTheme.Colors.accent)
                            }
                        }
                        .padding(AppTheme.Spacing.md)
                        .background(appSettings.language == lang ? AppTheme.Colors.accent.opacity(0.08) : AppTheme.Colors.surface)
                    }

                    if lang != AppLanguage.allCases.last {
                        Divider().background(AppTheme.Colors.border).padding(.leading, AppTheme.Spacing.md)
                    }
                }
            }
            .cornerRadius(AppTheme.CornerRadius.md)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                    .stroke(AppTheme.Colors.border, lineWidth: 1)
            )
        }
    }

    // MARK: - Alerts Section

    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.alerts.section")

            VStack(spacing: 0) {
                toggleRow(
                    icon: "clock.badge.exclamationmark.fill",
                    color: AppTheme.Colors.alert,
                    labelKey: "settings.alerts.no_bite",
                    isOn: $appSettings.noBiteAlertEnabled
                )
                Divider().background(AppTheme.Colors.border).padding(.leading, 52)

                toggleRow(
                    icon: "barometer",
                    color: AppTheme.Colors.waterLight,
                    labelKey: "settings.alerts.pressure",
                    isOn: $appSettings.pressureAlertEnabled
                )
                Divider().background(AppTheme.Colors.border).padding(.leading, 52)

                HStack {
                    Image(systemName: "timer")
                        .foregroundColor(AppTheme.Colors.accent)
                        .frame(width: 36)
                        .padding(.leading, AppTheme.Spacing.md)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(LocalizedStringKey("settings.alerts.threshold"))
                            .font(AppTheme.Typography.body)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(String(format: NSLocalizedString("settings.alerts.threshold.detail", comment: ""),
                                    appSettings.noBiteThresholdMinutes))
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    Spacer()
                    Stepper("", value: $appSettings.noBiteThresholdMinutes, in: 15...120, step: 15)
                        .labelsHidden()
                        .frame(width: 100)
                }
                .padding(.vertical, AppTheme.Spacing.sm)

                Divider().background(AppTheme.Colors.border).padding(.leading, 52)

                Button {
                    if notifications.authState == .denied {
                        notifications.openSystemSettings()
                    } else {
                        Task { await notifications.requestAuthorization() }
                    }
                } label: {
                    HStack {
                        Image(systemName: notifications.authState == .authorized ? "bell.badge.fill" : "bell.slash.fill")
                            .foregroundColor(notifications.authState == .authorized ? AppTheme.Colors.accent : AppTheme.Colors.alert)
                            .frame(width: 36)
                            .padding(.leading, AppTheme.Spacing.md)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedStringKey("settings.alerts.notifications"))
                                .font(AppTheme.Typography.body)
                                .foregroundColor(AppTheme.Colors.textPrimary)
                            Text(notificationStatusText)
                                .font(AppTheme.Typography.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        Spacer()
                        if notifications.authState == .authorized {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(AppTheme.Colors.accent)
                                .padding(.trailing, AppTheme.Spacing.md)
                        } else {
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                                .padding(.trailing, AppTheme.Spacing.md)
                        }
                    }
                    .padding(.vertical, AppTheme.Spacing.sm)
                }
            }
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
            .onAppear { notifications.refreshAuthState() }
        }
    }

    private var notificationStatusText: String {
        switch notifications.authState {
        case .authorized:   return NSLocalizedString("settings.alerts.notif.on", comment: "")
        case .denied:       return NSLocalizedString("settings.alerts.notif.denied", comment: "")
        case .notRequested: return NSLocalizedString("settings.alerts.notif.enable", comment: "")
        case .unknown:      return ""
        }
    }

    // MARK: - Session Section

    private var sessionSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.session.section")
            VStack(spacing: 0) {
                infoRow(icon: "location.fill", color: AppTheme.Colors.waterLight,
                        labelKey: "settings.session.location",
                        value: authStatusText)
                Divider().background(AppTheme.Colors.border).padding(.leading, 52)
                Button {
                    locationManager.requestPermission()
                } label: {
                    infoRow(icon: "location.circle.fill", color: AppTheme.Colors.accent,
                            labelKey: "settings.session.location_request",
                            value: "")
                }
            }
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
        }
    }

    private var authStatusText: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: return NSLocalizedString("settings.perm.granted", comment: "")
        case .denied, .restricted: return NSLocalizedString("settings.perm.denied", comment: "")
        default: return NSLocalizedString("settings.perm.not_requested", comment: "")
        }
    }

    // MARK: - Sensor Section

    private var sensorSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.sensors.section")
            VStack(spacing: 0) {
                infoRow(icon: "barometer", color: AppTheme.Colors.waterLight,
                        labelKey: "settings.sensors.barometer",
                        value: pressureMonitor.isAvailable ?
                            NSLocalizedString("settings.sensor.available", comment: "") :
                            NSLocalizedString("settings.sensor.unavailable", comment: ""))
                if let p = pressureMonitor.currentPressure {
                    Divider().background(AppTheme.Colors.border).padding(.leading, 52)
                    infoRow(icon: "gauge.medium", color: AppTheme.Colors.accent,
                            labelKey: "settings.sensors.current_pressure",
                            value: p.formattedPressure)
                }
            }
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
        }
    }

    // MARK: - AI Section

    private var aiSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.ai.section")
            VStack(spacing: 0) {
                infoRow(icon: "sparkles", color: AppTheme.Colors.accent,
                        labelKey: "settings.ai.model",
                        value: aiStatusText)
                Divider().background(AppTheme.Colors.border).padding(.leading, 52)
                infoRow(icon: "lock.shield.fill", color: AppTheme.Colors.waterLight,
                        labelKey: "settings.ai.privacy",
                        value: NSLocalizedString("settings.ai.on_device", comment: ""))
            }
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
        }
        .onAppear { aiAssistant.refreshAvailability() }
    }

    private var aiStatusText: String {
        switch aiAssistant.availability {
        case .available:
            return NSLocalizedString("settings.ai.available", comment: "")
        case .checking:
            return NSLocalizedString("settings.ai.checking", comment: "")
        case .unavailable(let reason):
            return NSLocalizedString("ai.unavailable.\(reason)", comment: "")
        }
    }

    // MARK: - Data Section

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.data.section")
            VStack(spacing: 0) {
                infoRow(icon: "internaldrive.fill", color: AppTheme.Colors.textSecondary,
                        labelKey: "settings.data.storage",
                        value: NSLocalizedString("settings.data.local", comment: ""))
                Divider().background(AppTheme.Colors.border).padding(.leading, 52)
                infoRow(icon: "wifi.slash", color: AppTheme.Colors.accent,
                        labelKey: "settings.data.offline",
                        value: NSLocalizedString("settings.data.fully_offline", comment: ""))
            }
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            sectionHeader(key: "settings.about.section")
            Button {
                showAbout = true
            } label: {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(AppTheme.Colors.accent)
                        .frame(width: 36)
                        .padding(.leading, AppTheme.Spacing.md)
                    Text(LocalizedStringKey("settings.about.title"))
                        .font(AppTheme.Typography.body)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .padding(.trailing, AppTheme.Spacing.md)
                }
                .padding(.vertical, AppTheme.Spacing.md)
                .background(AppTheme.Colors.surface)
                .cornerRadius(AppTheme.CornerRadius.md)
            }
        }
    }

    // MARK: - Helpers

    private func sectionHeader(key: String) -> some View {
        Text(LocalizedStringKey(key))
            .font(AppTheme.Typography.caption)
            .foregroundColor(AppTheme.Colors.textSecondary)
            .textCase(.uppercase)
            .tracking(1.2)
            .padding(.leading, 4)
    }

    private func toggleRow(icon: String, color: Color, labelKey: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 36)
                .padding(.leading, AppTheme.Spacing.md)
            Text(LocalizedStringKey(labelKey))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: AppTheme.Colors.accent))
                .padding(.trailing, AppTheme.Spacing.md)
        }
        .padding(.vertical, AppTheme.Spacing.sm)
    }

    private func infoRow(icon: String, color: Color, labelKey: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 36)
                .padding(.leading, AppTheme.Spacing.md)
            Text(LocalizedStringKey(labelKey))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            Text(value)
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .padding(.trailing, AppTheme.Spacing.md)
        }
        .padding(.vertical, AppTheme.Spacing.md)
    }
}

// MARK: - About View

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    VStack(spacing: AppTheme.Spacing.sm) {
                        Image(systemName: "fish.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(AppTheme.Colors.accent)
                        Text("BaitShift")
                            .font(AppTheme.Typography.largeTitle)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(LocalizedStringKey("about.tagline"))
                            .font(AppTheme.Typography.body)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, AppTheme.Spacing.xl)

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                        featureItem(icon: "brain.head.profile", key: "about.feature1")
                        featureItem(icon: "barometer", key: "about.feature2")
                        featureItem(icon: "wifi.slash", key: "about.feature3")
                        featureItem(icon: "camera.viewfinder", key: "about.feature4")
                        featureItem(icon: "chart.line.uptrend.xyaxis", key: "about.feature5")
                    }
                    .padding(AppTheme.Spacing.md)
                    .cardStyle()

                    Text(LocalizedStringKey("about.philosophy"))
                        .font(AppTheme.Typography.body)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, AppTheme.Spacing.md)
                        .padding(.bottom, AppTheme.Spacing.xl)
                }
                .padding(.horizontal, AppTheme.Spacing.md)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("about.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedStringKey("action.close")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }
        }
    }

    private func featureItem(icon: String, key: String) -> some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(AppTheme.Colors.accent)
                .frame(width: 28)
            Text(LocalizedStringKey(key))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
        }
    }
}
