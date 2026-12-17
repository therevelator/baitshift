import SwiftUI
import CoreData

@main
struct BaitShiftApp: App {
    let persistenceController = PersistenceController.shared
    @StateObject private var sessionService = SessionService()
    @StateObject private var pressureMonitor = PressureMonitor()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var appSettings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(sessionService)
                .environmentObject(pressureMonitor)
                .environmentObject(locationManager)
                .environmentObject(appSettings)
                .environment(\.locale, appSettings.locale)
                .preferredColorScheme(.dark)
                .onAppear {
                    pressureMonitor.startMonitoring()
                }
        }
    }
}
