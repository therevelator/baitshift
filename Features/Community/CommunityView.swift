import SwiftUI

// MARK: - Community View
// Scaffolded for future backend integration.
// Local catches that are marked as public are shown first.

struct CommunityView: View {
    @EnvironmentObject private var appSettings: AppSettings
    @State private var localPublicCatches: [CatchEntry] = []
    private let persistence = PersistenceController.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.Spacing.lg) {
                    comingSoonBanner
                    localPublicSection
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.bottom, 80)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(Text(LocalizedStringKey("nav.community")))
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(AppTheme.Colors.background, for: .navigationBar)
            .onAppear { loadLocal() }
        }
    }

    private var comingSoonBanner: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.Colors.accent.opacity(0.5))
            Text(LocalizedStringKey("community.coming_soon.title"))
                .font(AppTheme.Typography.title2)
                .foregroundColor(AppTheme.Colors.textPrimary)
                .multilineTextAlignment(.center)
            Text(LocalizedStringKey("community.coming_soon.subtitle"))
                .font(AppTheme.Typography.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(AppTheme.Spacing.xl)
        .cardStyle()
    }

    private var localPublicSection: some View {
        Group {
            if !localPublicCatches.isEmpty {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                    Text(LocalizedStringKey("community.your_public"))
                        .font(AppTheme.Typography.title2)
                        .foregroundColor(AppTheme.Colors.textPrimary)

                    ForEach(localPublicCatches) { catch_ in
                        CatchEntryRow(entry: catch_)
                            .environmentObject(appSettings)
                    }
                }
            }
        }
    }

    private func loadLocal() {
        let all = persistence.fetchRecentCatches(limit: 100)
        localPublicCatches = all.filter { $0.isPublic }
    }
}
