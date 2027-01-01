import Foundation

/// Curated opening circumstances, not a second game mode or a win condition.
/// Historical ID survives later changes to school, family and finances.
enum StartingScenario: String, Codable, CaseIterable, Identifiable {
    case againstTheOdds, headStart, scholarshipChase, athleticProspect, youngEntrepreneur, newKid, familyFirst

    var id: String { rawValue }
    var title: String {
        switch self {
        case .againstTheOdds: "Against the Odds"
        case .headStart: "The Head Start"
        case .scholarshipChase: "Scholarship Chase"
        case .athleticProspect: "Athletic Prospect"
        case .youngEntrepreneur: "Young Entrepreneur"
        case .newKid: "New Kid"
        case .familyFirst: "Family First"
        }
    }

    var headline: String {
        switch self {
        case .againstTheOdds: "Making a future with very little"
        case .headStart: "A head start brings its pressures"
        case .scholarshipChase: "Good grades open the first door"
        case .athleticProspect: "Your talent is only the beginning"
        case .youngEntrepreneur: "An idea, but little starting capital"
        case .newKid: "Nobody knows you at this school"
        case .familyFirst: "Home needs more of your time"
        }
    }

    var description: String {
        switch self {
        case .againstTheOdds: "Grow up in a single-parent household with little money and an underfunded school."
        case .headStart: "Begin with family support and savings, but face a competitive school in an expensive city."
        case .scholarshipChase: "Strong grades and teacher support give you a foundation. Finding your people and avoiding burnout still matter."
        case .athleticProspect: "You have athletic talent in a small town. Earn a team spot, balance school and develop your potential."
        case .youngEntrepreneur: "You have an eye for business but modest savings. Build skills and seize work opportunities as they unlock."
        case .newKid: "You enter high school with few connections. Build trust and find somewhere to belong."
        case .familyFirst: "A relative is raising you and care responsibilities already compete with your school life."
        }
    }

    /// Short, player-facing setup for the life picker. The underlying opening
    /// conditions and the first in-game chapter remain unchanged.
    var selectionStory: String {
        switch self {
        case .againstTheOdds:
            "One parent is raising your family, trying to make ends meet. School has few resources, and you have $100 to start."
        case .headStart:
            "Your family has given you a financial cushion. Now you're entering a competitive school in an expensive city."
        case .scholarshipChase:
            "Your teachers see potential in you. Your grades are strong, but finding your place at school won't be as easy."
        case .athleticProspect:
            "You have a natural gift for sports in a small town. A place on the team isn't yours just yet."
        case .youngEntrepreneur:
            "You're good at spotting business opportunities. With modest savings, you'll need to work toward your first venture."
        case .newKid:
            "High school begins with few familiar faces. The friendships you build from here are yours to choose."
        case .familyFirst:
            "A relative is raising you, and people at home already need your help. School is only part of your day."
        }
    }

    var symbol: String {
        switch self {
        case .againstTheOdds: "arrow.up.right"
        case .headStart: "house"
        case .scholarshipChase: "graduationcap"
        case .athleticProspect: "figure.run"
        case .youngEntrepreneur: "lightbulb"
        case .newKid: "person.2"
        case .familyFirst: "heart"
        }
    }
}

private struct ScenarioConfiguration {
    let origin: OriginPreset
    let context: StartingContext
    let trait: PersonalityFlag
    var talent: SpecialTalent? = nil
    let locations: [CityID]
    let household: StartingHouseholdKind
    let school: SchoolEnvironment
    var education = EducationChoiceEffect()
    var caregivingLoad = 0
}

/// Composes existing generation inputs and applies bounded opening domain
/// conditions once. The yearly orchestrator remains unchanged.
enum StartingScenarioSystem {
    private static func configuration(for scenario: StartingScenario) -> ScenarioConfiguration {
        switch scenario {
        case .againstTheOdds:
            .init(origin: .balanced, context: .precarious, trait: .selfReliant, talent: .survivalInstinct,
                  locations: [.beckley, .detroit, .odessa], household: .singleParent, school: .underfunded,
                  education: .init(teacherSupport: -8, futureReadiness: -5))
        case .headStart:
            .init(origin: .balanced, context: .supported, trait: .adaptable,
                  locations: [.boston, .seattle, .newYorkCity, .sanDiego], household: .twoParents, school: .competitive,
                  education: .init(teacherSupport: 8, futureReadiness: 8))
        case .scholarshipChase:
            .init(origin: .academic, context: .ordinary, trait: .driven,
                  locations: [.philadelphia, .charlotte, .pittsburgh], household: .twoParents, school: .competitive,
                  education: .init(academicStanding: 20, schoolBelonging: -12, teacherSupport: 20, futureReadiness: 10))
        case .athleticProspect:
            .init(origin: .balanced, context: .ordinary, trait: .steadfast, talent: .athletic,
                  locations: [.decorah, .elko, .marfa], household: .twoParents, school: .closeKnit,
                  education: .init(academicStanding: -6, schoolBelonging: 4))
        case .youngEntrepreneur:
            .init(origin: .balanced, context: .ordinary, trait: .adventurous, talent: .entrepreneurial,
                  locations: [.newOrleans, .orlando, .lasVegas], household: .singleParent, school: .closeKnit,
                  education: .init(futureReadiness: 8))
        case .newKid:
            .init(origin: .balanced, context: .ordinary, trait: .adaptable,
                  locations: [.dallas, .houston, .atlanta, .phoenix], household: .twoParents, school: .chaotic,
                  education: .init(schoolBelonging: -25, teacherSupport: -10, schoolReputation: -10))
        case .familyFirst:
            .init(origin: .balanced, context: .precarious, trait: .empathetic,
                  locations: [.philadelphia, .charlotte, .pittsburgh], household: .relativeGuardian, school: .closeKnit,
                  education: .init(academicStanding: -10, schoolBelonging: -10, futureReadiness: -5),
                  caregivingLoad: 42)
        }
    }

    static func preview(_ scenario: StartingScenario, seed: UInt64,
                        appearance: AppearanceSelection = .init()) -> LifeGenerationPreview {
        let config = configuration(for: scenario)
        var locationRNG = SimulationRandomStreams.npcStream(runSeed: seed, identity: "scenario-city")
        let city = config.locations[locationRNG.next(in: 0...(config.locations.count - 1))]
        let base = LifeGenerationSystem.customPreview(
            name: CharacterIdentitySystem.givenName(seed: seed), seed: seed, origin: config.origin,
            context: config.context, definingTrait: config.trait, talent: config.talent,
            household: config.household, birthplace: city, appearance: appearance
        )
        var state = base.state
        state.startingScenario = scenario
        EducationSystem.configureStartingScenario(environment: config.school, effect: config.education, state: &state)
        if config.caregivingLoad > 0 {
            FamilySystem.applyStoryCareLoad(config.caregivingLoad, state: &state)
        }
        if scenario == .newKid, var acquaintance = state.npcs[.friend] {
            // The initial peer is a new acquaintance, not an established friend.
            acquaintance.bond = 8
            acquaintance.rapport = 0
            state.npcs.update(acquaintance)
        }
        state.clamp()
        return LifeGenerationPreview(seed: base.seed, origin: base.origin, context: base.context, state: state)
    }

    static func openingHighlights(for state: LifeState) -> [String] {
        guard let scenario = state.startingScenario else { return [] }
        let education = state.education
        return switch scenario {
        case .againstTheOdds:
            ["Financial stress \(state.finance.financialStress)%", "Teacher support \(education.teacherSupport)%"]
        case .headStart:
            ["Financial stress \(state.finance.financialStress)%", "Grades \(education.academicStanding)%"]
        case .scholarshipChase:
            ["Grades \(education.academicStanding)%", "Teacher support \(education.teacherSupport)%", "Belonging \(education.schoolBelonging)%"]
        case .athleticProspect:
            ["Athletic talent", "Grades \(education.academicStanding)%"]
        case .youngEntrepreneur:
            ["Entrepreneurial talent", "Future readiness \(education.futureReadiness)%"]
        case .newKid:
            ["Belonging \(education.schoolBelonging)%", "Peer bond \(state.npcs[.friend]?.bond ?? 0)%"]
        case .familyFirst:
            ["Caregiving load \(state.family.caregivingLoad)%", "Grades \(education.academicStanding)%"]
        }
    }
}
