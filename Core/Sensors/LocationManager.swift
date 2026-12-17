import Foundation
import CoreLocation
import Combine

// MARK: - Location Manager

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var currentLocation: CLLocation?
    @Published var locationName: String?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var sunriseTime: Date?
    @Published var sunsetTime: Date?

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.distanceFilter = 100
        authorizationStatus = manager.authorizationStatus
        updateSolarTimes()
    }

    // MARK: - Authorization

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func startUpdating() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            requestPermission()
            return
        }
        manager.startUpdatingLocation()
    }

    func stopUpdating() {
        manager.stopUpdatingLocation()
    }

    // MARK: - Delegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.authorizationStatus = manager.authorizationStatus
            if manager.authorizationStatus == .authorizedWhenInUse ||
               manager.authorizationStatus == .authorizedAlways {
                manager.startUpdatingLocation()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        DispatchQueue.main.async {
            self.currentLocation = location
            self.updateSolarTimes()
        }
        reverseGeocode(location)
    }

    // MARK: - Reverse Geocoding

    private func reverseGeocode(_ location: CLLocation) {
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            DispatchQueue.main.async {
                if let placemark = placemarks?.first {
                    let parts = [placemark.locality, placemark.administrativeArea]
                        .compactMap { $0 }
                    self?.locationName = parts.joined(separator: ", ")
                }
            }
        }
    }

    // MARK: - Solar Calculations (offline, math-based)

    func updateSolarTimes() {
        let coord = currentLocation?.coordinate
        let lat = coord?.latitude ?? 45.9432   // Romania center default
        let lon = coord?.longitude ?? 24.9668
        let (sunrise, sunset) = SolarCalculator.sunriseSunset(
            latitude: lat, longitude: lon, date: Date()
        )
        DispatchQueue.main.async {
            self.sunriseTime = sunrise
            self.sunsetTime = sunset
        }
    }

    var isNearSunrise: Bool {
        guard let sunrise = sunriseTime else { return false }
        let diff = abs(Date().timeIntervalSince(sunrise))
        return diff < 3600  // within 1 hour of sunrise
    }

    var isNearSunset: Bool {
        guard let sunset = sunsetTime else { return false }
        let diff = abs(Date().timeIntervalSince(sunset))
        return diff < 3600
    }
}

// MARK: - Solar Calculator (fully offline)

struct SolarCalculator {

    /// Returns approximate sunrise and sunset times for a given date and location.
    /// Uses the NOAA solar calculation algorithm.
    static func sunriseSunset(latitude: Double, longitude: Double, date: Date) -> (sunrise: Date?, sunset: Date?) {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1

        let B = (360.0 / 365.0) * Double(dayOfYear - 81) * .pi / 180.0
        let eot = 9.87 * sin(2 * B) - 7.53 * cos(B) - 1.5 * sin(B)  // minutes
        let declination = 23.45 * sin(B) * .pi / 180.0
        let latRad = latitude * .pi / 180.0

        let cosHourAngle = -tan(latRad) * tan(declination)
        guard cosHourAngle >= -1 && cosHourAngle <= 1 else {
            return (nil, nil)  // polar day or night
        }

        let hourAngle = acos(cosHourAngle) * 180 / .pi  // degrees

        let timeZoneOffset = Double(TimeZone.current.secondsFromGMT()) / 3600.0

        let solarNoonMinutes = 720 - 4 * longitude - eot + timeZoneOffset * 60
        let sunriseMinutes = solarNoonMinutes - 4 * hourAngle
        let sunsetMinutes  = solarNoonMinutes + 4 * hourAngle

        func minutesToDate(_ minutes: Double) -> Date? {
            var comps = calendar.dateComponents([.year, .month, .day], from: date)
            comps.hour = 0
            comps.minute = 0
            comps.second = 0
            guard let midnight = calendar.date(from: comps) else { return nil }
            return midnight.addingTimeInterval(minutes * 60)
        }

        return (minutesToDate(sunriseMinutes), minutesToDate(sunsetMinutes))
    }
}
