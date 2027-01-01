import Foundation

private func essentialBound(_ value: Int) -> Int { min(100, max(0, value)) }

// MARK: - Phase 1: ordinary career

enum CareerTrack: String, Codable, CaseIterable, Identifiable {
    case undecided, office, trades, careService, freelance
    var id: String { rawValue }
    var title: String {
        switch self {
        case .undecided: "Undecided"
        case .office: "Office"
        case .trades: "Trades"
        case .careService: "Care / Service"
        case .freelance: "Freelance"
        }
    }
}

enum CareerRank: String, Codable, CaseIterable {
    case unranked, entry, established, senior, retired
}

enum CareerFocus: String, Codable, CaseIterable, Identifiable {
    case technicalDepth, peopleLeadership, clientTrust

    var id: String { rawValue }
    var title: String {
        switch self {
        case .technicalDepth: "Technical depth"
        case .peopleLeadership: "People leadership"
        case .clientTrust: "Client trust"
        }
    }
}

struct CareerPromotionRequirements: Equatable {
    let performance: Int
    let skill: Int
    let credentialProgress: Int
}

enum EmployerType: String, Codable, CaseIterable, Identifiable {
    case smallBusiness, corporation, government, hospital, school, nonprofit, unionWorkplace, selfEmployed

    var id: String { rawValue }
    var title: String {
        switch self {
        case .smallBusiness: "Small business"
        case .corporation: "Corporation"
        case .government: "Government"
        case .hospital: "Hospital system"
        case .school: "School district"
        case .nonprofit: "Nonprofit"
        case .unionWorkplace: "Union workplace"
        case .selfEmployed: "Self-employed"
        }
    }
}

enum WorkplaceCulture: String, Codable, CaseIterable, Identifiable {
    case supportive, demanding, political, unstable, missionDriven, transactional

    var id: String { rawValue }
    var title: String {
        switch self {
        case .supportive: "Supportive"
        case .demanding: "Demanding"
        case .political: "Political"
        case .unstable: "Unstable"
        case .missionDriven: "Mission-driven"
        case .transactional: "Transactional"
        }
    }
}

struct WorkplaceState: Codable, Equatable {
    var employer: EmployerType = .corporation
    var culture: WorkplaceCulture = .transactional
    var managerRelationship = 45
    var coworkerStanding = 45
    var flexibility = 25
    var stability = 50
    var yearsAtEmployer = 0

    mutating func clamp() {
        managerRelationship = essentialBound(managerRelationship)
        coworkerStanding = essentialBound(coworkerStanding)
        flexibility = essentialBound(flexibility)
        stability = essentialBound(stability)
        yearsAtEmployer = max(0, yearsAtEmployer)
    }

    static func starting(for track: CareerTrack) -> WorkplaceState {
        switch track {
        case .office: WorkplaceState(employer: .corporation, culture: .transactional, flexibility: 28, stability: 52)
        case .trades: WorkplaceState(employer: .smallBusiness, culture: .demanding, flexibility: 38, stability: 62)
        case .careService: WorkplaceState(employer: .nonprofit, culture: .missionDriven, flexibility: 22, stability: 50)
        case .freelance: WorkplaceState(employer: .selfEmployed, culture: .transactional, flexibility: 72, stability: 30)
        case .undecided: WorkplaceState()
        }
    }
}

/// Occupations set titles, promotion requirements and local demand. Tracks set base pay.
enum CareerOccupation: String, Codable, CaseIterable, Identifiable {
    case officeAdministrator, accountant, humanResourcesSpecialist, salesRepresentative
    case electrician, plumber, mechanic, constructionWorker
    case teacher, nurse, caregiver, restaurantManager
    case designer, developer, consultant, independentContractor, actor, engineer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .officeAdministrator: "Office Administrator"
        case .accountant: "Accountant"
        case .humanResourcesSpecialist: "Human Resources Specialist"
        case .salesRepresentative: "Sales Representative"
        case .electrician: "Electrician"
        case .plumber: "Plumber"
        case .mechanic: "Automotive Mechanic"
        case .constructionWorker: "Construction Worker"
        case .teacher: "Teacher"
        case .nurse: "Nurse"
        case .caregiver: "Caregiver"
        case .restaurantManager: "Restaurant Manager"
        case .designer: "Freelance Designer"
        case .developer: "Freelance Developer"
        case .consultant: "Independent Consultant"
        case .independentContractor: "Independent Contractor"
        case .actor: "Actor"
        case .engineer: "Engineer"
        }
    }

    var track: CareerTrack {
        switch self {
        case .officeAdministrator, .accountant, .humanResourcesSpecialist, .salesRepresentative, .engineer: .office
        case .electrician, .plumber, .mechanic, .constructionWorker: .trades
        case .teacher, .nurse, .caregiver, .restaurantManager: .careService
        case .designer, .developer, .consultant, .independentContractor, .actor: .freelance
        }
    }

    var rankTitles: [String] {
        switch self {
        case .officeAdministrator: ["Administrative Assistant", "Senior Administrator", "Operations Manager", "Retired Administrator"]
        case .accountant: ["Junior Accountant", "Staff Accountant", "Controller", "Retired Accountant"]
        case .humanResourcesSpecialist: ["HR Coordinator", "HR Specialist", "People Operations Manager", "Retired HR Specialist"]
        case .salesRepresentative: ["Sales Representative", "Account Executive", "Sales Director", "Retired Salesperson"]
        case .electrician: ["Apprentice Electrician", "Licensed Electrician", "Electrical Foreman", "Retired Electrician"]
        case .plumber: ["Plumbing Apprentice", "Licensed Plumber", "Master Plumber", "Retired Plumber"]
        case .mechanic: ["Junior Mechanic", "Automotive Technician", "Shop Lead", "Retired Mechanic"]
        case .constructionWorker: ["Construction Laborer", "Skilled Builder", "Site Foreman", "Retired Builder"]
        case .teacher: ["Classroom Teacher", "Lead Teacher", "Department Chair", "Retired Teacher"]
        case .nurse: ["Staff Nurse", "Charge Nurse", "Nurse Manager", "Retired Nurse"]
        case .caregiver: ["Care Assistant", "Senior Caregiver", "Care Coordinator", "Retired Caregiver"]
        case .restaurantManager: ["Shift Supervisor", "Restaurant Manager", "Area Manager", "Retired Manager"]
        case .actor: ["Background Actor", "Supporting Actor", "Lead Actor", "Retired Actor"]
        case .engineer: ["Junior Engineer", "Project Engineer", "Principal Engineer", "Retired Engineer"]
        case .designer: ["Contract Designer", "Independent Designer", "Creative Lead", "Retired Designer"]
        case .developer: ["Contract Developer", "Independent Developer", "Technical Lead", "Retired Developer"]
        case .consultant: ["Associate Consultant", "Independent Consultant", "Principal Consultant", "Retired Consultant"]
        case .independentContractor: ["New Contractor", "Established Contractor", "Lead Contractor", "Retired Contractor"]
        }
    }

    func rankTitle(for level: CareerLevel) -> String {
        return switch level {
        case .entry: rankTitles[0]
        case .established: rankTitles[1]
        case .senior: rankTitles[2]
        case .retired: rankTitles[3]
        case .unemployed: "Unranked"
        }
    }
}

struct CareerOccupationDefinition: Equatable {
    let occupation: CareerOccupation
    let track: CareerTrack
    let startingSalary: Int
    let establishedSalary: Int
    let seniorSalary: Int
    let startingSecurity: Int
    let burnoutPressure: Int
    let physicalPressure: Int
    let socialPressure: Int

    var title: String { occupation.title }
}

/// The authored occupation catalog is deliberately pure data. CareerSystem
/// can consume it in later passes without gaining responsibility for content
/// authoring or occupation-specific progression rules.
enum CareerCatalog {
    static let definitions: [CareerOccupationDefinition] = [
        .init(occupation: .officeAdministrator, track: .office, startingSalary: 42_000, establishedSalary: 58_000, seniorSalary: 76_000, startingSecurity: 50, burnoutPressure: 4, physicalPressure: 1, socialPressure: 2),
        .init(occupation: .accountant, track: .office, startingSalary: 46_000, establishedSalary: 68_000, seniorSalary: 96_000, startingSecurity: 56, burnoutPressure: 4, physicalPressure: 1, socialPressure: 2),
        .init(occupation: .humanResourcesSpecialist, track: .office, startingSalary: 44_000, establishedSalary: 63_000, seniorSalary: 88_000, startingSecurity: 52, burnoutPressure: 5, physicalPressure: 1, socialPressure: 4),
        .init(occupation: .salesRepresentative, track: .office, startingSalary: 38_000, establishedSalary: 64_000, seniorSalary: 105_000, startingSecurity: 38, burnoutPressure: 5, physicalPressure: 1, socialPressure: 5),
        .init(occupation: .electrician, track: .trades, startingSalary: 45_000, establishedSalary: 70_000, seniorSalary: 96_000, startingSecurity: 70, burnoutPressure: 3, physicalPressure: 5, socialPressure: 1),
        .init(occupation: .plumber, track: .trades, startingSalary: 44_000, establishedSalary: 68_000, seniorSalary: 94_000, startingSecurity: 68, burnoutPressure: 3, physicalPressure: 5, socialPressure: 1),
        .init(occupation: .mechanic, track: .trades, startingSalary: 40_000, establishedSalary: 58_000, seniorSalary: 78_000, startingSecurity: 62, burnoutPressure: 3, physicalPressure: 4, socialPressure: 2),
        .init(occupation: .constructionWorker, track: .trades, startingSalary: 42_000, establishedSalary: 64_000, seniorSalary: 86_000, startingSecurity: 58, burnoutPressure: 4, physicalPressure: 6, socialPressure: 1),
        .init(occupation: .teacher, track: .careService, startingSalary: 39_000, establishedSalary: 54_000, seniorSalary: 72_000, startingSecurity: 58, burnoutPressure: 6, physicalPressure: 1, socialPressure: 6),
        .init(occupation: .nurse, track: .careService, startingSalary: 52_000, establishedSalary: 70_000, seniorSalary: 88_000, startingSecurity: 64, burnoutPressure: 7, physicalPressure: 4, socialPressure: 6),
        .init(occupation: .caregiver, track: .careService, startingSalary: 32_000, establishedSalary: 42_000, seniorSalary: 56_000, startingSecurity: 48, burnoutPressure: 7, physicalPressure: 3, socialPressure: 7),
        .init(occupation: .restaurantManager, track: .careService, startingSalary: 36_000, establishedSalary: 52_000, seniorSalary: 70_000, startingSecurity: 42, burnoutPressure: 6, physicalPressure: 2, socialPressure: 6),
        .init(occupation: .designer, track: .freelance, startingSalary: 36_000, establishedSalary: 62_000, seniorSalary: 96_000, startingSecurity: 28, burnoutPressure: 3, physicalPressure: 1, socialPressure: 3),
        .init(occupation: .developer, track: .freelance, startingSalary: 52_000, establishedSalary: 82_000, seniorSalary: 130_000, startingSecurity: 34, burnoutPressure: 4, physicalPressure: 1, socialPressure: 2),
        .init(occupation: .consultant, track: .freelance, startingSalary: 48_000, establishedSalary: 78_000, seniorSalary: 125_000, startingSecurity: 30, burnoutPressure: 5, physicalPressure: 1, socialPressure: 5),
        .init(occupation: .actor, track: .freelance, startingSalary: 38_000, establishedSalary: 60_000, seniorSalary: 90_000, startingSecurity: 28, burnoutPressure: 5, physicalPressure: 2, socialPressure: 6),
        .init(occupation: .engineer, track: .office, startingSalary: 42_000, establishedSalary: 62_000, seniorSalary: 92_000, startingSecurity: 50, burnoutPressure: 4, physicalPressure: 1, socialPressure: 2),
        .init(occupation: .independentContractor, track: .freelance, startingSalary: 40_000, establishedSalary: 68_000, seniorSalary: 105_000, startingSecurity: 24, burnoutPressure: 3, physicalPressure: 3, socialPressure: 2)
    ]

    static func definition(for occupation: CareerOccupation) -> CareerOccupationDefinition {
        guard let definition = definitions.first(where: { $0.occupation == occupation }) else {
            preconditionFailure("Missing career occupation definition: \(occupation.rawValue)")
        }
        return definition
    }

    static func defaultOccupation(for track: CareerTrack) -> CareerOccupation? {
        definitions.first(where: { $0.track == track })?.occupation
    }

    static func occupations(for track: CareerTrack) -> [CareerOccupationDefinition] {
        definitions.filter { $0.track == track }
    }

    static func promotionRequirements(for occupation: CareerOccupation, advancingFrom level: CareerLevel) -> CareerPromotionRequirements {
        let seniorCredentialRequirement: Int = switch occupation {
        case .accountant, .humanResourcesSpecialist, .electrician, .plumber, .teacher, .nurse, .engineer: 35
        default: 0
        }
        return switch level {
        case .entry: CareerPromotionRequirements(performance: 70, skill: 45, credentialProgress: 0)
        case .established: CareerPromotionRequirements(performance: 82, skill: 60, credentialProgress: seniorCredentialRequirement)
        default: CareerPromotionRequirements(performance: 100, skill: 100, credentialProgress: 100)
        }
    }
}

enum CareerLevel: String, Codable, CaseIterable {
    case unemployed, entry, established, senior, retired
    var isEmployed: Bool { self == .entry || self == .established || self == .senior }
}

enum CareerTransition: String, Codable {
    case started, hired, promoted, laidOff, pivoted, retired
}

enum CareerClass: String, Codable, CaseIterable, Identifiable {
    case normal, partTime, special, diamond

    var id: String { rawValue }
    var title: String {
        switch self {
        case .normal: "Normal career"
        case .partTime: "Part-time work"
        case .special: "Special career"
        case .diamond: "Diamond career"
        }
    }
}

/// Career policy values belong to the career domain, while still remaining
/// centralized and tunable. Systems should read these values instead of
/// embedding progression gates in action handlers.
enum CareerPolicy {
    static let specialMinimumPerformance = 68
    static let specialMinimumReputation = 55
    static let specialProvenPerformance = 82
    static let specialProvenReputation = 70
    static let diamondMinimumMomentum = 60
    static let diamondMinimumReputation = 80
    static let diamondCapitalThreshold = 100_000
}

enum DiamondCostTier: Int, Comparable, Equatable {
    case lean = 0
    case moderate = 1
    case heavy = 2

    static func < (lhs: DiamondCostTier, rhs: DiamondCostTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .lean: "lean"
        case .moderate: "moderate"
        case .heavy: "heavy"
        }
    }

    /// Months of this life's lifestyle the hard gate asks the sector to cover.
    /// Lean is the 18-month window. Moderate and heavy are four and sixteen times that window.
    var runwayMonths: Int {
        switch self {
        case .lean: 18
        case .moderate: 72
        case .heavy: 288
        }
    }
}

enum DiamondRecordStrength: String, Equatable {
    case modest, solid, major
}

enum DiamondSector: String, Codable, CaseIterable, Identifiable {
    case videoGames, consumerElectronics, carManufacturing, teamOwnership, productionCompany

    var id: String { rawValue }

    var title: String {
        switch self {
        case .videoGames: "Video-game manufacturer"
        case .consumerElectronics: "Consumer electronics"
        case .carManufacturing: "Car manufacturing"
        case .teamOwnership: "Sports team"
        case .productionCompany: "Production company"
        }
    }

    var costTier: DiamondCostTier {
        switch self {
        case .videoGames: .lean
        case .consumerElectronics: .heavy
        case .carManufacturing: .heavy
        case .teamOwnership: .heavy
        case .productionCompany: .moderate
        }
    }

    /// Founder sectors open from capital alone. These two stay hidden until the matching life exists.
    var livedPath: DiamondLivedPath? {
        switch self {
        case .videoGames, .consumerElectronics, .carManufacturing: nil
        case .teamOwnership: .athlete
        case .productionCompany: .performance
        }
    }
}

enum DiamondLivedPath: Equatable {
    case athlete
    case performance
}

enum DiamondFounderSystem {
    enum Temper: Equatable { case grounded, resilient, neutral }

    struct Terms: Equatable {
        var sector: DiamondSector
        var undercapitalized: Bool
        var unprovenCapital: Bool
        var acquired: Bool
        var recordStrength: DiamondRecordStrength?
        var runway: Int
        var heat: Int
        var traction: Int
        var legacyLeverage: Int
        var stake: Int
        var reducedElectronicsEntry: Bool = false
    }

    struct FirstYear: Equatable {
        var bullet: String
        var note: String?
    }

    static func temper(in state: LifeState) -> Temper {
        switch state.momentum.shape {
        case .careful: .grounded
        case .driven: .resilient
        default: .neutral
        }
    }

    static func annualLifestyle(in state: LifeState) -> Int {
        let cost = EconomyCalculator.essentialCost(state, world: WorldSystem.modifiers(for: state.world))
        return max(EconomyPolicy.essentials, cost)
    }

    static func runwayBaseline(for sector: DiamondSector, in state: LifeState, acquired: Bool) -> Int {
        let months = acquired ? sector.costTier.runwayMonths * 3 / 2 : sector.costTier.runwayMonths
        return annualLifestyle(in: state) * months / 12
    }

    static func hasTechAdjacentNormalCareer(_ state: LifeState) -> Bool {
        guard state.career.careerClass == .normal,
              state.career.level == .established || state.career.level == .senior,
              state.career.skill >= 60,
              let occupation = state.career.occupation else { return false }
        switch occupation {
        case .developer, .designer, .electrician, .mechanic, .engineer:
            return true
        case .consultant, .independentContractor:
            return state.career.focus == .technicalDepth && state.career.focusProgress >= 50
        default:
            return false
        }
    }

    static func recordStrength(in state: LifeState) -> DiamondRecordStrength? {
        let founderHistory = state.career.specialCareerID == .entrepreneurship || state.career.venture != nil
        let livedSpecial = founderHistory
            || livedPathMatches(.athlete, in: state)
            || state.career.specialCareerID == .performance
        guard livedSpecial else { return nil }
        let ranked = state.career.level == .established || state.career.level == .senior
        guard ranked else { return .modest }
        let major = state.career.level == .senior
            && state.stats.rep >= CareerPolicy.diamondMinimumReputation
            && state.career.specialMomentum >= CareerPolicy.diamondMinimumMomentum
        if major { return .major }
        if state.career.skill >= 60 || state.career.venture?.stage == .exited { return .solid }
        return .modest
    }

    static func terms(for sector: DiamondSector, in state: LifeState, acquired: Bool) -> Terms? {
        guard state.career.careerClass != .diamond else { return nil }
        let inheritance = state.aggregates.lifetimeIncomeBySource[.inheritance] ?? 0
        let exit = state.career.venture?.stage == .exited ? (state.career.venture?.companyCash ?? 0) : 0
        let available = max(state.cash, exit)
        let proven = max(max(0, state.cash - inheritance), exit)
        let reducedElectronicsEntry = !acquired && sector == .consumerElectronics && hasTechAdjacentNormalCareer(state)
        let standardBar = runwayBaseline(for: sector, in: state, acquired: acquired)
        let bar = reducedElectronicsEntry
            ? annualLifestyle(in: state) * DiamondCostTier.moderate.runwayMonths / 12
            : standardBar
        let fundedBar = reducedElectronicsEntry ? bar : runwayBaseline(for: sector, in: state, acquired: false)
        let hardCapital = available >= bar
        let lived = sector.livedPath
        let historyMatches = lived.map { livedPathMatches($0, in: state) } ?? true
        let founderHistory = state.career.specialCareerID == .entrepreneurship || state.career.venture != nil
        let ranked = state.career.level == .established || state.career.level == .senior
        let strongFounder = lived == nil && sector != .consumerElectronics && founderHistory && ranked && state.career.skill >= 60
        let credibleLean = lived == nil && sector.costTier == .lean && state.career.skill >= 75
        let strongPath = lived != nil && historyMatches && ranked && state.career.skill >= 60
        if acquired {
            guard historyMatches && hardCapital else { return nil }
        } else if lived != nil {
            guard historyMatches && (hardCapital || strongPath) else { return nil }
        } else {
            guard hardCapital || strongFounder || credibleLean else { return nil }
        }
        let undercapitalized = acquired ? false : available < fundedBar
        let unprovenCapital = hardCapital && inheritance >= bar && proven < bar
        var runway = acquired ? 5 : (undercapitalized ? 2 : 4)
        var heat = acquired ? 28 : (undercapitalized ? 42 : 18)
        let traction = acquired ? 45 : (undercapitalized ? 8 : 20)
        let legacy = acquired ? 12 : (undercapitalized ? 4 : 10)
        if unprovenCapital { heat += 16 }
        if undercapitalized {
            switch temper(in: state) {
            case .grounded:
                runway = max(1, runway - 1)
                heat += 14
            case .resilient:
                heat = max(0, heat - 12)
            case .neutral:
                break
            }
        }
        let stake: Int
        if acquired {
            stake = min(state.cash, bar)
        } else if undercapitalized {
            stake = min(state.cash, fundedBar / 5)
        } else {
            stake = min(state.cash, fundedBar)
        }
        return Terms(
            sector: sector,
            undercapitalized: undercapitalized,
            unprovenCapital: unprovenCapital,
            acquired: acquired,
            recordStrength: recordStrength(in: state),
            runway: runway,
            heat: heat,
            traction: traction,
            legacyLeverage: legacy,
            stake: stake,
            reducedElectronicsEntry: reducedElectronicsEntry
        )
    }

    static func preferredStart(in state: LifeState) -> DiamondSector? {
        let open = DiamondSector.allCases.compactMap { sector -> Terms? in terms(for: sector, in: state, acquired: false) }
        let funded = open.filter { !$0.undercapitalized }
        if let best = funded.max(by: { preferenceRank($0, in: state) < preferenceRank($1, in: state) }) {
            return best.sector
        }
        return open.min(by: { lhs, rhs in
            if lhs.sector.costTier != rhs.sector.costTier { return lhs.sector.costTier < rhs.sector.costTier }
            let lhsMatch = matchesLivedSpecial(lhs.sector, in: state)
            let rhsMatch = matchesLivedSpecial(rhs.sector, in: state)
            return lhsMatch && !rhsMatch
        })?.sector
    }

    static func preferredAcquisition(in state: LifeState) -> DiamondSector? {
        DiamondSector.allCases
            .compactMap { terms(for: $0, in: state, acquired: true) }
            .max(by: { preferenceRank($0, in: state) < preferenceRank($1, in: state) })?
            .sector
    }

    static func livedPathMatches(_ path: DiamondLivedPath, in state: LifeState) -> Bool {
        switch path {
        case .athlete:
            let athlete = state.athlete
            guard athlete.phase == .graduated, athlete.seasonsPlayed >= 1 else { return false }
            return athlete.teamRole == .starter
                || athlete.teamRole == .star
                || !athlete.accolades.isEmpty
                || athlete.collegeInterest != .none
        case .performance:
            return state.career.specialCareerID == .performance
        }
    }

    private static func matchesLivedSpecial(_ sector: DiamondSector, in state: LifeState) -> Bool {
        guard let path = sector.livedPath else { return false }
        return livedPathMatches(path, in: state)
    }

    private static func preferenceRank(_ terms: Terms, in state: LifeState) -> (Int, Int) {
        (terms.sector.costTier.rawValue, matchesLivedSpecial(terms.sector, in: state) ? 1 : 0)
    }

    static func firstYearChance(career: CareerState, temper: Temper) -> Int {
        var chance = 48 + career.skill / 5 - career.diamondHeat / 8
        if career.diamondUndercapitalized { chance -= 12 }
        switch temper {
        case .grounded: chance -= 8
        case .resilient: chance += 8
        case .neutral: break
        }
        return min(88, max(8, chance))
    }

    static func resolveFirstYear(state: inout LifeState, roll: Int) -> FirstYear {
        let temper = temper(in: state)
        let chance = firstYearChance(career: state.career, temper: temper)
        let under = state.career.diamondUndercapitalized
        var note: String?
        let outcome: FirstYear
        if roll <= chance {
            state.career.diamondTraction += under ? 16 : 8
            let heatDrop = state.career.diamondUnprovenCapital ? 2 : (temper == .resilient ? 10 : 6)
            state.career.diamondHeat -= heatDrop
            if !under { state.career.diamondRunway += 1 }
            state.career.legacyLeverage += under ? 6 : 4
            outcome = FirstYear(
                bullet: under ? "The thin start still found a market." : "The first year found a market.",
                note: nil
            )
        } else {
            state.career.diamondTraction -= under ? 8 : 3
            state.career.diamondHeat += under ? 14 : 6
            if state.career.diamondUnprovenCapital {
                state.career.diamondHeat += 6
                note = "Investors treated the money as unproven."
            }
            state.career.diamondRunway -= 1
            state.career.legacyLeverage -= under ? 8 : 4
            if state.career.diamondRunway <= 0 {
                state.career.diamondHeat += 10
                outcome = FirstYear(bullet: "The runway ended in the first year.", note: note)
            } else {
                outcome = FirstYear(bullet: "The first year burned more than it built.", note: note)
            }
        }
        state.career.diamondYears = 1
        state.career.legacyLeverage = essentialBound(state.career.legacyLeverage)
        state.career.diamondHeat = essentialBound(state.career.diamondHeat)
        state.career.diamondTraction = essentialBound(state.career.diamondTraction)
        state.career.diamondRunway = max(0, state.career.diamondRunway)
        return outcome
    }

    static func apply(_ terms: Terms, state: inout LifeState) -> DomainActionResolution {
        if terms.stake > 0 {
            _ = FinanceSystem.transact(.init(amount: -terms.stake, purpose: .optionalPurchase), state: &state)
        }
        state.career.careerClass = .diamond
        state.career.diamondCareerID = .institutionBuilder
        state.career.diamondSector = terms.sector
        state.career.diamondUndercapitalized = terms.undercapitalized
        state.career.diamondUnprovenCapital = terms.unprovenCapital
        state.career.diamondAcquired = terms.acquired
        state.career.diamondYears = 0
        state.career.diamondRunway = terms.runway
        state.career.diamondHeat = terms.heat
        state.career.diamondTraction = terms.traction
        state.career.legacyLeverage = terms.legacyLeverage
        state.career.burnout += terms.acquired ? 8 : (terms.undercapitalized ? 18 : 15)
        var detail = terms.acquired
            ? "You acquired a \(terms.sector.title.lowercased()). The company already has a team. The runway is \(terms.runway) years."
            : "\(terms.sector.title) is \(terms.undercapitalized ? "undercapitalized" : "funded"). The runway is \(terms.runway) years."
        if terms.unprovenCapital { detail += " The capital is unproven." }
        return DomainActionResolution(
            headline: terms.acquired ? "You Bought A Company" : "You Began Building An Institution",
            detail: detail
        )
    }
}

enum SpecialCareerID: String, Codable, CaseIterable, Identifiable {
    case entrepreneurship
    case politics
    case performance
    case criminalSpecialist
    case lawEnforcement

    var id: String { rawValue }
    var title: String {
        switch self {
        case .entrepreneurship: "Entrepreneurship"
        case .politics: "Politics"
        case .performance: "Performance"
        case .criminalSpecialist: "Criminal specialization"
        case .lawEnforcement: "Law enforcement"
        }
    }
}

enum FounderStage: String, Codable, CaseIterable { case idea, prototype, seed, growth, scale, exited, failed }

/// Company-specific data owned by Career. Other domains receive only resolved effects.
struct FounderState: Codable, Equatable {
    var stage: FounderStage = .idea
    var vision = 50
    var execution = 45
    var teamHealth = 50
    var culture = 50
    var mentalLoad = 20
    var competitiveMoat = 5
    var founderLegend = 0
    var companyCash = 10_000
    var active = true
    var yearsOperated = 0
    var decisionsThisYear = 0
    var decisionAge = -1
    var crisisAge: Int?

    mutating func clamp() {
        vision = essentialBound(vision); execution = essentialBound(execution)
        teamHealth = essentialBound(teamHealth); culture = essentialBound(culture)
        mentalLoad = essentialBound(mentalLoad); competitiveMoat = essentialBound(competitiveMoat)
        founderLegend = essentialBound(founderLegend); yearsOperated = max(0, yearsOperated)
        companyCash = max(0, companyCash)
        decisionsThisYear = min(2, max(0, decisionsThisYear))
    }

    static func seeded(stage: FounderStage = .idea, venture: VentureState? = nil, companyCash: Int? = nil) -> FounderState {
        FounderState(
            stage: stage,
            vision: venture.map { min(90, 35 + $0.traction / 2) } ?? 50,
            execution: venture.map { min(90, 30 + $0.traction / 2) } ?? 45,
            teamHealth: venture?.teamTrust ?? 50,
            culture: venture?.teamTrust ?? 50,
            mentalLoad: 20,
            competitiveMoat: venture.map { min(90, $0.traction / 3) } ?? 5,
            founderLegend: stage == .exited ? 35 : 0,
            companyCash: companyCash ?? venture?.companyCash ?? 10_000,
            active: stage != .exited && stage != .failed
        )
    }
}

struct FounderYearOutcome: Equatable {
    var headline: String
    var detail: String
    var health = 0
    var relationship = 0
    var cash = 0
}

enum FounderAction: String, Codable { case closeMajorDeal, aggressiveExpansion, keyHire, cultureReset, mediaSpotlight, pivotBusiness }

enum ElectronicsProductKind: String, Codable, CaseIterable, Identifiable {
    case phone, computer, tablet, console, watch, headset, audio
    var id: String { rawValue }
    var title: String {
        switch self {
        case .phone: "Smartphone"
        case .computer: "Computer"
        case .tablet: "Tablet"
        case .console: "Game console"
        case .watch: "Smartwatch"
        case .headset: "VR / AR headset"
        case .audio: "Headphones and earbuds"
        }
    }
    var capitalMonths: Int {
        switch self {
        case .phone: 30; case .computer: 24; case .tablet: 18; case .console: 22
        case .watch: 16; case .headset: 36; case .audio: 14
        }
    }
    var annualMarket: Int {
        switch self {
        case .phone: 240_000; case .computer: 200_000; case .tablet: 135_000
        case .console: 190_000; case .watch: 110_000; case .headset: 150_000; case .audio: 95_000
        }
    }
    var operatingCostRate: Int {
        switch self {
        case .phone: 72; case .computer: 70; case .tablet: 67; case .console: 82
        case .watch: 61; case .headset: 78; case .audio: 64
        }
    }
    var marketRisk: Int {
        switch self {
        case .phone: 22; case .computer: 18; case .tablet: 20; case .console: 26
        case .watch: 17; case .headset: 34; case .audio: 14
        }
    }
}

struct ElectronicsProductLine: Codable, Equatable, Identifiable {
    var id: String { kind.rawValue }
    var kind: ElectronicsProductKind
    var launchedAge: Int
    var demand: Int
    var yearsActive = 0
    var lastAnnualRevenue = 0
    var lastAnnualProfit = 0
}

enum CreativeProjectKind: String, Codable, CaseIterable, Identifiable {
    case movie, tvSeason, song, album, game
    var id: String { rawValue }
    var title: String {
        switch self {
        case .movie: "Movie"; case .tvSeason: "TV season"; case .song: "Song"
        case .album: "Album"; case .game: "Video game"
        }
    }
    var developmentYears: Int {
        switch self { case .movie, .album: 2; case .tvSeason, .song: 1; case .game: 3 }
    }
    var capitalRequired: Int {
        switch self { case .movie: 35_000; case .tvSeason: 16_000; case .song: 2_000; case .album: 12_000; case .game: 65_000 }
    }
    var risk: Int {
        switch self { case .movie: 32; case .tvSeason: 22; case .song: 18; case .album: 25; case .game: 38 }
    }
}

struct CreativeProject: Codable, Equatable, Identifiable {
    var id: String
    var kind: CreativeProjectKind
    var startedAge: Int
    var yearsInDevelopment = 0
    var releasedAge: Int?
    var lastOutcome: String?
}

struct CreativeProjectState: Codable, Equatable {
    var projects: [CreativeProject] = []
    var totalReleases = 0
}

enum CreativeProjectSystem {
    static func hobbyAvailability(in state: LifeState) -> Availability {
        guard ActivityOpportunitySystem.accessible(state), state.character.age >= 18,
              state.career.specialCareerID != .performance else { return .locked("Independent music is unavailable in this chapter") }
        guard state.career.musicHobby?.lastAge != state.character.age else { return .locked("Enough for this year — Age Up to refresh") }
        return .available
    }
    static func practiceHobby(state: inout LifeState) -> DomainActionResolution? {
        guard hobbyAvailability(in: state) == .available else { return nil }
        var history = state.career.musicHobby ?? ActivityExperienceRecord()
        history.practice(age: state.character.age, gain: state.randomStreams.action.next(in: 6...9))
        state.career.musicHobby = history
        return DomainActionResolution(headline: "You Shared Your Own Music", detail: "You made and shared a home recording. Your experience grew; no income or label deal is guaranteed.")
    }

    struct Evaluation: Equatable {
        var capital: Int
        var developmentYears: Int
        var audienceChance: Int
        var expectedGrossReturn: Int
        var expectedProfit: Int { expectedGrossReturn - capital }
    }

    static func careerSupports(_ kind: CreativeProjectKind, in state: LifeState) -> Bool {
        let c = state.career
        switch kind {
        case .song, .album:
            return c.specialCareerID == .performance || c.diamondSector == .productionCompany
        case .movie, .tvSeason:
            return c.diamondSector == .productionCompany
        case .game:
            return c.diamondSector == .videoGames || c.occupation == .developer
        }
    }

    /// The contextual career and Activities surfaces share this owner gate.
    static func actionIssue(_ action: ActionID, in state: LifeState) -> String? {
        let kind: CreativeProjectKind
        let starting: Bool
        switch action {
        case .startMovieProject: (kind, starting) = (.movie, true)
        case .startTVSeasonProject: (kind, starting) = (.tvSeason, true)
        case .startSongProject: (kind, starting) = (.song, true)
        case .startAlbumProject: (kind, starting) = (.album, true)
        case .startGameProject: (kind, starting) = (.game, true)
        case .releaseMovieProject: (kind, starting) = (.movie, false)
        case .releaseTVSeasonProject: (kind, starting) = (.tvSeason, false)
        case .releaseSongProject: (kind, starting) = (.song, false)
        case .releaseAlbumProject: (kind, starting) = (.album, false)
        case .releaseGameProject: (kind, starting) = (.game, false)
        default: return "Not a creative project action"
        }
        guard !state.prison.isIncarcerated, state.recovery == nil else { return "Resolve your current restriction first" }
        guard state.pendingEvent == nil else { return "Finish the current moment first" }
        guard careerSupports(kind, in: state) else { return "Requires a compatible career" }
        if starting {
            return canStart(kind, in: state) ? nil : "Requires project capital"
        }
        let ready = state.career.creativeProjects?.projects.contains {
            $0.kind == kind && $0.releasedAge == nil && $0.yearsInDevelopment >= kind.developmentYears
        } ?? false
        return ready ? nil : "Project is still in development"
    }

    static func canStart(_ kind: CreativeProjectKind, in state: LifeState) -> Bool {
        guard careerSupports(kind, in: state) else { return false }
        if let founder = state.career.founder, founder.active {
            return founder.companyCash >= kind.capitalRequired
        }
        return state.cash >= kind.capitalRequired
    }

    static func evaluation(for kind: CreativeProjectKind, in state: LifeState) -> Evaluation {
        let chance = min(88, max(15, 48 + (state.career.skill + state.career.performance / 2) / 4
            + kind.developmentYears * 3 - kind.risk - state.career.burnout / 8))
        let expectedGross = Int((Double(kind.capitalRequired) * (0.5 + 3.0 * Double(chance) / 100)).rounded())
        return Evaluation(capital: kind.capitalRequired, developmentYears: kind.developmentYears,
                          audienceChance: chance, expectedGrossReturn: expectedGross)
    }

    static func start(_ kind: CreativeProjectKind, state: inout LifeState) -> DomainActionResolution {
        guard canStart(kind, in: state) else {
            return DomainActionResolution(rejectionReason: "This career path or available capital cannot carry the project yet.")
        }
        let index = (state.career.creativeProjects?.projects.filter { $0.kind == kind }.count ?? 0) + 1
        let project = CreativeProject(id: "\(kind.rawValue)-\(state.character.age)-\(index)", kind: kind, startedAge: state.character.age)
        if var founder = state.career.founder, founder.active {
            founder.companyCash -= kind.capitalRequired
            founder.mentalLoad = min(100, founder.mentalLoad + 5)
            state.career.founder = founder
        } else {
            _ = FinanceSystem.transact(.init(amount: -kind.capitalRequired, purpose: .optionalPurchase), state: &state)
        }
        if state.career.creativeProjects == nil { state.career.creativeProjects = CreativeProjectState() }
        state.career.creativeProjects?.projects.append(project)
        state.career.burnout += 3
        return DomainActionResolution(headline: "\(kind.title) Enters Development", detail: "$\(kind.capitalRequired) committed. It needs \(kind.developmentYears) development year\(kind.developmentYears == 1 ? "" : "s"); it will remain in progress until you release it.")
    }

    static func release(_ kind: CreativeProjectKind, state: inout LifeState) -> DomainActionResolution {
        guard var portfolio = state.career.creativeProjects,
              let index = portfolio.projects.firstIndex(where: { $0.kind == kind && $0.releasedAge == nil && $0.yearsInDevelopment >= kind.developmentYears }),
              portfolio.projects[index].yearsInDevelopment >= kind.developmentYears else {
            return DomainActionResolution(rejectionReason: "The project is still in development.")
        }
        let project = portfolio.projects[index]
        let chance = min(88, max(15, 48 + (state.career.skill + state.career.performance / 2) / 4
            + project.yearsInDevelopment * 3 - kind.risk - state.career.burnout / 8))
        let landed = state.randomStreams.career.next(in: 1...100) <= chance
        let gross = landed ? kind.capitalRequired * (2 + state.randomStreams.career.next(in: 0...3)) : kind.capitalRequired / 2
        if var founder = state.career.founder, founder.active {
            founder.companyCash = max(0, founder.companyCash + gross)
            founder.founderLegend = min(100, founder.founderLegend + (landed ? 4 : 1))
            state.career.founder = founder
        } else {
            _ = FinanceSystem.transact(.init(amount: gross, purpose: .workEarnings, incomeSource: .special), state: &state)
        }
        portfolio.projects[index].releasedAge = state.character.age
        portfolio.projects[index].lastOutcome = landed ? "Breakout" : "Modest return"
        portfolio.totalReleases += 1
        state.career.creativeProjects = portfolio
        state.career.careerReputation += landed ? 5 : 1
        state.career.legacyLeverage += landed ? 3 : 1
        state.career.burnout -= 5
        return DomainActionResolution(headline: landed ? "The Release Finds Its Audience" : "The Release Earns A Modest Return", detail: "\(kind.title) · audience chance \(chance)% · gross return $\(gross). The project is recorded in your career legacy.")
    }

    static func advanceYear(state: inout LifeState) -> String? {
        guard careerIsActive(state), var portfolio = state.career.creativeProjects else { return nil }
        var advancing: [String] = []
        for index in portfolio.projects.indices where portfolio.projects[index].releasedAge == nil {
            portfolio.projects[index].yearsInDevelopment += 1
            advancing.append("\(portfolio.projects[index].kind.title) \(portfolio.projects[index].yearsInDevelopment)/\(portfolio.projects[index].kind.developmentYears)")
        }
        state.career.creativeProjects = portfolio
        return advancing.isEmpty ? nil : "Projects advanced: " + advancing.joined(separator: ", ")
    }

    private static func careerIsActive(_ state: LifeState) -> Bool {
        state.career.specialCareerID == .performance || state.career.diamondSector == .productionCompany
            || state.career.diamondSector == .videoGames || state.career.occupation == .developer
    }
}

struct ConsumerElectronicsState: Codable, Equatable {
    var products: [ElectronicsProductLine] = []
}

enum ConsumerElectronicsSystem {
    struct Evaluation: Equatable {
        var product: ElectronicsProductKind
        var startupCapital: Int
        var demand: Int
        var expectedAnnualRevenue: Int
        var expectedOperatingCost: Int
        var expectedAnnualProfit: Int { expectedAnnualRevenue - expectedOperatingCost }
        var profitLow: Int { expectedAnnualProfit - max(1_000, abs(expectedAnnualProfit) / 3) }
        var profitHigh: Int { expectedAnnualProfit + max(1_000, abs(expectedAnnualProfit) / 3) }
    }

    struct YearOutcome: Equatable {
        var detail: String
        var totalProfit: Int
    }

    static func isElectronicsCompany(_ state: LifeState) -> Bool {
        state.career.careerClass == .diamond && state.career.diamondSector == .consumerElectronics
            && FounderSystem.isActive(state.career.founder)
    }

    static func evaluation(for product: ElectronicsProductKind, in state: LifeState) -> Evaluation {
        let founder = state.career.founder ?? FounderState()
        let cost = max(1, EconomyCalculator.essentialCost(state, world: WorldSystem.modifiers(for: state.world)))
        let startupCapital = cost * product.capitalMonths / 12
        let demand = min(90, max(5, 55 + founder.vision / 4 + founder.execution / 5 + founder.competitiveMoat / 6 - product.marketRisk))
        let annualRevenue = product.annualMarket * demand / 55 * (65 + founder.execution / 2) / 100
        let manufacturing = annualRevenue * product.operatingCostRate / 100
        let operatingCost = manufacturing + startupCapital / 3
        return Evaluation(product: product, startupCapital: startupCapital, demand: demand, expectedAnnualRevenue: annualRevenue, expectedOperatingCost: operatingCost)
    }

    static func canLaunch(_ product: ElectronicsProductKind, in state: LifeState) -> Bool {
        guard isElectronicsCompany(state), let founder = state.career.founder else { return false }
        guard !(state.career.consumerElectronics?.products.contains { $0.kind == product } ?? false) else { return false }
        return founder.companyCash >= evaluation(for: product, in: state).startupCapital
    }

    static func launch(_ product: ElectronicsProductKind, state: inout LifeState) -> DomainActionResolution {
        guard canLaunch(product, in: state), var founder = state.career.founder else {
            return DomainActionResolution(headline: "Product Launch Is Out Of Reach", detail: "The company needs more available capital, or this product is already in its portfolio.")
        }
        let evaluation = evaluation(for: product, in: state)
        founder.companyCash -= evaluation.startupCapital
        founder.execution += 3
        founder.mentalLoad += 4
        founder.clamp()
        state.career.founder = founder
        var portfolio = state.career.consumerElectronics ?? ConsumerElectronicsState()
        portfolio.products.append(ElectronicsProductLine(kind: product, launchedAge: state.character.age, demand: evaluation.demand))
        state.career.consumerElectronics = portfolio
        return DomainActionResolution(
            headline: "\(product.title) Enters Development",
            detail: "You committed $\(evaluation.startupCapital) to the product. Evaluation estimates annual revenue of $\(evaluation.expectedAnnualRevenue), operating costs of $\(evaluation.expectedOperatingCost), and profit from $\(evaluation.profitLow) to $\(evaluation.profitHigh)."
        )
    }

    static func resolveYear(state: inout LifeState) -> YearOutcome? {
        guard isElectronicsCompany(state), var founder = state.career.founder,
              var portfolio = state.career.consumerElectronics, !portfolio.products.isEmpty else { return nil }
        var totalProfit = 0
        var reports: [String] = []
        for index in portfolio.products.indices {
            var line = portfolio.products[index]
            let evaluation = evaluation(for: line.kind, in: state)
            let market = state.randomStreams.career.next(in: 70...130)
            let demandAdjustedRevenue = evaluation.expectedAnnualRevenue * line.demand / max(1, evaluation.demand)
            let revenue = demandAdjustedRevenue * market / 100
            let manufacturing = revenue * line.kind.operatingCostRate / 100
            let profit = revenue - manufacturing - evaluation.startupCapital / 3
            line.yearsActive += 1; line.lastAnnualRevenue = revenue; line.lastAnnualProfit = profit
            line.demand = min(100, max(0, line.demand + (market >= 105 ? 3 : (market < 85 ? -4 : 0))))
            portfolio.products[index] = line
            totalProfit += profit
            reports.append("\(line.kind.title): \(profit >= 0 ? "+" : "")$\(profit)")
        }
        founder.companyCash = max(0, founder.companyCash + totalProfit)
        founder.clamp(); state.career.founder = founder; state.career.consumerElectronics = portfolio
        return YearOutcome(detail: reports.joined(separator: " · "), totalProfit: totalProfit)
    }
}

enum FounderSystem {
    static func isActive(_ founder: FounderState?) -> Bool { founder?.active == true }
    static func canDecide(_ founder: FounderState?, age: Int) -> Bool {
        guard let founder, founder.active else { return false }
        return founder.decisionAge != age || founder.decisionsThisYear < 2
    }

    static func recover(_ state: inout LifeState) -> DomainActionResolution {
        guard var founder = state.career.founder, founder.stage == .failed, founder.crisisAge != nil else { return DomainActionResolution() }
        founder.active = true; founder.stage = .idea; founder.crisisAge = nil
        founder.execution = max(20, founder.execution - 8); founder.teamHealth = 40
        founder.mentalLoad = max(35, founder.mentalLoad - 25); founder.clamp(); state.career.founder = founder
        if var venture = state.career.venture {
            venture.stage = .idea; venture.companyCash = max(5_000, venture.companyCash)
            venture.traction = min(10, venture.traction); venture.teamTrust = 40
            state.career.venture = venture
        } else {
            state.career.careerClass = .special
            state.career.specialCareerID = .entrepreneurship
            state.career.level = .established
            state.career.venture = VentureState(seed: state.runSeed ^ UInt64(state.character.age))
        }
        state.career.burnout = max(0, state.career.burnout - 12)
        var result = DomainActionResolution(headline: "You Rebuild On A Smaller Scale", detail: "The company restarts with less capacity. Recovery costs time, and the pressure does not disappear.")
        result.deltas = EffectResolutionSystem.apply(DeltaSummary(health: 4), state: &state)
        return result
    }

    static func exit(_ state: inout LifeState) -> DomainActionResolution {
        guard var founder = state.career.founder, founder.active else { return DomainActionResolution() }
        founder.active = false; founder.stage = .exited; founder.founderLegend += founder.execution / 3
        founder.clamp(); state.career.founder = founder
        if state.career.careerClass == .diamond {
            state.career.careerClass = .normal; state.career.diamondSector = nil; state.career.diamondCareerID = nil
            state.career.level = .established; state.career.lastTransition = .pivoted
        } else if var venture = state.career.venture, venture.stage != .exited {
            venture.stage = .exited; state.career.venture = venture
        }
        var result = DomainActionResolution(headline: "You Leave The Company", detail: "You ended the founder chapter with legend \(founder.founderLegend). The work remains part of your record.")
        result.deltas = EffectResolutionSystem.apply(DeltaSummary(love: 2, health: 3), state: &state)
        return result
    }

    static func seedIfNeeded(_ career: inout CareerState) {
        guard career.founder == nil else { return }
        if let venture = career.venture {
            let stage: FounderStage = switch venture.stage {
            case .idea: .idea; case .prototype: .prototype; case .seed: .seed
            case .growth: .growth; case .scale: .scale; case .exited: .exited; case .failed: .failed
            }
            career.founder = .seeded(stage: stage, venture: venture)
        } else if career.careerClass == .diamond, career.diamondSector != nil {
            let stage: FounderStage = career.diamondYears == 0 ? .seed : (career.diamondTraction >= 60 ? .growth : .prototype)
            career.founder = .seeded(stage: stage)
        }
    }

    static func syncLegacyLifecycle(state: inout LifeState) {
        guard var founder = state.career.founder, let venture = state.career.venture else { return }
        founder.companyCash = venture.companyCash
        switch venture.stage {
        case .failed:
            founder.active = false; founder.stage = .failed
            founder.crisisAge = founder.crisisAge ?? state.character.age
        case .exited:
            founder.active = false; founder.stage = .exited
        case .idea, .prototype, .seed, .growth, .scale:
            break
        }
        state.career.founder = founder
    }

    static func perform(_ action: FounderAction, state: inout LifeState) -> DomainActionResolution {
        seedIfNeeded(&state.career)
        guard var founder = state.career.founder, founder.active else { return DomainActionResolution() }
        if action == .aggressiveExpansion && founder.companyCash < 8_000 {
            return DomainActionResolution(headline: "Expansion Is Out Of Reach", detail: "The company does not have the cash to carry this expansion.")
        }
        if action == .keyHire && founder.companyCash < 4_000 {
            return DomainActionResolution(headline: "The Hire Is Out Of Reach", detail: "The company does not have enough cash for the role.")
        }
        let age = state.character.age
        if founder.decisionAge != age { founder.decisionAge = age; founder.decisionsThisYear = 0 }
        guard founder.decisionsThisYear < 2 else { return DomainActionResolution() }
        founder.decisionsThisYear += 1
        var result = DomainActionResolution()
        var delta = DeltaSummary()
        switch action {
        case .closeMajorDeal:
            let chance = min(88, max(18, founder.execution + state.career.skill / 4 + state.career.specialMomentum / 12 - founder.mentalLoad / 5))
            if state.randomStreams.career.next(in: 1...100) <= chance {
                founder.companyCash += 12_000; founder.execution += 8; founder.competitiveMoat += 5
                result.headline = "A Major Deal Lands"; result.detail = "The deal brings in cash and strengthens the company's position. The pressure of delivering it raises your workload."
            } else {
                founder.execution -= 3; founder.mentalLoad += 7; delta.health = -2
                result.headline = "The Deal Slips Away"; result.detail = "The buyer walked. You spent time and trust preparing for a deal that did not close."
            }
        case .aggressiveExpansion:
            founder.companyCash -= 8_000; founder.mentalLoad += 12
            if state.randomStreams.career.next(in: 1...100) <= min(85, founder.execution + founder.vision / 4 + state.career.specialMomentum / 12) {
                founder.stage = maxStage(founder.stage, .growth); founder.competitiveMoat += 8; founder.execution += 4
                result.headline = "The Company Expands"; result.detail = "New capacity opens a larger market, but leaves less cash and less room to recover."
            } else {
                founder.teamHealth -= 10; founder.culture -= 6; delta.health = -3
                result.headline = "Expansion Outruns The Team"; result.detail = "The new operation is not ready. The team is carrying the cost of the rushed expansion."
            }
        case .keyHire:
            founder.companyCash -= 4_000; founder.execution += 10; founder.teamHealth += 5; founder.mentalLoad -= 5
            result.headline = "A Key Hire Joins"; result.detail = "Experienced help gives the company more capacity and takes some decisions off your shoulders."
        case .cultureReset:
            founder.culture += 18; founder.teamHealth += 8; founder.execution -= 4; founder.mentalLoad -= 3
            result.headline = "You Reset The Company Culture"; result.detail = "You addressed the way work gets done. Trust can recover, though progress slows while habits change."
        case .mediaSpotlight:
            founder.founderLegend += 12; founder.mentalLoad += 8; founder.competitiveMoat += 3
            delta.rep = 4; delta.health = -1
            result.headline = "The Company Gets Attention"; result.detail = "Public attention raises your profile and brings scrutiny to the next result."
        case .pivotBusiness:
            founder.vision += 8; founder.teamHealth -= 6; founder.mentalLoad += 5
            if state.randomStreams.career.next(in: 1...100) <= min(88, founder.vision + founder.execution / 3 + state.career.specialMomentum / 12) {
                founder.stage = maxStage(founder.stage, .prototype); founder.execution += 4
                result.headline = "The New Direction Finds A Market"; result.detail = "The pivot creates a credible new opening. The team still has to rebuild around it."
            } else {
                founder.execution -= 5; delta.health = -2
                result.headline = "The Pivot Costs Momentum"; result.detail = "The new direction has not found customers yet, and the reset has worn down the team."
            }
        }
        if var venture = state.career.venture, venture.stage != .failed && venture.stage != .exited {
            venture.companyCash = founder.companyCash
            state.career.venture = venture
        }
        founder.clamp(); state.career.founder = founder; state.career.burnout += founder.mentalLoad >= 75 ? 3 : 1
        result.deltas = EffectResolutionSystem.apply(delta, state: &state)
        return result
    }

    static func resolveYear(state: inout LifeState) -> FounderYearOutcome? {
        seedIfNeeded(&state.career)
        syncLegacyLifecycle(state: &state)
        guard var founder = state.career.founder, founder.active else { return nil }
        founder.yearsOperated += 1
        founder.mentalLoad += founder.stage == .growth || founder.stage == .scale ? 7 : 4
        let score = founder.execution + founder.teamHealth / 3 + founder.competitiveMoat / 4 - founder.mentalLoad / 3
        if score >= 78 { founder.stage = maxStage(founder.stage, .growth); founder.competitiveMoat += 3 }
        else if score >= 58 { founder.stage = maxStage(founder.stage, .seed); founder.execution += 2 }
        else { founder.teamHealth -= 4; founder.mentalLoad += 4 }
        let consequence: FounderYearOutcome
        let electronicsInsolvent = state.career.diamondSector == .consumerElectronics && founder.companyCash == 0
        if founder.teamHealth <= 8 || founder.mentalLoad >= 96 || electronicsInsolvent {
            founder.crisisAge = state.character.age
            founder.active = false; founder.stage = .failed
            if var venture = state.career.venture, venture.stage != .exited {
                venture.stage = .failed
                state.career.venture = venture
            }
            if state.career.careerClass == .diamond {
                state.career.careerClass = .normal
                state.career.level = .unemployed
                state.career.diamondSector = nil
                state.career.diamondCareerID = nil
                state.flags.hasJob = false
            }
            let cause = electronicsInsolvent ? "The product portfolio exhausted its available capital." : "The team or your health reached a breaking point."
            consequence = FounderYearOutcome(headline: "The Company Cannot Continue", detail: "\(cause) The venture is over; rebuilding will take time.", health: -6, relationship: -4)
        } else {
            consequence = FounderYearOutcome(headline: "The Founder Year Closes", detail: "\(founder.stage.rawValue.capitalized) stage · company cash $\(founder.companyCash) · execution \(founder.execution) · team health \(founder.teamHealth) · mental load \(founder.mentalLoad).", health: founder.mentalLoad >= 75 ? -3 : -1, relationship: founder.mentalLoad >= 75 ? -2 : -1)
        }
        founder.clamp(); state.career.founder = founder
        return consequence
    }

    static func maxStage(_ lhs: FounderStage, _ rhs: FounderStage) -> FounderStage {
        let order: [FounderStage] = [.idea, .prototype, .seed, .growth, .scale, .exited, .failed]
        return (order.firstIndex(of: lhs) ?? 0) < (order.firstIndex(of: rhs) ?? 0) ? rhs : lhs
    }
}

enum VentureStage: String, Codable, CaseIterable { case idea, prototype, seed, growth, scale, exited, failed }
struct VentureOffer: Codable, Equatable, Identifiable {
    var id: String
    var headline: String
    var amount: Int
    var expiresAtAge: Int
}
struct VentureState: Codable, Equatable {
    var stage: VentureStage = .idea
    var companyCash = 10_000
    var annualBurn = 3_000
    var traction = 5
    var teamTrust = 50
    var founderEquity = 100
    var valuation = 15_000
    var pendingOffer: VentureOffer?
    var decisionsThisYear = 0
    var decisionAge = -1
    /// Set when severe founder burnout requires a recovery-or-push decision.
    /// Optional so saves created before this choice existed still decode.
    var burnoutCrisisAge: Int?
    var random: SeededRandom
    init(seed: UInt64) { random = SeededRandom(seed: seed) }
    var runwayMonths: Int {
        let burn = max(1, annualBurn)
        let wholeYears = companyCash / burn
        let remainder = companyCash % burn
        if wholeYears > Int.max / 12 { return Int.max }
        return wholeYears * 12 + remainder * 12 / burn
    }
    var valuationCashComponent: Int { companyCash }
    var valuationTractionComponent: Int { traction * traction * 600 }
    var estimatedValue: Int { valuationCashComponent + valuationTractionComponent }
    mutating func clamp() {
        companyCash = max(0, companyCash); annualBurn = min(20_000, max(500, annualBurn))
        traction = min(100, max(0, traction)); teamTrust = min(100, max(0, teamTrust))
        founderEquity = min(100, max(0, founderEquity)); valuation = max(0, valuation)
        decisionsThisYear = min(2, max(0, decisionsThisYear))
    }
}
enum VentureCommand: Equatable { case pivot, hireAdvisor, cutBurn, acceptOffer, declineOffer, recoverFromBurnout, pushThroughBurnout }
struct VentureYearOutcome: Equatable {
    var headline: String
    var detail: String
    var health: Int = 0
    var relationship: Int = 0
    var ownerDraw: Int = 0
    var burnoutDelta: Int = 0
    var burnoutPressure: Int = 0
}
enum VentureSystem {
    static func decide(_ command: VentureCommand, venture: inout VentureState, age: Int, burnout: Int = 0) -> VentureYearOutcome? {
        if venture.decisionAge != age { venture.decisionAge = age; venture.decisionsThisYear = 0 }
        guard venture.decisionsThisYear < 2 else { return nil }
        if command == .recoverFromBurnout {
            guard venture.burnoutCrisisAge != nil else { return nil }
            venture.burnoutCrisisAge = nil
            venture.decisionsThisYear += 1
            return .init(headline: "You Took A Step Back", detail: "You gave the work room to continue without asking your body to carry the whole company.", health: 3, relationship: 1, burnoutDelta: -20)
        }
        if command == .pushThroughBurnout {
            guard venture.burnoutCrisisAge != nil else { return nil }
            venture.burnoutCrisisAge = nil
            venture.decisionsThisYear += 1
            venture.traction = min(100, venture.traction + 3)
            venture.teamTrust = max(0, venture.teamTrust - 5)
            return .init(headline: "You Pushed Through The Warning", detail: "The company gained a little ground. Your health and the team's trust paid for it.", health: -5, relationship: -3, burnoutDelta: 5)
        }
        venture.decisionsThisYear += 1
        switch command {
        case .pivot:
            guard venture.stage != .failed && venture.stage != .exited else { return nil }
            venture.traction = min(100, venture.traction + 12); venture.teamTrust = max(0, venture.teamTrust - 5)
            return .init(headline: "You Changed The Product", detail: "The pivot bought another chance, while the team had to absorb another reset.", health: -2, relationship: -1)
        case .hireAdvisor:
            guard venture.companyCash >= 2_000, venture.stage != .failed else { return nil }
            venture.companyCash -= 2_000; venture.traction = min(100, venture.traction + 8); venture.teamTrust = min(100, venture.teamTrust + 4)
            return .init(headline: "You Bought Experienced Advice", detail: "An advisor helped sharpen the next move, at a cost to runway.", health: -1)
        case .cutBurn:
            guard venture.stage != .failed else { return nil }
            venture.annualBurn = max(500, venture.annualBurn * 3 / 4); venture.teamTrust = max(0, venture.teamTrust - 8)
            return .init(headline: "You Cut The Company Burn", detail: "The runway lengthened. The remaining team felt the loss of support.", relationship: -1)
        case .acceptOffer:
            guard let offer = venture.pendingOffer, age <= offer.expiresAtAge else { return nil }
            venture.companyCash += offer.amount; venture.founderEquity = 0; venture.stage = .exited; venture.pendingOffer = nil
            return .init(headline: "You Sold Your Company", detail: "The exit was modest. The work is over, and your share is now yours.")
        case .declineOffer:
            guard venture.pendingOffer != nil else { return nil }; venture.pendingOffer = nil
            return .init(headline: "You Turned Down The Offer", detail: "You kept control and accepted the risk of continuing.")
        case .recoverFromBurnout, .pushThroughBurnout:
            return nil
        }
    }
    static func resolveYear(venture: inout VentureState, age: Int, talent: SpecialTalent?, drive: Int = 50, riskTolerance: Int = 50, burnout: Int = 0, policy: WorldModifierSnapshot) -> VentureYearOutcome? {
        guard venture.stage != .failed && venture.stage != .exited else { return nil }
        if let offer = venture.pendingOffer, age > offer.expiresAtAge { venture.pendingOffer = nil }
        venture.companyCash = max(0, venture.companyCash - Int((Double(venture.annualBurn) * policy.livingCostMultiplier).rounded()))
        let priorTraction = venture.traction
        let skill = talent == .entrepreneurial ? 12 : 0
        let roll = venture.random.next(in: 0...99)
        let opportunity = 42 + skill + (drive - 50) / 10 + Int((policy.incomeMultiplier - 1) * 50)
        let tractionGain = burnout >= 75 ? 3 : (burnout >= 50 ? 5 : 7)
        venture.traction = min(100, max(0, venture.traction + (roll < opportunity ? tractionGain : -3)))
        if burnout >= 75 { venture.teamTrust = max(0, venture.teamTrust - 2) }
        if venture.companyCash == 0 { venture.stage = .failed; return .init(headline: "The Company Ran Out Of Cash", detail: "The runway ended before the business could support itself.", health: -5, relationship: -3, burnoutPressure: 12) }
        if venture.traction >= 25 && venture.stage == .idea { venture.stage = .prototype }
        else if venture.traction >= 42 && venture.stage == .prototype { venture.stage = .seed }
        else if venture.traction >= 60 && venture.stage == .seed { venture.stage = .growth }
        else if venture.traction >= 78 && venture.stage == .growth { venture.stage = .scale }
        let ownerDraw = ownerDraw(for: venture)
        venture.companyCash -= ownerDraw
        venture.valuation = venture.estimatedValue
        if venture.stage == .growth && roll < max(2, 7 + (riskTolerance - 50) / 10) {
            let amount = max(25_000, venture.valuation * venture.founderEquity / 100)
            venture.pendingOffer = VentureOffer(id: "venture-\(age)-\(roll)", headline: "An Acquisition Offer Arrived", amount: amount, expiresAtAge: age + 1)
            venture.clamp(); return .init(headline: "An Acquisition Offer Arrived", detail: "A buyer offered $\(amount). Accept it or let the offer expire.", health: -2, relationship: -1, ownerDraw: ownerDraw)
        }
        venture.clamp()
        let drawDetail = ownerDraw > 0 ? " Owner draw: $\(ownerDraw)." : ""
        let venturePressure = (venture.traction < priorTraction ? 7 : 0) + (venture.runwayMonths < 6 ? 4 : (venture.runwayMonths < 12 ? 2 : 0))
        return .init(headline: "The Venture Year Closed", detail: "Traction \(venture.traction) · runway \(venture.runwayMonths) months · value estimate $\(venture.valuation).\(drawDetail)", health: -1, relationship: -1, ownerDraw: ownerDraw, burnoutPressure: venturePressure)
    }

    static func ownerDraw(for venture: VentureState) -> Int {
        let months = venture.runwayMonths
        let proposed = months >= 18 && venture.traction >= 55 ? 30_000
            : months >= 12 && venture.traction >= 40 ? 15_000
            : months >= 6 && venture.traction >= 25 ? 5_000
            : 0
        return min(proposed, venture.companyCash)
    }

    /// A light venture pauses while a diamond company is the active path.
    static func advanceIfActive(in state: inout LifeState, policy: WorldModifierSnapshot) -> VentureYearOutcome? {
        guard state.career.careerClass != .diamond, var venture = state.career.venture else { return nil }
        let outcome = resolveYear(
            venture: &venture,
            age: state.character.age,
            talent: state.personality.talent,
            drive: state.personality.current.drive,
            riskTolerance: state.personality.current.riskTolerance,
            burnout: state.career.burnout,
            policy: policy
        )
        state.career.venture = venture
        return outcome
    }
}

/// Special careers are interactive systems, not premium occupation entries.
/// The system key allows each future career to own its mechanics without
/// turning CareerSystem into a cross-domain god object.
struct SpecialCareerDefinition: Equatable {
    let id: SpecialCareerID
    let systemKey: String
    let entryDescription: String
}

enum DiamondCareerID: String, Codable, CaseIterable, Identifiable {
    case institutionBuilder
    case capitalOperator

    var id: String { rawValue }
    var title: String {
        switch self {
        case .institutionBuilder: "Institution builder"
        case .capitalOperator: "Capital operator"
        }
    }
}

enum DiamondGate: Equatable {
    case specialCareer
    case capital(Int)
    case reputation(Int)
    case specialMomentum(Int)
}

struct DiamondCareerDefinition: Equatable {
    let id: DiamondCareerID
    let systemKey: String
    let gates: [DiamondGate]
    let entryDescription: String
}

enum CareerOpportunityCatalog {
    static let specialCareers: [SpecialCareerDefinition] = [
        .init(id: .entrepreneurship, systemKey: "entrepreneurship", entryDescription: "Build, fund, and risk something that can outgrow your labor."),
    ]

    static let diamondCareers: [DiamondCareerDefinition] = [
        .init(
            id: .institutionBuilder,
            systemKey: "institution-builder",
            gates: [.specialCareer, .capital(CareerPolicy.diamondCapitalThreshold), .reputation(CareerPolicy.diamondMinimumReputation), .specialMomentum(CareerPolicy.diamondMinimumMomentum)],
            entryDescription: "Put serious capital and public credibility behind an institution."
        ),
        .init(
            id: .capitalOperator,
            systemKey: "capital-operator",
            gates: [.capital(CareerPolicy.diamondCapitalThreshold), .reputation(65)],
            entryDescription: "Enter an ownership-scale career through capital and financial credibility."
        ),
    ]

    static func diamondDefinition(for id: DiamondCareerID) -> DiamondCareerDefinition {
        guard let definition = diamondCareers.first(where: { $0.id == id }) else {
            preconditionFailure("Missing Diamond career definition: \(id.rawValue)")
        }
        return definition
    }
}

struct CareerState: Codable, Equatable {
    var careerClass: CareerClass = .normal
    var track: CareerTrack = .undecided
    /// Optional during migration so an undecided legacy character remains
    /// undecided. Employed legacy characters receive a catalog default.
    var occupation: CareerOccupation? = nil
    var level: CareerLevel = .entry
    var performance = 45
    var skill = 45
    var credentialProgress = 0
    var promotionProgress = 0
    var negotiationLeverage = 0
    var workload = 20
    var focus: CareerFocus?
    var focusProgress = 0
    var benefits = 50
    var paidLeaveDays = 20
    var mentorship = 0
    var retirementReadiness = 0
    /// Age the pension was first claimed. Nil on lives retired before claiming
    /// was a choice; those keep the age-65 amount.
    var pensionClaimAge: Int?
    var careerReputation = 0
    var referenceStrength = 0
    var workplace = WorkplaceState()
    var security = 50
    var burnout = 10
    var tenure = 0
    var unemploymentDuration = 0
    var specialMomentum = 0
    var legacyLeverage = 0
    /// The selected interactive pathway is separate from the normal
    /// occupation ladder. It remains optional for save compatibility while
    /// existing Special careers are migrated to the generic pathway.
    var specialCareerID: SpecialCareerID?
    var diamondCareerID: DiamondCareerID?
    var diamondSector: DiamondSector?
    var diamondUndercapitalized = false
    var diamondUnprovenCapital = false
    var diamondAcquired = false
    var diamondYears = 0
    var diamondRunway = 0
    var diamondHeat = 0
    var diamondTraction = 0
    var lastTransition: CareerTransition = .started
    var activeSituation: CareerSituation?
    var resolvedSituations: [ResolvedSituation] = []
    /// Crime remains a Career specialization rather than a new top-level tab.
    var criminalPath: CriminalPathState?
    var lawEnforcement: LawEnforcementState?
    var venture: VentureState?
    var founder: FounderState?
    var consumerElectronics: ConsumerElectronicsState?
    var creativeProjects: CreativeProjectState?
    var musicHobby: ActivityExperienceRecord?
    var activityOpportunities: ActivityOpportunityState?
    /// Political office progression is Career-owned; PoliticsSystem owns its resolution.
    var politics: PoliticsState?

    var pension: Int { RetirementRules.pension(claimAge: pensionClaimAge ?? RetirementRules.standardAge) }
    var annualIncome: Int { politics.map { $0.active ? $0.office.annualSalary : EconomyPolicy.salary(self) } ?? EconomyPolicy.salary(self) }
    /// Nil when no occupation is chosen or it belongs to another track.
    var occupationDefinition: CareerOccupationDefinition? {
        guard let occupation, occupation.track == track else { return nil }
        return CareerCatalog.definition(for: occupation)
    }
    var rank: CareerRank {
        switch level {
        case .unemployed: .unranked
        case .entry: .entry
        case .established: .established
        case .senior: .senior
        case .retired: .retired
        }
    }
    var rankTitle: String { occupation?.rankTitle(for: level) ?? level.rawValue.capitalized }

    mutating func clamp() {
        performance = essentialBound(performance)
        skill = essentialBound(skill)
        credentialProgress = essentialBound(credentialProgress)
        promotionProgress = essentialBound(promotionProgress)
        negotiationLeverage = essentialBound(negotiationLeverage)
        workload = essentialBound(workload)
        focusProgress = essentialBound(focusProgress)
        benefits = essentialBound(benefits)
        paidLeaveDays = min(40, max(0, paidLeaveDays))
        mentorship = essentialBound(mentorship)
        retirementReadiness = essentialBound(retirementReadiness)
        careerReputation = essentialBound(careerReputation)
        referenceStrength = essentialBound(referenceStrength)
        workplace.clamp()
        security = essentialBound(security)
        burnout = essentialBound(burnout)
        tenure = max(0, tenure)
        unemploymentDuration = max(0, unemploymentDuration)
        specialMomentum = essentialBound(specialMomentum)
        legacyLeverage = essentialBound(legacyLeverage)
        diamondYears = max(0, diamondYears)
        diamondRunway = max(0, diamondRunway)
        diamondHeat = essentialBound(diamondHeat)
        diamondTraction = essentialBound(diamondTraction)
        venture?.clamp()
        founder?.clamp()
        lawEnforcement?.clamp()
        politics?.clamp()
        resolvedSituations = Array(resolvedSituations.prefix(4))
    }
}

extension CareerState {
    enum CodingKeys: String, CodingKey {
        case careerClass, track, occupation, level, performance, skill, credentialProgress, promotionProgress, negotiationLeverage, workload, focus, focusProgress, benefits, paidLeaveDays, mentorship, retirementReadiness, pensionClaimAge, careerReputation, referenceStrength, workplace, security, burnout, tenure, unemploymentDuration, specialMomentum, legacyLeverage, specialCareerID, diamondCareerID
        case diamondSector, diamondUndercapitalized, diamondUnprovenCapital, diamondAcquired, diamondYears, diamondRunway, diamondHeat, diamondTraction, lastTransition
        case activeSituation, resolvedSituations, criminalPath, lawEnforcement, venture, founder, consumerElectronics, creativeProjects, politics, musicHobby, activityOpportunities
    }

    // Encode the optional occupation explicitly so an unassigned track survives reload.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(careerClass, forKey: .careerClass)
        try c.encode(track, forKey: .track)
        try c.encode(occupation, forKey: .occupation)
        try c.encode(level, forKey: .level)
        try c.encode(performance, forKey: .performance)
        try c.encode(skill, forKey: .skill)
        try c.encode(credentialProgress, forKey: .credentialProgress)
        try c.encode(promotionProgress, forKey: .promotionProgress)
        try c.encode(negotiationLeverage, forKey: .negotiationLeverage)
        try c.encode(workload, forKey: .workload)
        try c.encodeIfPresent(focus, forKey: .focus)
        try c.encode(focusProgress, forKey: .focusProgress)
        try c.encode(benefits, forKey: .benefits)
        try c.encode(paidLeaveDays, forKey: .paidLeaveDays)
        try c.encode(mentorship, forKey: .mentorship)
        try c.encode(retirementReadiness, forKey: .retirementReadiness)
        try c.encodeIfPresent(pensionClaimAge, forKey: .pensionClaimAge)
        try c.encode(careerReputation, forKey: .careerReputation)
        try c.encode(referenceStrength, forKey: .referenceStrength)
        try c.encode(workplace, forKey: .workplace)
        try c.encode(security, forKey: .security)
        try c.encode(burnout, forKey: .burnout)
        try c.encode(tenure, forKey: .tenure)
        try c.encode(unemploymentDuration, forKey: .unemploymentDuration)
        try c.encode(specialMomentum, forKey: .specialMomentum)
        try c.encode(legacyLeverage, forKey: .legacyLeverage)
        try c.encodeIfPresent(specialCareerID, forKey: .specialCareerID)
        try c.encodeIfPresent(diamondCareerID, forKey: .diamondCareerID)
        try c.encodeIfPresent(diamondSector, forKey: .diamondSector)
        try c.encode(diamondUndercapitalized, forKey: .diamondUndercapitalized)
        try c.encode(diamondUnprovenCapital, forKey: .diamondUnprovenCapital)
        try c.encode(diamondAcquired, forKey: .diamondAcquired)
        try c.encode(diamondYears, forKey: .diamondYears)
        try c.encode(diamondRunway, forKey: .diamondRunway)
        try c.encode(diamondHeat, forKey: .diamondHeat)
        try c.encode(diamondTraction, forKey: .diamondTraction)
        try c.encode(lastTransition, forKey: .lastTransition)
        try c.encodeIfPresent(activeSituation, forKey: .activeSituation)
        try c.encode(resolvedSituations, forKey: .resolvedSituations)
        try c.encodeIfPresent(criminalPath, forKey: .criminalPath)
        try c.encodeIfPresent(lawEnforcement, forKey: .lawEnforcement)
        try c.encodeIfPresent(venture, forKey: .venture)
        try c.encodeIfPresent(founder, forKey: .founder)
        try c.encodeIfPresent(consumerElectronics, forKey: .consumerElectronics)
        try c.encodeIfPresent(creativeProjects, forKey: .creativeProjects)
        try c.encodeIfPresent(musicHobby, forKey: .musicHobby)
        try c.encodeIfPresent(activityOpportunities, forKey: .activityOpportunities)
        try c.encodeIfPresent(politics, forKey: .politics)
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        careerClass = try c.decodeIfPresent(CareerClass.self, forKey: .careerClass) ?? .normal
        track = try c.decodeIfPresent(CareerTrack.self, forKey: .track) ?? .undecided
        // Current saves can explicitly leave a broad career track unassigned.
        // Only older saves without the key need a catalog default.
        occupation = c.contains(.occupation)
            ? try c.decodeIfPresent(CareerOccupation.self, forKey: .occupation)
            : CareerCatalog.defaultOccupation(for: track)
        level = try c.decodeIfPresent(CareerLevel.self, forKey: .level) ?? .entry
        performance = try c.decodeIfPresent(Int.self, forKey: .performance) ?? 45
        skill = try c.decodeIfPresent(Int.self, forKey: .skill) ?? 45
        credentialProgress = try c.decodeIfPresent(Int.self, forKey: .credentialProgress) ?? 0
        promotionProgress = try c.decodeIfPresent(Int.self, forKey: .promotionProgress) ?? 0
        negotiationLeverage = try c.decodeIfPresent(Int.self, forKey: .negotiationLeverage) ?? 0
        workload = try c.decodeIfPresent(Int.self, forKey: .workload) ?? 20
        focus = try c.decodeIfPresent(CareerFocus.self, forKey: .focus)
        focusProgress = try c.decodeIfPresent(Int.self, forKey: .focusProgress) ?? 0
        benefits = try c.decodeIfPresent(Int.self, forKey: .benefits) ?? 50
        paidLeaveDays = try c.decodeIfPresent(Int.self, forKey: .paidLeaveDays) ?? 20
        mentorship = try c.decodeIfPresent(Int.self, forKey: .mentorship) ?? 0
        retirementReadiness = try c.decodeIfPresent(Int.self, forKey: .retirementReadiness) ?? 0
        pensionClaimAge = try c.decodeIfPresent(Int.self, forKey: .pensionClaimAge)
        careerReputation = try c.decodeIfPresent(Int.self, forKey: .careerReputation) ?? 0
        referenceStrength = try c.decodeIfPresent(Int.self, forKey: .referenceStrength) ?? 0
        workplace = try c.decodeIfPresent(WorkplaceState.self, forKey: .workplace) ?? WorkplaceState.starting(for: track)
        security = try c.decodeIfPresent(Int.self, forKey: .security) ?? 50
        burnout = try c.decodeIfPresent(Int.self, forKey: .burnout) ?? 10
        tenure = try c.decodeIfPresent(Int.self, forKey: .tenure) ?? 0
        unemploymentDuration = try c.decodeIfPresent(Int.self, forKey: .unemploymentDuration) ?? 0
        specialMomentum = try c.decodeIfPresent(Int.self, forKey: .specialMomentum) ?? 0
        legacyLeverage = try c.decodeIfPresent(Int.self, forKey: .legacyLeverage) ?? 0
        specialCareerID = try c.decodeIfPresent(SpecialCareerID.self, forKey: .specialCareerID)
        diamondCareerID = try c.decodeIfPresent(DiamondCareerID.self, forKey: .diamondCareerID)
        diamondSector = try c.decodeIfPresent(DiamondSector.self, forKey: .diamondSector)
        diamondUndercapitalized = try c.decodeIfPresent(Bool.self, forKey: .diamondUndercapitalized) ?? false
        diamondUnprovenCapital = try c.decodeIfPresent(Bool.self, forKey: .diamondUnprovenCapital) ?? false
        diamondAcquired = try c.decodeIfPresent(Bool.self, forKey: .diamondAcquired) ?? false
        diamondYears = try c.decodeIfPresent(Int.self, forKey: .diamondYears) ?? 0
        diamondRunway = try c.decodeIfPresent(Int.self, forKey: .diamondRunway) ?? 0
        diamondHeat = try c.decodeIfPresent(Int.self, forKey: .diamondHeat) ?? 0
        diamondTraction = try c.decodeIfPresent(Int.self, forKey: .diamondTraction) ?? 0
        lastTransition = try c.decodeIfPresent(CareerTransition.self, forKey: .lastTransition) ?? .started
        activeSituation = try c.decodeIfPresent(CareerSituation.self, forKey: .activeSituation)
        resolvedSituations = try c.decodeIfPresent([ResolvedSituation].self, forKey: .resolvedSituations) ?? []
        criminalPath = try c.decodeIfPresent(CriminalPathState.self, forKey: .criminalPath)
        lawEnforcement = try c.decodeIfPresent(LawEnforcementState.self, forKey: .lawEnforcement)
        venture = try c.decodeIfPresent(VentureState.self, forKey: .venture)
        founder = try c.decodeIfPresent(FounderState.self, forKey: .founder)
        consumerElectronics = try c.decodeIfPresent(ConsumerElectronicsState.self, forKey: .consumerElectronics)
        creativeProjects = try c.decodeIfPresent(CreativeProjectState.self, forKey: .creativeProjects)
        musicHobby = try c.decodeIfPresent(ActivityExperienceRecord.self, forKey: .musicHobby)
        activityOpportunities = try c.decodeIfPresent(ActivityOpportunityState.self, forKey: .activityOpportunities)
        politics = try c.decodeIfPresent(PoliticsState.self, forKey: .politics)
        FounderSystem.seedIfNeeded(&self)
        clamp()
    }
}

// Legacy source/adapter. CareerState is canonical in LifeState.
enum JobTier: String, Codable { case unemployed, entry, skilled, retired; var isEmployed: Bool { self == .entry || self == .skilled } }
struct JobState: Codable, Equatable {
    var tier: JobTier = .entry
    var annualIncome: Int { tier == .skilled ? 600 : tier == .entry ? 350 : tier == .retired ? 240 : 0 }
    var livingCost: Int { tier == .skilled ? 420 : tier == .entry ? 300 : tier == .retired ? 300 : 220 }
}

extension CareerState {
    init(legacy job: JobState) {
        level = switch job.tier {
        case .unemployed: .unemployed
        case .entry: .entry
        case .skilled: .established
        case .retired: .retired
        }
        lastTransition = level == .retired ? .retired : .started
        occupation = CareerCatalog.defaultOccupation(for: track)
    }

    var legacyJob: JobState {
        let tier: JobTier = switch level {
        case .unemployed: .unemployed
        case .entry: .entry
        case .established, .senior: .skilled
        case .retired: .retired
        }
        return JobState(tier: tier)
    }
}

// MARK: - Phase 2: household finance and housing

enum HousingKind: String, Codable, CaseIterable { case renting, owning, delinquent }

struct HousingState: Codable, Equatable {
    var kind: HousingKind = .renting
    var homeValue = 0
    var mortgageBalance = 0
    var annualCost = 90
    var maintenanceReserve = 0
    var delinquentYears = 0
    var equity: Int { max(0, homeValue - mortgageBalance) }
}

struct AnnualLedger: Codable, Equatable {
    var income = 0
    var rentalIncome = 0
    var taxes = 0
    var rentalTaxes = 0
    var livingCosts = 0
    var debtInterest = 0
    var housingCosts = 0
    var propertyOperatingCosts = 0
    var retirementContribution = 0
    var net = 0
    var economy: EconomyAnnualDetail? = nil
}

extension AnnualLedger {
    enum CodingKeys: String, CodingKey {
        case income, rentalIncome, taxes, rentalTaxes, livingCosts, debtInterest
        case housingCosts, propertyOperatingCosts, retirementContribution, net, economy
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        income = try c.decodeIfPresent(Int.self, forKey: .income) ?? 0
        rentalIncome = try c.decodeIfPresent(Int.self, forKey: .rentalIncome) ?? 0
        taxes = try c.decodeIfPresent(Int.self, forKey: .taxes) ?? 0
        rentalTaxes = try c.decodeIfPresent(Int.self, forKey: .rentalTaxes) ?? 0
        livingCosts = try c.decodeIfPresent(Int.self, forKey: .livingCosts) ?? 0
        debtInterest = try c.decodeIfPresent(Int.self, forKey: .debtInterest) ?? 0
        housingCosts = try c.decodeIfPresent(Int.self, forKey: .housingCosts) ?? 0
        propertyOperatingCosts = try c.decodeIfPresent(Int.self, forKey: .propertyOperatingCosts) ?? housingCosts
        retirementContribution = try c.decodeIfPresent(Int.self, forKey: .retirementContribution) ?? 0
        net = try c.decodeIfPresent(Int.self, forKey: .net) ?? 0
        economy = try c.decodeIfPresent(EconomyAnnualDetail.self, forKey: .economy)
    }
}

struct FinanceState: Codable, Equatable {
    var studentDebt = 0
    var consumerDebt = 0
    var medicalDebt = 0
    var annualLedger = AnnualLedger()
    var retirementBalance = 0
    var retirementContributionPercent = 0
    var financialStress = 15
    var hardshipExtensionAge: Int? = nil
    var housing = HousingState()
    var economy = EconomyState()
    var totalDebt: Int { studentDebt + consumerDebt + medicalDebt }
    var netWorthExcludingCash: Int { retirementBalance - studentDebt - consumerDebt - medicalDebt }
    mutating func clamp() {
        studentDebt = max(0, studentDebt); consumerDebt = max(0, consumerDebt); medicalDebt = max(0, medicalDebt)
        retirementBalance = max(0, retirementBalance)
        retirementContributionPercent = min(15, max(0, retirementContributionPercent))
        financialStress = essentialBound(financialStress)
        housing.homeValue = max(0, housing.homeValue); housing.mortgageBalance = max(0, housing.mortgageBalance)
    }
}

// MARK: - Phase 3: partner and family lifecycle

enum RelationshipStage: String, Codable, CaseIterable { case dating, committed, married, separated, former }
enum FamilyIntention: String, Codable, CaseIterable, Identifiable {
    case childfree, openToChildren, buildingFamily
    var id: String { rawValue }
    var title: String {
        switch self { case .childfree: "Childfree"; case .openToChildren: "Open to children"; case .buildingFamily: "Building a family" }
    }
}
enum ChildTemperament: String, Codable, CaseIterable { case calm, intense, curious, social }
enum AdultChildOutcome: String, Codable { case independent, findingFooting, needsSupport }

struct ChildState: Codable, Equatable, Identifiable {
    var lineageIndex = 0
    var id: String { "\(lineageIndex)-\(name)" }
    var name: String
    var age = 0
    var temperament: ChildTemperament
    var bond = 55
    var dependent = true
    var livesAtHome = true
    var adultOutcome: AdultChildOutcome?
    /// Optional so saves from before grandchildren still decode.
    var grandchildren: [Grandchild]?
}

struct Grandchild: Codable, Equatable, Identifiable {
    var id: String { "\(bornAtPlayerAge)-\(name)" }
    var name: String
    var bornAtPlayerAge: Int
    var met = false
    var bond = 0
    func age(playerAge: Int) -> Int { max(0, playerAge - bornAtPlayerAge) }
}

enum StartingHouseholdKind: String, Codable, CaseIterable, Identifiable {
    case twoParents, singleParent, blendedFamily, relativeGuardian
    var id: String { rawValue }
    var title: String {
        switch self {
        case .twoParents: "Two parents"
        case .singleParent: "One parent"
        case .blendedFamily: "Blended family"
        case .relativeGuardian: "Relative guardian"
        }
    }
    var detail: String {
        switch self {
        case .twoParents: "Two parents raising you at home."
        case .singleParent: "One parent raising you; another may live elsewhere."
        case .blendedFamily: "A parent and stepparent raising you; siblings may be step or half siblings."
        case .relativeGuardian: "Raised by a relative rather than a resident parent."
        }
    }
}

enum StartingFamilyRelation: String, Codable {
    case mother, father, parent, guardian, stepParent, olderSibling, youngerSibling, sibling, twin, stepSibling, halfSibling
    var title: String {
        switch self {
        case .olderSibling: "Older sibling"
        case .youngerSibling: "Younger sibling"
        case .stepParent: "Stepparent"
        case .stepSibling: "Stepsibling"
        case .halfSibling: "Half sibling"
        default: rawValue.capitalized
        }
    }
}

/// Historical origin, not a second current family simulation. Age and residence
/// describe the opening year only; existing contact systems own ongoing bonds.
struct StartingFamilyMember: Codable, Equatable {
    let key: String
    let relation: StartingFamilyRelation
    let ageAtStart: Int
    let livedAtHome: Bool
}

struct FamilyContact: Codable, Equatable, Identifiable {
    enum Role: String, Codable { case parent, sibling, relative }
    var id: String { startingMember?.key ?? "\(role.rawValue)-\(name)" }
    var name: String
    var role: Role
    var startingMember: StartingFamilyMember?
    var appearance: CharacterAppearance?
    var relationshipTitle: String { startingMember?.relation.title ?? role.rawValue.capitalized }
    var bond = 45
    var lastResolvedAge: Int
    /// Family is not a second set of buttons. Contacts form opinions from the
    /// life the player is already living, with their own personality shaping
    /// what they notice and what they forgive.
    var personality: PersonalityProfile = .neutral
    var stance: FamilyContactStance = .neutral
    var lastJudgementAge: Int = 0
    var lastJudgementReason: String?
    /// Independent of passive appraisal. A contact can keep forming opinions
    /// every year without starving a rare, caused family moment.
    var lastSituationAge: Int = 0

    init(
        name: String,
        role: Role,
        bond: Int = 45,
        lastResolvedAge: Int,
        personality: PersonalityProfile = .neutral,
        stance: FamilyContactStance = .neutral,
        lastJudgementAge: Int = 0,
        lastJudgementReason: String? = nil,
        lastSituationAge: Int = 0,
        startingMember: StartingFamilyMember? = nil, appearance: CharacterAppearance? = nil
    ) {
        self.name = name
        self.role = role
        self.startingMember = startingMember
        self.appearance = appearance
        self.bond = bond
        self.lastResolvedAge = lastResolvedAge
        self.personality = personality
        self.stance = stance
        self.lastJudgementAge = lastJudgementAge
        self.lastJudgementReason = lastJudgementReason
        self.lastSituationAge = lastSituationAge
    }

    enum CodingKeys: String, CodingKey {
        case name, role, bond, lastResolvedAge, personality, stance, lastJudgementAge, lastJudgementReason, lastSituationAge, startingMember, appearance
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        role = try c.decode(Role.self, forKey: .role)
        startingMember = try c.decodeIfPresent(StartingFamilyMember.self, forKey: .startingMember)
        appearance = try c.decodeIfPresent(CharacterAppearance.self, forKey: .appearance)
        bond = try c.decodeIfPresent(Int.self, forKey: .bond) ?? 45
        lastResolvedAge = try c.decodeIfPresent(Int.self, forKey: .lastResolvedAge) ?? 0
        personality = try c.decodeIfPresent(PersonalityProfile.self, forKey: .personality) ?? .neutral
        stance = try c.decodeIfPresent(FamilyContactStance.self, forKey: .stance) ?? .neutral
        lastJudgementAge = try c.decodeIfPresent(Int.self, forKey: .lastJudgementAge) ?? 0
        lastJudgementReason = try c.decodeIfPresent(String.self, forKey: .lastJudgementReason)
        lastSituationAge = try c.decodeIfPresent(Int.self, forKey: .lastSituationAge) ?? 0
    }
}

enum FamilyContactStance: String, Codable, Equatable {
    case warm, neutral, strained, estranged
}

struct FamilyState: Codable, Equatable {
    var intention: FamilyIntention = .openToChildren
    var children: [ChildState] = []
    var contacts: [FamilyContact] = []
    var startingHousehold: StartingHouseholdKind?
    var startingMembers: [FamilyContact] { contacts.filter { $0.startingMember != nil } }
    var startingSiblingCount: Int { startingMembers.filter { $0.role == .sibling }.count }
    var startingSiblingSummary: String {
        "\(startingSiblingCount) sibling" + (startingSiblingCount == 1 ? "" : "s")
    }
    // Three adult contacts (including an outside parent) and up to six siblings.
    static let maximumContacts = 9
    var caregivingLoad = 0
    var dependentLoad: Int { children.filter(\.dependent).count }
    mutating func clamp() {
        caregivingLoad = essentialBound(caregivingLoad)
        for index in children.indices { children[index].bond = essentialBound(children[index].bond) }
        for index in contacts.indices {
            contacts[index].bond = essentialBound(contacts[index].bond)
            contacts[index].personality.clamp()
        }
        children = Array(children.prefix(6))
        if contacts.count > Self.maximumContacts { contacts = Array(contacts.prefix(Self.maximumContacts)) }
    }
}

// MARK: - Phase 4: canonical health

enum CareAccess: String, Codable { case limited, basic, reliable }
enum ConditionKind: String, Codable, CaseIterable {
    case depression, chronicPain, cardiovascularStrain, metabolicIllness, addiction

    var title: String {
        switch self {
        case .depression: "Depression"
        case .chronicPain: "Chronic pain"
        case .cardiovascularStrain: "Cardiovascular strain"
        case .metabolicIllness: "Metabolic illness"
        case .addiction: "Addiction"
        }
    }
}
enum ConditionStatus: String, Codable {
    case active, stable

    var title: String { rawValue.capitalized }
}

struct ChronicCondition: Codable, Equatable, Identifiable {
    var id: ConditionKind { kind }
    var kind: ConditionKind
    var severity: Int
    var management: Int
    var status: ConditionStatus = .active

    enum CodingKeys: String, CodingKey { case kind, severity, management, status }

    init(kind: ConditionKind, severity: Int, management: Int, status: ConditionStatus = .active) {
        self.kind = kind
        self.severity = severity
        self.management = management
        self.status = status
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(ConditionKind.self, forKey: .kind)
        severity = try c.decode(Int.self, forKey: .severity)
        management = try c.decode(Int.self, forKey: .management)
        status = try c.decodeIfPresent(ConditionStatus.self, forKey: .status) ?? .active
    }
}

struct HealthState: Codable, Equatable {
    var physicalWellbeing = 60
    var mentalWellbeing = 60
    var bodyLoad = 0
    var careAccess: CareAccess = .basic
    var addictionPressure = 0
    var conditions: [ChronicCondition] = []
    var overall: Int { essentialBound((physicalWellbeing + mentalWellbeing) / 2 - bodyLoad / 5) }
    mutating func clamp() {
        physicalWellbeing = essentialBound(physicalWellbeing); mentalWellbeing = essentialBound(mentalWellbeing)
        bodyLoad = essentialBound(bodyLoad); addictionPressure = essentialBound(addictionPressure)
        for index in conditions.indices {
            conditions[index].severity = essentialBound(conditions[index].severity)
            conditions[index].management = essentialBound(conditions[index].management)
        }
        conditions = Array(conditions.prefix(3))
    }
}

// MARK: - Phase 5: identity, continuity and legacy

enum StartingContext: String, Codable, CaseIterable, Identifiable {
    case supported, ordinary, precarious
    var id: String { rawValue }; var title: String { rawValue.capitalized }
}
enum CoreTrait: String, Codable, CaseIterable, Identifiable {
    case driven, empathetic, adaptable
    var id: String { rawValue }; var title: String { rawValue.capitalized }
}
enum LifeThreadKind: String, Codable { case layoff, debt, burnout, familyConflict, illness, legalTrouble, majorDecision }

enum ConsequenceDomain: String, Codable, CaseIterable {
    case education, career, finance, relationships, family, health, assets, legal, world, identity
}

enum ConsequenceMagnitude: String, Codable, CaseIterable {
    case minor, major, critical

    var defaultIntensity: Int {
        switch self {
        case .minor: 2
        case .major: 4
        case .critical: 6
        }
    }
}

enum ConsequenceResolution: String, Codable {
    case open, stabilizing, resolved, permanent
}

/// Typed hand-off between sovereign domains. The emitting system describes the
/// consequence; the receiving system decides how that pressure changes its own state.
struct DomainConsequence: Codable, Equatable, Identifiable {
    var id: String { "\(source.rawValue)-\(target.rawValue)-\(kind.rawValue)-\(openedAge)-\(headline)" }
    var source: ConsequenceDomain
    var target: ConsequenceDomain
    var kind: LifeThreadKind
    var magnitude: ConsequenceMagnitude
    var openedAge: Int
    var yearsRemaining: Int
    var headline: String
    var detail: String

    func asThread() -> LifeThread {
        LifeThread(
            kind: kind,
            headline: headline,
            intensity: magnitude.defaultIntensity,
            openedAge: openedAge,
            yearsRemaining: max(1, yearsRemaining),
            source: source,
            target: target,
            detail: detail
        )
    }
}

struct LifeThread: Codable, Equatable, Identifiable {
    var id: String { "\(kind.rawValue)-\(openedAge)-\(headline)" }
    var kind: LifeThreadKind
    var headline: String
    var intensity: Int
    var openedAge: Int
    var yearsRemaining: Int
    var source: ConsequenceDomain? = nil
    var target: ConsequenceDomain? = nil
    var detail = ""
    var resolution: ConsequenceResolution = .open
}

extension LifeThread {
    private enum CodingKeys: String, CodingKey {
        case kind, headline, intensity, openedAge, yearsRemaining, source, target, detail, resolution
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(LifeThreadKind.self, forKey: .kind)
        headline = try c.decode(String.self, forKey: .headline)
        intensity = try c.decode(Int.self, forKey: .intensity)
        openedAge = try c.decode(Int.self, forKey: .openedAge)
        yearsRemaining = try c.decode(Int.self, forKey: .yearsRemaining)
        source = try c.decodeIfPresent(ConsequenceDomain.self, forKey: .source)
        target = try c.decodeIfPresent(ConsequenceDomain.self, forKey: .target)
        detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
        resolution = try c.decodeIfPresent(ConsequenceResolution.self, forKey: .resolution) ?? .open
    }
}

struct LegacyEcho: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var endingAge: Int
    var headline: String
    var completedAt: Date
}

struct LegacyArchive: Codable, Equatable {
    var echoes: [LegacyEcho] = []
    mutating func add(_ echo: LegacyEcho) { echoes.insert(echo, at: 0); echoes = Array(echoes.prefix(3)) }
}

final class LegacyArchiveStore {
    private let url: URL?
    init(fileManager: FileManager = .default) {
        url = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("OneLife", isDirectory: true)
            .appendingPathComponent("legacy-v1.json")
    }
    func load() -> LegacyArchive {
        guard let url, let data = try? Data(contentsOf: url) else { return LegacyArchive() }
        return (try? JSONDecoder().decode(LegacyArchive.self, from: data)) ?? LegacyArchive()
    }
    func recordCompleted(_ state: LifeState) {
        guard state.isGameOver, state.endReason != nil, let url else { return }
        var archive = load()
        guard !archive.echoes.contains(where: { $0.name == state.character.displayName && $0.endingAge == state.character.age && $0.headline == state.lifeSummary }) else { return }
        archive.add(LegacyEcho(name: state.character.displayName, endingAge: state.character.age, headline: LifeReviewModel.build(from: state).legacyHeadline, completedAt: Date()))
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(archive).write(to: url, options: .atomic)
        } catch { /* Legacy is optional and never risks the active save. */ }
    }
}

// MARK: - Domain-owned action metadata

enum CareerActionEffect: String, Codable {
    case chooseOffice, chooseTrades, chooseCareService, chooseFreelance, search, pivot, promote, skill, boundaries
    case negotiateRaise, overtime, professionalNetwork, certification, careerLeave
    case changeEmployer, workplaceRelationship, flexibleSchedule, buildCareerPortfolio, requestReference, testJobMarket
    case specializeTechnical, specializeLeadership, specializeClientTrust, negotiateBenefits, usePaidLeave, mentorCoworker, prepareRetirement, retire
    case chooseOfficeAdministrator, chooseAccountant, chooseHumanResourcesSpecialist, chooseSalesRepresentative
    case chooseElectrician, choosePlumber, chooseMechanic, chooseConstructionWorker
    case chooseTeacher, chooseNurse, chooseCaregiver, chooseRestaurantManager
    case chooseDesigner, chooseDeveloper, chooseConsultant, chooseIndependentContractor, chooseActor, chooseEngineer
    case partTime, enterSpecial, enterPerformance, enterPolitics, enterDiamond, enterVideoGameHouse, enterElectronicsHouse, enterCarMaker, enterSportsTeam, enterProductionCompany, acquireDiamondCompany, delegateOneThing, takeSickDay, askPartnerForHelp
    case founderCloseMajorDeal, founderAggressiveExpansion, founderKeyHire, founderCultureReset, founderMediaSpotlight, founderPivotBusiness, founderRecoverCompany, founderExitCompany
    case launchPhoneProduct, launchComputerProduct, launchTabletProduct, launchConsoleProduct, launchWatchProduct, launchHeadsetProduct, launchAudioProduct
    case startMovieProject, startTVSeasonProject, startSongProject, startAlbumProject, startGameProject
    case releaseMovieProject, releaseTVSeasonProject, releaseSongProject, releaseAlbumProject, releaseGameProject
    case workPoliticalDistrict, holdCityBriefing, statewideMediaTour, switchPoliticalParty
    case pushPresidentialAgenda, reshuffleCabinet, addressNation, resignPoliticalOffice
    case presidentialBookAndSpeaking, launchPresidentialFoundation, writeTellAllMemoir, politicalConsulting, runForPresident, runForPresidentMedia, runForPresidentDonors
    case buryPoliticalStory, buildDarkMoneyChest, takeSyndicateBacking, tradePoliceCover
    case appointLoyalistAttorneyGeneral, resignAndPleaDeal
}
enum FinanceActionEffect: String, Codable {
    case budget, payDebt, retirement, buyHome, sellOrDownsize, previewWorkout
    case creditExtraWork, creditSideHustle, openWorkout, negotiateOnePayment
}
enum FamilyActionEffect: String, Codable { case commit, marry, separate, chooseChildfree, planFamily, parent, caregive, askFamilyQuietly, callChildWithoutAdvice, sendMoneyQuietly }
enum HealthActionEffect: String, Codable {
    case seekCare, therapy, manage, preventive, cutBack
    case buildHealthyRoutine, trainHard, skipSleepForWork, mentalHealthDay, bingeDrink
}
enum EducationActionEffect: String, Codable {
    case focusGrades, findYourPeople, commitActivity, helpAtHome
    case openCollegeOffers, openRecoveryOffers
}

enum AthleteActionEffect: String, Codable {
    case openSportPicker, extraPractice, filmStudy, strengthWork
    case playForCoach, protectBody, balanceSportsAndSchool
}

struct DomainActionEffects: Codable, Equatable {
    var education: EducationActionEffect? = nil
    var athlete: AthleteActionEffect? = nil
    var career: CareerActionEffect?
    var finance: FinanceActionEffect?
    var family: FamilyActionEffect?
    var health: HealthActionEffect?
}

struct DomainActionResolution: Equatable {
    var deltas = DeltaSummary()
    var headline: String?
    var detail: String?
    var politicalFindingSeverity: Int?
    var rejectionReason: String?
}

/// Sparse owner records, independent of workplace skill and salary.
struct ActivityExperienceRecord: Codable, Equatable {
    var skill = 0
    var activeYears = 0
    var lastAge: Int?
    mutating func practice(age: Int, gain: Int) {
        guard lastAge != age else { return }
        skill = min(100, max(0, skill) + max(0, gain))
        activeYears += 1
        lastAge = age
    }
    var level: String { skill >= 60 ? "Established" : skill >= 25 ? "Developing" : "Starting out" }
}

enum ActivityOpportunityKind: String, Codable, CaseIterable, Hashable {
    case music, sport, business
    var title: String {
        switch self {
        case .music: "Label development invitation"
        case .sport: "Amateur club tryout"
        case .business: "Business incubator invitation"
        }
    }
    var detail: String {
        switch self {
        case .music: "Accept to earn access to performance work. Signing on as a career is a separate choice."
        case .sport: "Attend a competitive amateur tryout. Selection is not guaranteed; your job stays intact."
        case .business: "Accept to open a founder pathway. Starting a company still requires $10,000 and a separate decision."
        }
    }
}
struct ActivityOpportunityOffer: Codable, Equatable, Identifiable {
    let kind: ActivityOpportunityKind
    let offeredAge: Int
    let expiresAge: Int
    var id: String { "\(kind.rawValue)-\(offeredAge)" }
}
struct ActivityOpportunityState: Codable, Equatable {
    var pending: ActivityOpportunityOffer?
    var lastCheckedAge: Int?
    var cooldownUntil: [String: Int] = [:]
    var missedChecks: [String: Int] = [:]
    var accepted: [String: Int] = [:]
    var redeemed: [String: Int] = [:]
}

/// Discovery owns offers only. Each hobby and the existing career owner
/// owns its progression; accepting an opening never changes employment.
enum ActivityOpportunitySystem {
    static func accessible(_ state: LifeState) -> Bool {
        !state.isGameOver && state.recovery == nil && !state.prison.isIncarcerated
            && state.pendingEvent == nil
    }
    static func hasAccess(_ kind: ActivityOpportunityKind, in state: LifeState) -> Bool {
        state.career.activityOpportunities?.accepted[kind.rawValue] != nil
            && state.career.activityOpportunities?.redeemed[kind.rawValue] == nil
    }
    static func redeem(_ kind: ActivityOpportunityKind, state: inout LifeState) {
        guard hasAccess(kind, in: state) else { return }
        state.career.activityOpportunities?.redeemed[kind.rawValue] = state.character.age
    }
    static func active(_ state: LifeState) -> Bool {
        if state.career.activityOpportunities?.pending != nil { return true }
        let age = state.character.age
        let accepted = state.career.activityOpportunities?.accepted ?? [:]
        return (accepted["music"] == nil && (state.career.musicHobby?.lastAge ?? 0) >= age - 2)
            || (accepted["sport"] == nil && (state.athlete.recreationalRecord?.lastAge ?? 0) >= age - 2)
            || (accepted["business"] == nil && (state.finance.economy.sideWork?.lastAge ?? 0) >= age - 2)
    }
    static func eligible(_ kind: ActivityOpportunityKind, in state: LifeState) -> Bool {
        guard state.character.age >= 18, accessible(state) else { return false }
        let age = state.character.age
        switch kind {
        case .music:
            guard state.career.careerClass == .normal || state.career.careerClass == .partTime,
                  let history = state.career.musicHobby else { return false }
            return history.activeYears >= 2 && history.skill >= 12 && (history.lastAge ?? 0) >= age - 2
        case .sport:
            guard let history = state.athlete.recreationalRecord else { return false }
            return history.activeYears >= 2 && history.skill >= 12 && (history.lastAge ?? 0) >= age - 2
        case .business:
            guard state.career.careerClass == .normal || state.career.careerClass == .partTime,
                  let history = state.finance.economy.sideWork else { return false }
            return history.yearsActive >= 2 && history.commitments >= 3 && (history.lastAge ?? 0) >= age - 2
        }
    }
    static func resolveYear(state: inout LifeState) -> YearlyDomainOutcome {
        var ledger = state.career.activityOpportunities ?? ActivityOpportunityState()
        let age = state.character.age
        guard ledger.lastCheckedAge != age else { return .init() }
        ledger.lastCheckedAge = age
        var bullets: [String] = []
        if let offer = ledger.pending, age >= offer.expiresAge {
            ledger.pending = nil
            ledger.cooldownUntil[offer.kind.rawValue] = age + 3
            bullets.append("An activity opportunity expired")
        }
        if ledger.pending == nil {
            let candidates = ActivityOpportunityKind.allCases.filter {
                eligible($0, in: state) && ledger.accepted[$0.rawValue] == nil
                    && age >= (ledger.cooldownUntil[$0.rawValue] ?? 0)
            }
            if !candidates.isEmpty {
                // Dedicated deterministic roll: unrelated career and event RNG remain unchanged.
                var random = SeededRandom(seed: state.runSeed ^ (UInt64(age) &* 0xD1B54A32D192ED03))
                let largestMisses = candidates.map { ledger.missedChecks[$0.rawValue, default: 0] }.max() ?? 0
                let priority = candidates.filter { ledger.missedChecks[$0.rawValue, default: 0] == largestMisses }
                let kind = priority[random.next(in: 0...(priority.count - 1))]
                let misses = ledger.missedChecks[kind.rawValue, default: 0]
                if misses >= 2 || random.next(in: 1...100) <= 45 {
                    ledger.pending = ActivityOpportunityOffer(kind: kind, offeredAge: age, expiresAge: age + 2)
                    ledger.missedChecks[kind.rawValue] = 0
                    bullets.append("New opportunity: \(kind.title)")
                } else {
                    ledger.missedChecks[kind.rawValue] = misses + 1
                }
            }
        }
        state.career.activityOpportunities = ledger
        return YearlyDomainOutcome(bullets: bullets)
    }

    static func decisionAvailability(id: String, accept: Bool, state: LifeState) -> Availability {
        guard accessible(state) else { return .locked("Finish the current moment first") }
        guard let offer = state.career.activityOpportunities?.pending, offer.id == id,
              state.character.age < offer.expiresAge else { return .locked("This offer is no longer open") }
        if accept {
            if offer.kind != .sport && state.career.careerClass != .normal && state.career.careerClass != .partTime {
                return .locked("Requires a normal or part-time career")
            }
            if offer.kind == .sport && state.health.physicalWellbeing < 35 {
                return .locked("Recover before attending the tryout")
            }
        }
        return .available
    }
    static func decide(id: String, accept: Bool, state: inout LifeState) -> DomainActionResolution? {
        guard decisionAvailability(id: id, accept: accept, state: state) == .available,
              var ledger = state.career.activityOpportunities, let offer = ledger.pending else { return nil }
        ledger.pending = nil
        let key = offer.kind.rawValue
        let age = state.character.age
        if !accept {
            ledger.cooldownUntil[key] = age + 3
            state.career.activityOpportunities = ledger
            return DomainActionResolution(headline: "You Passed On The Opportunity", detail: "Your current work and activity history remain intact.")
        }
        if offer.kind == .sport {
            var rng = SeededRandom(seed: state.runSeed ^ (UInt64(offer.offeredAge) &* 0xA24BAED4963EE407))
            let chance = min(85, 40 + (state.athlete.recreationalRecord?.skill ?? 0) / 2)
            if rng.next(in: 1...100) > chance {
                ledger.cooldownUntil[key] = age + 3
                state.career.activityOpportunities = ledger
                return DomainActionResolution(headline: "The Club Passed This Time", detail: "The tryout did not earn a place. Your sporting experience remains, and your occupation is unchanged.")
            }
        }
        ledger.accepted[key] = age
        state.career.activityOpportunities = ledger
        return DomainActionResolution(headline: "An Earned Door Opened", detail: offer.kind == .sport ? "You earned an amateur club place. Your occupation is unchanged." : "You accepted the invitation. Your occupation is unchanged; enter the new career only when you choose.")
    }
}

enum CareerOpportunitySystem {
    static func specialEligibilityIssue(in state: LifeState) -> String? {
        if ActivityOpportunitySystem.hasAccess(.business, in: state) {
            guard ActivityOpportunitySystem.accessible(state), state.character.age >= 18,
                  state.career.careerClass == .normal || state.career.careerClass == .partTime else { return "Requires an available normal or part-time career" }
            return state.cash >= 10_000 ? nil : "Entrepreneurship requires $10,000 in founder capital"
        }
        guard state.career.careerClass == .normal else { return "Requires a normal career foundation" }
        guard state.career.level == .established || state.career.level == .senior else { return "Requires an established career" }
        guard state.career.performance >= CareerPolicy.specialMinimumPerformance else { return "Requires performance \(CareerPolicy.specialMinimumPerformance)" }
        guard state.stats.rep >= CareerPolicy.specialMinimumReputation else { return "Requires reputation \(CareerPolicy.specialMinimumReputation)" }
        let provenWithoutTalent = state.career.performance >= CareerPolicy.specialProvenPerformance
            && state.stats.rep >= CareerPolicy.specialProvenReputation
        guard state.personality.talent != nil || provenWithoutTalent else { return "Requires a matching talent or an exceptional record" }
        guard state.cash >= 10_000 else { return "Entrepreneurship requires $10,000 in founder capital" }
        return nil
    }

    static func performanceEligibilityIssue(in state: LifeState) -> String? {
        if ActivityOpportunitySystem.hasAccess(.music, in: state) {
            return ActivityOpportunitySystem.accessible(state) && state.character.age >= 18
                && (state.career.careerClass == .normal || state.career.careerClass == .partTime)
                ? nil : "Requires an available normal or part-time career"
        }
        if let issue = rankedRecordIssue(in: state) { return issue }
        guard state.education.activity == .arts else { return "Requires an arts record" }
        return nil
    }

    private static func rankedRecordIssue(in state: LifeState) -> String? {
        guard state.career.careerClass == .normal else { return "Requires a normal career foundation" }
        guard state.career.level == .established || state.career.level == .senior else { return "Requires an established career" }
        guard state.career.performance >= CareerPolicy.specialMinimumPerformance else { return "Requires performance \(CareerPolicy.specialMinimumPerformance)" }
        guard state.stats.rep >= CareerPolicy.specialMinimumReputation else { return "Requires reputation \(CareerPolicy.specialMinimumReputation)" }
        return nil
    }

    static func diamondEligibilityIssue(in state: LifeState) -> String? {
        if state.career.careerClass == .diamond { return "You already run a diamond company" }
        if DiamondFounderSystem.preferredStart(in: state) != nil { return nil }
        return "Requires a lean runway or a special-career record"
    }

    static func diamondEligibilityIssue(in state: LifeState, sector: DiamondSector) -> String? {
        if state.career.careerClass == .diamond { return "You already run a diamond company" }
        if DiamondFounderSystem.terms(for: sector, in: state, acquired: false) != nil { return nil }
        switch sector.livedPath {
        case .athlete where !DiamondFounderSystem.livedPathMatches(.athlete, in: state):
            return "Requires an athlete career"
        case .performance where !DiamondFounderSystem.livedPathMatches(.performance, in: state):
            return "Requires a performance career"
        case .athlete:
            return "Requires a heavy runway or a proven athlete record"
        case .performance:
            return "Requires a moderate runway or a proven performance record"
        case nil:
            return "Requires a \(sector.costTier.title) runway or a special-career record"
        }
    }

    static func diamondAcquireIssue(in state: LifeState) -> String? {
        if state.career.careerClass == .diamond { return "You already run a diamond company" }
        if DiamondFounderSystem.preferredAcquisition(in: state) != nil { return nil }
        return "Acquire a company requires a heavier runway"
    }
}

enum RetirementRules {
    static let earliestAge = 60
    static let standardAge = 65
    static let latestClaimAge = 70
    static let readyAt = 60
    static let unreadyBelow = 40

    /// Claiming early costs 6% a year; waiting adds 5% a year up to 70.
    static func pension(claimAge: Int) -> Int {
        let age = min(latestClaimAge, max(earliestAge, claimAge))
        let percent = 100 + (age - standardAge) * (age < standardAge ? 6 : 5)
        return EconomyPolicy.pension * percent / 100
    }

    static func issue(in state: LifeState) -> String? {
        if state.character.age < earliestAge { return "Available at age \(earliestAge)" }
        if state.career.level == .retired { return "You are already retired" }
        if state.prison.isIncarcerated { return "You cannot retire while incarcerated" }
        if state.career.politics?.active == true { return "Leave political office first" }
        if state.career.careerClass == .diamond || FounderSystem.isActive(state.career.founder) {
            return "Exit your company first"
        }
        if !state.career.level.isEmployed && state.aggregates.yearsWorked == 0 { return "Requires a working history" }
        return nil
    }
}

enum CareerSystem {
    static func applyStoryAdjustment(_ adjustment: StoryCareerAdjustment, state: inout LifeState) {
        state.career.performance += adjustment.performance
        state.career.promotionProgress += adjustment.promotion
        state.career.workload += adjustment.workload
        state.career.burnout += adjustment.burnout
        state.career.workplace.flexibility += adjustment.flexibility
        state.career.mentorship += adjustment.mentorship
        state.career.retirementReadiness += adjustment.readiness
        state.career.workplace.clamp()
        state.career.clamp()
    }

    static func applyReaction(managerDelta: Int = 0, coworkerDelta: Int = 0, leverageDelta: Int = 0, state: inout LifeState) {
        state.career.workplace.managerRelationship += managerDelta
        state.career.workplace.coworkerStanding += coworkerDelta
        state.career.negotiationLeverage += leverageDelta
        state.career.workplace.clamp()
        state.career.clamp()
    }

    static func applySchoolTransition(_ transition: SchoolCareerTransition, state: inout LifeState) {
        if transition.beginsEntryWork, state.career.level == .unemployed {
            state.career.level = .entry
            state.career.lastTransition = .hired
        }
        state.career.performance += transition.performanceDelta
        state.career.security += transition.securityDelta
        state.career.clamp()
        state.flags.hasJob = state.career.level.isEmployed
    }

    static func resolve(
        _ effect: CareerActionEffect,
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil
    ) -> DomainActionResolution {
        var result = DomainActionResolution()
        switch effect {
        case .chooseOffice: choose(.office, state: &state, result: &result)
        case .chooseTrades: choose(.trades, state: &state, result: &result)
        case .chooseCareService: choose(.careService, state: &state, result: &result)
        case .chooseFreelance: choose(.freelance, state: &state, result: &result)
        case .chooseOfficeAdministrator: choose(.officeAdministrator, state: &state, result: &result)
        case .chooseAccountant: choose(.accountant, state: &state, result: &result)
        case .chooseHumanResourcesSpecialist: choose(.humanResourcesSpecialist, state: &state, result: &result)
        case .chooseSalesRepresentative: choose(.salesRepresentative, state: &state, result: &result)
        case .chooseElectrician: choose(.electrician, state: &state, result: &result)
        case .choosePlumber: choose(.plumber, state: &state, result: &result)
        case .chooseMechanic: choose(.mechanic, state: &state, result: &result)
        case .chooseConstructionWorker: choose(.constructionWorker, state: &state, result: &result)
        case .chooseTeacher: choose(.teacher, state: &state, result: &result)
        case .chooseNurse: choose(.nurse, state: &state, result: &result)
        case .chooseCaregiver: choose(.caregiver, state: &state, result: &result)
        case .chooseRestaurantManager: choose(.restaurantManager, state: &state, result: &result)
        case .chooseDesigner: choose(.designer, state: &state, result: &result)
        case .chooseActor: choose(.actor, state: &state, result: &result)
        case .chooseEngineer: choose(.engineer, state: &state, result: &result)
        case .chooseDeveloper: choose(.developer, state: &state, result: &result)
        case .chooseConsultant: choose(.consultant, state: &state, result: &result)
        case .chooseIndependentContractor: choose(.independentContractor, state: &state, result: &result)
        case .search:
            let policy = world ?? WorldSystem.modifiers(for: state.world)
            let search = jobSearch(state: state, world: policy)
            if state.randomStreams.career.next(in: 1...100) <= search.chance {
                state.career.level = .entry; state.career.security = 40; state.career.unemploymentDuration = 0; state.career.lastTransition = .hired
                state.career.occupation = search.role
                // A new hire starts a little below the job's usual security.
                if let job = state.career.occupationDefinition { state.career.security = job.startingSecurity - 10 }
                if search.governmentOffice { state.career.workplace.employer = .government }
                LifeThreadSystem.stabilize(kind: .layoff, source: .career, amount: 4, state: &state)
                result.headline = "Work Found A Foothold"
                if let city = policy.hiringMarket?.city, let role = search.role {
                    let workplace = search.governmentOffice ? " in government" : ""
                    result.detail = "You landed a \(role.rankTitle(for: .entry)) role\(workplace) in \(city.title)."
                } else {
                    result.detail = "You found ordinary work and a little room to build."
                }
            } else {
                state.career.security -= 2
                result.headline = "The Search Did Not Land"
                result.detail = search.demand == nil
                    ? "You did the work of looking. The market still closed the door this time."
                    : "Local demand helped, but the offer fell through. Your hiring chance was \(search.chance)%."
            }
        case .pivot:
            state.career.careerClass = .normal
            state.career.specialMomentum = 0
            state.career.legacyLeverage = 0
            state.career.track = .undecided
            state.career.occupation = nil
            state.career.level = .unemployed
            state.career.performance = 35
            state.career.unemploymentDuration = 0
            state.career.lastTransition = .pivoted
            // Cash is owned by the registry effect. Applying it here as well
            // charged the displayed transition cost twice.
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: 2, rep: -1), state: &state)
            result.headline = "You Left The Known Career Path"
            result.detail = "The old role is gone. Choose a direction, then convince a workplace to let you begin again."
        case .promote:
            let leadershipBonus = state.personality.talent == .publicLeadership ? 4 : 0
            state.career.performance += 12 + EducationSystem.credentialModifiers(for: state).promotionDelta + leadershipBonus
            state.career.burnout += 6
            state.career.promotionProgress += 18
            let requirements = state.career.occupation.map {
                CareerCatalog.promotionRequirements(for: $0, advancingFrom: state.career.level)
            } ?? CareerCatalog.promotionRequirements(for: .officeAdministrator, advancingFrom: state.career.level)
            let qualified = state.career.performance >= requirements.performance
                && state.career.skill >= requirements.skill
                && state.career.credentialProgress >= requirements.credentialProgress
            if qualified, state.career.level == .entry {
                state.career.level = .established
                state.career.promotionProgress = 0
                state.career.lastTransition = .promoted
                result.headline = "You Earned The Next Title"
                result.detail = "Your record, skill, and preparation carried you into \(state.career.rankTitle)."
            } else if qualified, state.career.level == .established {
                state.career.level = .senior
                state.career.promotionProgress = 0
                state.career.lastTransition = .promoted
                result.headline = "Your Career Moved Up A Tier"
                result.detail = "The next title came with more authority and less room to hide from the work."
            } else {
                result.headline = "The Promotion Is Still A Reach"
                result.detail = "You pushed the case forward, but the record still needs \(promotionGap(for: state.career, requirements: requirements))."
            }
        case .skill:
            state.career.performance += 8 + (state.personality.talent == .entrepreneurial ? 2 : 0)
            state.career.skill += 8
            state.career.promotionProgress += 12
            state.career.credentialProgress += state.education.credential ? 8 : 4
            state.career.security += 5
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(school: 3, cash: -2500), state: &state)
        case .negotiateRaise:
            state.career.negotiationLeverage += 18
            state.career.performance += 3
            state.career.burnout += 4
            result.headline = "You Put A Number On Your Work"
            result.detail = "The conversation did not guarantee a raise, but it made your leverage visible."
        case .overtime:
            let gross = EconomyPolicy.rate(EconomyCalculator.projectedPay(state), 500)
            FinanceSystem.creditExtra(ActionCadenceSystem.adjustedIncome(gross, for: .acceptOvertime, state: &state), state: &state)
            state.career.performance += 4
            state.career.promotionProgress += 8
            state.career.burnout += 10
            state.career.workload += 12
            result.headline = "You Bought Progress With Hours"
            result.detail = "The extra money arrived. So did the extra weight."
        case .professionalNetwork:
            state.career.negotiationLeverage += 12
            state.career.security += 2
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(cash: -500, play: -1, rep: 2), state: &state)
            result.headline = "Your Name Entered More Rooms"
            result.detail = "A professional connection is not a promotion, but it can keep the next door from being invisible."
        case .certification:
            state.career.skill += 10
            state.career.credentialProgress += 20
            state.career.promotionProgress += 10
            state.career.burnout += 2
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(school: 2, cash: -2500), state: &state)
            result.headline = "You Bought A Better Credential"
            result.detail = "The certificate cost time and money. It also made the next title more plausible."
        case .careerLeave:
            state.career.burnout -= 20
            state.career.workload -= 30
            state.career.performance -= 5
            state.career.security -= 4
            LifeThreadSystem.stabilize(kind: .burnout, source: .career, amount: 3, state: &state)
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: 3), state: &state)
            result.headline = "You Stepped Away Before Breaking"
            result.detail = "The leave slowed the climb, but it gave your body and the rest of your life some room back."
        case .changeEmployer:
            let employer = nextEmployer(after: state.career.workplace.employer)
            state.career.workplace = workplace(for: employer, track: state.career.track)
            state.career.workplace.yearsAtEmployer = 0
            state.career.workload -= 10
            state.career.burnout -= 5
            state.career.security = min(state.career.security, state.career.workplace.stability)
            state.career.negotiationLeverage = max(0, state.career.negotiationLeverage - 8)
            result.headline = "You Changed Who Signed The Paychecks"
            result.detail = "The occupation stayed the same. The manager, culture, and risks around it did not."
        case .workplaceRelationship:
            state.career.workplace.managerRelationship += 15
            state.career.workplace.coworkerStanding += 8
            state.career.negotiationLeverage += 4
            state.career.burnout += 2
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: -1, rep: 1), state: &state)
            result.headline = "You Became Easier To Back"
            result.detail = "A better working relationship does not remove pressure, but it changes who carries it with you."
        case .flexibleSchedule:
            state.career.workplace.flexibility += 20
            state.career.workload -= 10
            state.career.performance -= 2
            state.career.security -= 1
            result.headline = "You Negotiated A Little More Air"
            result.detail = "The schedule opened up. The trade was a little less visibility and a little less momentum."
        case .specializeTechnical:
            state.career.focus = .technicalDepth
            state.career.focusProgress += 20
            state.career.skill += 8
            state.career.performance += 2
            result.headline = "You Chose To Go Deeper"
            result.detail = "You became harder to replace by becoming more specific."
        case .specializeLeadership:
            state.career.focus = .peopleLeadership
            state.career.focusProgress += 20
            state.career.workplace.managerRelationship += 5
            state.career.mentorship += 8
            state.career.performance += 2
            state.career.workload += 4
            result.headline = "You Chose To Carry More People"
            result.detail = "Leadership widened your influence and your responsibility at the same time."
        case .specializeClientTrust:
            state.career.focus = .clientTrust
            state.career.focusProgress += 20
            state.career.careerReputation += 8
            state.career.negotiationLeverage += 5
            state.career.workload += 2
            result.headline = "You Made Trust The Product"
            result.detail = "Your name started doing some of the work before you arrived."
        case .negotiateBenefits:
            state.career.benefits += 15
            state.career.paidLeaveDays += 5
            state.career.negotiationLeverage -= 3
            result.headline = "You Negotiated The Rest Of The Offer"
            result.detail = "Compensation is more than salary. The safer terms still had a cost."
        case .usePaidLeave:
            guard state.career.paidLeaveDays >= 5 else { break }
            state.career.paidLeaveDays -= 5
            state.career.burnout -= 12
            state.career.workload -= 12
            state.career.performance -= 1
            result.headline = "You Used The Time You Earned"
            result.detail = "The job kept moving. You returned with more of yourself available."
        case .mentorCoworker:
            state.career.mentorship += 15
            state.career.careerReputation += 5
            state.career.referenceStrength += 4
            state.career.workload += 3
            result.headline = "You Left Someone Better Equipped"
            result.detail = "The work mattered beyond your own title, even if it added to your week."
        case .retire:
            guard RetirementRules.issue(in: state) == nil else { break }
            let claimAge = state.career.pensionClaimAge ?? state.character.age
            let readiness = state.career.retirementReadiness
            state.career.pensionClaimAge = claimAge
            state.career.level = .retired
            state.career.lastTransition = .retired
            state.career.workload = 0
            state.career.burnout = max(0, state.career.burnout - 30)
            state.flags.hasJob = false
            let pension = MoneyText.exact(RetirementRules.pension(claimAge: claimAge))
            result.headline = "You Retired From The Daily Grind"
            if readiness >= RetirementRules.readyAt {
                result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: 4), state: &state)
                result.detail = "You had a plan for the empty calendar. Your pension is \(pension) a year."
            } else if readiness < RetirementRules.unreadyBelow {
                result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: -6, health: -2), state: &state)
                result.detail = "The days arrived with no shape to them. Your pension is \(pension) a year."
            } else {
                result.detail = "The badge comes off. Your pension is \(pension) a year."
            }
        case .prepareRetirement:
            state.career.retirementReadiness += 20
            state.career.workload -= 10
            state.career.performance -= 3
            state.career.security += 2
            result.headline = "You Started Making An Exit Plan"
            result.detail = "Retirement became a transition to prepare for, not a cliff to fall off."
        case .buildCareerPortfolio:
            state.career.careerReputation += 12
            state.career.skill += 4
            state.career.performance += 2
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(cash: -250, play: -1, rep: 2), state: &state)
            result.headline = "Your Work Became Portable"
            result.detail = "You documented what you can do. A career is safer when its proof can leave the building with you."
        case .requestReference:
            state.career.referenceStrength += 18
            state.career.careerReputation += 4
            state.career.workplace.managerRelationship -= 1
            result.headline = "You Asked Someone To Vouch"
            result.detail = "A reference turns private effort into a claim another person is willing to make out loud."
        case .testJobMarket:
            state.career.negotiationLeverage += 10
            state.career.careerReputation += 6
            state.career.security += 4
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: -1), state: &state)
            result.headline = "You Checked What Else Was Out There"
            result.detail = "You did not have to leave. Knowing your options changed how trapped the current job felt."
        case .boundaries:
            state.career.burnout -= 14
            state.career.workload -= 15
            state.career.performance -= 3
            LifeThreadSystem.stabilize(kind: .burnout, source: .career, amount: 2, state: &state)
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: 4), state: &state)
        case .delegateOneThing:
            state.career.workload -= 14
            state.career.burnout -= 5
            state.career.performance -= 2
            result.headline = "You Let Someone Else Carry One Task"
            result.detail = "The work kept moving, but your capacity no longer had to cover every part of it."
        case .takeSickDay:
            guard state.career.paidLeaveDays >= 1 else { break }
            state.career.paidLeaveDays -= 1
            state.career.workload -= 10
            state.career.burnout -= 12
            state.career.performance -= 2
            LifeThreadSystem.stabilize(kind: .burnout, source: .career, amount: 2, state: &state)
            result.headline = "You Took The Day Your Body Needed"
            result.detail = "One paid day came off the balance. Your body got a chance to catch up."
        case .askPartnerForHelp:
            state.career.workload -= 8
            state.career.burnout -= 3
            result.headline = "You Shared The Load"
            result.detail = "Your partner took one practical task off your week."
        case .founderCloseMajorDeal: result = FounderSystem.perform(.closeMajorDeal, state: &state)
        case .founderAggressiveExpansion: result = FounderSystem.perform(.aggressiveExpansion, state: &state)
        case .founderKeyHire: result = FounderSystem.perform(.keyHire, state: &state)
        case .founderCultureReset: result = FounderSystem.perform(.cultureReset, state: &state)
        case .founderMediaSpotlight: result = FounderSystem.perform(.mediaSpotlight, state: &state)
        case .founderPivotBusiness: result = FounderSystem.perform(.pivotBusiness, state: &state)
        case .founderRecoverCompany: result = FounderSystem.recover(&state)
        case .founderExitCompany: result = FounderSystem.exit(&state)
        case .launchPhoneProduct: result = ConsumerElectronicsSystem.launch(.phone, state: &state)
        case .launchComputerProduct: result = ConsumerElectronicsSystem.launch(.computer, state: &state)
        case .launchTabletProduct: result = ConsumerElectronicsSystem.launch(.tablet, state: &state)
        case .launchConsoleProduct: result = ConsumerElectronicsSystem.launch(.console, state: &state)
        case .launchWatchProduct: result = ConsumerElectronicsSystem.launch(.watch, state: &state)
        case .launchHeadsetProduct: result = ConsumerElectronicsSystem.launch(.headset, state: &state)
        case .launchAudioProduct: result = ConsumerElectronicsSystem.launch(.audio, state: &state)
        case .startMovieProject: result = CreativeProjectSystem.start(.movie, state: &state)
        case .startTVSeasonProject: result = CreativeProjectSystem.start(.tvSeason, state: &state)
        case .startSongProject: result = CreativeProjectSystem.start(.song, state: &state)
        case .startAlbumProject: result = CreativeProjectSystem.start(.album, state: &state)
        case .startGameProject: result = CreativeProjectSystem.start(.game, state: &state)
        case .releaseMovieProject: result = CreativeProjectSystem.release(.movie, state: &state)
        case .releaseTVSeasonProject: result = CreativeProjectSystem.release(.tvSeason, state: &state)
        case .releaseSongProject: result = CreativeProjectSystem.release(.song, state: &state)
        case .releaseAlbumProject: result = CreativeProjectSystem.release(.album, state: &state)
        case .releaseGameProject: result = CreativeProjectSystem.release(.game, state: &state)
        case .partTime:
            state.career.careerClass = .partTime
            state.career.specialCareerID = nil
            state.career.diamondCareerID = nil
            state.career.level = .entry
            state.career.performance = max(35, state.career.performance - 8)
            state.career.security = 42
            state.career.burnout -= 10
            state.career.lastTransition = .pivoted
            result.headline = "You Chose A Smaller Workweek"
            result.detail = "The pay narrowed with the hours. The rest of your life gained room."
        case .enterSpecial:
            guard CareerOpportunitySystem.specialEligibilityIssue(in: state) == nil else { break }
            if ActivityOpportunitySystem.hasAccess(.business, in: state) {
                ActivityOpportunitySystem.redeem(.business, state: &state)
                if !state.career.level.isEmployed { state.career.level = .entry }
            }
            state.career.careerClass = .special
            state.career.specialCareerID = .entrepreneurship
            _ = FinanceSystem.transact(.init(amount: -10_000, purpose: .optionalPurchase), state: &state)
            state.career.venture = VentureState(seed: state.runSeed ^ UInt64(state.character.age))
            state.career.founder = .seeded(venture: state.career.venture)
            state.career.diamondCareerID = nil
            state.career.specialMomentum = 15
            state.career.security = min(state.career.security, 40)
            state.career.burnout += 8
            result.headline = "Your Career Became The Arena"
            result.detail = "Talent and record earned entry. Results still decide whether the opening lasts."
        case .enterPerformance:
            guard CareerOpportunitySystem.performanceEligibilityIssue(in: state) == nil else { break }
            if ActivityOpportunitySystem.hasAccess(.music, in: state) {
                ActivityOpportunitySystem.redeem(.music, state: &state)
                if !state.career.level.isEmployed { state.career.level = .entry }
            }
            beginLivedSpecial(.performance, state: &state)
            result.headline = "The Work Moved Onstage"
            result.detail = "The arts record opened a performance career. A studio still has to be earned."
        case .enterPolitics:
            result = PoliticsSystem.enter(state: &state)
        case .workPoliticalDistrict: result = PoliticsSystem.performOfficeAction(.workDistrict, state: &state)
        case .holdCityBriefing: result = PoliticsSystem.performOfficeAction(.cityHallBriefing, state: &state)
        case .statewideMediaTour: result = PoliticsSystem.performOfficeAction(.statewideTour, state: &state)
        case .switchPoliticalParty: result = PoliticsSystem.switchPoliticalParty(state: &state)
        case .pushPresidentialAgenda: result = PoliticsSystem.pushPresidentialAgenda(state: &state)
        case .reshuffleCabinet: result = PoliticsSystem.reshuffleCabinet(state: &state)
        case .addressNation: result = PoliticsSystem.addressNation(state: &state)
        case .resignPoliticalOffice: result = PoliticsSystem.resignPoliticalOffice(state: &state)
        case .presidentialBookAndSpeaking: result = PoliticsSystem.presidentialBookAndSpeaking(state: &state)
        case .launchPresidentialFoundation: result = PoliticsSystem.launchPresidentialFoundation(state: &state)
        case .writeTellAllMemoir: result = PoliticsSystem.writeTellAllMemoir(state: &state)
        case .politicalConsulting: result = PoliticsSystem.politicalConsulting(state: &state)
        case .runForPresident: result = PoliticsSystem.runForPresident(state: &state)
        case .runForPresidentMedia: result = PoliticsSystem.runForPresident(.presidentialMedia, state: &state)
        case .runForPresidentDonors: result = PoliticsSystem.runForPresident(.presidentialDonors, state: &state)
        case .buryPoliticalStory: result = PoliticsSystem.buryPoliticalStory(state: &state)
        case .buildDarkMoneyChest: result = PoliticsSystem.buildDarkMoneyChest(state: &state)
        case .takeSyndicateBacking: result = PoliticsSystem.takeSyndicateBacking(state: &state)
        case .tradePoliceCover: result = PoliticsSystem.tradePoliceCover(state: &state)
        case .appointLoyalistAttorneyGeneral: result = PoliticsSystem.appointLoyalistAttorneyGeneral(state: &state)
        case .resignAndPleaDeal: result = PoliticsSystem.resignAndPleaDeal(state: &state)
        case .enterDiamond:
            guard let sector = DiamondFounderSystem.preferredStart(in: state),
                  let terms = DiamondFounderSystem.terms(for: sector, in: state, acquired: false) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
            state.career.founder = .seeded(stage: .seed, companyCash: max(10_000, terms.stake))
        case .enterSportsTeam:
            guard let terms = DiamondFounderSystem.terms(for: .teamOwnership, in: state, acquired: false) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
            state.career.founder = .seeded(stage: .seed, companyCash: max(10_000, terms.stake))
        case .enterProductionCompany:
            guard let terms = DiamondFounderSystem.terms(for: .productionCompany, in: state, acquired: false) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
            state.career.founder = .seeded(stage: .seed, companyCash: max(10_000, terms.stake))
        case .enterVideoGameHouse:
            guard let terms = DiamondFounderSystem.terms(for: .videoGames, in: state, acquired: false) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
            state.career.founder = .seeded(stage: .seed, companyCash: max(10_000, terms.stake))
        case .enterElectronicsHouse:
            guard let terms = DiamondFounderSystem.terms(for: .consumerElectronics, in: state, acquired: false) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
            state.career.founder = .seeded(stage: .seed, companyCash: max(10_000, terms.stake))
        case .enterCarMaker:
            guard let terms = DiamondFounderSystem.terms(for: .carManufacturing, in: state, acquired: false) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
            state.career.founder = .seeded(stage: .seed, companyCash: max(10_000, terms.stake))
        case .acquireDiamondCompany:
            guard let sector = DiamondFounderSystem.preferredAcquisition(in: state),
                  let terms = DiamondFounderSystem.terms(for: sector, in: state, acquired: true) else { break }
            result = DiamondFounderSystem.apply(terms, state: &state)
        }
        state.career.clamp()
        state.flags.hasJob = state.career.level.isEmployed
        return result
    }

    private static func beginLivedSpecial(_ id: SpecialCareerID, state: inout LifeState) {
        state.career.careerClass = .special
        state.career.specialCareerID = id
        state.career.diamondCareerID = nil
        state.career.specialMomentum = 15
        state.career.security = min(state.career.security, 40)
        state.career.burnout += 8
    }

    struct JobSearch {
        let role: CareerOccupation?
        let demand: RegionalJobMarket.Demand?
        let chance: Int
        let improvement: Int
        let governmentOffice: Bool

        var summary: String {
            let title = governmentOffice ? "Government administration" : role?.title ?? "Work"
            let lift = improvement > 0 ? " (+\(improvement) points from local demand)" : ""
            return "\(title) · \(chance)% hiring chance\(lift)"
        }
    }

    static func jobSearch(state: LifeState, world: WorldModifierSnapshot) -> JobSearch {
        let track = state.career.track
        let market = world.hiringMarket
        let jobs = market?.jobs
        let role = state.career.occupation ?? jobs?.preferredRole(for: track) ?? CareerCatalog.defaultOccupation(for: track)
        let demand = role.flatMap { jobs?.demand(for: $0) }
        let school = EducationSystem.legacyModifiers(for: state)
        let credential = EducationSystem.credentialModifiers(for: state)
        let educationPressure = YearContext(state: state, world: world).pressure(on: .career, from: .education)
        let base = 65 + state.career.performance / 10 + world.hiringModifier
            + school.jobSearchChanceDelta + school.opportunityAccess + credential.jobSearchDelta(for: track)
            + TalentSystem.careerChanceBonus(state: state) - min(8, educationPressure)
        let adjustment = demand.map { $0.hiringPoints - (market?.generalPoints ?? 0) } ?? 0
        let chance = min(90, max(20, base + adjustment))
        return JobSearch(role: role, demand: demand, chance: chance,
                         improvement: chance - min(90, max(20, base)),
                         governmentOffice: market?.city == .washington && role == .officeAdministrator)
    }

    static func jobSearchChance(state: LifeState, world: WorldModifierSnapshot) -> Int {
        jobSearch(state: state, world: world).chance
    }

    static func layoffRisk(for career: CareerState, world: WorldModifierSnapshot) -> Int {
        let base = max(0, 6 - career.security / 20) + max(0, 5 - career.workplace.stability / 20)
            + (career.track == .freelance ? 4 : 0)
        let risk = min(35, max(0, Int((Double(base) * world.layoffRiskMultiplier).rounded())))
        guard career.careerClass == .normal || career.careerClass == .partTime,
              let role = career.occupation, let demand = world.hiringMarket?.jobs?.demand(for: role)
        else { return risk }
        return min(risk, max(1, risk - demand.layoffRelief))
    }

    static func specialOpportunityChance(for career: CareerState, world: WorldModifierSnapshot) -> Int {
        let base = max(25, career.performance)
        guard let path = career.specialCareerID, world.hiringMarket?.jobs?.special == path else { return base }
        return min(100, base + 10)
    }

    static func resolveYear(
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil
    ) -> SystemYearDeltas {
        var result = SystemYearDeltas()
        let policy = world ?? WorldSystem.modifiers(for: state.world)
        let legalPressure = YearContext(state: state, world: policy).pressure(on: .career, from: .legal)
        let illnessPressure = YearContext(state: state, world: policy).pressure(on: .career, from: .health)
        let familyPressure = YearContext(state: state, world: policy).pressure(on: .career, from: .family)
        if state.career.level.isEmployed {
            state.career.tenure += 1; state.career.performance -= 2
            state.career.skill += state.career.performance >= 55 ? 2 : 1
            state.career.promotionProgress += max(1, state.career.performance / 12)
            state.career.workplace.yearsAtEmployer += 1
            state.career.workplace.managerRelationship -= state.career.workplace.culture == .political ? 1 : 0
            state.career.workplace.coworkerStanding += state.career.workplace.culture == .supportive ? 1 : 0
            state.career.careerReputation += state.career.workplace.coworkerStanding >= 70 ? 1 : 0
            state.career.focusProgress += state.career.focus == nil ? 0 : 4
            state.career.paidLeaveDays = min(40, state.career.paidLeaveDays + 2)
            state.career.retirementReadiness += state.character.age >= 50 ? 2 : 0
            state.career.workload += max(1, 4 - state.career.workplace.flexibility / 25)
            state.career.security += (state.career.workplace.stability - 50) / 20
            if legalPressure > 0 {
                state.career.security -= min(6, legalPressure)
                result.notes.append("Your legal record narrowed your footing at work.")
            }
            if illnessPressure > 0 {
                state.career.performance -= min(4, max(1, illnessPressure / 2))
                result.notes.append("Illness reduced the capacity available for work.")
            }
            if familyPressure > 0 {
                state.career.performance -= min(3, max(1, familyPressure / 2))
                result.notes.append("Care responsibilities narrowed your work margin.")
            }
            state.aggregates.yearsWorked += 1
            state.career.security += policy.securityDrift
            // Working on past the usual retirement age is allowed and costs something.
            if state.character.age >= RetirementRules.standardAge, state.career.politics?.active != true {
                if state.character.age == RetirementRules.standardAge {
                    result.bullets.append("You can keep working or retire when you're ready")
                }
                if state.career.careerClass != .partTime {
                    state.career.burnout += 3
                    result.deltas.health -= 1
                }
            }
            switch state.career.careerClass {
            case .normal:
                break
            case .partTime:
                state.career.performance -= 1
                result.bullets.append("Part-time work left room outside the job")
            case .special:
                if state.career.lawEnforcement != nil || state.career.politics?.active == true { break }
                let chance = specialOpportunityChance(for: state.career, world: policy)
                let landed = state.randomStreams.career.next(in: 1...100) <= chance
                state.career.specialMomentum += landed ? 8 : -6
                state.career.security += landed ? 1 : -4
                result.deltas.rep += landed ? 2 : -1
                if landed, let city = policy.hiringMarket?.city, let path = state.career.specialCareerID,
                   city.jobMarket?.special == path {
                    result.bullets.append(path == .performance
                        ? "You booked a show in \(city.title)"
                        : "You landed a startup opportunity in \(city.title)")
                } else {
                    result.bullets.append(landed ? "Special career momentum grew" : "Special career momentum slipped")
                }
            case .diamond:
                if state.career.politics != nil { break }
                if state.career.diamondSector != nil, state.career.diamondYears == 0 {
                    let roll = state.randomStreams.career.next(in: 1...100)
                    let year = DiamondFounderSystem.resolveFirstYear(state: &state, roll: roll)
                    result.bullets.append(year.bullet)
                    if let note = year.note { result.notes.append(note) }
                } else if state.career.founder?.active == true {
                    state.career.diamondYears += 1
                } else {
                    let held = state.randomStreams.career.next(in: 1...100) <= max(20, state.career.performance - state.career.burnout / 4)
                    state.career.legacyLeverage += held ? 7 : -9
                    state.career.security += held ? 1 : -7
                    result.deltas.rep += held ? 3 : -4
                    result.bullets.append(held ? "The institution gained leverage" : "The institution absorbed a public setback")
                    if state.career.diamondSector != nil { state.career.diamondYears += 1 }
                }
            }
            if state.career.politics?.active != true {
                let job = state.career.occupationDefinition
                let physical = job?.physicalPressure ?? (state.career.track == .trades ? 5 : 0)
                result.deltas.health -= physical >= 5 ? 2 : (physical >= 3 ? 1 : 0)
                if (job?.socialPressure ?? 0) >= 5 { result.deltas.play -= 1 }
                if state.career.track == .careService { result.deltas.love += 1; result.deltas.rep += 1 }
                if state.career.track == .freelance { state.career.security -= 4 }
            }
            if state.career.burnout >= 75 {
                result.consequences.append(contentsOf: [
                    DomainConsequence(
                        source: .career, target: .health, kind: .burnout, magnitude: .major,
                        openedAge: state.character.age, yearsRemaining: 3,
                        headline: "Work is consuming your recovery",
                        detail: "Sustained burnout is wearing down your health until work changes or you protect some margin."
                    ),
                    DomainConsequence(
                        source: .career, target: .relationships, kind: .burnout, magnitude: .minor,
                        openedAge: state.character.age, yearsRemaining: 3,
                        headline: "Work keeps arriving home",
                        detail: "The hours and exhaustion are reducing what remains for the people closest to you."
                    )
                ])
                result.notes.append("Burnout followed you home.")
            }
            if state.lifeStage == .pressure, state.career.level != .entry, state.character.age % 7 == 0 {
                result.bullets.append("Career plateau pressure")
                result.deltas.play -= 1
                result.deltas.rep += state.stats.rep >= 70 ? 0 : 1
            }
            let layoffRisk = layoffRisk(for: state.career, world: policy)
            if state.career.lawEnforcement == nil, state.career.politics?.active != true, state.character.age >= 30, state.career.tenure >= 3, state.randomStreams.career.next(in: 1...100) <= layoffRisk {
                state.career.level = .unemployed; state.career.lastTransition = .laidOff; state.career.unemploymentDuration = 1
                result.consequences.append(DomainConsequence(
                    source: .career, target: .finance, kind: .layoff, magnitude: .major,
                    openedAge: state.character.age, yearsRemaining: 3,
                    headline: "The layoff still shapes your choices",
                    detail: "Lost income raises household pressure until work or savings restore your footing."
                ))
                result.bullets.append("Laid off"); result.deltas.love -= 2; result.deltas.rep -= 2
                result.milestoneHeadline = "The Job Let You Go"
                result.milestoneDetail = "A quiet meeting. A thinner account. The market did not ask how hard you tried."
            }
        } else if state.career.level == .unemployed { state.career.unemploymentDuration += 1 }
        let situation = CareerSituationSystem.resolveYear(state: &state)
        result.bullets += situation.bullets
        result.consequences += situation.consequences
        if let headline = situation.milestoneHeadline {
            result.milestoneHeadline = headline
            result.milestoneDetail = situation.milestoneDetail
        }
        let crime = CrimeSystem.resolveYear(state: &state)
        result.deltas = result.deltas + crime.deltas
        result.bullets += crime.bullets
        result.notes += crime.notes
        result.consequences += crime.consequences
        if state.career.lawEnforcement != nil {
            let eligible = state.career.lawEnforcement.map { LawEnforcementSystem.promotionEligible($0) } ?? false
            let roll = eligible ? state.randomStreams.career.next(in: 1...100) : 0
            let police = LawEnforcementSystem.resolveYear(career: &state.career, drugPressure: &state.world.drugPressure, roll: roll, age: state.character.age)
            result.bullets += police.bullets
            result.notes += police.notes
            result.consequences += police.consequences
        }
        state.career.clamp(); return result
    }

    private static func choose(_ track: CareerTrack, state: inout LifeState, result: inout DomainActionResolution) {
        if state.legal.isFelon && (track == .office || track == .careService) {
            result.headline = "The Record Closed That Door"
            result.detail = "A felony conviction blocks this high-trust career category. Other work remains available."
            return
        }
        let needsJobSearch = state.career.level == .unemployed
        state.career.careerClass = .normal
        state.career.track = track
        state.career.occupation = nil
        state.career.workplace = WorkplaceState.starting(for: track)
        state.career.security = track == .trades ? 68 : (track == .freelance ? 28 : 50)
        if needsJobSearch {
            result.headline = "\(track.title) Became The Next Direction"
            result.detail = "The direction is real. A job still has to say yes."
        } else {
            state.career.lastTransition = .hired
            result.headline = "You Chose \(track.title) Work"
            result.detail = "The path gives you a direction, not a guarantee."
        }
    }

    private static func choose(
        _ occupation: CareerOccupation,
        state: inout LifeState,
        result: inout DomainActionResolution
    ) {
        guard state.career.track == occupation.track else { return }
        state.career.careerClass = .normal
        state.career.occupation = occupation
        state.career.workplace = WorkplaceState.starting(for: occupation.track)
        state.career.security = CareerCatalog.definition(for: occupation).startingSecurity
        if state.education.credential {
            state.career.credentialProgress = max(state.career.credentialProgress, 35)
        }
        result.headline = "You Chose \(occupation.title)"
        result.detail = "The broad direction became a real occupation. The work still has to prove itself over time."
    }

    private static func promotionGap(for career: CareerState, requirements: CareerPromotionRequirements) -> String {
        var gaps: [String] = []
        if career.performance < requirements.performance { gaps.append("performance") }
        if career.skill < requirements.skill { gaps.append("skill") }
        if career.credentialProgress < requirements.credentialProgress { gaps.append("credentials") }
        return gaps.isEmpty ? "time" : gaps.joined(separator: ", ")
    }

    private static func nextEmployer(after current: EmployerType) -> EmployerType {
        let choices = EmployerType.allCases
        guard let index = choices.firstIndex(of: current) else { return choices[0] }
        return choices[(index + 1) % choices.count]
    }

    private static func workplace(for employer: EmployerType, track: CareerTrack) -> WorkplaceState {
        let culture: WorkplaceCulture = switch employer {
        case .smallBusiness: .demanding
        case .corporation: .political
        case .government: .transactional
        case .hospital: .demanding
        case .school: .missionDriven
        case .nonprofit: .missionDriven
        case .unionWorkplace: .supportive
        case .selfEmployed: .unstable
        }
        let stability: Int = switch employer {
        case .smallBusiness: 48
        case .corporation: 52
        case .government: 72
        case .hospital: 62
        case .school: 65
        case .nonprofit: 44
        case .unionWorkplace: 74
        case .selfEmployed: 30
        }
        let flexibility: Int = employer == .selfEmployed ? 80 : (track == .freelance ? 55 : 25)
        return WorkplaceState(employer: employer, culture: culture, flexibility: flexibility, stability: stability)
    }
}

enum HouseholdFinanceSystem {
    static func resolve(_ effect: FinanceActionEffect, state: inout LifeState) -> DomainActionResolution {
        var result = DomainActionResolution()
        switch effect {
        case .previewWorkout, .openWorkout: break
        case .negotiateOnePayment:
            FinanceSystem.requestHardshipExtension(state: &state)
            result.headline = "One Payment Got Breathing Room"
            result.detail = "The lender extended the payment. The balance gained a $200 fee, and the pressure eased for now."
        case .creditExtraWork:
            let gross = EconomyPolicy.rate(EconomyCalculator.projectedPay(state), 500)
            FinanceSystem.creditExtra(ActionCadenceSystem.adjustedIncome(gross, for: .workShift, state: &state), state: &state)
        case .creditSideHustle:
            var record = state.finance.economy.sideWork ?? SideWorkRecord()
            let gross = state.randomStreams.finance.next(in: 1_500...4_000) + min(100, max(0, record.proficiency)) * 4
            FinanceSystem.creditExtra(ActionCadenceSystem.adjustedIncome(gross, for: .sideHustle, state: &state), state: &state)
            record.record(age: state.character.age)
            state.finance.economy.sideWork = record
            result.detail = "You completed paid side work and gained experience. Taxes were withheld; your main occupation did not change."
        case .budget:
            state.finance.financialStress -= 6
            LifeThreadSystem.stabilize(kind: .debt, amount: 1, state: &state)
            state.finance.economy.budgetAge = state.character.age
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(play: -1), state: &state)
            result.detail = "Discretionary spending is limited to $600 for this year. No cash is created."
        case .payDebt:
            _ = FinanceSystem.transact(.init(amount: -10_000, purpose: .debtPayment), state: &state)
            state.finance.financialStress -= 5
            LifeThreadSystem.stabilize(kind: .debt, amount: 2, state: &state)
        case .retirement: state.finance.retirementContributionPercent = (state.finance.retirementContributionPercent + 5) % 20
        case .buyHome:
            if let transaction = AssetSystem.purchase(listingID: "house-starter-condo", state: &state) {
                result.headline = transaction.headline
                result.detail = transaction.detail
            }
        case .sellOrDownsize:
            if let primary = state.assets.primaryProperty,
               let transaction = AssetSystem.sell(ownershipID: primary.id, state: &state) {
                state.finance.financialStress -= 8
                result.headline = transaction.headline
                result.detail = transaction.detail
            }
        }
        state.finance.clamp()
        if state.cash < 0 { state.finance.consumerDebt = EconomyPolicy.checkedAdd(state.finance.consumerDebt, -state.cash); state.cash = 0 }
        return result
    }
}

enum FamilySystem {
    /// A dedicated seed lane prevents setup edits from consuming yearly or
    /// personality RNG. The socioeconomic context does not determine family warmth.
    static func startingHousehold(seed: UInt64, character: Character,
                                  choice: StartingHouseholdKind? = nil) -> FamilyState {
        var random = SimulationRandomStreams.npcStream(runSeed: seed, identity: "starting-household")
        let structureRoll = random.next(in: 1...100)
        let generatedKind: StartingHouseholdKind
        switch structureRoll {
        case 1...47: generatedKind = .twoParents
        case 48...72: generatedKind = .singleParent
        case 73...90: generatedKind = .blendedFamily
        default: generatedKind = .relativeGuardian
        }
        let kind = choice ?? generatedKind
        var family = FamilyState()
        family.startingHousehold = kind
        var usedNames = Set([character.name])
        let surname = character.surname ?? CharacterIdentitySystem.surname(seed: seed)
        let stepSurname = CharacterIdentitySystem.surname(seed: seed ^ 0x5354455050415245)

        func contact(key: String, relation: StartingFamilyRelation, role: FamilyContact.Role,
                     age: Int, atHome: Bool, familyName: String? = nil) -> FamilyContact {
            var personRandom = SimulationRandomStreams.npcStream(runSeed: seed, identity: "starting-family-" + key)
            let given = CharacterIdentitySystem.givenName(random: &personRandom, excluding: usedNames)
            usedNames.insert(given)
            let bond = personRandom.next(in: atHome ? 42...85 : 28...70)
            let stance: FamilyContactStance = bond >= 70 ? .warm : (bond < 45 ? .strained : .neutral)
            let personality = PersonalitySystem.generated(random: &personRandom)
            return FamilyContact(name: given + " " + (familyName ?? surname), role: role, bond: bond,
                                 lastResolvedAge: character.age, personality: personality,
                                 stance: stance, lastJudgementAge: character.age,
                                 lastSituationAge: character.age,
                                 startingMember: StartingFamilyMember(key: "origin-" + key, relation: relation,
                                                                      ageAtStart: age, livedAtHome: atHome))
        }

        let firstParentAge = character.age + random.next(in: 20...38)
        let secondParentAge = max(character.age + 18, firstParentAge + random.next(in: -5...5))
        var stepParentAge: Int?
        switch kind {
        case .twoParents:
            family.contacts.append(contact(key: "parent-a", relation: .mother, role: .parent, age: firstParentAge, atHome: true))
            family.contacts.append(contact(key: "parent-b", relation: .father, role: .parent, age: secondParentAge, atHome: true))
        case .singleParent:
            let motherAtHome = random.next(in: 0...1) == 0
            family.contacts.append(contact(key: "parent-a", relation: motherAtHome ? .mother : .father,
                                           role: .parent, age: firstParentAge, atHome: true))
            if random.next(in: 1...100) <= 65 {
                family.contacts.append(contact(key: "parent-b", relation: motherAtHome ? .father : .mother,
                                               role: .parent, age: secondParentAge, atHome: false))
            }
        case .blendedFamily:
            let motherAtHome = random.next(in: 0...1) == 0
            let age = max(character.age + 12, firstParentAge + random.next(in: -5...8))
            stepParentAge = age
            family.contacts.append(contact(key: "parent-a", relation: motherAtHome ? .mother : .father,
                                           role: .parent, age: firstParentAge, atHome: true))
            family.contacts.append(contact(key: "step-parent", relation: .stepParent, role: .parent,
                                           age: age, atHome: true, familyName: stepSurname))
            if random.next(in: 1...100) <= 65 {
                family.contacts.append(contact(key: "parent-b", relation: motherAtHome ? .father : .mother,
                                               role: .parent, age: secondParentAge, atHome: false))
            }
        case .relativeGuardian:
            family.contacts.append(contact(key: "guardian", relation: .guardian, role: .relative,
                                           age: character.age + random.next(in: 22...49), atHome: true))
        }

        // The count includes all biological, half and stepsiblings. Keep
        // the count independent of household and identity choices.
        var siblings = SimulationRandomStreams.npcStream(runSeed: seed, identity: "starting-siblings")
        let count: Int
        switch siblings.next(in: 1...100) {
        case 1...22: count = 0
        case 23...55: count = 1
        case 56...78: count = 2
        case 79...91: count = 3
        case 92...97: count = 4
        case 98...99: count = 5
        default: count = 6
        }
        for index in 0..<count {
            // Separate lanes keep age/residence rolls independent of the count.
            var details = SimulationRandomStreams.npcStream(runSeed: seed, identity: "starting-sibling-details-\(index)")
            let relationRoll = details.next(in: 1...100)
            let isStep = kind == .blendedFamily && relationRoll <= 35
            let isHalf = kind == .blendedFamily ? (36...55).contains(relationRoll)
                : kind == .singleParent && relationRoll <= 15
            let parentAge = isStep ? (stepParentAge ?? firstParentAge) : min(firstParentAge, secondParentAge)
            let age = details.next(in: 1...max(1, min(23, parentAge - 18)))
            let relation: StartingFamilyRelation
            if isStep { relation = .stepSibling }
            else if isHalf { relation = .halfSibling }
            else if age == character.age { relation = .sibling }
            else { relation = age < character.age ? .youngerSibling : .olderSibling }
            let residenceRoll = details.next(in: 1...100)
            let atHome = age >= 18 ? residenceRoll <= 45
                : (isStep ? residenceRoll <= 70 : (isHalf || kind == .relativeGuardian ? residenceRoll <= 80 : true))
            family.contacts.append(contact(key: "sibling-\(index)", relation: relation, role: .sibling,
                                           age: age, atHome: atHome, familyName: isStep ? stepSurname : nil))
        }
        return family
    }

    static func applyStoryCareLoad(_ delta: Int, state: inout LifeState) {
        state.family.caregivingLoad += delta
        state.family.clamp()
    }

    static func applyPrisonImpact(_ outcome: PrisonYearOutcome, state: inout LifeState) {
        if outcome.familyBondDelta != 0 {
            for index in state.family.contacts.indices {
                state.family.contacts[index].bond += outcome.familyBondDelta
            }
        }
        if outcome.childBondDelta != 0 {
            for index in state.family.children.indices {
                state.family.children[index].bond += outcome.childBondDelta
            }
        }
        state.family.clamp()
    }

    static func applyReactionBond(_ delta: Int, contactID: String, state: inout LifeState) {
        guard let index = state.family.contacts.firstIndex(where: { $0.id == contactID }) else { return }
        state.family.contacts[index].bond += delta
        state.family.clamp()
    }

    static func resolve(_ effect: FamilyActionEffect, target: PersonReference? = nil, state: inout LifeState) -> DomainActionResolution {
        var result = DomainActionResolution()
        switch effect {
        case .commit: state.partner?.stage = .committed; state.partner?.committed = true; state.partner?.bond += 6
        case .marry: state.partner?.stage = .married; state.partner?.committed = true; state.partner?.bond += 8; _ = FinanceSystem.transact(.init(amount: -8_000, purpose: .household), state: &state)
        case .separate:
            RelationshipSystem.endCurrent(.playerSeparated, state: &state)
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(cash: -12000, love: -8), state: &state)
            result.headline = "You Ended The Shared Future"
            result.detail = "The relationship is over. The years it shaped still belong to this life."
        case .chooseChildfree:
            state.family.intention = .childfree
            result.headline = "You Chose A Childfree Life"
            result.detail = "The choice is deliberate, not an absence the game will score against you."
        case .planFamily:
            if state.family.intention == .childfree { state.family.intention = .openToChildren }
            else if state.family.intention == .openToChildren { state.family.intention = .buildingFamily }
            else if state.family.children.count < 6 {
                let names = ["Alex", "Sam", "River", "Jamie"]
                let temperament = ChildTemperament.allCases[state.randomStreams.family.next(in: 0...(ChildTemperament.allCases.count - 1))]
                state.family.children.append(ChildState(lineageIndex: state.family.children.count, name: names[state.family.children.count % names.count], temperament: temperament))
                state.family.intention = .openToChildren; _ = FinanceSystem.transact(.init(amount: -9_000, purpose: .household), state: &state)
            }
        case .parent:
            for index in state.family.children.indices where state.family.children[index].dependent {
                state.family.children[index].bond += 7
            }
            LifeThreadSystem.stabilize(kind: .illness, target: .family, amount: 1, state: &state)
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(love: 4, play: -2), state: &state)
        case .caregive:
            if state.family.contacts.isEmpty {
                let departed = Set(state.departed.map(\.name))
                let names = ["Robin", "Dana", "Lee", "Ari", "Jo", "Kit"].filter { !departed.contains($0) } + ["Noor"]
                let name = names[state.randomStreams.family.next(in: 0...(names.count - 1))]
                let personality = PersonalitySystem.generated(random: &state.randomStreams.family)
                state.family.contacts.append(FamilyContact(
                    name: name,
                    role: .relative,
                    lastResolvedAge: state.character.age,
                    personality: personality
                ))
            }
            if !state.family.contacts.isEmpty {
                state.family.contacts[0].bond += 5
                state.family.contacts[0].lastResolvedAge = state.character.age
                result.headline = "Care Became Part Of The Week"
                result.detail = "\(state.family.contacts[0].name) needed real help. Love gained weight and the calendar lost room."
            }
            state.family.caregivingLoad += 8
            LifeThreadSystem.stabilize(kind: .illness, target: .family, amount: 1, state: &state)
            result.deltas = EffectResolutionSystem.apply(DeltaSummary(cash: -3000, love: 3, health: -2), state: &state)
        case .askFamilyQuietly:
            guard case .some(.family(let id)) = target,
                  let index = state.family.contacts.firstIndex(where: { $0.id == id }) else { break }
            state.family.contacts[index].bond += 2
            state.family.contacts[index].lastResolvedAge = state.character.age
            state.family.caregivingLoad -= 6
            result.headline = "Help Arrived Without A Scene"
            result.detail = "\(state.family.contacts[index].name) took one practical piece of the week off your hands."
        case .callChildWithoutAdvice:
            guard case .some(.child(let id)) = target,
                  let index = state.family.children.firstIndex(where: { $0.id == id }) else { break }
            state.family.children[index].bond += 4
            GrandchildSystem.visit(child: &state.family.children[index])
            result.headline = "You Let Them Finish"
            result.detail = "\(state.family.children[index].name) got to say what was hard without being handed a fix."
        case .sendMoneyQuietly:
            guard case .some(.child(let id)) = target,
                  let index = state.family.children.firstIndex(where: { $0.id == id }) else { break }
            state.family.children[index].bond += 2
            GrandchildSystem.visit(child: &state.family.children[index])
            result.headline = "Support Reached Your Child"
            result.detail = "You helped \(state.family.children[index].name) without making the money a lecture."
        }
        state.partner?.clamp()
        state.family.clamp()
        state.flags.hasPartner = state.partner != nil
        if state.cash < 0 { state.finance.consumerDebt = EconomyPolicy.checkedAdd(state.finance.consumerDebt, -state.cash); state.cash = 0 }
        return result
    }

    static func resolveYear(state: inout LifeState) -> SystemYearDeltas {
        var result = SystemYearDeltas()
        guard state.partner != nil || !state.family.children.isEmpty || !state.family.contacts.isEmpty || state.family.caregivingLoad > 0 else { return result }
        let householdPressure = LifeThreadSystem.pressure(on: .relationships, state: state)
        let illnessPressure = LifeThreadSystem.pressure(on: .family, state: state)
        if householdPressure > 0 {
            result.deltas.love -= min(3, max(1, householdPressure / 3))
            state.partner?.resentment += min(3, max(1, householdPressure / 4))
            let money = YearContext(state: state).pressure(on: .relationships, from: .finance) > 0
            result.notes.append(money
                ? "Money pressure followed the household into its relationships."
                : "Outside pressure followed the household into its relationships.")
        }
        if illnessPressure > 0 {
            state.family.caregivingLoad += min(3, max(1, illnessPressure / 2))
            result.deltas.play -= min(2, max(1, illnessPressure / 3))
            let illness = YearContext(state: state).pressure(on: .family, from: .health) > 0
            result.notes.append(illness
                ? "Illness shifted more care into the household."
                : "Strain at home added to the care load.")
        }
        for index in state.family.children.indices {
            let wasDependent = state.family.children[index].dependent
            let livedAtHome = state.family.children[index].livesAtHome
            state.family.children[index].age += 1
            if state.family.children[index].age >= 18 {
                state.family.children[index].dependent = false
                if state.family.children[index].age >= 22 { state.family.children[index].livesAtHome = false }
                if state.family.children[index].adultOutcome == nil {
                    let bond = state.family.children[index].bond
                    state.family.children[index].adultOutcome = bond >= 65 ? .independent : (bond >= 40 ? .findingFooting : .needsSupport)
                }
            }
            if wasDependent, !state.family.children[index].dependent, let outcome = state.family.children[index].adultOutcome {
                result.bullets.append("\(state.family.children[index].name) reached adulthood · \(outcome.rawValue)")
            }
            if livedAtHome, !state.family.children[index].livesAtHome {
                result.bullets.append("\(state.family.children[index].name) moved out")
            }
        }
        let activeCareThisYear = state.family.contacts.contains { $0.lastResolvedAge >= state.character.age - 1 }
        if state.family.caregivingLoad > 0, !activeCareThisYear, illnessPressure == 0 {
            let before = state.family.caregivingLoad
            state.family.caregivingLoad = max(0, before - 8)
            if state.family.caregivingLoad == 0 {
                result.bullets.append("The caregiving season eased")
            }
        }
        let load = state.family.dependentLoad
        if load > 0 {
            // Finance owns the annual dependent cost in its ledger. Family owns
            // the time pressure and milestones; charging cash here duplicated it.
            result.deltas.play -= min(3, load)
            result.bullets.append("Dependents \(load)")
        }
        if state.family.caregivingLoad >= 60 {
            result.consequences.append(contentsOf: [
                DomainConsequence(
                    source: .family, target: .health, kind: .familyConflict, magnitude: .major,
                    openedAge: state.character.age, yearsRemaining: 3,
                    headline: "Caregiving is consuming your margin",
                    detail: "Family loyalty is now competing with rest, work, and your own care."
                ),
                DomainConsequence(
                    source: .family, target: .career, kind: .familyConflict, magnitude: .minor,
                    openedAge: state.character.age, yearsRemaining: 3,
                    headline: "Care is competing with work",
                    detail: "Unpredictable care responsibilities are reducing the attention available to your job."
                ),
                DomainConsequence(
                    source: .family, target: .finance, kind: .familyConflict, magnitude: .minor,
                    openedAge: state.character.age, yearsRemaining: 3,
                    headline: "Care is consuming household margin",
                    detail: "The care season is adding ordinary costs and reducing room for financial recovery."
                )
            ])
        }
        state.family.clamp(); return result
    }
}

enum ConditionHealthSystem {
    private struct ProfessionalCarePlan {
        var cost: ClosedRange<Int>
        var effectiveness: ClosedRange<Int>
        var effectLabel: String
    }

    static func discoverIfNeeded(
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil
    ) -> DomainConsequence? {
        guard state.health.conditions.count < 3 else { return nil }
        let candidate: ConditionKind?
        if state.health.addictionPressure >= 55 { candidate = .addiction }
        else if state.career.burnout >= 75 && state.health.mentalWellbeing < 55 { candidate = .depression }
        else if state.career.track == .trades && state.character.age >= 38 && state.health.bodyLoad >= 25 { candidate = .chronicPain }
        else if state.character.age >= 52 && state.health.physicalWellbeing < 55 { candidate = .cardiovascularStrain }
        else if state.character.age >= 60 && state.health.bodyLoad >= 45 { candidate = .metabolicIllness }
        else { candidate = nil }
        guard let candidate, !state.health.conditions.contains(where: { $0.kind == candidate }) else { return nil }
        let policy = world ?? WorldSystem.modifiers(for: state.world)
        let discoveryChance = min(60, max(20, 35 + policy.conditionDiscoveryModifier))
        if state.randomStreams.health.next(in: 1...100) <= discoveryChance {
            state.health.conditions.append(ChronicCondition(kind: candidate, severity: 28, management: 0))
            return DomainConsequence(
                source: .health, target: .health, kind: .illness, magnitude: .major,
                openedAge: state.character.age, yearsRemaining: 4,
                headline: "A condition now needs management",
                detail: "Care can stabilize the condition; neglect lets it compound into the rest of your life."
            )
        }
        return nil
    }
    static func resolve(
        _ effect: HealthActionEffect,
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil
    ) -> DomainActionResolution {
        var result = DomainActionResolution()
        let policy = world ?? WorldSystem.modifiers(for: state.world)
        switch effect {
        case .cutBack:
            state.health.addictionPressure -= 15
            state.health.mentalWellbeing += 4
            state.health.bodyLoad -= 4
            result.headline = "You Made The Urge Smaller"
            result.detail = "You changed the conditions around the habit instead of asking willpower to carry everything."
        case .buildHealthyRoutine:
            state.health.physicalWellbeing += 2
            state.health.mentalWellbeing += 1
            state.health.bodyLoad -= 2
            result.headline = "A Routine Started To Hold"
            result.detail = "Small choices gave your body a little more room. The routine still needs repetition."
        case .trainHard:
            // Hard effort can build physical capacity, but it also adds immediate
            // body load. Low wellbeing makes that recovery cost more visible.
            let strained = state.health.overall < 45 || state.health.bodyLoad >= 45
            state.health.physicalWellbeing += strained ? 1 : 3
            state.health.bodyLoad += strained ? 6 : 3
            result.headline = strained ? "Training Took More Than It Gave" : "You Finished The Hard Session"
            result.detail = strained
                ? "You got the session done, but your body was already carrying too much. Recovery is part of the work."
                : "The effort built capacity and left a recovery bill for tonight."
        case .skipSleepForWork:
            state.health.physicalWellbeing -= 2
            state.health.mentalWellbeing -= 3
            state.health.bodyLoad += 7
            result.headline = "The Work Got The Night"
            result.detail = "You made room for the deadline by borrowing from sleep. The body keeps that debt."
        case .mentalHealthDay:
            state.health.mentalWellbeing += 7
            state.health.physicalWellbeing += 1
            state.health.bodyLoad -= 5
            LifeThreadSystem.stabilize(kind: .burnout, target: .health, amount: 2, state: &state)
            result.headline = "You Let The Day Be Smaller"
            result.detail = "A day with fewer demands eased some of the strain. The pressure outside it may still be there."
        case .bingeDrink:
            state.health.physicalWellbeing -= 4
            state.health.mentalWellbeing -= 3
            state.health.bodyLoad += 5
            state.health.addictionPressure += 6
            result.headline = "The Night Left A Mark"
            result.detail = "The relief was brief. Your body and the next decision both carried the cost."
        case .seekCare, .therapy, .manage, .preventive:
            let plan = adjustedPlan(for: effect, state: state, world: policy)
            let cost = state.randomStreams.health.next(in: plan.cost)
            let effectiveness = state.randomStreams.health.next(in: plan.effectiveness)
            _ = FinanceSystem.transact(.init(amount: -cost, purpose: .medical), state: &state)
            switch effect {
            case .seekCare:
                state.health.physicalWellbeing += effectiveness
                state.health.mentalWellbeing += effectiveness
                state.health.bodyLoad -= max(1, effectiveness / 3)
                LifeThreadSystem.stabilize(kind: .illness, target: .health, amount: 2, state: &state)
                LifeThreadSystem.stabilize(kind: .burnout, target: .health, amount: 1, state: &state)
                LifeThreadSystem.stabilize(kind: .debt, target: .health, amount: 1, state: &state)
                result.headline = "Professional Care Made Room"
            case .therapy:
                state.health.mentalWellbeing += effectiveness
                state.health.bodyLoad -= max(1, effectiveness / 3)
                LifeThreadSystem.stabilize(kind: .burnout, target: .health, amount: 2, state: &state)
                LifeThreadSystem.stabilize(kind: .debt, target: .health, amount: 1, state: &state)
                result.headline = "Support Lightened The Load"
            case .manage:
                for index in state.health.conditions.indices {
                    state.health.conditions[index].management += effectiveness
                    state.health.conditions[index].severity -= max(1, effectiveness / 3)
                    if state.health.conditions[index].severity <= 12,
                       state.health.conditions[index].management >= 20 {
                        state.health.conditions[index].status = .stable
                    }
                }
                LifeThreadSystem.stabilize(kind: .illness, amount: 2, state: &state)
                result.headline = "Care Made The Condition Manageable"
            case .preventive:
                state.health.physicalWellbeing += effectiveness
                state.health.bodyLoad -= max(1, effectiveness - 1)
                result.headline = "Prevention Bought You Margin"
            case .cutBack:
                break
            case .buildHealthyRoutine, .trainHard, .skipSleepForWork, .mentalHealthDay, .bingeDrink:
                break
            }
            result.detail = "Professional care cost $\(cost) under the access available to you."
        }
        state.health.clamp(); state.syncHealthCompatibility(); return result
    }

    static func resolveYear(
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil
    ) -> SystemYearDeltas {
        var result = SystemYearDeltas()
        guard !state.health.conditions.isEmpty || state.health.addictionPressure >= 40 else { return result }
        let healthBefore = state.health.overall
        for index in state.health.conditions.indices {
            if state.health.conditions[index].status == .stable {
                state.health.bodyLoad -= 1
                state.health.conditions[index].management = max(0, state.health.conditions[index].management - 4)
                if state.health.conditions[index].management < 12 {
                    state.health.conditions[index].status = .active
                    state.health.conditions[index].severity = max(18, state.health.conditions[index].severity + 6)
                    let kind = state.health.conditions[index].kind.title
                    result.bullets.append("\(kind) became active again")
                    result.consequences.append(DomainConsequence(
                        source: .health, target: .health, kind: .illness, magnitude: .minor,
                        openedAge: state.character.age, yearsRemaining: 2,
                        headline: "A managed condition returned",
                        detail: "The condition needs renewed attention before it compounds."
                    ))
                }
            } else {
                let unmanaged = max(0, state.health.conditions[index].severity - state.health.conditions[index].management)
                state.health.bodyLoad += max(1, unmanaged / 18)
                state.health.conditions[index].management = max(0, state.health.conditions[index].management - 4)
            }
        }
        if state.health.addictionPressure >= 60 {
            state.health.mentalWellbeing -= 3
            result.medicalImpact = MedicalFinanceImpact(
                requestedDebtCharge: 1500,
                reason: "Untreated addiction-related care"
            )
        }
        state.health.clamp()
        state.syncHealthCompatibility()
        result.deltas.health = state.health.overall - healthBefore
        let activeCount = state.health.conditions.filter { $0.status == .active }.count
        let stableCount = state.health.conditions.count - activeCount
        if activeCount > 0 { result.bullets.append("Active conditions \(activeCount)") }
        if stableCount > 0 { result.bullets.append("Stable conditions \(stableCount)") }
        return result
    }

    static func professionalCareLockReason(
        effect: HealthActionEffect,
        state: LifeState,
        world: WorldModifierSnapshot
    ) -> String? {
        nil // Necessary care can leave an explicit medical balance.
    }

    static func professionalCarePreview(
        effect: HealthActionEffect,
        state: LifeState,
        world: WorldModifierSnapshot
    ) -> [String] {
        guard [.seekCare, .therapy, .manage, .preventive].contains(effect) else { return [] }
        let plan = adjustedPlan(for: effect, state: state, world: world)
        return [
            "Projected care cost $\(rangeText(plan.cost))",
            "Projected \(plan.effectLabel) +\(rangeText(plan.effectiveness))"
        ]
    }

    private static func adjustedPlan(
        for effect: HealthActionEffect,
        state: LifeState,
        world: WorldModifierSnapshot
    ) -> ProfessionalCarePlan {
        let base: ProfessionalCarePlan = switch effect {
        case .seekCare: .init(cost: 4_000...6_000, effectiveness: 7...11, effectLabel: "health")
        case .therapy: .init(cost: 4_500...4_500, effectiveness: 10...10, effectLabel: "mental health")
        case .manage: .init(cost: 5_000...5_000, effectiveness: 12...12, effectLabel: "management")
        case .preventive: .init(cost: 3_500...3_500, effectiveness: 7...7, effectLabel: "physical health")
        case .cutBack, .buildHealthyRoutine, .trainHard, .skipSleepForWork, .mentalHealthDay, .bingeDrink:
            .init(cost: 0...0, effectiveness: 0...0, effectLabel: "health")
        }
        let personalCost: Double = switch state.health.careAccess {
        case .limited: 1.15
        case .basic: 1.0
        case .reliable: 0.90
        }
        let personalEffect: Double = switch state.health.careAccess {
        case .limited: 0.90
        case .basic: 1.0
        case .reliable: 1.10
        }
        let costMultiplier = min(1.35, max(0.85, world.careCostMultiplier * personalCost))
        let effectMultiplier = min(1.15, max(0.75, world.careEffectivenessMultiplier * personalEffect))
        return ProfessionalCarePlan(
            cost: scaled(base.cost, by: costMultiplier, minimum: 0),
            effectiveness: scaled(base.effectiveness, by: effectMultiplier, minimum: effect == .cutBack ? 0 : 1),
            effectLabel: base.effectLabel
        )
    }

    private static func scaled(_ range: ClosedRange<Int>, by multiplier: Double, minimum: Int) -> ClosedRange<Int> {
        let lower = max(minimum, Int((Double(range.lowerBound) * multiplier).rounded()))
        let upper = max(lower, Int((Double(range.upperBound) * multiplier).rounded()))
        return lower...upper
    }

    private static func rangeText(_ range: ClosedRange<Int>) -> String {
        range.lowerBound == range.upperBound ? "\(range.lowerBound)" : "\(range.lowerBound)–\(range.upperBound)"
    }
}

enum LifeThreadSystem {
    static func open(_ consequences: [DomainConsequence], state: inout LifeState) {
        for consequence in consequences {
            if let index = state.lifeThreads.firstIndex(where: {
                $0.kind == consequence.kind && $0.source == consequence.source && $0.target == consequence.target
            }) {
                state.lifeThreads[index].intensity = max(state.lifeThreads[index].intensity, consequence.magnitude.defaultIntensity)
                state.lifeThreads[index].yearsRemaining = max(state.lifeThreads[index].yearsRemaining, consequence.yearsRemaining)
                state.lifeThreads[index].headline = consequence.headline
                state.lifeThreads[index].detail = consequence.detail
                state.lifeThreads[index].resolution = .open
            } else {
                state.lifeThreads.insert(consequence.asThread(), at: 0)
            }
        }
        state.lifeThreads.sort {
            if $0.intensity == $1.intensity { return $0.openedAge > $1.openedAge }
            return $0.intensity > $1.intensity
        }
        state.lifeThreads = Array(state.lifeThreads.prefix(3))
    }

    static func stabilize(
        kind: LifeThreadKind,
        source: ConsequenceDomain? = nil,
        target: ConsequenceDomain? = nil,
        amount: Int,
        state: inout LifeState
    ) {
        guard amount > 0 else { return }
        for index in state.lifeThreads.indices where state.lifeThreads[index].kind == kind
            && (source == nil || state.lifeThreads[index].source == source)
            && (target == nil || state.lifeThreads[index].target == target) {
            state.lifeThreads[index].intensity = max(0, state.lifeThreads[index].intensity - amount)
            state.lifeThreads[index].resolution = state.lifeThreads[index].intensity == 0 ? .resolved : .stabilizing
        }
        state.lifeThreads.removeAll { $0.resolution == .resolved }
    }

    static func pressure(on domain: ConsequenceDomain, state: LifeState) -> Int {
        YearContext(state: state).pressure(on: domain)
    }

    static func resolveYear(state: inout LifeState) -> SystemYearDeltas {
        var result = SystemYearDeltas()
        for index in state.lifeThreads.indices where state.lifeThreads[index].openedAge < state.character.age
            && state.lifeThreads[index].resolution != .permanent {
            state.lifeThreads[index].yearsRemaining -= 1
            if state.lifeThreads[index].resolution == .stabilizing {
                state.lifeThreads[index].intensity = max(0, state.lifeThreads[index].intensity - 1)
            }
        }
        state.lifeThreads.removeAll {
            $0.resolution == .resolved
                || ($0.resolution != .permanent && ($0.yearsRemaining <= 0 || $0.intensity <= 0))
        }
        state.lifeThreads = Array(state.lifeThreads.prefix(3))
        if !state.lifeThreads.isEmpty { result.bullets.append("\(state.lifeThreads.count) unresolved thread\(state.lifeThreads.count == 1 ? "" : "s")") }
        return result
    }
}

// MARK: - Collision storylets (six per expanded domain phase)

enum EssentialStoryletRegistry {
    static let all: [LifeEvent] = career + finance + family + health

    private static let career: [LifeEvent] = [
        event("career-bad-manager", "Your Manager Moves Every Goalpost", "The target changes after you hit it.", weight: { $0.career.level.isEmployed && $0.career.security < 55 ? 5 : 0 }, accept: EffectRange(cash: 2000...3500, health: -4 ... -2, rep: 1...2), decline: EffectRange(play: 2...4, rep: -2 ... -1)),
        event("career-promotion-window", "A Promotion Window Opens Briefly", "The role is real; so is the extra load.", weight: { ($0.career.level == .entry || $0.career.level == .established) && $0.career.performance >= 60 ? 5 : 0 }, accept: EffectRange(cash: 4500...7500, health: -3 ... -1, rep: 2...4), decline: EffectRange(play: 2...4)),
        event("career-burnout-denial", "Burnout Stops Staying Quiet", "Sleep no longer repairs the week.", weight: { $0.career.burnout >= 65 ? 7 : 0 }, accept: EffectRange(cash: -3500 ... -2000, play: 3...5, health: 5...8), decline: EffectRange(cash: 3000...5500, health: -6 ... -4)),
        event("career-trade-body", "The Trade Reaches Your Body", "Reliable work leaves an unreliable ache.", weight: { $0.career.track == .trades && $0.character.age >= 38 ? 5 : 0 }, accept: EffectRange(cash: -4000 ... -2500, health: 4...7), decline: EffectRange(cash: 3500...5500, health: -5 ... -3)),
        event("career-care-compassion", "Compassion Fatigue Follows You Home", "Everyone needed something before you clocked out.", weight: { $0.career.track == .careService && $0.career.burnout >= 45 ? 5 : 0 }, accept: EffectRange(play: 3...5, health: 2...4), decline: EffectRange(cash: 2000...3500, love: -4 ... -2)),
        event("career-freelance-dry", "The Freelance Calendar Goes Quiet", "Three clients postpone in the same afternoon.", weight: { $0.career.track == .freelance ? 4 : 0 }, accept: EffectRange(cash: -4500 ... -2500, play: 2...3), decline: EffectRange(cash: 3500...6500, health: -4 ... -2))
    ]

    private static let finance: [LifeEvent] = [
        event("finance-interest", "Interest Eats Another Good Month", "The balance barely notices your payment.", weight: { $0.totalDebt >= 20_000 ? 6 : 0 }, accept: EffectRange(cash: -5500 ... -3500, play: -2 ... -1), decline: EffectRange(cash: 1500...3000, health: -3 ... -1)),
        event("finance-repair", "The House Makes A Demand", "Water finds the one place you ignored.", weight: { !$0.assets.properties.isEmpty ? 5 : 0 }, accept: EffectRange(cash: -9000 ... -5500, health: 1...2), decline: EffectRange(cash: -2500 ... -1000, health: -4 ... -2)),
        event("finance-delinquency", "The Mortgage Letter Turns Red", "The grace period is over.", weight: { $0.assets.hasDelinquentProperty ? 8 : 0 }, accept: EffectRange(cash: -10000 ... -7000, play: -2 ... -1), decline: EffectRange(love: -4 ... -2, health: -5 ... -3)),
        event("finance-retirement", "Later Finally Competes With Now", "A contribution increase would make this month tighter.", weight: { $0.career.level.isEmployed && $0.character.age >= 35 ? 3 : 0 }, accept: EffectRange(cash: -3500 ... -2000, rep: 1...2), decline: EffectRange(play: 1...3)),
        event("finance-medical-bill", "A Medical Bill Arrives Late", "Care helped; the invoice did not.", weight: { $0.finance.medicalDebt > 0 ? 6 : 0 }, accept: EffectRange(cash: -6000 ... -3500, health: 1...2), decline: EffectRange(cash: 1000...2000, health: -3 ... -1)),
        event("finance-downsize", "Your Home Outgrows Your Margin", "Review selling or downsizing in Assets. Any sale will use actual equity after the mortgage and closing costs.", weight: { !$0.assets.properties.isEmpty && $0.finance.financialStress >= 55 ? 6 : 0 }, accept: EffectRange(love: -2 ... -1), decline: EffectRange(love: 1...2))
    ]

    private static let family: [LifeEvent] = [
        event("family-sleepless", "A Child Needs The Whole Night", "Morning arrives without anyone being ready.", weight: { $0.family.dependentLoad > 0 ? 5 : 0 }, accept: EffectRange(love: 3...5, play: -3 ... -2, health: -3 ... -1), decline: EffectRange(love: -4 ... -2, play: 1...2)),
        event("family-school-call", "The School Calls During Work", "Your child needs someone now.", weight: { $0.family.children.contains(where: { $0.dependent && $0.age >= 6 }) ? 5 : 0 }, accept: EffectRange(cash: -3000 ... -1500, love: 3...5), decline: EffectRange(cash: 2000...3500, love: -4 ... -2)),
        event("family-care-load", "Caregiving Quietly Becomes Your Schedule", "A relative's needs stop fitting around the edges.", weight: { $0.family.caregivingLoad >= 30 ? 6 : 0 }, accept: EffectRange(love: 3...5, health: -4 ... -2), decline: EffectRange(love: -3 ... -1, play: 2...4)),
        event("family-adult-return", "An Adult Child Comes Home", "They need a room and time to reset.", weight: { $0.family.children.contains(where: { !$0.dependent && $0.adultOutcome == .needsSupport }) ? 6 : 0 }, accept: EffectRange(cash: -5500 ... -3500, love: 3...5), decline: EffectRange(cash: 1000...2500, love: -4 ... -2)),
        event("family-marriage-strain", "Marriage Stops Absorbing The Strain", "The same argument has learned new words.", weight: { $0.partner?.stage == .married && ($0.partner?.resentment ?? 0) >= 45 ? 7 : 0 }, accept: EffectRange(health: -1 ... 0), decline: EffectRange(love: -5 ... -3, play: 1...2)),
        event("family-bereavement", "The Quiet Where They Were", "Someone you lost is on your mind all week.", weight: { $0.grief != nil && !$0.family.contacts.isEmpty ? 3 : 0 }, accept: EffectRange(love: 2...4, play: -3 ... -1), decline: EffectRange(health: -4 ... -2))
    ]

    private static let health: [LifeEvent] = [
        event("health-depression", "The Morning Feels Heavier Again", "Getting upright takes more than sleep.", weight: { $0.health.conditions.contains(where: { $0.kind == .depression && $0.status == .active }) ? 7 : 0 }, accept: EffectRange(cash: -3500 ... -2000, health: 4...7), decline: EffectRange(play: -4 ... -2, health: -3 ... -1)),
        event("health-pain", "Pain Rewrites The Day's Plan", "The body vetoes what the calendar promised.", weight: { $0.health.conditions.contains(where: { $0.kind == .chronicPain && $0.status == .active }) ? 7 : 0 }, accept: EffectRange(cash: -4000 ... -2500, health: 3...5), decline: EffectRange(cash: 2000...3500, health: -4 ... -2)),
        event("health-cardio", "The Stairs Change The Conversation", "Your pulse stays loud at the landing.", weight: { $0.health.conditions.contains(where: { $0.kind == .cardiovascularStrain && $0.status == .active }) ? 7 : 0 }, accept: EffectRange(cash: -4500 ... -3000, health: 4...7), decline: EffectRange(health: -5 ... -3)),
        event("health-metabolic", "Routine Numbers Refuse To Cooperate", "The ordinary checkup becomes a warning.", weight: { $0.health.conditions.contains(where: { $0.kind == .metabolicIllness && $0.status == .active }) ? 7 : 0 }, accept: EffectRange(cash: -3500 ... -2000, health: 3...6), decline: EffectRange(play: 1...2, health: -4 ... -2)),
        event("health-addiction", "One Drink Keeps Becoming Several", "Relief arrives fast and charges interest.", weight: { $0.health.addictionPressure >= 55 ? 7 : 0 }, accept: EffectRange(play: -2 ... -1, health: 4...6), decline: EffectRange(play: 3...5, health: -6 ... -3)),
        event("health-care-access", "Care Exists Beyond Your Reach", "The appointment is available; the bill is not kind.", weight: { $0.health.careAccess == .limited && $0.health.overall < 55 ? 6 : 0 }, accept: EffectRange(cash: -6500 ... -4500, health: 5...8), decline: EffectRange(cash: 1000...2000, health: -4 ... -2))
    ]

    private static func event(
        _ id: String, _ headline: String, _ detail: String,
        weight: @escaping (LifeState) -> Int,
        accept: EffectRange, decline: EffectRange
    ) -> LifeEvent {
        LifeEvent(id: id, headline: headline, detail: detail, weight: weight, choices: [
            EventChoice(id: .accept, title: "Face it", detail: "Take the direct cost.", effects: accept, partnerEffect: PartnerEffect(), narrative: "You deal with what is in front of you."),
            EventChoice(id: .decline, title: "Defer it", detail: "Protect today and carry the consequence.", effects: decline, partnerEffect: PartnerEffect(), narrative: "You buy time. The problem keeps the receipt.")
        ])
    }
}

// MARK: - Loss and grief

/// Someone who has died. The dead leave `family.contacts` and `partner`, so no
/// action or event can target them; this record keeps them in the life.
struct DepartedPerson: Codable, Equatable, Identifiable {
    var id: String { "\(playerAge)-\(relation)-\(name)" }
    var name: String
    var relation: String
    var age: Int
    var playerAge: Int
    var bond: Int
    var wasStartingSibling = false
}

struct GriefState: Codable, Equatable {
    var name: String
    var weight: Int
}

enum LossSystem {
    static let maximumRemembered = 12
    private static let startingAge = 14

    /// Ages are derived from the run seed and identity, so old saves get the
    /// same ages without a migration or any consumed random state.
    static func age(of contact: FamilyContact, playerAge: Int, runSeed: UInt64) -> Int {
        if let member = contact.startingMember {
            return max(0, member.ageAtStart + playerAge - startingAge)
        }
        let gap: ClosedRange<Int> = switch contact.role {
        case .parent: 22...36
        case .sibling: -6...6
        case .relative: 15...40
        }
        var random = SimulationRandomStreams.npcStream(runSeed: runSeed, identity: "age-" + contact.id)
        return max(0, playerAge + random.next(in: gap))
    }

    static func age(of partner: PartnerState, playerAge: Int, runSeed: UInt64) -> Int {
        var random = SimulationRandomStreams.npcStream(runSeed: runSeed, identity: "age-partner-\(partner.name)-\(partner.startedAge)")
        return max(18, playerAge + random.next(in: -4...4))
    }

    /// Yearly chance of death, per thousand.
    static func yearlyRisk(age: Int) -> Int {
        switch age {
        case ..<45: 1
        case 45..<60: 4
        case 60..<70: 12
        case 70..<80: 35
        case 80..<90: 90
        case 90..<100: 200
        default: 350
        }
    }

    static func active(_ state: LifeState) -> Bool {
        state.grief != nil || state.partner != nil || !state.family.contacts.isEmpty
    }

    /// Eases existing grief, then resolves at most one death. Each roll has its
    /// own stream, so other systems' randomness is unchanged.
    static func resolveYear(state: inout LifeState, risk: (Int) -> Int = LossSystem.yearlyRisk) -> YearlyDomainOutcome {
        var outcome = YearlyDomainOutcome()
        easeGrief(state: &state, outcome: &outcome)

        let playerAge = state.character.age
        let seed = state.runSeed
        func dies(_ identity: String, age: Int) -> Bool {
            var random = SimulationRandomStreams.npcStream(runSeed: seed, identity: "mortality-\(identity)-\(playerAge)")
            return random.next(in: 1...1000) <= risk(age)
        }

        if let partner = state.partner {
            let partnerAge = age(of: partner, playerAge: playerAge, runSeed: seed)
            if dies("partner-\(partner.name)-\(partner.startedAge)", age: partnerAge) {
                let married = partner.stage == .married
                RelationshipSystem.endCurrent(.partnerDied, state: &state)
                mourn(
                    DepartedPerson(name: partner.name, relation: married ? "Spouse" : "Partner",
                                   age: partnerAge, playerAge: playerAge, bond: partner.bond),
                    baseWeight: married ? 60 : 45, love: -12, play: -8, state: &state, outcome: &outcome
                )
                return outcome
            }
        }

        for (index, contact) in state.family.contacts.enumerated() {
            let contactAge = age(of: contact, playerAge: playerAge, runSeed: seed)
            guard dies(contact.id, age: contactAge) else { continue }
            state.family.contacts.remove(at: index)
            if contact.lastResolvedAge >= playerAge - 1 {
                state.family.caregivingLoad = max(0, state.family.caregivingLoad - 25)
            }
            let close = contact.role != .relative || contact.startingMember?.relation == .guardian
            mourn(
                DepartedPerson(name: contact.name, relation: contact.relationshipTitle,
                               age: contactAge, playerAge: playerAge, bond: contact.bond,
                               wasStartingSibling: contact.startingMember != nil && contact.role == .sibling),
                baseWeight: close ? 35 : 15, love: close ? -8 : -4, play: close ? -4 : -2,
                state: &state, outcome: &outcome
            )
            break
        }
        return outcome
    }

    private static func mourn(
        _ person: DepartedPerson, baseWeight: Int, love: Int, play: Int,
        state: inout LifeState, outcome: inout YearlyDomainOutcome
    ) {
        state.departed.insert(person, at: 0)
        state.departed = Array(state.departed.prefix(maximumRemembered))
        // A distant relationship still matters, but weighs half as much.
        let divisor = person.bond < 30 ? 2 : 1
        let weight = min(100, (baseWeight + person.bond / 2) / divisor)
        if weight >= state.grief?.weight ?? 0 {
            state.grief = GriefState(name: person.name, weight: weight)
        }
        outcome.deltas = outcome.deltas + DeltaSummary(love: love / divisor, play: play / divisor)
        outcome.bullets.append("\(person.name), your \(person.relation.lowercased()), died at \(person.age)")
    }

    /// Time eases grief, and the people still close make it ease faster.
    private static func easeGrief(state: inout LifeState, outcome: inout YearlyDomainOutcome) {
        guard var grief = state.grief else { return }
        outcome.deltas = outcome.deltas + DeltaSummary(play: -(grief.weight / 25), health: -(grief.weight / 40))
        var easing = 20
        if state.partner.map({ $0.bond >= 60 }) == true { easing += 10 }
        if state.family.contacts.contains(where: { $0.bond >= 70 }) { easing += 10 }
        if state.family.children.contains(where: { $0.bond >= 60 }) { easing += 5 }
        grief.weight -= easing
        if grief.weight > 0 {
            state.grief = grief
            outcome.bullets.append("Still grieving \(grief.name)")
        } else {
            state.grief = nil
            outcome.bullets.append("The grief for \(grief.name) grew easier to carry")
        }
    }
}

// MARK: - Grandchildren

/// How much of a grandchild's life an adult child lets you into. It follows the
/// current bond, so mending a relationship opens the door again.
enum GrandchildAccess {
    case close, occasional, shutOut

    init(bond: Int) {
        self = bond >= 65 ? .close : (bond >= 40 ? .occasional : .shutOut)
    }

    var title: String {
        switch self {
        case .close: "You see them often"
        case .occasional: "You see them now and then"
        case .shutOut: "You are kept at a distance"
        }
    }
}

enum GrandchildSystem {
    static let maximumPerChild = 3
    private static let names = ["Ada", "Milo", "June", "Theo", "Iris", "Rafi", "Nia", "Ellis", "Cleo", "Remy",
                                "Maya", "Otto", "Luz", "Arlo", "Sana", "Felix", "Wren", "Idris", "Pia", "Hugo"]

    static func active(_ state: LifeState) -> Bool {
        state.family.children.contains { !$0.dependent && ($0.age >= 22 || $0.grandchildren != nil) }
    }

    static func count(_ state: LifeState) -> Int {
        state.family.children.reduce(0) { $0 + ($1.grandchildren?.count ?? 0) }
    }

    /// Yearly chance of a birth, per hundred. About one adult child in four
    /// never has children, decided once per life and child.
    static func birthChance(child: ChildState, runSeed: UInt64) -> Int {
        guard !child.dependent, (22...40).contains(child.age),
              (child.grandchildren?.count ?? 0) < maximumPerChild else { return 0 }
        var wishes = SimulationRandomStreams.npcStream(runSeed: runSeed, identity: "grandchild-wish-\(child.id)")
        guard wishes.next(in: 1...4) > 1 else { return 0 }
        return (25...35).contains(child.age) ? 12 : 5
    }

    /// At most one birth a year. Rolls use their own streams.
    static func resolveYear(
        state: inout LifeState,
        chance: (ChildState, UInt64) -> Int = GrandchildSystem.birthChance
    ) -> YearlyDomainOutcome {
        var outcome = YearlyDomainOutcome()
        let playerAge = state.character.age
        var born = false
        var closeVisits = false

        for index in state.family.children.indices {
            var child = state.family.children[index]
            let access = GrandchildAccess(bond: child.bond)
            var grandchildren = child.grandchildren ?? []

            for position in grandchildren.indices {
                switch access {
                case .close: grandchildren[position].bond = min(100, grandchildren[position].bond + 4)
                case .occasional: grandchildren[position].bond = min(100, grandchildren[position].bond + 1)
                case .shutOut: grandchildren[position].bond = max(0, grandchildren[position].bond - 3)
                }
                if !grandchildren[position].met, access != .shutOut {
                    grandchildren[position].met = true
                    outcome.deltas = outcome.deltas + DeltaSummary(love: 4)
                    outcome.bullets.append("You met \(grandchildren[position].name), \(child.name)'s child, for the first time")
                }
            }
            if access == .close, !grandchildren.isEmpty { closeVisits = true }

            if !born {
                var random = SimulationRandomStreams.npcStream(runSeed: state.runSeed, identity: "grandchild-birth-\(child.id)-\(playerAge)")
                if random.next(in: 1...100) <= chance(child, state.runSeed) {
                    born = true
                    let taken = Set(state.family.children.flatMap { [$0.name] + ($0.grandchildren ?? []).map(\.name) } + [state.character.name])
                    let available = names.filter { !taken.contains($0) }
                    let name = available[random.next(in: 0...(available.count - 1))]
                    let met = access != .shutOut
                    grandchildren.append(Grandchild(name: name, bornAtPlayerAge: playerAge, met: met, bond: met ? 30 : 0))
                    switch access {
                    case .close:
                        outcome.deltas = outcome.deltas + DeltaSummary(love: 8, play: 3)
                        outcome.bullets.append("\(child.name) had a child, \(name), and asked you to come meet them")
                    case .occasional:
                        outcome.deltas = outcome.deltas + DeltaSummary(love: 4)
                        outcome.bullets.append("\(child.name) had a child, \(name). You met them")
                    case .shutOut:
                        outcome.deltas = outcome.deltas + DeltaSummary(love: -4)
                        outcome.bullets.append("You heard \(child.name) had a child, \(name). You have not been invited")
                    }
                }
            }
            if !grandchildren.isEmpty {
                child.grandchildren = grandchildren
                state.family.children[index] = child
            }
        }
        if closeVisits { outcome.deltas = outcome.deltas + DeltaSummary(love: 2, play: 1) }
        return outcome
    }

    /// A call or practical help is also time with their children.
    static func visit(child: inout ChildState) {
        guard GrandchildAccess(bond: child.bond) != .shutOut, var grandchildren = child.grandchildren else { return }
        for index in grandchildren.indices where grandchildren[index].met {
            grandchildren[index].bond = min(100, grandchildren[index].bond + 5)
        }
        child.grandchildren = grandchildren
    }
}
