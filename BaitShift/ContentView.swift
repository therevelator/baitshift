import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var sessionService: SessionService
    @EnvironmentObject private var appSettings: AppSettings
    @State private var selectedTab: AppTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView()
                    .tag(AppTab.home)

                JournalView()
                    .tag(AppTab.journal)

                LureScannerView()
                    .tag(AppTab.scanner)

                AnalyticsView()
                    .tag(AppTab.analytics)

                SettingsView()
                    .tag(AppTab.settings)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(.keyboard)
        .background(AppTheme.Colors.background)
        .sheet(isPresented: $sessionService.isSessionActive) {
            LiveSessionView()
                .interactiveDismissDisabled(true)
        }
    }
}

enum AppTab: Int, CaseIterable {
    case home = 0
    case journal = 1
    case scanner = 2
    case analytics = 3
    case settings = 4

    var iconName: String {
        switch self {
        case .home:     return "house.fill"
        case .journal:  return "book.closed.fill"
        case .scanner:  return "camera.viewfinder"
        case .analytics: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape.fill"
        }
    }

    var labelKey: String {
        switch self {
        case .home:      return "tab.home"
        case .journal:   return "tab.journal"
        case .scanner:   return "tab.scanner"
        case .analytics: return "tab.analytics"
        case .settings:  return "tab.settings"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: AppTab
    @EnvironmentObject private var sessionService: SessionService

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.iconName)
                            .font(.system(size: 22, weight: .medium))
                        Text(LocalizedStringKey(tab.labelKey))
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(selectedTab == tab ? AppTheme.Colors.accent : AppTheme.Colors.textSecondary)
                    .padding(.vertical, 10)
                }
            }
        }
        .background(
            Rectangle()
                .fill(AppTheme.Colors.surface)
                .ignoresSafeArea(edges: .bottom)
                .overlay(
                    Rectangle()
                        .fill(AppTheme.Colors.accent.opacity(0.15))
                        .frame(height: 1),
                    alignment: .top
                )
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(SessionService())
        .environmentObject(PressureMonitor())
        .environmentObject(LocationManager())
        .environmentObject(AppSettings())
}
