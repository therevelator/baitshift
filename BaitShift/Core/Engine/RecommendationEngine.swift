import Foundation
import Combine

// MARK: - Recommendation Engine
// Deterministic, explainable, rule-based system.
// Every recommendation has a traceable reason chain.
// No ML, no hallucination, no generic advice.

final class RecommendationEngine: ObservableObject {
    @Published var currentRecommendations: [Recommendation] = []
    @Published var lastEvaluationTime: Date?

    private let knowledgeBase = KnowledgeBase.shared
    private let persistence = PersistenceController.shared

    // MARK: - Core Evaluation

    /// Main entry point. Evaluates all rules against current session context.
    /// Returns sorted recommendations, highest priority first.
    func evaluate(context: SessionContext) -> [Recommendation] {
        var matchedRecs: [(priority: Int, recommendation: Recommendation)] = []

        for rule in knowledgeBase.rules {
            let allConditionsMet = rule.conditions.allSatisfy { $0.check(context) }
            guard allConditionsMet else { continue }

            let rec = buildRecommendation(from: rule.recommendation)
            matchedRecs.append((priority: rule.priority, recommendation: rec))
        }

        let sorted = matchedRecs
            .sorted { $0.priority > $1.priority }
            .prefix(5)
            .map(\.recommendation)

        DispatchQueue.main.async {
            self.currentRecommendations = Array(sorted)
            self.lastEvaluationTime = Date()
        }

        return Array(sorted)
    }

    // MARK: - Recommendation Builder

    private func buildRecommendation(from rule: RuleRecommendation) -> Recommendation {
        Recommendation(
            category: rule.category,
            titleKey: rule.titleRO,        // Engine stores RO; UI picks language
            actionKey: rule.actionRO,
            reasonKey: rule.reasonRO,
            triggeredBy: rule.triggerFactors,
            priority: rule.priority
        )
    }

    // MARK: - Bilingual Access

    func localizedRecommendations(for context: SessionContext, language: AppLanguage) -> [LocalizedRecommendation] {
        var matched: [(priority: Int, rule: FishingRule)] = []

        for rule in knowledgeBase.rules {
            let allMet = rule.conditions.allSatisfy { $0.check(context) }
            guard allMet else { continue }
            matched.append((rule.priority, rule))
        }

        return matched
            .sorted { $0.priority > $1.priority }
            .prefix(5)
            .map { _, rule in
                LocalizedRecommendation(
                    id: UUID(),
                    ruleId: rule.id,
                    category: rule.recommendation.category,
                    title: language == .romanian ? rule.recommendation.titleRO : rule.recommendation.titleEN,
                    action: language == .romanian ? rule.recommendation.actionRO : rule.recommendation.actionEN,
                    reason: language == .romanian ? rule.recommendation.reasonRO : rule.recommendation.reasonEN,
                    triggerFactors: rule.recommendation.triggerFactors,
                    priority: rule.recommendation.priority
                )
            }
    }

    // MARK: - Lure-specific Analysis

    func analyzeLure(type: LureType, context: SessionContext, language: AppLanguage) -> [LocalizedRecommendation] {
        let lureRules = knowledgeBase.rules.filter { rule in
            rule.conditions.contains { $0.type == .lightCondition || $0.type == .waterClarity }
        }

        var matched: [(priority: Int, rule: FishingRule)] = []
        for rule in lureRules {
            let allMet = rule.conditions.allSatisfy { $0.check(context) }
            if allMet { matched.append((rule.priority, rule)) }
        }

        return matched
            .sorted { $0.priority > $1.priority }
            .prefix(3)
            .map { _, rule in
                LocalizedRecommendation(
                    id: UUID(),
                    ruleId: rule.id,
                    category: rule.recommendation.category,
                    title: language == .romanian ? rule.recommendation.titleRO : rule.recommendation.titleEN,
                    action: language == .romanian ? rule.recommendation.actionRO : rule.recommendation.actionEN,
                    reason: language == .romanian ? rule.recommendation.reasonRO : rule.recommendation.reasonEN,
                    triggerFactors: rule.recommendation.triggerFactors,
                    priority: rule.recommendation.priority
                )
            }
    }

    // MARK: - History-enhanced Scoring

    /// Boosts recommendations that match conditions where the user previously caught fish.
    func evaluateWithHistory(context: SessionContext, language: AppLanguage) -> [LocalizedRecommendation] {
        let base = localizedRecommendations(for: context, language: language)
        let historicalLures = persistence.fetchSuccessfulLures(forSpecies: context.targetSpecies)
        let historicalConditions = persistence.fetchConditionsForSuccessfulCatches()

        let successfulTrends = Set(historicalConditions.prefix(3).map(\.trend))
        let currentTrendMatches = successfulTrends.contains(context.pressureTrend)

        return base.map { rec in
            var modified = rec
            if currentTrendMatches && !historicalLures.isEmpty {
                modified.historyBoost = true
                modified.topLureHint = historicalLures.first?.lure
            }
            return modified
        }
    }
}

// MARK: - Localized Recommendation

struct LocalizedRecommendation: Identifiable {
    var id: UUID
    var ruleId: String
    var category: RecommendationCategory
    var title: String
    var action: String
    var reason: String
    var triggerFactors: [TriggerFactor]
    var priority: Recommendation.RecommendationPriority
    var historyBoost: Bool = false
    var topLureHint: String?
}

// MARK: - Context Builder

struct ContextBuilder {

    static func build(
        from session: FishingSession,
        pressureMonitor: PressureMonitor,
        lastActivityDate: Date?
    ) -> SessionContext {
        let minutesSinceActivity: Int
        if let last = lastActivityDate {
            minutesSinceActivity = Int(Date().timeIntervalSince(last) / 60)
        } else {
            let sessionAge = Int(Date().timeIntervalSince(session.startTime) / 60)
            minutesSinceActivity = sessionAge
        }

        let sessionDuration = Int(Date().timeIntervalSince(session.startTime) / 60)
        let timeOfDay = TimeOfDay.current()
        let season = Season.current()
        let weatherInput = session.lastWeatherInput
        let cloudiness = weatherInput?.cloudiness ?? 50
        let light = LightCondition.estimate(timeOfDay: timeOfDay, cloudiness: cloudiness)

        return SessionContext(
            targetSpecies: session.targetSpecies,
            waterType: session.waterType,
            fishingStyle: session.fishingStyle,
            pressureTrend: pressureMonitor.pressureTrend,
            currentPressure: pressureMonitor.currentPressure,
            timeOfDay: timeOfDay,
            season: season,
            lightCondition: light,
            minutesSinceLastActivity: minutesSinceActivity,
            weatherInput: weatherInput,
            recentCatches: session.catches.suffix(10).reversed(),
            sessionDurationMinutes: sessionDuration
        )
    }
}
