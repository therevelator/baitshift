import SwiftUI

struct JournalView: View {
    @EnvironmentObject private var appSettings: AppSettings
    @State private var sessions: [FishingSession] = []
    @State private var searchText: String = ""
    @State private var filterSpecies: FishSpecies? = nil
    @State private var showFilters: Bool = false

    private let persistence = PersistenceController.shared

    var filteredSessions: [FishingSession] {
        sessions.filter { session in
            let matchesSearch = searchText.isEmpty ||
                (session.locationName?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                session.targetSpecies.localizedKey.lowercased().contains(searchText.lowercased())
            let matchesSpecies = filterSpecies == nil || session.targetSpecies == filterSpecies
            return matchesSearch && matchesSpecies
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if sessions.isEmpty {
                    emptyState
                } else {
                    sessionList
                }
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.journal")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
            .searchable(text: $searchText, prompt: LocalizedStringKey("journal.search"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showFilters.toggle()
                    } label: {
                        Image(systemName: filterSpecies != nil ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundColor(filterSpecies != nil ? AppTheme.Colors.accent : AppTheme.Colors.textSecondary)
                    }
                }
            }
            .onAppear { loadData() }
            .sheet(isPresented: $showFilters) {
                filterSheet
            }
        }
    }

    // MARK: - Session List

    private var sessionList: some View {
        ScrollView {
            LazyVStack(spacing: AppTheme.Spacing.sm) {
                ForEach(filteredSessions) { session in
                    NavigationLink(destination: SessionDetailView(session: session)) {
                        JournalSessionCard(session: session)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.bottom, 80)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 64))
                .foregroundColor(AppTheme.Colors.textDisabled)
            Text(LocalizedStringKey("journal.empty.title"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(LocalizedStringKey("journal.empty.subtitle"))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppTheme.Spacing.xl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Filter Sheet

    private var filterSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                    Text(LocalizedStringKey("journal.filter.species"))
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                        .padding(.horizontal, AppTheme.Spacing.md)

                    Button {
                        filterSpecies = nil
                        showFilters = false
                    } label: {
                        filterRow(label: "journal.filter.all", selected: filterSpecies == nil)
                    }

                    ForEach(FishSpecies.allCases, id: \.self) { species in
                        Button {
                            filterSpecies = species
                            showFilters = false
                        } label: {
                            filterRow(emoji: species.emoji,
                                      label: species.localizedKey.localized(language: appSettings.language),
                                      selected: filterSpecies == species)
                        }
                    }
                }
                .padding(.vertical, AppTheme.Spacing.md)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("journal.filter.title")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedStringKey("action.close")) { showFilters = false }
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }
        }
    }

    private func filterRow(emoji: String? = nil, label: String, selected: Bool) -> some View {
        HStack {
            if let e = emoji { Text(e).font(.title3) }
            Text(label)
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            if selected {
                Image(systemName: "checkmark").foregroundColor(AppTheme.Colors.accent)
            }
        }
        .padding(.horizontal, AppTheme.Spacing.md)
        .padding(.vertical, AppTheme.Spacing.sm)
    }

    private func loadData() {
        sessions = persistence.fetchAllSessions()
    }
}

// MARK: - Journal Session Card

struct JournalSessionCard: View {
    let session: FishingSession
    @EnvironmentObject private var appSettings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: AppTheme.Spacing.sm) {
                Text(session.targetSpecies.emoji)
                    .font(.system(size: 32))
                    .frame(width: 48, height: 48)
                    .background(AppTheme.Colors.accent.opacity(0.12))
                    .cornerRadius(AppTheme.CornerRadius.sm)

                VStack(alignment: .leading, spacing: 4) {
                    Text(session.targetSpecies.localizedKey.localized(language: appSettings.language))
                        .font(AppTheme.Typography.headline)
                        .foregroundColor(AppTheme.Colors.textPrimary)

                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption2)
                        Text(session.startTime.formattedDateTime())
                    }
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)

                    if let name = session.locationName, !name.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill").font(.caption2)
                            Text(name)
                        }
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(session.totalCatches)")
                        .font(AppTheme.Typography.title)
                        .foregroundColor(AppTheme.Colors.accent)
                    Text(LocalizedStringKey("home.catches"))
                        .font(AppTheme.Typography.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    if let dur = session.duration {
                        Text(dur.formattedShort)
                            .font(AppTheme.Typography.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
            }
            .padding(AppTheme.Spacing.md)

            if session.totalCatches > 0 || session.totalBites > 0 {
                Divider().background(AppTheme.Colors.border)
                HStack(spacing: AppTheme.Spacing.lg) {
                    statCell(icon: "hand.point.up.left.fill", value: "\(session.totalBites)", labelKey: "journal.bites")
                    statCell(icon: "fish.fill", value: "\(session.totalCatches)", labelKey: "journal.catches")
                    statCell(icon: "drop.fill",
                             value: session.waterType.localizedKey.localized(language: appSettings.language),
                             labelKey: "journal.water_type")
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.vertical, AppTheme.Spacing.sm)
            }
        }
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.CornerRadius.md)
    }

    private func statCell(icon: String, value: String, labelKey: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Text(value)
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(LocalizedStringKey(labelKey))
                .font(AppTheme.Typography.caption2)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
    }
}

// MARK: - Session Detail View

struct SessionDetailView: View {
    let session: FishingSession
    @EnvironmentObject private var appSettings: AppSettings
    @State private var catches: [CatchEntry] = []
    private let persistence = PersistenceController.shared

    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.Spacing.md) {
                sessionSummaryCard
                if !catches.isEmpty {
                    catchesSection
                }
            }
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.bottom, 80)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle(session.targetSpecies.localizedKey.localized(language: appSettings.language))
        .navigationBarTitleDisplayMode(.large)
        .onAppear { catches = persistence.fetchCatches(forSession: session.id) }
    }

    private var sessionSummaryCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Text(session.startTime.formattedDateTime())
                    .font(AppTheme.Typography.callout)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Spacer()
                if let dur = session.duration {
                    Text(dur.formattedShort)
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.accent)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: AppTheme.Spacing.sm) {
                summaryCell(icon: "fish.fill", color: AppTheme.Colors.accent,
                            value: "\(session.totalCatches)", labelKey: "journal.catches")
                summaryCell(icon: "hand.point.up.left.fill", color: AppTheme.Colors.alertLight,
                            value: "\(session.totalBites)", labelKey: "journal.bites")
                summaryCell(icon: "drop.fill", color: AppTheme.Colors.waterLight,
                            value: session.waterType.localizedKey.localized(language: appSettings.language),
                            labelKey: "journal.water_type")
            }

            if let loc = session.locationName {
                HStack(spacing: 4) {
                    Image(systemName: "location.fill").font(.caption)
                    Text(loc)
                }
                .font(AppTheme.Typography.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .padding(AppTheme.Spacing.md)
        .cardStyle()
    }

    private func summaryCell(icon: String, color: Color, value: String, labelKey: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundColor(color).font(.system(size: 18))
            Text(value).font(AppTheme.Typography.title2).foregroundColor(AppTheme.Colors.textPrimary)
            Text(LocalizedStringKey(labelKey)).font(AppTheme.Typography.caption2).foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding(AppTheme.Spacing.sm)
        .background(AppTheme.Colors.surfaceElevated)
        .cornerRadius(AppTheme.CornerRadius.sm)
    }

    private var catchesSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text(LocalizedStringKey("journal.catches_list"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)

            ForEach(catches) { entry in
                CatchEntryRow(entry: entry)
            }
        }
    }
}

// MARK: - Catch Entry Row

struct CatchEntryRow: View {
    let entry: CatchEntry
    @EnvironmentObject private var appSettings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            HStack(spacing: AppTheme.Spacing.sm) {
                Text(entry.species.emoji).font(.system(size: 28))

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.species.localizedKey.localized(language: appSettings.language))
                        .font(AppTheme.Typography.callout)
                        .foregroundColor(AppTheme.Colors.textPrimary)

                    HStack(spacing: 8) {
                        if let lure = entry.lureUsed {
                            Label(lure, systemImage: "target")
                                .font(AppTheme.Typography.caption)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        if let w = entry.formattedWeight {
                            Text(w).font(AppTheme.Typography.caption).foregroundColor(AppTheme.Colors.accent)
                        }
                    }
                }
                Spacer()
                Text(entry.timestamp.formattedTime())
                    .font(AppTheme.Typography.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }

            if let coord = entry.coordinate {
                HStack(spacing: 4) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text(entry.locationName ?? coord.formattedCoordinate)
                        .font(AppTheme.Typography.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .lineLimit(1)
                    Spacer()
                    OpenInMapsMenu(
                        coordinate: coord,
                        label: entry.locationName ?? entry.species.localizedKey.localized(language: appSettings.language),
                        compact: true
                    )
                }
                .padding(.leading, 40)
            }
        }
        .padding(AppTheme.Spacing.sm)
        .cardStyle()
    }
}
