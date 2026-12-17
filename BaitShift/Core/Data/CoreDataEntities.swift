import CoreData
import Foundation

// MARK: - FishingSessionEntity

@objc(FishingSessionEntity)
public class FishingSessionEntity: NSManagedObject {}

extension FishingSessionEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<FishingSessionEntity> {
        return NSFetchRequest<FishingSessionEntity>(entityName: "FishingSessionEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var startTime: Date?
    @NSManaged public var endTime: Date?
    @NSManaged public var targetSpecies: String?
    @NSManaged public var waterType: String?
    @NSManaged public var fishingStyle: String?
    @NSManaged public var locationName: String?
    @NSManaged public var latitude: Double
    @NSManaged public var longitude: Double
    @NSManaged public var notes: String?
    @NSManaged public var totalCatches: Int16
    @NSManaged public var totalBites: Int16
}

extension FishingSessionEntity: Identifiable {}

// MARK: - CatchEntryEntity

@objc(CatchEntryEntity)
public class CatchEntryEntity: NSManagedObject {}

extension CatchEntryEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<CatchEntryEntity> {
        return NSFetchRequest<CatchEntryEntity>(entityName: "CatchEntryEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var timestamp: Date?
    @NSManaged public var species: String?
    @NSManaged public var lureUsed: String?
    @NSManaged public var lureColor: String?
    @NSManaged public var lureSize: String?
    @NSManaged public var weightKg: Double
    @NSManaged public var lengthCm: Double
    @NSManaged public var photoData: Data?
    @NSManaged public var sessionId: UUID?
    @NSManaged public var pressure: Double
    @NSManaged public var pressureTrend: String?
    @NSManaged public var waterType: String?
    @NSManaged public var cloudiness: Int16
    @NSManaged public var windStrength: Int16
    @NSManaged public var waterClarity: String?
    @NSManaged public var waterTemp: Double
    @NSManaged public var notes: String?
    @NSManaged public var isPublic: Bool
    @NSManaged public var latitude: Double
    @NSManaged public var longitude: Double
    @NSManaged public var locationName: String?
}

extension CatchEntryEntity: Identifiable {}

// MARK: - PressureReadingEntity

@objc(PressureReadingEntity)
public class PressureReadingEntity: NSManagedObject {}

extension PressureReadingEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PressureReadingEntity> {
        return NSFetchRequest<PressureReadingEntity>(entityName: "PressureReadingEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var timestamp: Date?
    @NSManaged public var pressure: Double
    @NSManaged public var sessionId: UUID?
}

extension PressureReadingEntity: Identifiable {}

// MARK: - WeatherInputEntity

@objc(WeatherInputEntity)
public class WeatherInputEntity: NSManagedObject {}

extension WeatherInputEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<WeatherInputEntity> {
        return NSFetchRequest<WeatherInputEntity>(entityName: "WeatherInputEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var timestamp: Date?
    @NSManaged public var cloudiness: Int16
    @NSManaged public var windStrength: Int16
    @NSManaged public var waterClarity: String?
    @NSManaged public var waterTemp: Double
    @NSManaged public var recentRain: Bool
    @NSManaged public var waterLevel: String?
    @NSManaged public var sessionId: UUID?
}

extension WeatherInputEntity: Identifiable {}

// MARK: - FavoriteSpotEntity

@objc(FavoriteSpotEntity)
public class FavoriteSpotEntity: NSManagedObject {}

extension FavoriteSpotEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<FavoriteSpotEntity> {
        return NSFetchRequest<FavoriteSpotEntity>(entityName: "FavoriteSpotEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var latitude: Double
    @NSManaged public var longitude: Double
    @NSManaged public var waterType: String?
    @NSManaged public var notes: String?
    @NSManaged public var lastVisited: Date?
    @NSManaged public var catchCount: Int16
}

extension FavoriteSpotEntity: Identifiable {}
