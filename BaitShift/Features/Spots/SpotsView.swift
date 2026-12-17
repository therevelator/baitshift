import SwiftUI
import CoreLocation

// MARK: - Open-in-Maps Menu (reusable)

struct OpenInMapsMenu: View {
    let coordinate: CLLocationCoordinate2D
    var label: String? = nil
    var compact: Bool = false

    var body: some View {
        Menu {
            ForEach(MapProvider.allCases) { provider in
                Button {
                    coordinate.open(with: provider, label: label)
                } label: {
                    Label(provider.displayName, systemImage: provider.iconName)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "location.fill")
                    .font(compact ? .caption : .callout)
                Text(LocalizedStringKey("maps.open"))
                    .font(compact ? AppTheme.Typography.caption : AppTheme.Typography.callout)
                Image(systemName: "chevron.down")
                    .font(.system(size: compact ? 9 : 11, weight: .bold))
            }
            .foregroundColor(AppTheme.Colors.accent)
        }
    }
}

// MARK: - Spots View (saved fishing locations)

struct SpotsView: View {
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var spots: [FavoriteSpot] = []
    @State private var showSave = false
    private let persistence = PersistenceController.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.md) {
                    saveCurrentButton
                    if spots.isEmpty {
                        emptyState
                    } else {
                        spotsList
                    }
                }
                .padding(AppTheme.Spacing.md)
                .padding(.bottom, 80)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.spots")))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedStringKey("action.close")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }
            .onAppear {
                locationManager.startUpdating()
                load()
            }
            .sheet(isPresented: $showSave) {
                SaveSpotSheet { load() }
            }
        }
    }

    // MARK: Save button (dedicated)

    private var saveCurrentButton: some View {
        Button {
            showSave = true
        } label: {
            HStack(spacing: AppTheme.Spacing.sm) {
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 24))
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey("spots.save_current"))
                        .font(AppTheme.Typography.title2)
                    if let loc = locationManager.currentLocation {
                        Text(locationManager.locationName ?? loc.coordinate.formattedCoordinate)
                            .font(AppTheme.Typography.caption)
                            .opacity(0.9)
                    } else {
                        Text(LocalizedStringKey("spots.no_location"))
                            .font(AppTheme.Typography.caption)
                            .opacity(0.9)
                    }
                }
                Spacer()
                Image(systemName: "plus.circle.fill").font(.system(size: 22))
            }
            .foregroundColor(.white)
            .padding(AppTheme.Spacing.md)
            .background(
                LinearGradient(colors: [AppTheme.Colors.accentDark, AppTheme.Colors.accent],
                               startPoint: .leading, endPoint: .trailing)
            )
            .cornerRadius(AppTheme.CornerRadius.lg)
        }
        .disabled(locationManager.currentLocation == nil)
        .opacity(locationManager.currentLocation == nil ? 0.6 : 1)
    }

    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "mappin.slash")
                .font(.system(size: 56))
                .foregroundColor(AppTheme.Colors.textDisabled)
            Text(LocalizedStringKey("spots.empty.title"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(LocalizedStringKey("spots.empty.subtitle"))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, AppTheme.Spacing.xxl)
    }

    private var spotsList: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            ForEach(spots) { spot in
                spotRow(spot)
            }
        }
    }

    private func spotRow(_ spot: FavoriteSpot) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            HStack(spacing: AppTheme.Spacing.sm) {
                Image(systemName: spot.waterType.iconName)
                    .font(.system(size: 20))
                    .foregroundColor(AppTheme.Colors.accent)
                    .frame(width: 40, height: 40)
                    .background(AppTheme.Colors.accent.opacity(0.12))
                    .cornerRadius(AppTheme.CornerRadius.sm)
                VStack(alignment: .leading, spacing: 2) {
                    Text(spot.name)
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text(spot.coordinate.formattedCoordinate)
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                if spot.catchCount > 0 {
                    VStack(spacing: 0) {
                        Text("\(spot.catchCount)")
                            .font(AppTheme.Typography.title2)
                            .foregroundColor(AppTheme.Colors.accent)
                        Image(systemName: "fish.fill")
                            .font(.caption2)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
            }
            Divider().background(AppTheme.Colors.border)
            HStack {
                Text(spot.waterType.localizedKey.localized(language: appSettings.language))
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Spacer()
                OpenInMapsMenu(coordinate: spot.coordinate, label: spot.name)
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private func load() {
        spots = persistence.fetchAllSpots()
    }
}

// MARK: - Save Spot Sheet

struct SaveSpotSheet: View {
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var appSettings: AppSettings
    @Environment(\.dismiss) private var dismiss

    var onSaved: () -> Void

    @State private var name: String = ""
    @State private var waterType: WaterType = .lake
    private let persistence = PersistenceController.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.md) {
                    coordinateCard
                    nameCard
                    waterTypeCard
                }
                .padding(AppTheme.Spacing.md)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("spots.save.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedStringKey("action.cancel")) { dismiss() }
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedStringKey("action.save")) { save() }
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.Colors.accent)
                        .disabled(locationManager.currentLocation == nil)
                }
            }
            .onAppear {
                locationManager.startUpdating()
                if name.isEmpty { name = locationManager.locationName ?? "" }
            }
        }
    }

    private var coordinateCard: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "location.fill")
                .foregroundColor(AppTheme.Colors.accent)
            if let loc = locationManager.currentLocation {
                Text(loc.coordinate.formattedCoordinate)
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textPrimary)
            } else {
                Text(LocalizedStringKey("spots.no_location"))
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text(LocalizedStringKey("spots.name"))
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            TextField(LocalizedStringKey("spots.name.placeholder"), text: $name)
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private var waterTypeCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("spots.water_type"))
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Picker("", selection: $waterType) {
                ForEach(WaterType.allCases, id: \.self) { type in
                    Text(type.localizedKey.localized(language: appSettings.language)).tag(type)
                }
            }
            .pickerStyle(.menu)
            .tint(AppTheme.Colors.accent)
        }
        .padding(AppTheme.Spacing.md).cardStyle()
    }

    private func save() {
        guard let coord = locationManager.currentLocation?.coordinate else { return }
        let finalName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let spot = FavoriteSpot(
            name: finalName.isEmpty ? (locationManager.locationName ?? "Spot") : finalName,
            latitude: coord.latitude,
            longitude: coord.longitude,
            waterType: waterType,
            notes: nil,
            lastVisited: Date(),
            catchCount: 0
        )
        persistence.saveFavoriteSpot(spot)
        onSaved()
        dismiss()
    }
}
