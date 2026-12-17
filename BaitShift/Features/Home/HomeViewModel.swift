import Foundation
import Combine

final class HomeViewModel: ObservableObject {
    @Published var recentSessions: [FishingSession] = []
    @Published var recentCatches: [CatchEntry] = []
    @Published var topLures: [(lure: String, count: Int)] = []
    @Published var isLoading: Bool = false

    private let persistence = PersistenceController.shared

    func loadData() {
        isLoading = true
        recentSessions = Array(persistence.fetchAllSessions().prefix(5))
        recentCatches = Array(persistence.fetchRecentCatches(limit: 10))
        topLures = Array(persistence.fetchSuccessfulLures().prefix(5))
        isLoading = false
    }

    var totalCatchesAllTime: Int {
        recentCatches.count
    }

    var bestSpecies: FishSpecies? {
        var counts: [FishSpecies: Int] = [:]
        for c in persistence.fetchRecentCatches(limit: 500) {
            counts[c.species, default: 0] += 1
        }
        return counts.max(by: { $0.value < $1.value })?.key
    }

    var sessionsThisMonth: Int {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
        return recentSessions.filter { $0.startTime >= start }.count
    }
}
