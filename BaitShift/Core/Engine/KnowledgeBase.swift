import Foundation

// MARK: - Fishing Knowledge Base
// Curated, evidence-based fishing rules. No hallucination, no generic filler.
// Every rule has a scientific basis or verified angling knowledge source.

struct FishingRule: Identifiable {
    let id: String
    let conditions: [RuleCondition]
    let recommendation: RuleRecommendation
    let priority: Int
    let evidenceBasis: String   // Why this rule exists (source / logic)
}

// MARK: - Rule Condition

struct RuleCondition {
    let type: ConditionType
    let check: (SessionContext) -> Bool
}

enum ConditionType: String {
    case pressureTrend, pressureAbsolute, timeOfDay, season
    case lightCondition, noActivity, waterClarity, waterTemp
    case windStrength, cloudiness, species, waterType, fishingStyle
}

// MARK: - Rule Recommendation

struct RuleRecommendation {
    let category: RecommendationCategory
    let titleRO: String
    let titleEN: String
    let actionRO: String
    let actionEN: String
    let reasonRO: String
    let reasonEN: String
    let triggerFactors: [TriggerFactor]
    let priority: Recommendation.RecommendationPriority
}

// MARK: - Knowledge Base

struct KnowledgeBase {

    static let shared = KnowledgeBase()

    let rules: [FishingRule]

    init() {
        rules = KnowledgeBase.buildRules()
    }

    // MARK: - Rule Builder

    private static func buildRules() -> [FishingRule] {
        var rules: [FishingRule] = []

        // ────────────────────────────────────────────────────────
        // PRESSURE RULES
        // ────────────────────────────────────────────────────────

        rules.append(FishingRule(
            id: "P001",
            conditions: [
                RuleCondition(type: .pressureTrend) { ctx in ctx.pressureTrend == .rapidDrop }
            ],
            recommendation: RuleRecommendation(
                category: .retrieveSpeed,
                titleRO: "Fereastra de hrănire agresivă",
                titleEN: "Aggressive Feeding Window",
                actionRO: "Accelerează recuperarea și folosește năluci reflectorizante sau cu vibrații puternice.",
                actionEN: "Speed up retrieve and use reflective or high-vibration lures.",
                reasonRO: "Presiunea atmosferică scade rapid. Peștii răpitori devin mai activi înainte de stabilizare. Este o fereastră de hrănire scurtă și intensă.",
                reasonEN: "Atmospheric pressure is dropping rapidly. Predatory fish become more aggressive before stabilization. This is a brief, intense feeding window.",
                triggerFactors: [
                    TriggerFactor(type: .pressureTrend, value: "rapid_drop",
                                  explanationKey: "trigger.pressure.rapid_drop")
                ],
                priority: .urgent
            ),
            priority: 100,
            evidenceBasis: "Rapid pressure drops before storms trigger fish feeding response. Documented in multiple sport fishing studies and regional Romanian angling knowledge."
        ))

        rules.append(FishingRule(
            id: "P002",
            conditions: [
                RuleCondition(type: .pressureTrend) { ctx in ctx.pressureTrend == .drop }
            ],
            recommendation: RuleRecommendation(
                category: .retrieveSpeed,
                titleRO: "Presiune în scădere – activitate bună",
                titleEN: "Dropping Pressure – Good Activity",
                actionRO: "Menține recuperarea moderată spre rapidă. Peștii sunt activi.",
                actionEN: "Maintain moderate-to-fast retrieve. Fish are feeding actively.",
                reasonRO: "Presiunea scade constant. Condițiile sunt favorabile pentru hrănire — peștii răpitori patrulează activ.",
                reasonEN: "Pressure is steadily dropping. Conditions favor feeding — predatory fish are actively patrolling.",
                triggerFactors: [
                    TriggerFactor(type: .pressureTrend, value: "drop", explanationKey: "trigger.pressure.drop")
                ],
                priority: .high
            ),
            priority: 80,
            evidenceBasis: "Gradual pressure drops associated with incoming weather fronts; fish activity increases 2-6 hours before front arrives."
        ))

        rules.append(FishingRule(
            id: "P003",
            conditions: [
                RuleCondition(type: .pressureTrend) { ctx in ctx.pressureTrend == .rapidRise }
            ],
            recommendation: RuleRecommendation(
                category: .depthChange,
                titleRO: "Presiune în creștere rapidă – coboară năluca",
                titleEN: "Rapid Pressure Rise – Go Deeper",
                actionRO: "Coboară năluca spre fund. Folosește jig-uri sau năluci moi pe substrat. Recuperare lentă.",
                actionEN: "Drop lure to the bottom. Use jigs or soft plastics near substrate. Slow retrieve.",
                reasonRO: "Presiunea crește brusc. Peștii se retrag spre adâncime și devin inactivi la suprafață. Prezintă năluca aproape de substrat cu mișcări lente.",
                reasonEN: "Pressure is rising rapidly. Fish retreat to depth and become inactive near surface. Present lure near substrate with slow movements.",
                triggerFactors: [
                    TriggerFactor(type: .pressureTrend, value: "rapid_rise", explanationKey: "trigger.pressure.rapid_rise")
                ],
                priority: .urgent
            ),
            priority: 95,
            evidenceBasis: "Post-frontal high pressure causes fish to suspend deeper. Fish bladder adjusts to pressure, making them sluggish near surface."
        ))

        rules.append(FishingRule(
            id: "P004",
            conditions: [
                RuleCondition(type: .pressureTrend) { ctx in ctx.pressureTrend == .rise }
            ],
            recommendation: RuleRecommendation(
                category: .lureChange,
                titleRO: "Presiune în creștere – schimbă tactica",
                titleEN: "Rising Pressure – Change Tactics",
                actionRO: "Schimbă pe o linguriță mai mică sau o naluluire mai subtilă. Recuperare lentă aproape de substrat.",
                actionEN: "Switch to a smaller spoon or more subtle lure. Slow retrieve near bottom.",
                reasonRO: "Presiunea crește. Peștii devin mai selectivi și mai greu de provocat. O prezentare subtilă și mai lentă poate fi mai eficientă.",
                reasonEN: "Pressure is rising. Fish become more selective and harder to trigger. A subtle, slower presentation tends to work better.",
                triggerFactors: [
                    TriggerFactor(type: .pressureTrend, value: "rise", explanationKey: "trigger.pressure.rise")
                ],
                priority: .medium
            ),
            priority: 70,
            evidenceBasis: "Rising pressure post-front causes reduced fish metabolism and feeding activity. Downsizing lures is a documented effective adaptation."
        ))

        rules.append(FishingRule(
            id: "P005",
            conditions: [
                RuleCondition(type: .pressureTrend) { ctx in ctx.pressureTrend == .stable },
                RuleCondition(type: .noActivity) { ctx in ctx.minutesSinceLastActivity >= 60 }
            ],
            recommendation: RuleRecommendation(
                category: .spotChange,
                titleRO: "Presiune stabilă, fără activitate – mută-te",
                titleEN: "Stable Pressure, No Activity – Relocate",
                actionRO: "Condițiile sunt neutre și zona nu răspunde. Încearcă o altă poziție — margine de vegetație, intrare de curent sau adâncime diferită.",
                actionEN: "Conditions are neutral and the spot isn't responding. Try a different position — weed edge, current break, or different depth.",
                reasonRO: "Presiunea e stabilă de mai mult timp. Absența activității sugerează că peștii nu sunt prezenți sau au fost deranjați în această zonă.",
                reasonEN: "Pressure has been stable. Lack of activity suggests fish are absent or spooked from this area.",
                triggerFactors: [
                    TriggerFactor(type: .pressureTrend, value: "stable", explanationKey: "trigger.pressure.stable"),
                    TriggerFactor(type: .noActivity, value: "60min", explanationKey: "trigger.no_activity.1hr")
                ],
                priority: .high
            ),
            priority: 75,
            evidenceBasis: "Stable pressure with no bites after 60 minutes indicates fish are not holding in this position. Spot change is the most logical tactic."
        ))

        // ────────────────────────────────────────────────────────
        // LIGHT & WATER CLARITY RULES
        // ────────────────────────────────────────────────────────

        rules.append(FishingRule(
            id: "L001",
            conditions: [
                RuleCondition(type: .lightCondition) { ctx in ctx.lightCondition == .bright },
                RuleCondition(type: .waterClarity) { ctx in
                    ctx.weatherInput?.waterClarity == .clear
                }
            ],
            recommendation: RuleRecommendation(
                category: .colorChange,
                titleRO: "Lumină puternică + apă clară – culori naturale",
                titleEN: "Bright Light + Clear Water – Natural Colors",
                actionRO: "Schimbă pe culori naturale: argintiu mat, maro, oliv, verde natural. Mărimi mici. Recuperare lentă.",
                actionEN: "Switch to natural colors: matte silver, brown, olive, natural green. Small sizes. Slow retrieve.",
                reasonRO: "Lumina solară intensă și apa clară permit peștilor răpitori să inspecteze lent năluca. Prezentările strălucitoare sau artificiale îi fac selectivi.",
                reasonEN: "Bright sunlight and clear water let predatory fish inspect lures closely. Flashy or unnatural presentations make them cautious.",
                triggerFactors: [
                    TriggerFactor(type: .lightCondition, value: "bright", explanationKey: "trigger.light.bright"),
                    TriggerFactor(type: .waterClarity, value: "clear", explanationKey: "trigger.clarity.clear")
                ],
                priority: .high
            ),
            priority: 85,
            evidenceBasis: "Polarized vision studies on predatory fish show reduced strike rates on flashy lures in high-visibility conditions. Natural color matching is documented as more effective."
        ))

        rules.append(FishingRule(
            id: "L002",
            conditions: [
                RuleCondition(type: .lightCondition) { ctx in ctx.lightCondition == .dim || ctx.lightCondition == .dark },
                RuleCondition(type: .waterClarity) { ctx in
                    ctx.weatherInput?.waterClarity == .murky || ctx.weatherInput?.waterClarity == .turbid
                }
            ],
            recommendation: RuleRecommendation(
                category: .colorChange,
                titleRO: "Lumină slabă + apă tulbure – culori contrastante",
                titleEN: "Low Light + Murky Water – Contrast Colors",
                actionRO: "Alege culori cu contrast ridicat: alb-negru, galben-negru, chartreuse, roșu. Năluci cu vibrații (spinner, twister). Recuperare regulată.",
                actionEN: "Choose high-contrast colors: white-black, yellow-black, chartreuse, red. Vibrating lures (spinner, twister). Steady retrieve.",
                reasonRO: "Vizibilitatea redusă forțează peștii să localizeze prada prin linia laterală și vibrații. Culorile contrastante și vibrațiile puternice cresc șansa de detecție.",
                reasonEN: "Low visibility forces fish to locate prey via lateral line and vibration. High-contrast colors and strong vibrations increase detection chance.",
                triggerFactors: [
                    TriggerFactor(type: .lightCondition, value: "dim", explanationKey: "trigger.light.dim"),
                    TriggerFactor(type: .waterClarity, value: "murky", explanationKey: "trigger.clarity.murky")
                ],
                priority: .high
            ),
            priority: 85,
            evidenceBasis: "Fish lateral line system is most effective at detecting vibration in low-visibility water. High-contrast lures are more visible in turbid conditions."
        ))

        rules.append(FishingRule(
            id: "L003",
            conditions: [
                RuleCondition(type: .timeOfDay) { ctx in ctx.timeOfDay == .dawn || ctx.timeOfDay == .evening }
            ],
            recommendation: RuleRecommendation(
                category: .retrieveSpeed,
                titleRO: "Zorii sau seara – recuperare activă la suprafață",
                titleEN: "Dawn or Evening – Active Surface Retrieve",
                actionRO: "Încearcă recuperare la suprafață sau subsuprafață. Spinnere, popper, sau rapale la mică adâncime. Fereastră de hrănire activă.",
                actionEN: "Try surface or sub-surface retrieve. Spinners, poppers, or shallow crankbaits. Active feeding window.",
                reasonRO: "La zori și seara, peștii răpitori urcă în coloana de apă pentru hrănire. Lumina scăzută îi face mai agresivi și mai puțin selectivi.",
                reasonEN: "At dawn and dusk, predatory fish move up in the water column for feeding. Low light makes them more aggressive and less selective.",
                triggerFactors: [
                    TriggerFactor(type: .timeOfDay, value: "dawn_evening", explanationKey: "trigger.time.golden_hour")
                ],
                priority: .medium
            ),
            priority: 70,
            evidenceBasis: "Crepuscular feeding behavior documented across multiple predatory species including pike, perch, and trout. Solar angle affects prey fish location."
        ))

        // ────────────────────────────────────────────────────────
        // NO-ACTIVITY TIMER RULES
        // ────────────────────────────────────────────────────────

        rules.append(FishingRule(
            id: "A001",
            conditions: [
                RuleCondition(type: .noActivity) { ctx in ctx.minutesSinceLastActivity >= 30 && ctx.minutesSinceLastActivity < 60 }
            ],
            recommendation: RuleRecommendation(
                category: .lureChange,
                titleRO: "30 min fără activitate – schimbă năluca",
                titleEN: "30 Min No Activity – Change Lure",
                actionRO: "Schimbă modelul sau culoarea năluci. Dacă ai folosit linguriță, încearcă un twister sau un rotativ.",
                actionEN: "Change lure model or color. If you used a spoon, try a twister or spinner.",
                reasonRO: "30 de minute fără activitate în condiții stabile sugerează că peștii au evaluat năluca curentă și nu o acceptă. Un profil diferit poate schimba reacția.",
                reasonEN: "30 minutes of no activity in stable conditions suggests fish have evaluated and rejected the current lure. A different profile may trigger a reaction.",
                triggerFactors: [
                    TriggerFactor(type: .noActivity, value: "30min", explanationKey: "trigger.no_activity.30min")
                ],
                priority: .medium
            ),
            priority: 60,
            evidenceBasis: "Angling experience principle: if fish are present and not responding, lure change is the first and most effective adaptation within the first 30 minutes."
        ))

        rules.append(FishingRule(
            id: "A002",
            conditions: [
                RuleCondition(type: .noActivity) { ctx in ctx.minutesSinceLastActivity >= 60 && ctx.minutesSinceLastActivity < 120 }
            ],
            recommendation: RuleRecommendation(
                category: .depthChange,
                titleRO: "1 oră fără activitate – schimbă adâncimea",
                titleEN: "1 Hour No Activity – Change Depth",
                actionRO: "Încearcă o adâncime diferită. Dacă ai pescuit la jumătate, coboară la substrat sau încearcă la suprafață.",
                actionEN: "Try a different depth. If fishing mid-water, drop to bottom or try surface.",
                reasonRO: "O oră fără mușcătură sugerează că peștii nu sunt pe nivelul tău de adâncime. Schimbarea stratului de apă poate scoate năluca în fața unui pește activ.",
                reasonEN: "One hour without a bite suggests fish are not at your depth level. Changing the water layer can bring the lure in front of an active fish.",
                triggerFactors: [
                    TriggerFactor(type: .noActivity, value: "60min", explanationKey: "trigger.no_activity.1hr")
                ],
                priority: .high
            ),
            priority: 65,
            evidenceBasis: "Fish position in water column varies with temperature stratification, oxygen levels, and bait fish location. Depth adaptation is a standard tactic."
        ))

        rules.append(FishingRule(
            id: "A003",
            conditions: [
                RuleCondition(type: .noActivity) { ctx in ctx.minutesSinceLastActivity >= 120 }
            ],
            recommendation: RuleRecommendation(
                category: .spotChange,
                titleRO: "2 ore fără activitate – schimbă locul",
                titleEN: "2 Hours No Activity – Change Spot",
                actionRO: "Mută-te la un alt loc. Caută structuri: margini de vegetație, intrări de curent, faleze subacvatice sau zone de adâncire.",
                actionEN: "Move to a different location. Look for structure: weed edges, current breaks, underwater ledges, or depth transitions.",
                reasonRO: "Două ore fără activitate indică că peștii nu sunt prezenți sau sunt inactivi în această zonă. Structurile naturale concentrează peștii mai eficient.",
                reasonEN: "Two hours without activity indicates fish are absent or inactive in this area. Natural structures concentrate fish more effectively.",
                triggerFactors: [
                    TriggerFactor(type: .noActivity, value: "120min", explanationKey: "trigger.no_activity.2hr")
                ],
                priority: .high
            ),
            priority: 70,
            evidenceBasis: "Structural fishing principle: predatory fish relate to physical structure for ambush hunting. After extended inactivity, spot change is statistically the most productive tactic."
        ))

        // ────────────────────────────────────────────────────────
        // SEASONAL RULES
        // ────────────────────────────────────────────────────────

        rules.append(FishingRule(
            id: "S001",
            conditions: [
                RuleCondition(type: .season) { ctx in ctx.season == .winter },
                RuleCondition(type: .species) { ctx in ctx.targetSpecies.predatory }
            ],
            recommendation: RuleRecommendation(
                category: .retrieveSpeed,
                titleRO: "Iarnă – recuperare extrem de lentă",
                titleEN: "Winter – Ultra Slow Retrieve",
                actionRO: "Recuperare extrem de lentă. Jig-uri ușoare, twistere mici pe substrat. Pauze lungi de 3–5 secunde.",
                actionEN: "Ultra slow retrieve. Light jigs, small twisters on bottom. Long pauses of 3–5 seconds.",
                reasonRO: "Temperatura apei scăzute iarna reduce metabolismul peștilor. Aceștia urmăresc prada pe distanțe mici și necesită prezentare lentă și prelungită.",
                reasonEN: "Cold winter water reduces fish metabolism. They track prey over short distances and require a slow, sustained presentation.",
                triggerFactors: [
                    TriggerFactor(type: .season, value: "winter", explanationKey: "trigger.season.winter"),
                    TriggerFactor(type: .waterTemp, value: "cold", explanationKey: "trigger.water_temp.cold")
                ],
                priority: .high
            ),
            priority: 80,
            evidenceBasis: "Fish metabolism is directly linked to water temperature. At below 8°C, digestion slows significantly, reducing feeding frequency and strike aggressiveness."
        ))

        rules.append(FishingRule(
            id: "S002",
            conditions: [
                RuleCondition(type: .season) { ctx in ctx.season == .spring },
                RuleCondition(type: .species) { ctx in ctx.targetSpecies == .carp || ctx.targetSpecies == .bream }
            ],
            recommendation: RuleRecommendation(
                category: .spotChange,
                titleRO: "Primăvara – crap la mal",
                titleEN: "Spring – Carp in Shallows",
                actionRO: "Pescuiește în ape mici (0.5–1.5m), zone cu fund moale și vegetație. Temperatura apei la mal este mai mare — peștii se încălzesc acolo.",
                actionEN: "Fish in shallow water (0.5–1.5m), areas with soft bottom and vegetation. Water temp in shallows is higher — fish warm up there.",
                reasonRO: "Primăvara, crapii și platele caută zone puțin adânci unde temperatura apei este mai ridicată. Hrănesc activ după iarna lungă.",
                reasonEN: "In spring, carp and bream seek shallow areas where water temperature is higher. They feed actively after the long winter.",
                triggerFactors: [
                    TriggerFactor(type: .season, value: "spring", explanationKey: "trigger.season.spring")
                ],
                priority: .medium
            ),
            priority: 65,
            evidenceBasis: "Carp spawning migration behavior in spring. Fish seek warm, shallow, vegetated areas before spawning. Documented behavior pattern in Romanian lake fisheries."
        ))

        rules.append(FishingRule(
            id: "S003",
            conditions: [
                RuleCondition(type: .season) { ctx in ctx.season == .summer },
                RuleCondition(type: .timeOfDay) { ctx in ctx.timeOfDay == .midday }
            ],
            recommendation: RuleRecommendation(
                category: .depthChange,
                titleRO: "Vară la amiază – coboară în adânc",
                titleEN: "Summer Midday – Go Deep",
                actionRO: "La amiaza de vară, peștii se retrag în adâncime pentru a evita temperatura de suprafață. Pescuiește la 3–6m sau mai adânc.",
                actionEN: "At summer midday, fish retreat to depth to avoid surface temperature. Fish at 3–6m or deeper.",
                reasonRO: "Temperatura de suprafață vara la prânz poate depăși 28°C, care este neplăcută pentru mulți pești. Adâncimile de 3–6m oferă condiții termofile optime.",
                reasonEN: "Surface water in summer at noon can exceed 28°C, which is uncomfortable for many fish. Depths of 3–6m offer optimal thermal conditions.",
                triggerFactors: [
                    TriggerFactor(type: .season, value: "summer", explanationKey: "trigger.season.summer"),
                    TriggerFactor(type: .timeOfDay, value: "midday", explanationKey: "trigger.time.midday")
                ],
                priority: .high
            ),
            priority: 75,
            evidenceBasis: "Thermal stratification in summer lakes. Fish seek thermocline where oxygen and temperature are optimal. Standard summer fishing adaptation."
        ))

        rules.append(FishingRule(
            id: "S004",
            conditions: [
                RuleCondition(type: .season) { ctx in ctx.season == .autumn },
                RuleCondition(type: .species) { ctx in ctx.targetSpecies == .pike || ctx.targetSpecies == .perch }
            ],
            recommendation: RuleRecommendation(
                category: .lureChange,
                titleRO: "Toamnă – șalău și știucă agresivi",
                titleEN: "Autumn – Zander and Pike Aggressive",
                actionRO: "Toamna este sezonul de vârf pentru răpitori. Folosește năluci mai mari, culori portocaliu-alb sau alb-albastru. Recuperare medie spre rapidă.",
                actionEN: "Autumn is peak season for predators. Use larger lures, orange-white or white-blue colors. Medium-to-fast retrieve.",
                reasonRO: "Toamna, peștii răpitori se îngrășează intens înainte de iarnă. Activitatea de hrănire este la maximum. Năluci mai mari imitând pești mici sunt extrem de eficiente.",
                reasonEN: "In autumn, predatory fish feed intensively to build reserves for winter. Feeding activity is at its peak. Larger lures imitating small fish are extremely effective.",
                triggerFactors: [
                    TriggerFactor(type: .season, value: "autumn", explanationKey: "trigger.season.autumn")
                ],
                priority: .high
            ),
            priority: 80,
            evidenceBasis: "Pre-winter fattening behavior documented in pike and perch. Autumn feeding activity is measurably higher than summer. Key season for predator fishing in Romanian rivers and lakes."
        ))

        // ────────────────────────────────────────────────────────
        // WATER TEMPERATURE RULES
        // ────────────────────────────────────────────────────────

        rules.append(FishingRule(
            id: "T001",
            conditions: [
                RuleCondition(type: .waterTemp) { ctx in
                    if let temp = ctx.weatherInput?.waterTemp { return temp < 8 }
                    return false
                }
            ],
            recommendation: RuleRecommendation(
                category: .lureChange,
                titleRO: "Apă rece (sub 8°C) – naluci mici și lente",
                titleEN: "Cold Water (under 8°C) – Small Slow Lures",
                actionRO: "Folosește năluci mici (3–5cm), culori naturale, recuperare foarte lentă cu pauze. Jig 3–7g pe substrat.",
                actionEN: "Use small lures (3–5cm), natural colors, very slow retrieve with pauses. 3–7g jig near bottom.",
                reasonRO: "Sub 8°C, metabolismul peștilor scade semnificativ. Ei nu vor urmări prada pe distanțe mari sau în viteză. Prezentarea lentă în zona de substrat este esențială.",
                reasonEN: "Below 8°C, fish metabolism drops significantly. They won't chase prey over long distances or at speed. Slow presentation near bottom is essential.",
                triggerFactors: [
                    TriggerFactor(type: .waterTemp, value: "<8C", explanationKey: "trigger.water_temp.very_cold")
                ],
                priority: .high
            ),
            priority: 85,
            evidenceBasis: "Ectothermic fish physiology: metabolism and strike speed are directly correlated with water temperature. Below 8°C feeding becomes opportunistic and energy-conserving."
        ))

        rules.append(FishingRule(
            id: "T002",
            conditions: [
                RuleCondition(type: .waterTemp) { ctx in
                    if let temp = ctx.weatherInput?.waterTemp { return temp >= 16 && temp <= 22 }
                    return false
                }
            ],
            recommendation: RuleRecommendation(
                category: .retrieveSpeed,
                titleRO: "Temperatură optimă (16–22°C) – recuperare variată",
                titleEN: "Optimal Temperature (16–22°C) – Vary Retrieve",
                actionRO: "Temperatura este optimă. Alternează viteza de recuperare și adâncimea. Testează mai multe tehnici — peștii sunt activi.",
                actionEN: "Temperature is optimal. Vary retrieve speed and depth. Test multiple techniques — fish are active.",
                reasonRO: "Intervalul 16–22°C este temperatura optimă pentru majoritatea speciilor răpitoare. Activitatea metabolică este maximă, peștii sunt agresivi și receptivi.",
                reasonEN: "16–22°C is the optimal temperature range for most predatory species. Metabolic activity is at peak, fish are aggressive and responsive.",
                triggerFactors: [
                    TriggerFactor(type: .waterTemp, value: "16-22C", explanationKey: "trigger.water_temp.optimal")
                ],
                priority: .medium
            ),
            priority: 60,
            evidenceBasis: "Known optimal temperature ranges for European freshwater predators (pike: 15–20°C, perch: 18–22°C, zander: 16–20°C)."
        ))

        // ────────────────────────────────────────────────────────
        // WIND & WEATHER RULES
        // ────────────────────────────────────────────────────────

        rules.append(FishingRule(
            id: "W001",
            conditions: [
                RuleCondition(type: .windStrength) { ctx in
                    if let wind = ctx.weatherInput?.windStrength { return wind >= 4 && wind <= 6 }
                    return false
                }
            ],
            recommendation: RuleRecommendation(
                category: .spotChange,
                titleRO: "Vânt moderat – pescuiește pe malul bătut de vânt",
                titleEN: "Moderate Wind – Fish the Wind-Beaten Shore",
                actionRO: "Pescuiește pe malul unde bate vântul. Curenții de suprafață aduc mâncare — peștii se adună în acel capăt.",
                actionEN: "Fish the shoreline where the wind is blowing toward. Surface currents push food there — fish gather at that end.",
                reasonRO: "Vântul moderat creează un curent de suprafață care duce planctonul și insectele spre malul opus. Peștii urmează sursa de hrană.",
                reasonEN: "Moderate wind creates a surface current pushing plankton and insects toward the opposite shore. Fish follow the food source.",
                triggerFactors: [
                    TriggerFactor(type: .wind, value: "4-6 bft", explanationKey: "trigger.wind.moderate")
                ],
                priority: .medium
            ),
            priority: 65,
            evidenceBasis: "Wind-driven circulation in lakes concentrates zooplankton and small invertebrates on the downwind shore. Documented in limnology studies."
        ))

        rules.append(FishingRule(
            id: "W002",
            conditions: [
                RuleCondition(type: .cloudiness) { ctx in
                    if let clouds = ctx.weatherInput?.cloudiness { return clouds >= 70 }
                    return false
                },
                RuleCondition(type: .pressureTrend) { ctx in ctx.pressureTrend == .drop || ctx.pressureTrend == .rapidDrop }
            ],
            recommendation: RuleRecommendation(
                category: .colorChange,
                titleRO: "Cer acoperit + presiune în scădere – culori vizibile",
                titleEN: "Overcast + Dropping Pressure – Visible Colors",
                actionRO: "Condiții excelente! Folosește culori mai vizibile: chartreuse, galben, portocaliu. Recuperare activă. Fereastră de hrănire ideală.",
                actionEN: "Excellent conditions! Use more visible colors: chartreuse, yellow, orange. Active retrieve. Ideal feeding window.",
                reasonRO: "Cerul acoperit reduce lumina și crește îndrăzneala peștilor. Combinate cu presiunea în scădere, acestea creează una dintre cele mai bune ferestre de pescuit.",
                reasonEN: "Overcast sky reduces light and increases fish boldness. Combined with dropping pressure, this creates one of the best fishing windows.",
                triggerFactors: [
                    TriggerFactor(type: .cloudiness, value: ">=70%", explanationKey: "trigger.clouds.heavy"),
                    TriggerFactor(type: .pressureTrend, value: "drop", explanationKey: "trigger.pressure.drop")
                ],
                priority: .high
            ),
            priority: 90,
            evidenceBasis: "Combination of reduced UV penetration (overcast) and pre-storm pressure drop creates optimal feeding conditions. Considered the best overall fishing scenario by most Romanian professional anglers."
        ))

        return rules
    }
}
