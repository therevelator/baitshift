import Foundation
import SwiftUI
import Combine

/// App-wide user preferences and settings
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Language
    
    @Published var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Keys.language)
            // Update the app's locale
            updateLocale()
        }
    }
    
    var locale: Locale {
        language.locale
    }
    
    // MARK: - Alerts
    
    @Published var noBiteAlertEnabled: Bool {
        didSet { defaults.set(noBiteAlertEnabled, forKey: Keys.noBiteAlertEnabled) }
    }
    
    @Published var pressureAlertEnabled: Bool {
        didSet { defaults.set(pressureAlertEnabled, forKey: Keys.pressureAlertEnabled) }
    }
    
    @Published var noBiteThresholdMinutes: Int {
        didSet { defaults.set(noBiteThresholdMinutes, forKey: Keys.noBiteThreshold) }
    }
    
    // MARK: - Keys
    
    private enum Keys {
        static let language = "app.language"
        static let noBiteAlertEnabled = "alerts.no_bite_enabled"
        static let pressureAlertEnabled = "alerts.pressure_enabled"
        static let noBiteThreshold = "alerts.no_bite_threshold"
    }
    
    // MARK: - Init
    
    init() {
        // Load saved language or default to system language
        let savedLanguage = defaults.string(forKey: Keys.language)
        self.language = savedLanguage.flatMap { AppLanguage(rawValue: $0) } ?? .english
        
        // Load alert settings
        self.noBiteAlertEnabled = defaults.bool(forKey: Keys.noBiteAlertEnabled)
        self.pressureAlertEnabled = defaults.bool(forKey: Keys.pressureAlertEnabled)
        self.noBiteThresholdMinutes = defaults.object(forKey: Keys.noBiteThreshold) as? Int ?? 30
    }
    
    // MARK: - Methods
    
    private func updateLocale() {
        // Force refresh of the UI when language changes
        objectWillChange.send()
    }
    
    /// Reset all settings to defaults
    func resetToDefaults() {
        language = .english
        noBiteAlertEnabled = false
        pressureAlertEnabled = false
        noBiteThresholdMinutes = 30
    }
}
