import CoreData
import Foundation

// MARK: - Programmatic Core Data Model
// Builds the NSManagedObjectModel in code so no binary .xcdatamodeld is required.

extension PersistenceController {

    /// Builds the managed object model programmatically.
    static func buildModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let sessionEntity    = buildSessionEntity()
        let catchEntity      = buildCatchEntity()
        let pressureEntity   = buildPressureEntity()
        let weatherEntity    = buildWeatherEntity()
        let spotEntity       = buildSpotEntity()

        model.entities = [sessionEntity, catchEntity, pressureEntity, weatherEntity, spotEntity]
        return model
    }

    // MARK: - FishingSessionEntity

    private static func buildSessionEntity() -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = "FishingSessionEntity"
        entity.managedObjectClassName = "FishingSessionEntity"

        entity.properties = [
            uuidAttr("id"),
            dateAttr("startTime"),
            optionalDateAttr("endTime"),
            stringAttr("targetSpecies"),
            stringAttr("waterType"),
            stringAttr("fishingStyle"),
            optionalStringAttr("locationName"),
            doubleAttr("latitude"),
            doubleAttr("longitude"),
            optionalStringAttr("notes"),
            int16Attr("totalCatches"),
            int16Attr("totalBites"),
        ]
        return entity
    }

    // MARK: - CatchEntryEntity

    private static func buildCatchEntity() -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = "CatchEntryEntity"
        entity.managedObjectClassName = "CatchEntryEntity"

        entity.properties = [
            uuidAttr("id"),
            dateAttr("timestamp"),
            stringAttr("species"),
            optionalStringAttr("lureUsed"),
            optionalStringAttr("lureColor"),
            optionalStringAttr("lureSize"),
            doubleAttr("weightKg"),
            doubleAttr("lengthCm"),
            optionalBinaryAttr("photoData"),
            uuidAttr("sessionId"),
            doubleAttr("pressure"),
            optionalStringAttr("pressureTrend"),
            optionalStringAttr("waterType"),
            int16Attr("cloudiness"),
            int16Attr("windStrength"),
            optionalStringAttr("waterClarity"),
            doubleAttr("waterTemp"),
            optionalStringAttr("notes"),
            boolAttr("isPublic"),
            doubleAttr("latitude"),
            doubleAttr("longitude"),
            optionalStringAttr("locationName"),
        ]
        return entity
    }

    // MARK: - PressureReadingEntity

    private static func buildPressureEntity() -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = "PressureReadingEntity"
        entity.managedObjectClassName = "PressureReadingEntity"

        entity.properties = [
            uuidAttr("id"),
            dateAttr("timestamp"),
            doubleAttr("pressure"),
            optionalUUIDAttr("sessionId"),
        ]
        return entity
    }

    // MARK: - WeatherInputEntity

    private static func buildWeatherEntity() -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = "WeatherInputEntity"
        entity.managedObjectClassName = "WeatherInputEntity"

        entity.properties = [
            uuidAttr("id"),
            dateAttr("timestamp"),
            int16Attr("cloudiness"),
            int16Attr("windStrength"),
            stringAttr("waterClarity"),
            doubleAttr("waterTemp"),
            boolAttr("recentRain"),
            stringAttr("waterLevel"),
            optionalUUIDAttr("sessionId"),
        ]
        return entity
    }

    // MARK: - FavoriteSpotEntity

    private static func buildSpotEntity() -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = "FavoriteSpotEntity"
        entity.managedObjectClassName = "FavoriteSpotEntity"

        entity.properties = [
            uuidAttr("id"),
            stringAttr("name"),
            doubleAttr("latitude"),
            doubleAttr("longitude"),
            stringAttr("waterType"),
            optionalStringAttr("notes"),
            optionalDateAttr("lastVisited"),
            int16Attr("catchCount"),
        ]
        return entity
    }

    // MARK: - Attribute Builders

    private static func uuidAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .UUIDAttributeType
        a.isOptional = false
        return a
    }

    private static func optionalUUIDAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .UUIDAttributeType
        a.isOptional = true
        return a
    }

    private static func stringAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .stringAttributeType
        a.isOptional = false
        a.defaultValue = ""
        return a
    }

    private static func optionalStringAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .stringAttributeType
        a.isOptional = true
        return a
    }

    private static func dateAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .dateAttributeType
        a.isOptional = false
        a.defaultValue = Date()
        return a
    }

    private static func optionalDateAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .dateAttributeType
        a.isOptional = true
        return a
    }

    private static func doubleAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .doubleAttributeType
        a.isOptional = false
        a.defaultValue = 0.0
        return a
    }

    private static func int16Attr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .integer16AttributeType
        a.isOptional = false
        a.defaultValue = 0
        return a
    }

    private static func boolAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .booleanAttributeType
        a.isOptional = false
        a.defaultValue = false
        return a
    }

    private static func optionalBinaryAttr(_ name: String) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = .binaryDataAttributeType
        a.isOptional = true
        a.allowsExternalBinaryDataStorage = true
        return a
    }
}
