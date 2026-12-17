import CoreData
import Foundation
import CoreData

// MARK: - Persistence Controller

final class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = PersistenceController.buildModel()
        container = NSPersistentContainer(name: "BaitShift", managedObjectModel: model)

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        // Enable automatic lightweight migration so schema additions (e.g. per-catch
        // location) don't break stores created by older builds.
        if let description = container.persistentStoreDescriptions.first {
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = true
        }

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("CoreData load error: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        return controller
    }()

    var viewContext: NSManagedObjectContext { container.viewContext }

    func save() {
        let context = container.viewContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            let nsError = error as NSError
            print("CoreData save error: \(nsError), \(nsError.userInfo)")
        }
    }

    func newBackgroundContext() -> NSManagedObjectContext {
        container.newBackgroundContext()
    }
}

// MARK: - Data Access Layer

extension PersistenceController {

    // MARK: Sessions

    func saveFishingSession(_ session: FishingSession) {
        let context = viewContext
        let entity = FishingSessionEntity(context: context)
        entity.populate(from: session)
        save()
    }

    func updateFishingSession(_ session: FishingSession) {
        let context = viewContext
        let request: NSFetchRequest<FishingSessionEntity> = FishingSessionEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", session.id as CVarArg)

        if let existing = try? context.fetch(request).first {
            existing.populate(from: session)
        } else {
            let entity = FishingSessionEntity(context: context)
            entity.populate(from: session)
        }
        save()
    }

    func fetchAllSessions() -> [FishingSession] {
        let request: NSFetchRequest<FishingSessionEntity> = FishingSessionEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "startTime", ascending: false)]
        let entities = (try? viewContext.fetch(request)) ?? []
        return entities.map { $0.toDomain() }
    }

    func fetchSessionById(_ id: UUID) -> FishingSession? {
        let request: NSFetchRequest<FishingSessionEntity> = FishingSessionEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        return (try? viewContext.fetch(request).first)?.toDomain()
    }

    // MARK: Catches

    func saveCatchEntry(_ entry: CatchEntry) {
        let context = viewContext
        let entity = CatchEntryEntity(context: context)
        entity.populate(from: entry)
        save()
    }

    func fetchCatches(forSession sessionId: UUID) -> [CatchEntry] {
        let request: NSFetchRequest<CatchEntryEntity> = CatchEntryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "sessionId == %@", sessionId as CVarArg)
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        let entities = (try? viewContext.fetch(request)) ?? []
        return entities.map { $0.toDomain() }
    }

    func fetchRecentCatches(limit: Int = 50) -> [CatchEntry] {
        let request: NSFetchRequest<CatchEntryEntity> = CatchEntryEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        request.fetchLimit = limit
        let entities = (try? viewContext.fetch(request)) ?? []
        return entities.map { $0.toDomain() }
    }

    // MARK: Pressure Readings

    func savePressureReading(_ reading: PressureReading) {
        let context = viewContext
        let entity = PressureReadingEntity(context: context)
        entity.id = reading.id
        entity.timestamp = reading.timestamp
        entity.pressure = reading.pressure
        if let sid = reading.sessionId { entity.sessionId = sid }
        save()
    }

    func fetchPressureReadings(since date: Date, sessionId: UUID? = nil) -> [PressureReading] {
        let request: NSFetchRequest<PressureReadingEntity> = PressureReadingEntity.fetchRequest()
        var predicates: [NSPredicate] = [NSPredicate(format: "timestamp >= %@", date as NSDate)]
        if let sid = sessionId {
            predicates.append(NSPredicate(format: "sessionId == %@", sid as CVarArg))
        }
        request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: true)]
        let entities = (try? viewContext.fetch(request)) ?? []
        return entities.map {
            PressureReading(id: $0.id ?? UUID(), timestamp: $0.timestamp ?? Date(), pressure: $0.pressure, sessionId: $0.sessionId)
        }
    }

    // MARK: Favorite Spots

    func saveFavoriteSpot(_ spot: FavoriteSpot) {
        let context = viewContext
        let entity = FavoriteSpotEntity(context: context)
        entity.id = spot.id
        entity.name = spot.name
        entity.latitude = spot.latitude
        entity.longitude = spot.longitude
        entity.waterType = spot.waterType.rawValue
        entity.notes = spot.notes
        entity.catchCount = Int16(spot.catchCount)
        save()
    }

    func fetchAllSpots() -> [FavoriteSpot] {
        let request: NSFetchRequest<FavoriteSpotEntity> = FavoriteSpotEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "catchCount", ascending: false)]
        let entities = (try? viewContext.fetch(request)) ?? []
        return entities.compactMap { e -> FavoriteSpot? in
            guard let id = e.id, let name = e.name,
                  let waterTypeRaw = e.waterType,
                  let waterType = WaterType(rawValue: waterTypeRaw) else { return nil }
            return FavoriteSpot(id: id, name: name, latitude: e.latitude,
                                longitude: e.longitude, waterType: waterType,
                                notes: e.notes, catchCount: Int(e.catchCount))
        }
    }

    // MARK: Statistics

    func fetchSuccessfulLures(forSpecies species: FishSpecies? = nil) -> [(lure: String, count: Int)] {
        let catches = fetchRecentCatches(limit: 500)
        let filtered = species != nil ? catches.filter { $0.species == species } : catches
        var lureCounts: [String: Int] = [:]
        for c in filtered {
            if let lure = c.lureUsed, !lure.isEmpty {
                lureCounts[lure, default: 0] += 1
            }
        }
        return lureCounts
            .sorted { $0.value > $1.value }
            .map { (lure: $0.key, count: $0.value) }
    }

    func fetchConditionsForSuccessfulCatches() -> [(trend: PressureTrend, count: Int)] {
        let catches = fetchRecentCatches(limit: 500)
        var trendCounts: [PressureTrend: Int] = [:]
        for c in catches {
            if let trend = c.pressureTrend {
                trendCounts[trend, default: 0] += 1
            }
        }
        return trendCounts.sorted { $0.value > $1.value }
            .map { (trend: $0.key, count: $0.value) }
    }
}

// MARK: - Core Data Entity Extensions

extension FishingSessionEntity {
    func populate(from session: FishingSession) {
        id = session.id
        startTime = session.startTime
        endTime = session.endTime
        targetSpecies = session.targetSpecies.rawValue
        waterType = session.waterType.rawValue
        fishingStyle = session.fishingStyle.rawValue
        locationName = session.locationName
        latitude = session.latitude
        longitude = session.longitude
        notes = session.notes
        totalCatches = Int16(session.totalCatches)
        totalBites = Int16(session.totalBites)
    }

    func toDomain() -> FishingSession {
        FishingSession(
            id: id ?? UUID(),
            startTime: startTime ?? Date(),
            endTime: endTime,
            targetSpecies: FishSpecies(rawValue: targetSpecies ?? "") ?? .other,
            waterType: WaterType(rawValue: waterType ?? "") ?? .lake,
            fishingStyle: FishingStyle(rawValue: fishingStyle ?? "") ?? .spinning,
            locationName: locationName,
            latitude: latitude,
            longitude: longitude,
            notes: notes,
            totalCatches: Int(totalCatches),
            totalBites: Int(totalBites)
        )
    }
}

extension CatchEntryEntity {
    func populate(from entry: CatchEntry) {
        id = entry.id
        timestamp = entry.timestamp
        species = entry.species.rawValue
        lureUsed = entry.lureUsed
        lureColor = entry.lureColor
        lureSize = entry.lureSize
        weightKg = entry.weightKg ?? 0
        lengthCm = entry.lengthCm ?? 0
        photoData = entry.photoData
        sessionId = entry.sessionId
        pressure = entry.pressure ?? 0
        pressureTrend = entry.pressureTrend?.rawValue
        waterType = entry.waterType?.rawValue
        cloudiness = Int16(entry.cloudiness ?? 0)
        windStrength = Int16(entry.windStrength ?? 0)
        waterClarity = entry.waterClarity?.rawValue
        waterTemp = entry.waterTemp ?? 0
        notes = entry.notes
        isPublic = entry.isPublic
        latitude = entry.latitude ?? 0
        longitude = entry.longitude ?? 0
        locationName = entry.locationName
    }

    func toDomain() -> CatchEntry {
        CatchEntry(
            id: id ?? UUID(),
            timestamp: timestamp ?? Date(),
            species: FishSpecies(rawValue: species ?? "") ?? .other,
            lureUsed: lureUsed,
            lureColor: lureColor,
            lureSize: lureSize,
            weightKg: weightKg > 0 ? weightKg : nil,
            lengthCm: lengthCm > 0 ? lengthCm : nil,
            photoData: photoData,
            sessionId: sessionId ?? UUID(),
            pressure: pressure > 0 ? pressure : nil,
            pressureTrend: pressureTrend != nil ? PressureTrend(rawValue: pressureTrend!) : nil,
            waterType: waterType != nil ? WaterType(rawValue: waterType!) : nil,
            cloudiness: cloudiness > 0 ? Int(cloudiness) : nil,
            windStrength: windStrength > 0 ? Int(windStrength) : nil,
            waterClarity: waterClarity != nil ? WaterClarity(rawValue: waterClarity!) : nil,
            waterTemp: waterTemp > 0 ? waterTemp : nil,
            notes: notes,
            isPublic: isPublic,
            latitude: (latitude != 0 || longitude != 0) ? latitude : nil,
            longitude: (latitude != 0 || longitude != 0) ? longitude : nil,
            locationName: locationName
        )
    }
}
