import SwiftUI
import CoreData

@main
struct BaitShiftApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var sessionService = SessionService()
    @StateObject private var pressureMonitor = PressureMonitor()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var appSettings = AppSettings()
    @StateObject private var aiAssistant = AIAssistant()
    @StateObject private var notifications = NotificationService.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(sessionService)
                .environmentObject(pressureMonitor)
                .environmentObject(locationManager)
                .environmentObject(appSettings)
                .environmentObject(aiAssistant)
                .environmentObject(notifications)
                .environment(\.locale, appSettings.locale)
                .preferredColorScheme(.dark)
                .onAppear {
                    pressureMonitor.startMonitoring()
                    aiAssistant.refreshAvailability()
                    notifications.refreshAuthState()
                    // Set app's override locale
                    UserDefaults.standard.set([appSettings.language.rawValue], forKey: "AppleLanguages")
                    UserDefaults.standard.synchronize()
                }
        }
    }
}
