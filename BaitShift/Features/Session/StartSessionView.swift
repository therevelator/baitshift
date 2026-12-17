import SwiftUI
import CoreLocation

struct StartSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var sessionService: SessionService
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings

    @State private var selectedSpecies: FishSpecies = .pike
    @State private var selectedWater: WaterType = .lake
    @State private var selectedStyle: FishingStyle = .spinning
    @State private var customLocation: String = ""
    @State private var step: Int = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                stepIndicator
                    .padding(.vertical, AppTheme.Spacing.md)

                TabView(selection: $step) {
                    speciesStep.tag(0)
                    waterTypeStep.tag(1)
                    styleStep.tag(2)
                    confirmStep.tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                navigationButtons
                    .padding(AppTheme.Spacing.md)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("session.start.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedStringKey("action.cancel")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
        }
    }

    // MARK: - Step Indicator

    private var stepIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<4) { i in
                Capsule()
                    .fill(i <= step ? AppTheme.Colors.accent : AppTheme.Colors.border)
                    .frame(height: 4)
                    .animation(.easeInOut, value: step)
            }
        }
        .padding(.horizontal, AppTheme.Spacing.lg)
    }

    // MARK: - Step 1: Species

    private var speciesStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                stepHeader(icon: "fish.fill", titleKey: "session.species.title", subtitleKey: "session.species.subtitle")

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
                    ForEach(FishSpecies.allCases, id: \.self) { species in
                        speciesCard(species)
                    }
                }
            }
            .padding(AppTheme.Spacing.md)
        }
    }

    private func speciesCard(_ species: FishSpecies) -> some View {
        Button {
            selectedSpecies = species
        } label: {
            VStack(spacing: AppTheme.Spacing.sm) {
                Text(species.emoji)
                    .font(.system(size: 36))
                Text(LocalizedStringKey(species.localizedKey))
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(AppTheme.Spacing.md)
            .background(selectedSpecies == species ? AppTheme.Colors.accent.opacity(0.2) : AppTheme.Colors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                    .stroke(selectedSpecies == species ? AppTheme.Colors.accent : Color.clear, lineWidth: 2)
            )
            .cornerRadius(AppTheme.CornerRadius.md)
        }
    }

    // MARK: - Step 2: Water Type

    private var waterTypeStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                stepHeader(icon: "drop.fill", titleKey: "session.water.title", subtitleKey: "session.water.subtitle")

                ForEach(WaterType.allCases, id: \.self) { water in
                    waterTypeRow(water)
                }
            }
            .padding(AppTheme.Spacing.md)
        }
    }

    private func waterTypeRow(_ water: WaterType) -> some View {
        Button {
            selectedWater = water
        } label: {
            HStack(spacing: AppTheme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(selectedWater == water ? AppTheme.Colors.water.opacity(0.3) : AppTheme.Colors.surface)
                        .frame(width: 48, height: 48)
                    Image(systemName: water.iconName)
                        .font(.system(size: 20))
                        .foregroundColor(selectedWater == water ? AppTheme.Colors.waterLight : AppTheme.Colors.textSecondary)
                }
                Text(LocalizedStringKey(water.localizedKey))
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                if selectedWater == water {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }
            .padding(AppTheme.Spacing.md)
            .background(selectedWater == water ? AppTheme.Colors.water.opacity(0.1) : AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
        }
    }

    // MARK: - Step 3: Fishing Style

    private var styleStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                stepHeader(icon: "figure.fishing", titleKey: "session.style.title", subtitleKey: "session.style.subtitle")

                ForEach(FishingStyle.allCases, id: \.self) { style in
                    styleRow(style)
                }
            }
            .padding(AppTheme.Spacing.md)
        }
    }

    private func styleRow(_ style: FishingStyle) -> some View {
        Button {
            selectedStyle = style
        } label: {
            HStack {
                Text(LocalizedStringKey(style.localizedKey))
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                if selectedStyle == style {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }
            .padding(AppTheme.Spacing.md)
            .background(selectedStyle == style ? AppTheme.Colors.accent.opacity(0.1) : AppTheme.Colors.surface)
            .cornerRadius(AppTheme.CornerRadius.md)
        }
    }

    // MARK: - Step 4: Confirm

    private var confirmStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                stepHeader(icon: "checkmark.seal.fill", titleKey: "session.confirm.title", subtitleKey: "session.confirm.subtitle")

                VStack(spacing: AppTheme.Spacing.sm) {
                    confirmRow(icon: "fish.fill", color: AppTheme.Colors.accent,
                               label: "session.species.title",
                               value: selectedSpecies.localizedKey.localized(language: appSettings.language))
                    confirmRow(icon: "drop.fill", color: AppTheme.Colors.water,
                               label: "session.water.title",
                               value: selectedWater.localizedKey.localized(language: appSettings.language))
                    confirmRow(icon: "figure.fishing", color: AppTheme.Colors.alertLight,
                               label: "session.style.title",
                               value: selectedStyle.localizedKey.localized(language: appSettings.language))

                    VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                        Text(LocalizedStringKey("session.location.label"))
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        TextField(LocalizedStringKey("session.location.placeholder"), text: $customLocation)
                            .font(AppTheme.Typography.body)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                    }
                    .padding(AppTheme.Spacing.md)
                    .cardStyle()
                }
            }
            .padding(AppTheme.Spacing.md)
        }
    }

    private func confirmRow(icon: String, color: Color, label: String, value: String) -> some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.system(size: 16))
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringKey(label))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(value)
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
            }
            Spacer()
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    // MARK: - Navigation Buttons

    private var navigationButtons: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            if step > 0 {
                Button {
                    withAnimation { step -= 1 }
                } label: {
                    HStack {
                        Image(systemName: "chevron.left")
                        Text(LocalizedStringKey("action.back"))
                    }
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.md)
                    .background(AppTheme.Colors.surface)
                    .cornerRadius(AppTheme.CornerRadius.md)
                }
            }

            if step < 3 {
                Button {
                    withAnimation { step += 1 }
                } label: {
                    HStack {
                        Text(LocalizedStringKey("action.next"))
                        Image(systemName: "chevron.right")
                    }
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.md)
                    .background(AppTheme.Colors.accent)
                    .cornerRadius(AppTheme.CornerRadius.md)
                }
            } else {
                Button {
                    startSession()
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text(LocalizedStringKey("session.start.button"))
                    }
                    .font(AppTheme.Typography.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.md)
                    .background(
                        LinearGradient(colors: [AppTheme.Colors.accentDark, AppTheme.Colors.accent],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .cornerRadius(AppTheme.CornerRadius.md)
                    .shadow(color: AppTheme.Colors.accent.opacity(0.4), radius: 8, x: 0, y: 4)
                }
            }
        }
    }

    // MARK: - Helpers

    private func stepHeader(icon: String, titleKey: String, subtitleKey: String) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(AppTheme.Colors.accent)
            Text(LocalizedStringKey(titleKey))
                .font(AppTheme.Typography.title)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(LocalizedStringKey(subtitleKey))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding(.bottom, AppTheme.Spacing.sm)
    }

    private func startSession() {
        let loc = locationManager.currentLocation
        sessionService.startSession(
            species: selectedSpecies,
            waterType: selectedWater,
            style: selectedStyle,
            location: (
                lat: loc?.coordinate.latitude ?? 45.9432,
                lon: loc?.coordinate.longitude ?? 24.9668,
                name: customLocation.isEmpty ? locationManager.locationName : customLocation
            ),
            language: appSettings.language
        )
        dismiss()
    }
}
