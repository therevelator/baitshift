import Foundation
import Combine

final class LiveSessionViewModel: ObservableObject {
    @Published var expandedRecId: UUID?
    @Published var showLogCatch: Bool = false
    @Published var showWeatherInput: Bool = false
    @Published var showEndConfirm: Bool = false
    @Published var activeTab: LiveTab = .recommendations

    enum LiveTab: String, CaseIterable {
        case recommendations = "live.tab.recommendations"
        case log             = "live.tab.log"
        case conditions      = "live.tab.conditions"
    }

    func toggleExpand(_ id: UUID) {
        expandedRecId = expandedRecId == id ? nil : id
    }

    func formatDuration(_ interval: TimeInterval) -> String {
        interval.formattedDuration
    }
}
