import Foundation
import Combine
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - AI Grounding
// A deterministic snapshot of the current fishing situation, assembled from the
// rule-based engine and sensors. The on-device model only ever reasons OVER these
// facts — it is never the source of truth. This keeps advice grounded and offline.

struct AIGrounding {
    var language: AppLanguage
    var factLines: [String]
    var recommendations: [String]
    var suggestedQuestions: [String]

    var promptContext: String {
        var parts: [String] = []
        if !factLines.isEmpty {
            parts.append(factLines.map { "- \($0)" }.joined(separator: "\n"))
        }
        if !recommendations.isEmpty {
            let header = language == .romanian
                ? "Recomandările motorului (bazat pe reguli):"
                : "Engine recommendations (rule-based):"
            parts.append(header + "\n" + recommendations.map { "- \($0)" }.joined(separator: "\n"))
        }
        return parts.joined(separator: "\n\n")
    }
}

// MARK: - Grounding Builder

enum AIGroundingBuilder {

    static func build(
        session: FishingSession?,
        pressureMonitor: PressureMonitor,
        locationManager: LocationManager,
        language: AppLanguage,
        lure: LureAnalysisResult? = nil
    ) -> AIGrounding {
        let ro = language == .romanian
        let engine = RecommendationEngine()
        let persistence = PersistenceController.shared
        var facts: [String] = []
        var recs: [String] = []

        // Lure detected from a photo (Vision perception → grounded facts for the model)
        if let lure {
            if let type = lure.detectedLureType {
                facts.append((ro ? "Nălucă detectată din poză: " : "Lure detected from photo: ")
                             + type.localizedKey.localized(language: language))
            } else {
                facts.append(ro ? "Nălucă detectată din poză: tip incert" : "Lure detected from photo: uncertain type")
            }
            facts.append((ro ? "Dimensiune estimată: " : "Estimated size: ") + lureSize(lure.estimatedSize, ro: ro))
            facts.append((ro ? "Strălucire: " : "Flashiness: ") + lureFlashiness(lure.flashiness, ro: ro))
            facts.append((ro ? "Prezentare: " : "Presentation: ") + lurePresentation(lure.presentation, ro: ro))
            if !lure.estimatedColors.isEmpty {
                facts.append((ro ? "Culori dominante: " : "Dominant colours: ") + lure.estimatedColors.joined(separator: ", "))
            }
        }

        // Target / water / style (only during a session)
        if let session {
            facts.append((ro ? "Specie țintă: " : "Target species: ")
                         + session.targetSpecies.localizedKey.localized(language: language))
            facts.append((ro ? "Tip de apă: " : "Water type: ")
                         + session.waterType.localizedKey.localized(language: language))
            facts.append((ro ? "Stil de pescuit: " : "Fishing style: ")
                         + session.fishingStyle.localizedKey.localized(language: language))
        }

        // Pressure
        let trend = pressureMonitor.pressureTrend
        if let p = pressureMonitor.currentPressure {
            facts.append((ro ? "Presiune atmosferică: " : "Atmospheric pressure: ") + "\(Int(p)) hPa")
        }
        facts.append((ro ? "Tendință presiune: " : "Pressure trend: ")
                     + trend.localizedKey.localized(language: language))
        facts.append((ro ? "Impact estimat asupra peștelui: " : "Estimated fish activity: ")
                     + trend.fishActivityImpact.localizedKey.localized(language: language))

        // Time / season / light / sun
        let tod = TimeOfDay.current()
        let season = Season.current()
        facts.append((ro ? "Moment al zilei: " : "Time of day: ")
                     + tod.localizedKey.localized(language: language))
        facts.append((ro ? "Anotimp: " : "Season: ")
                     + season.localizedKey.localized(language: language))
        if let sr = locationManager.sunriseTime {
            facts.append((ro ? "Răsărit: " : "Sunrise: ") + sr.formattedTime())
        }
        if let ss = locationManager.sunsetTime {
            facts.append((ro ? "Apus: " : "Sunset: ") + ss.formattedTime())
        }
        if let name = locationManager.locationName {
            facts.append((ro ? "Zonă: " : "Area: ") + name)
        }

        // Weather (manual offline input)
        if let w = session?.lastWeatherInput {
            facts.append((ro ? "Nebulozitate: " : "Cloudiness: ") + "\(w.cloudiness)%")
            facts.append((ro ? "Vânt: " : "Wind: ") + "Bf \(w.windStrength)")
            facts.append((ro ? "Claritatea apei: " : "Water clarity: ")
                         + w.waterClarity.localizedKey.localized(language: language))
            if let t = w.waterTemp {
                facts.append((ro ? "Temperatura apei: " : "Water temperature: ") + t.formattedTemp)
            }
        }

        // Rule-engine recommendations (the grounded "truth" the model should lean on)
        if let session {
            let context = ContextBuilder.build(from: session, pressureMonitor: pressureMonitor, lastActivityDate: nil)
            recs = engine.localizedRecommendations(for: context, language: language)
                .map { "\($0.title) — \($0.action) (\($0.reason))" }
        }

        // History: lures that have produced fish before
        let topLures = persistence.fetchSuccessfulLures(forSpecies: session?.targetSpecies)
            .prefix(3).map(\.lure)
        if !topLures.isEmpty {
            facts.append((ro ? "Momeli de succes din jurnalul tău: " : "Lures that worked before (your log): ")
                         + topLures.joined(separator: ", "))
        }

        let suggested: [String]
        if lure != nil {
            suggested = ro
                ? ["E potrivită năluca asta pentru condițiile de acum?",
                   "Cum o recuperez — viteză și adâncime?",
                   "Ce culoare ar merge mai bine acum?",
                   "Cu ce aș înlocui-o dacă nu mușcă?"]
                : ["Is this lure right for the current conditions?",
                   "How should I retrieve it — speed and depth?",
                   "What colour would work better right now?",
                   "What should I switch to if it's not working?"]
        } else {
            suggested = ro
                ? ["Ce momeală să folosesc acum?",
                   "De ce nu mușcă peștele?",
                   "Ce culoare de nălucă merge în condițiile astea?",
                   "Cum influențează presiunea peștele acum?"]
                : ["What lure should I use now?",
                   "Why aren't the fish biting?",
                   "What lure colour fits these conditions?",
                   "How is the pressure affecting the fish right now?"]
        }

        return AIGrounding(language: language, factLines: facts, recommendations: recs, suggestedQuestions: suggested)
    }

    /// A ready-made prompt that asks the model to assess a photographed lure for the
    /// current conditions. Used for the scanner's inline AI verdict.
    static func lureAssessmentQuestion(language: AppLanguage) -> String {
        language == .romanian
        ? "Evaluează năluca detectată în raport cu condițiile de acum: e o alegere bună? Cum o folosesc (viteză, adâncime, prezentare) și ce aș schimba dacă nu prinde? Răspuns scurt, la obiect."
        : "Assess the detected lure against the current conditions: is it a good choice? How should I fish it (speed, depth, presentation) and what would I change if it's not producing? Keep it short and practical."
    }

    // MARK: - Lure enum localization

    private static func lureSize(_ size: LureAnalysisResult.LureSize, ro: Bool) -> String {
        switch size {
        case .micro:  return ro ? "micro (<3 cm)" : "micro (<3 cm)"
        case .small:  return ro ? "mică (3–6 cm)" : "small (3–6 cm)"
        case .medium: return ro ? "medie (6–10 cm)" : "medium (6–10 cm)"
        case .large:  return ro ? "mare (10–15 cm)" : "large (10–15 cm)"
        case .xl:     return ro ? "foarte mare (>15 cm)" : "extra large (>15 cm)"
        }
    }

    private static func lureFlashiness(_ f: LureAnalysisResult.Flashiness, ro: Bool) -> String {
        switch f {
        case .matte:    return ro ? "mată" : "matte"
        case .moderate: return ro ? "moderată" : "moderate"
        case .flashy:   return ro ? "strălucitoare" : "flashy"
        }
    }

    private static func lurePresentation(_ p: LureAnalysisResult.LurePresentation, ro: Bool) -> String {
        switch p {
        case .natural:    return ro ? "naturală" : "natural"
        case .aggressive: return ro ? "agresivă" : "aggressive"
        }
    }
}

// MARK: - AI Assistant (on-device, Apple Foundation Models)

@MainActor
final class AIAssistant: ObservableObject {

    enum Availability: Equatable {
        case checking
        case available
        case unavailable(String)   // localization key suffix, e.g. "device_not_eligible"
    }

    @Published var availability: Availability = .checking
    @Published var isResponding: Bool = false

    var isAvailable: Bool { availability == .available }

    private let localAI = LocalAIManager.shared

    #if canImport(FoundationModels)
    private var session: LanguageModelSession?
    #endif

    /// True when the preferred Gemma backend (MediaPipe) is loaded and ready.
    var usingGemma: Bool { localAI.isReady }

    func refreshAvailability() {
        // Prefer the bundled Gemma model (multilingual — handles Romanian).
        if localAI.isReady {
            availability = .available
            return
        }
        #if canImport(FoundationModels)
        switch SystemLanguageModel.default.availability {
        case .available:
            availability = .available
        case .unavailable(let reason):
            availability = .unavailable(Self.reasonKey(reason))
        }
        #else
        availability = .unavailable("unsupported")
        #endif
    }

    func resetConversation() {
        #if canImport(FoundationModels)
        session = nil
        #endif
    }

    /// Answers a question grounded in the deterministic snapshot. Fully on-device.
    func answer(question: String, grounding: AIGrounding) async -> String {
        // 1) Preferred backend: local Gemma via MediaPipe (works in Romanian).
        if localAI.isReady {
            isResponding = true
            defer { isResponding = false }
            let prompt = Self.flatPrompt(question: question, grounding: grounding)
            if let reply = await localAI.generate(prompt), !reply.isEmpty {
                return reply.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return errorMessage(grounding.language)
        }

        // 2) Fallback backend: Apple Foundation Models.
        #if canImport(FoundationModels)
        guard isAvailable else { return fallbackMessage(grounding.language) }
        isResponding = true
        defer { isResponding = false }

        let session = activeSession(language: grounding.language)
        let prompt = Self.buildPrompt(question: question, grounding: grounding)
        do {
            let response = try await session.respond(to: prompt)
            return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            // Surface the real reason so failures (e.g. unsupported language) are diagnosable.
            let ro = grounding.language == .romanian
            return (ro ? "N-am putut genera un răspuns. Motiv: " : "Couldn't generate a response. Reason: ")
                + error.localizedDescription
        }
        #else
        return fallbackMessage(grounding.language)
        #endif
    }

    // MARK: - Foundation Models plumbing

    #if canImport(FoundationModels)
    private func activeSession(language: AppLanguage) -> LanguageModelSession {
        if let session { return session }
        let text = Self.instructions(language: language)
        let created = LanguageModelSession { text }
        session = created
        return created
    }

    private static func reasonKey(_ reason: SystemLanguageModel.Availability.UnavailableReason) -> String {
        switch reason {
        case .deviceNotEligible:            return "device_not_eligible"
        case .appleIntelligenceNotEnabled:  return "ai_not_enabled"
        case .modelNotReady:                return "model_not_ready"
        @unknown default:                   return "unavailable"
        }
    }

    private static func buildPrompt(question: String, grounding: AIGrounding) -> String {
        let factsHeader = grounding.language == .romanian ? "FAPTE CURENTE:" : "CURRENT FACTS:"
        let qHeader = grounding.language == .romanian ? "ÎNTREBARE:" : "QUESTION:"
        return """
        \(factsHeader)
        \(grounding.promptContext)

        \(qHeader) \(question)
        """
    }
    #endif

    // MARK: - Shared prompt building (used by Gemma + Apple)

    static func instructions(language: AppLanguage) -> String {
        if language == .romanian {
            return """
            Ești copilotul de pescuit din aplicația BaitShift — un ghid expert, calm și la obiect, pentru pescari.
            Răspunzi DOAR pe baza faptelor primite în fiecare mesaj (condiții, presiune, recomandările motorului bazat pe reguli) plus cunoștințe generale solide de pescuit.
            Reguli:
            - Răspunde întotdeauna în limba română.
            - Fii concis și practic: sfaturi acționabile, nu eseuri. Maxim câteva propoziții sau o listă scurtă.
            - Nu inventa date pe care nu le ai (vreme exactă, adâncimi, ore). Dacă lipsesc, spune ce ar trebui verificat.
            - Când sunt relevante, sprijină-te pe recomandările motorului și explică-le pe scurt.
            - Fără disclaimere inutile.
            """
        } else {
            return """
            You are BaitShift's fishing copilot — a calm, to-the-point expert guide for anglers.
            Answer ONLY from the facts given in each message (conditions, pressure, the rule-based engine's recommendations) plus solid general angling knowledge.
            Rules:
            - Always answer in English.
            - Be concise and practical: actionable advice, not essays. A few sentences or a short list.
            - Never invent data you don't have (exact weather, depths, times). If it's missing, say what to check.
            - When relevant, lean on the engine's recommendations and briefly explain them.
            - No needless disclaimers.
            """
        }
    }

    /// A single flat prompt (instructions + facts + question) for backends like Gemma
    /// that take one text input rather than a separate system/instructions channel.
    static func flatPrompt(question: String, grounding: AIGrounding) -> String {
        let factsHeader = grounding.language == .romanian ? "FAPTE CURENTE:" : "CURRENT FACTS:"
        let qHeader = grounding.language == .romanian ? "ÎNTREBARE:" : "QUESTION:"
        return """
        \(instructions(language: grounding.language))

        \(factsHeader)
        \(grounding.promptContext)

        \(qHeader) \(question)
        """
    }

    private func fallbackMessage(_ language: AppLanguage) -> String {
        language == .romanian
        ? "Asistentul AI on-device nu e disponibil pe acest dispozitiv. Recomandările din sesiune rămân complet funcționale."
        : "The on-device AI assistant isn't available on this device. Your session recommendations remain fully functional."
    }

    private func errorMessage(_ language: AppLanguage) -> String {
        language == .romanian
        ? "N-am putut genera un răspuns acum. Încearcă din nou."
        : "Couldn't generate a response right now. Please try again."
    }
}
