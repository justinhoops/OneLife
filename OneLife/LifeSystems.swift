import Foundation

// MARK: - Shared year-tick result pieces

enum BurnoutDomain: String, Codable, CaseIterable, Identifiable {
    case career, school, relationships, finance, assets, health
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

struct BurnoutContribution: Codable, Equatable, Identifiable {
    var domain: BurnoutDomain
    var source: String
    var points: Int
    var detail: String
    var id: String { "\(domain.rawValue)-\(source)" }
}

struct BurnoutEffortEntry: Codable, Equatable, Identifiable {
    var age: Int
    var domain: BurnoutDomain
    var points: Int
    var label: String
    var id: String { "\(age)-\(domain.rawValue)-\(label)" }
}

/// Authored effort metadata. Positive points are amplified by context;
/// restorative points always apply at face value.
struct BurnoutDecisionEffort: Codable, Equatable {
    var domain: BurnoutDomain
    var points: Int
    static func stress(_ points: Int, in domain: BurnoutDomain) -> Self { .init(domain: domain, points: abs(points)) }
    static func restore(_ points: Int, in domain: BurnoutDomain) -> Self { .init(domain: domain, points: -abs(points)) }
}

struct BurnoutResolution: Codable, Equatable {
    var age: Int
    var contributions: [BurnoutContribution]
    var effortMultiplier: Double
    var effortPoints: Int
    var tolerance: Int
    var annualChange: Int
    var resultingBurnout: Int
    var leadingDomain: BurnoutDomain?
    var projectedChange: Int { annualChange }
}

struct BurnoutCrisisState: Codable, Equatable {
    var age: Int
    var source: BurnoutDomain
}

struct BurnoutState: Codable, Equatable {
    var effortAge: Int = -1
    var effortLedger: [BurnoutEffortEntry] = []
    var lastResolution: BurnoutResolution?
    var pendingCrisis: BurnoutCrisisState?
    var criticalBandResolved = false
    var recognitionAge: Int?
    // Optional snapshots preserve decode compatibility and make yearly
    // improvement/decline visible without adding a second persistent meter.
    var previousCareerPerformance: Int?
    var previousSchoolProgress: Int?

    mutating func clamp(currentAge: Int) {
        effortLedger = Array(effortLedger.filter { $0.age == currentAge }.prefix(24))
        if effortAge != currentAge, effortLedger.isEmpty { effortAge = currentAge }
    }
}

enum BurnoutCrisisMode: String, Codable { case recover, push }
struct BurnoutCrisisEffect: Codable, Equatable {
    var mode: BurnoutCrisisMode
    var source: BurnoutDomain
}

enum BurnoutSystem {
    static func recordDecision(_ points: Int, domain: BurnoutDomain, label: String, state: inout LifeState) {
        guard points != 0 else { return }
        if state.burnout.effortAge != state.character.age {
            state.burnout.effortAge = state.character.age
            state.burnout.effortLedger.removeAll()
        }
        state.burnout.effortLedger.append(.init(age: state.character.age, domain: domain, points: points, label: label))
        if state.burnout.effortLedger.count > 24 { state.burnout.effortLedger.removeFirst() }
    }

    static func effortMultiplier(for state: LifeState) -> Double {
        var value = 1.0
        if let partner = state.partner, partner.stage != .separated, partner.stage != .former {
            switch partner.mood { case .close: value -= 0.25; case .steady: break; case .uneasy: value += 0.25; case .fractured: value += 0.5 }
        }
        if state.family.contacts.contains(where: { $0.stance == .strained }) { value += 0.2 }
        if state.assets.movableAssets.contains(where: { $0.vehicle.map { $0.repairState != .healthy } ?? false }) { value += 0.25 }
        if state.assets.properties.contains(where: { $0.use == .primaryResidence && $0.condition < 60 }) { value += 0.25 }
        if state.career.burnout >= 70 { value += 0.25 }
        if state.career.burnout >= 85 { value += 0.25 }
        if state.burnout.recognitionAge == state.character.age { value -= 0.25 }
        return min(2, max(0.5, value))
    }

    static func contributions(state: LifeState, venture: VentureYearOutcome? = nil, activeSystems: Set<SimulationSystemID>? = nil) -> [BurnoutContribution] {
        let active = activeSystems ?? SystemRegistry.activeSystems(in: state)
        return CareerSystem.burnoutContributions(state: state, venture: venture, isActive: active.contains(.career))
            + EducationSystem.burnoutContributions(state: state)
            + RelationshipSystem.burnoutContributions(state: state)
            + FinanceSystem.burnoutContributions(state: state, isActive: active.contains(.finance))
            + AssetSystem.burnoutContributions(state: state, isActive: active.contains(.assets))
            + HealthSystem.burnoutContributions(state: state)
    }

    static func projectedChange(state: LifeState, activeSystems: Set<SimulationSystemID>? = nil) -> Int {
        let rows = contributions(state: state, activeSystems: activeSystems)
        let multiplier = effortMultiplier(for: state)
        let effort = state.burnout.effortLedger.reduce(0) { partial, entry in
            partial + (entry.points > 0 ? Int((Double(entry.points) * multiplier).rounded()) : entry.points)
        }
        var tolerance = 6 + state.personality.current.adaptability / 25 + state.health.mentalWellbeing / 25
        if state.career.burnout >= 70 { tolerance -= 2 }
        if state.career.burnout >= 85 { tolerance -= 2 }
        return min(12, max(-20, rows.reduce(0) { $0 + $1.points } + effort - tolerance))
    }

    static func resolveYear(state: inout LifeState, venture: VentureYearOutcome? = nil, activeSystems: Set<SimulationSystemID>? = nil) -> BurnoutResolution {
        let rows = contributions(state: state, venture: venture, activeSystems: activeSystems)
        let multiplier = effortMultiplier(for: state)
        let effort = state.burnout.effortLedger.reduce(0) { partial, entry in
            partial + (entry.points > 0 ? Int((Double(entry.points) * multiplier).rounded()) : entry.points)
        }
        var tolerance = 6 + state.personality.current.adaptability / 25 + state.health.mentalWellbeing / 25
        if state.career.burnout >= 70 { tolerance -= 2 }
        if state.career.burnout >= 85 { tolerance -= 2 }
        let raw = rows.reduce(0) { $0 + $1.points } + effort - tolerance
        let change = min(12, max(-20, raw))
        state.career.burnout = min(100, max(0, state.career.burnout + change))
        let leading = rows.filter { $0.points > 0 }.sorted { $0.points > $1.points }
            .first(where: { recoveryAvailable(for: $0.domain, state: state) })?.domain ?? .health
        let result = BurnoutResolution(age: state.character.age, contributions: rows, effortMultiplier: multiplier, effortPoints: effort, tolerance: tolerance, annualChange: change, resultingBurnout: state.career.burnout, leadingDomain: leading)
        state.burnout.lastResolution = result
        state.burnout.previousCareerPerformance = state.career.performance
        state.burnout.previousSchoolProgress = state.education.progress
        state.burnout.effortLedger.removeAll()
        state.burnout.effortAge = state.character.age
        if state.career.burnout < 80 { state.burnout.criticalBandResolved = false }
        if state.career.burnout >= 90 && !state.burnout.criticalBandResolved {
            state.burnout.pendingCrisis = BurnoutCrisisState(age: state.character.age, source: leading)
            state.burnout.criticalBandResolved = true
        }
        if state.career.burnout >= 55 && change > 0 { state.health.mentalWellbeing = max(0, state.health.mentalWellbeing - 1) }
        return result
    }

    private static func recoveryAvailable(for domain: BurnoutDomain, state: LifeState) -> Bool {
        switch domain {
        case .career: CareerSystem.canRecoverBurnoutPressure(state: state)
        case .school: EducationSystem.canRecoverBurnoutPressure(state: state)
        case .relationships: RelationshipSystem.canRecoverBurnoutPressure(state: state)
        case .finance: FinanceSystem.canRecoverBurnoutPressure(state: state)
        case .assets: AssetSystem.canRecoverBurnoutPressure(state: state)
        case .health: HealthSystem.canRecoverBurnoutPressure(state: state)
        }
    }

    static func crisisEvent(_ crisis: BurnoutCrisisState) -> LifeEvent {
        let label: String = switch crisis.source { case .career: "work is closing in"; case .school: "school is taking everything"; case .relationships: "conflict follows you home"; case .finance: "money pressure is constant"; case .assets: "repairs keep piling up"; case .health: "your health needs attention" }
        return LifeEvent(
            id: "burnout-critical-\(crisis.age)-\(crisis.source.rawValue)",
            headline: "Burnout Reaches A Breaking Point",
            detail: "\(label.capitalized). Recover in the domain driving the pressure, or push through for a short-term gain.",
            weight: { _ in 1 },
            choices: [
                EventChoice(id: .recover, title: "Recover", detail: "Address the leading pressure and step back.", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You protected some room to recover.", burnoutCrisisEffect: .init(mode: .recover, source: crisis.source)),
                EventChoice(id: .focus, title: "Push through", detail: "Gain ground now and accept a higher personal cost.", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You pushed through the warning signs.", burnoutCrisisEffect: .init(mode: .push, source: crisis.source))
            ]
        )
    }

    @discardableResult
    static func resolveCrisis(_ effect: BurnoutCrisisEffect, state: inout LifeState) -> BurnoutDomain {
        switch effect.mode {
        case .recover:
            let source = feasibleRecoverySource(preferred: effect.source, state: state)
            state.career.burnout = max(0, state.career.burnout - 10)
            switch source {
            case .career: CareerSystem.recoverBurnoutPressure(state: &state)
            case .school: EducationSystem.recoverBurnoutPressure(state: &state)
            case .relationships: RelationshipSystem.recoverBurnoutPressure(state: &state)
            case .finance: FinanceSystem.recoverBurnoutPressure(state: &state)
            case .assets: AssetSystem.recoverBurnoutPressure(state: &state)
            case .health: HealthSystem.recoverBurnoutPressure(state: &state)
            }
        case .push:
            state.career.burnout = min(100, state.career.burnout + 5)
            state.health.mentalWellbeing = max(0, state.health.mentalWellbeing - 4)
            if var partner = state.partner { partner.bond -= 3; partner.resentment += 3; partner.clamp(); state.partner = partner }
            switch effect.source {
            case .career: CareerSystem.pushThroughBurnoutPressure(state: &state)
            case .school: EducationSystem.pushThroughBurnoutPressure(state: &state)
            case .relationships: RelationshipSystem.pushThroughBurnoutPressure(state: &state)
            case .finance: FinanceSystem.pushThroughBurnoutPressure(state: &state)
            case .assets: AssetSystem.pushThroughBurnoutPressure(state: &state)
            case .health: HealthSystem.pushThroughBurnoutPressure(state: &state)
            }
        }
        state.burnout.pendingCrisis = nil
        return effect.mode == .recover ? feasibleRecoverySource(preferred: effect.source, state: state) : effect.source
    }

    private static func feasibleRecoverySource(preferred: BurnoutDomain, state: LifeState) -> BurnoutDomain {
        let ordered = [preferred] + (state.burnout.lastResolution?.contributions ?? [])
            .filter { $0.domain != preferred && $0.points > 0 }
            .sorted { $0.points > $1.points }.map(\.domain)
        return ordered.first(where: { recoveryAvailable(for: $0, state: state) }) ?? preferred
    }
}

// Domain systems own their pressure inputs; BurnoutSystem only combines the
// typed contributions and resolves them against the shared tolerance model.
extension CareerSystem {
    static func burnoutContributions(state: LifeState, venture: VentureYearOutcome?, isActive: Bool) -> [BurnoutContribution] {
        guard isActive else { return [] }
        var rows: [BurnoutContribution] = []
        let career = state.career
        if career.level.isEmployed {
            let role = career.occupation.map { CareerCatalog.definition(for: $0).burnoutPressure } ?? 2
            let performance = career.performance < 40 ? 3 : (career.performance < 55 ? 1 : (career.performance >= 80 ? -2 : 0))
            let workload = career.workload >= 85 ? 4 : (career.workload >= 70 ? 2 : (career.workload <= 25 ? -1 : 0))
            let security = career.security < 25 ? 2 : 0
            let recognition = state.burnout.recognitionAge == state.character.age ? -2 : (career.careerReputation >= 75 ? -1 : 0)
            let performanceTrend = state.burnout.previousCareerPerformance.map { career.performance <= $0 - 5 ? 2 : (career.performance >= $0 + 5 ? -1 : 0) } ?? 0
            let points = role + performance + workload + security + recognition + performanceTrend
            if points != 0 { rows.append(.init(domain: .career, source: "role and performance", points: points, detail: "Role pressure, workload, and performance gap.")) }
        }
        if let company = career.venture {
            let runway = company.runwayMonths < 6 ? 4 : (company.runwayMonths < 12 ? 2 : 0)
            let decline = venture?.burnoutPressure ?? 0
            let points = max(decline, runway)
            if points != 0 { rows.append(.init(domain: .career, source: "venture pressure", points: points, detail: "Company decline or short runway.")) }
        }
        return rows
    }

    static func recoverBurnoutPressure(state: inout LifeState) {
        let burnout = state.career.burnout
        _ = CareerSystem.resolve(.usePaidLeave, state: &state)
        // The crisis response's common burnout relief is applied centrally.
        state.career.burnout = burnout
    }
    static func pushThroughBurnoutPressure(state: inout LifeState) { state.career.performance = min(100, state.career.performance + 3); state.career.venture?.traction += 2 }
    static func canRecoverBurnoutPressure(state: LifeState) -> Bool { (state.career.level.isEmployed && state.career.paidLeaveDays >= 5) || state.career.venture != nil }
}

extension EducationSystem {
    static func burnoutContributions(state: LifeState) -> [BurnoutContribution] {
        guard state.education.phase == .highSchool || state.education.college.isEnrolled else { return [] }
        let standing = state.education.college.isEnrolled ? state.education.college.academicStanding : state.education.academicStanding
        let belonging = state.education.college.isEnrolled ? state.education.college.campusBelonging : state.education.schoolBelonging
        let commitmentLoad = state.education.commitment == .academics ? 2 : (state.education.activity != .none ? 1 : 0)
        let progressTrend = state.burnout.previousSchoolProgress.map { state.education.progress <= $0 ? 1 : -1 } ?? 0
        let points = (standing < 40 ? 3 : (standing < 55 ? 1 : (standing >= 80 ? -2 : 0)))
            + commitmentLoad + (belonging < 25 ? 1 : (belonging >= 80 ? -1 : 0)) + progressTrend
        return points == 0 ? [] : [.init(domain: .school, source: "academic pressure", points: points, detail: "Academic standing and active study load.")]
    }
    static func recoverBurnoutPressure(state: inout LifeState) {
        state.education.academicStanding = min(100, state.education.academicStanding + 2)
        if state.education.college.isEnrolled { state.education.college.academicStanding = min(100, state.education.college.academicStanding + 2) }
        state.education.progress = max(0, state.education.progress - 1)
    }
    static func pushThroughBurnoutPressure(state: inout LifeState) { state.education.academicStanding = min(100, state.education.academicStanding + 4) }
    static func canRecoverBurnoutPressure(state: LifeState) -> Bool { state.education.phase == .highSchool || state.education.college.isEnrolled }
}

extension RelationshipSystem {
    static func burnoutContributions(state: LifeState) -> [BurnoutContribution] {
        var rows: [BurnoutContribution] = []
        if let partner = state.partner, partner.stage != .separated, partner.stage != .former {
            let points: Int = switch partner.mood { case .close: -4; case .steady: 0; case .uneasy: 2; case .fractured: 5 }
            if points != 0 { rows.append(.init(domain: .relationships, source: "partner relationship", points: points, detail: "Partner relationship is \(partner.mood.title.lowercased()).")) }
        }
        let familyStrain = min(3, state.family.contacts.filter { $0.stance == .strained }.count)
        if familyStrain > 0 { rows.append(.init(domain: .relationships, source: "family strain", points: familyStrain, detail: "Strained family relationships need attention.")) }
        if state.family.caregivingLoad >= 70 { rows.append(.init(domain: .relationships, source: "caregiving load", points: 2, detail: "Care responsibilities are consuming time.")) }
        let activeFamilySupport: Int = min(2, state.family.contacts.filter { $0.stance == .warm && $0.bond >= 70 }.count)
        if activeFamilySupport > 0 { rows.append(.init(domain: .relationships, source: "family support", points: -activeFamilySupport, detail: "Supportive family relationships provide some breathing room.")) }
        return rows
    }
    static func recoverBurnoutPressure(state: inout LifeState) {
        if var partner = state.partner, partner.stage != .separated && partner.stage != .former {
            partner.bond += 4; partner.resentment -= 5; partner.repairPromise = true; partner.clamp(); state.partner = partner
            _ = EffectResolutionSystem.apply(DeltaSummary(love: 5, health: -1), state: &state)
        }
        else if let index = state.family.contacts.firstIndex(where: { $0.stance == .strained }) { state.family.contacts[index].stance = .neutral; state.family.contacts[index].bond += 4 }
    }
    static func pushThroughBurnoutPressure(state: inout LifeState) { if var partner = state.partner { partner.resentment += 3; partner.clamp(); state.partner = partner } }
    static func canRecoverBurnoutPressure(state: LifeState) -> Bool { state.partner.map { $0.stage != .separated && $0.stage != .former } == true || state.family.contacts.contains { $0.stance == .strained } }
}

extension FinanceSystem {
    static func burnoutContributions(state: LifeState, isActive: Bool) -> [BurnoutContribution] {
        guard isActive else { return [] }
        let shortfall = state.finance.annualLedger.net < -5_000 ? 2 : (state.finance.annualLedger.net < 0 ? 1 : 0)
        let debtPressure = state.finance.totalDebt >= max(10_000, EconomyCalculator.projectedPay(state) * 2) ? 2 : (state.finance.totalDebt > 0 ? 1 : 0)
        let stress = state.finance.financialStress >= 85 ? 4 : (state.finance.financialStress >= 70 ? 2 : 0)
        let stableMargin = state.finance.annualLedger.net >= 8_000 && state.finance.financialStress < 50 ? -2 : (state.finance.annualLedger.net >= 0 ? -1 : 0)
        let points = stress + shortfall + debtPressure + stableMargin
        return points == 0 ? [] : [.init(domain: .finance, source: "financial instability", points: points, detail: "Financial pressure.")]
    }
    static func recoverBurnoutPressure(state: inout LifeState) {
        if state.finance.totalDebt > 0 {
            _ = HouseholdFinanceSystem.resolve(.payDebt, state: &state)
        } else {
            _ = HouseholdFinanceSystem.resolve(.budget, state: &state)
        }
    }
    static func pushThroughBurnoutPressure(state: inout LifeState) { _ = transact(.init(amount: 1_000, purpose: .workEarnings), state: &state) }
    static func canRecoverBurnoutPressure(state: LifeState) -> Bool { state.finance.financialStress >= 70 && (state.cash >= 1_000 || state.finance.totalDebt == 0) }
}

extension AssetSystem {
    static func burnoutContributions(state: LifeState, isActive: Bool) -> [BurnoutContribution] {
        guard isActive else { return [] }
        var rows: [BurnoutContribution] = []
        if let home = state.assets.properties.first(where: { $0.use == .primaryResidence }) {
            let points = home.condition < 40 ? 4 : (home.condition < 60 ? 2 : (home.condition >= 90 ? -1 : 0))
            if points > 0 { rows.append(.init(domain: .assets, source: "home repairs", points: points, detail: "The home needs repairs.")) }
        }
        let repairs = min(5, state.assets.movableAssets.filter { $0.vehicle.map { $0.repairState != .healthy } ?? false }.count * 3)
        if repairs > 0 { rows.append(.init(domain: .assets, source: "vehicle repairs", points: repairs, detail: "One or more vehicles need repairs.")) }
        return rows
    }
    static func recoverBurnoutPressure(state: inout LifeState) {
        if let vehicle = state.assets.movableAssets.first(where: { $0.vehicle?.repairState == .needsRepair && vehicleMaintenanceAvailability(.breakdown, ownershipID: $0.id, state: state) == .available }) {
            _ = maintainVehicle(ownershipID: vehicle.id, kind: .breakdown, state: &state)
        } else if let property = state.assets.properties.first(where: { $0.use == .primaryResidence && $0.condition < 60 && repairAvailability(.routine, propertyID: $0.id, state: state) == .available }) {
            _ = performPropertyRepair(propertyID: property.id, kind: .routine, state: &state)
        }
    }
    static func pushThroughBurnoutPressure(state: inout LifeState) { state.cash += 500 }
    static func canRecoverBurnoutPressure(state: LifeState) -> Bool {
        let vehicle = state.assets.movableAssets.contains { $0.vehicle?.repairState == .needsRepair && vehicleMaintenanceAvailability(.breakdown, ownershipID: $0.id, state: state) == .available }
        let home = state.assets.properties.contains { $0.use == .primaryResidence && $0.condition < 60 && repairAvailability(.routine, propertyID: $0.id, state: state) == .available }
        return vehicle || home
    }
}

extension HealthSystem {
    static func burnoutContributions(state: LifeState) -> [BurnoutContribution] {
        var rows: [BurnoutContribution] = []
        if state.health.mentalWellbeing < 40 { rows.append(.init(domain: .health, source: "mental wellbeing", points: 2, detail: "Mental wellbeing is low.")) }
        else if state.health.mentalWellbeing >= 85 { rows.append(.init(domain: .health, source: "mental wellbeing", points: -1, detail: "Strong mental wellbeing helps absorb pressure.")) }
        let physicalLoad = (state.health.physicalWellbeing < 35 ? 2 : (state.health.physicalWellbeing < 50 ? 1 : 0)) + (state.health.bodyLoad >= 70 ? 2 : (state.health.bodyLoad >= 45 ? 1 : 0))
        if physicalLoad > 0 { rows.append(.init(domain: .health, source: "physical load", points: physicalLoad, detail: "Physical strain is reducing your margin.")) }
        if state.health.addictionPressure >= 60 { rows.append(.init(domain: .health, source: "addiction pressure", points: 2, detail: "An unmanaged habit is adding pressure.")) }
        let unmanaged = min(3, state.health.conditions.filter { $0.severity >= 45 && $0.management < 50 && $0.status == .active }.count)
        if unmanaged > 0 { rows.append(.init(domain: .health, source: "unmanaged conditions", points: unmanaged, detail: "Health conditions remain unmanaged.")) }
        return rows
    }
    static func recoverBurnoutPressure(state: inout LifeState) { _ = ConditionHealthSystem.resolve(.mentalHealthDay, state: &state) }
    static func pushThroughBurnoutPressure(state: inout LifeState) { state.health.physicalWellbeing = max(0, state.health.physicalWellbeing - 3) }
    static func canRecoverBurnoutPressure(state: LifeState) -> Bool { state.health.mentalWellbeing < 50 || state.health.bodyLoad >= 45 || state.health.conditions.contains { $0.status == .active && $0.management < 50 } }
}

struct SystemYearDeltas: Equatable {
    var deltas = DeltaSummary()
    var bullets: [String] = []
    var notes: [String] = []
    var milestoneHeadline: String?
    var milestoneDetail: String?
    var medicalImpact: MedicalFinanceImpact?
    var assetPrincipalPayment = 0
    var mortgageReceipts: [MortgageReceipt] = []
    var consequences: [DomainConsequence] = []
}

typealias DomainYearResult = SystemYearDeltas

/// Immutable information shared with yearly processors. It prevents domains
/// from reaching into unrelated mutable state to answer environmental questions.
struct YearContext: Equatable {
    let age: Int
    let lifeStage: LifeStage
    let world: WorldModifierSnapshot
    let personality: PersonalityProfile
    let activeThreads: [LifeThread]

    init(state: LifeState, world: WorldModifierSnapshot? = nil) {
        age = state.character.age
        lifeStage = state.lifeStage
        self.world = world ?? WorldSystem.modifiers(for: state.world)
        personality = state.personality
        activeThreads = state.lifeThreads.filter { $0.resolution != .resolved }
    }

    func pressure(on domain: ConsequenceDomain) -> Int {
        activeThreads
            .filter { $0.target == domain }
            .reduce(0) { $0 + $1.intensity }
    }

    func pressure(on domain: ConsequenceDomain, from source: ConsequenceDomain) -> Int {
        activeThreads
            .filter { $0.target == domain && $0.source == source }
            .reduce(0) { $0 + $1.intensity }
    }
}

struct MedicalFinanceImpact: Equatable {
    var requestedDebtCharge: Int
    var reason: String
}

// MARK: - Year summary composition

/// Distills domain-owned yearly results into one stable presentation snapshot.
/// The UI renders this data but never decides which consequences matter most.
enum YearSummarySystem {
    static func compose(
        age: Int,
        headline: String,
        bullets: [String],
        deltas: DeltaSummary,
        stanceTitle: String?,
        shapeTitle: String?,
        focusNote: String?,
        silenceNote: String?,
        wasQuiet: Bool,
        stageTransition: String? = nil,
        mortalityWarning: String? = nil,
        worldNews: WorldNews? = nil
    ) -> YearSummary {
        let developments = makeDevelopments(age: age, headline: headline, bullets: bullets, deltas: deltas)
        let importance = importance(
            wasQuiet: wasQuiet,
            deltas: deltas,
            developments: developments,
            stageTransition: stageTransition,
            mortalityWarning: mortalityWarning,
            worldNews: worldNews
        )
        var summary = YearSummary(
            bullets: [],
            stanceTitle: stanceTitle,
            shapeTitle: shapeTitle,
            focusNote: focusNote,
            silenceNote: silenceNote,
            wasQuiet: wasQuiet,
            stageTransition: stageTransition,
            mortalityWarning: mortalityWarning,
            worldNews: worldNews,
            age: age,
            headline: headline,
            deltas: deltas,
            importance: importance
        )
        summary.developments = developments
        return summary
    }

    static func finalize(
        _ summary: YearSummary,
        headline: String,
        deltas: DeltaSummary
    ) -> YearSummary {
        var finalized = summary
        finalized.headline = headline
        finalized.deltas = deltas
        finalized.developments = makeDevelopments(
            age: summary.age,
            headline: headline,
            bullets: summary.developments.map(\.text),
            deltas: deltas
        )
        finalized.importance = importance(
            wasQuiet: finalized.wasQuiet,
            deltas: deltas,
            developments: finalized.developments,
            stageTransition: finalized.stageTransition,
            mortalityWarning: finalized.mortalityWarning,
            worldNews: finalized.worldNews
        )
        return finalized
    }

    static func rankedImpacts(_ deltas: DeltaSummary, limit: Int = 4) -> [SemanticDelta] {
        Array(deltas.semanticLines.sorted { lhs, rhs in
            let left = normalizedMagnitude(lhs)
            let right = normalizedMagnitude(rhs)
            if left == right { return lhs.label < rhs.label }
            return left > right
        }.prefix(limit))
    }

    private static func makeDevelopments(
        age: Int,
        headline: String,
        bullets: [String],
        deltas: DeltaSummary
    ) -> [YearDevelopment] {
        let deltaLines = Set(deltas.lines.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        })
        var seen: Set<String> = [normalize(headline)]
        return bullets.compactMap { line in
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = normalize(trimmed)
            guard !trimmed.isEmpty, !deltaLines.contains(key), seen.insert(key).inserted else { return nil }
            return YearDevelopment(
                id: "year-\(age)-\(stableIdentifier(key))",
                text: trimmed
            )
        }
    }

    private static func importance(
        wasQuiet: Bool,
        deltas: DeltaSummary,
        developments: [YearDevelopment],
        stageTransition: String?,
        mortalityWarning: String?,
        worldNews: WorldNews?
    ) -> YearSummaryImportance {
        if mortalityWarning != nil || worldNews?.severity == .danger { return .critical }
        let impacts = deltas.semanticLines
        let hasMajorImpact = impacts.contains { delta in
            delta.label == "Cash" ? abs(delta.value) >= 80 : abs(delta.value) >= 8
        }
        if stageTransition != nil || worldNews?.severity == .pressure || hasMajorImpact { return .major }
        if !impacts.isEmpty || !developments.isEmpty || !wasQuiet { return .notable }
        return .quiet
    }

    private static func normalizedMagnitude(_ delta: SemanticDelta) -> Double {
        delta.label == "Cash" ? Double(abs(delta.value)) / 10.0 : Double(abs(delta.value))
    }

    private static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func stableIdentifier(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics
        let pieces = value.unicodeScalars.map { allowed.contains($0) ? String($0) : "-" }
        return pieces.joined().replacingOccurrences(of: "--", with: "-")
    }
}

// MARK: - Declarative effect application

/// Owns the generic EffectRange → state transformation used by actions and
/// event choices. Domain systems decide *which* effects exist; this processor
/// applies them consistently without putting calculation in the orchestrator.
enum EffectResolutionSystem {
    @discardableResult
    static func apply(_ effects: EffectRange, state: inout LifeState, financialPurpose: FinancialPurpose = .household) -> DeltaSummary {
        guard effects != EffectRange() else { return DeltaSummary() }
        state.adoptHealthCompatibility()
        var school = state.randomStreams.action.next(in: effects.school)
        let cashRoll = state.randomStreams.action.next(in: effects.cash)
        var love = state.randomStreams.action.next(in: effects.love)
        var play = state.randomStreams.action.next(in: effects.play)
        var health = state.randomStreams.action.next(in: effects.health)
        var looks = state.randomStreams.action.next(in: effects.looks)
        var rep = state.randomStreams.action.next(in: effects.rep)

        school = diminishGain(school, current: state.stats.school)
        love = diminishGain(love, current: state.stats.love)
        play = diminishGain(play, current: state.stats.play)
        health = diminishGain(health, current: state.health.overall)
        looks = diminishGain(looks, current: state.stats.looks)
        rep = diminishGain(rep, current: state.stats.rep)

        let cash = cashRoll
        if state.lifeStage == .pressure || state.lifeStage == .legacy {
            if health < 0 { health -= 1 }

        }

        let deltas = DeltaSummary(
            school: school,
            cash: cash,
            love: love,
            play: play,
            health: health,
            looks: looks,
            rep: rep
        )
        return apply(deltas, state: &state, financialPurpose: financialPurpose)
    }

    @discardableResult
    static func apply(
        _ deltas: DeltaSummary,
        state: inout LifeState,
        financialPurpose: FinancialPurpose = .household,
        incomeSource: IncomeSource? = nil
    ) -> DeltaSummary {
        state.adoptHealthCompatibility()
        let beforeStats = state.stats
        let beforeHealth = state.health.overall
        let beforeCash = state.cash
        state.stats.school += deltas.school
        _ = FinanceSystem.transact(.init(amount: deltas.cash, purpose: financialPurpose, incomeSource: incomeSource), state: &state)
        state.stats.love += deltas.love
        state.stats.play += deltas.play
        state.health.physicalWellbeing += deltas.health
        state.health.mentalWellbeing += deltas.health
        state.stats.looks += deltas.looks
        state.stats.rep += deltas.rep
        // Generic effects own only canonical stats, cash, and health. Running
        // LifeState.clamp() here used to re-normalize every unrelated domain
        // (including the full property portfolio) several times per action and
        // yearly tick. The orchestrator still performs one whole-state clamp at
        // the yearly commit boundary.
        state.stats.clamp()
        state.health.clamp()
        state.syncHealthCompatibility()
        if state.cash < 0 { state.finance.consumerDebt = EconomyPolicy.checkedAdd(state.finance.consumerDebt, -state.cash); state.cash = 0 }
        return DeltaSummary(
            school: state.stats.school - beforeStats.school,
            cash: state.cash - beforeCash,
            love: state.stats.love - beforeStats.love,
            play: state.stats.play - beforeStats.play,
            health: state.health.overall - beforeHealth,
            looks: state.stats.looks - beforeStats.looks,
            rep: state.stats.rep - beforeStats.rep
        )
    }

    private static func diminishGain(_ value: Int, current: Int) -> Int {
        guard value > 0 else { return value }
        if current >= 88 { return max(1, value / 3) }
        if current >= 72 { return max(1, (value * 2) / 3) }
        return value
    }
}

struct InstantNarrativeResolution: Equatable {
    let detail: String
    let reaction: String?
    let personalityContext: String?
}

/// Owns compact, state-correlated prose for immediate actions.
enum InstantNarrativeSystem {
    static func resolve(
        action: DomainAction,
        social: SocialActionResolution,
        deltas: DeltaSummary,
        before: LifeState,
        state: LifeState
    ) -> InstantNarrativeResolution {
        if InstantMomentPolicy.isPilot(action.id) {
            let detail = concreteMoment(action: action, social: social, deltas: deltas, before: before, state: state)
            let contexts = [social.personalityContext, social.npcContext].compactMap { $0 }.joined(separator: " · ")
            return InstantNarrativeResolution(detail: detail, reaction: detail,
                personalityContext: contexts.isEmpty ? nil : contexts)
        }
        let contextual = social.hasPersonalityResponse || social.npcEffect != EffectRange()
        let progressionReaction = reaction(for: action, deltas: deltas, state: state)
        let socialReaction = contextual ? social.narrative : nil
        let reactions = [socialReaction, progressionReaction]
            .compactMap { $0 }
            .reduce(into: [String]()) { unique, line in
                if !unique.contains(line) { unique.append(line) }
            }
        let reaction = reactions.isEmpty ? nil : reactions.joined(separator: " ")
        let partnerContext = social.partnerName.flatMap { name in
            (!social.appliedBranches.isEmpty || social.reactionRules.contains { $0.predicate.role == .partner })
                ? "\(name) · Partner" : nil
        }
        let contexts = [partnerContext, social.personalityContext, social.npcContext]
            .compactMap { $0 }
            .joined(separator: " · ")
        let rawDetail: String
        if !contexts.isEmpty, let reaction {
            rawDetail = "\(contexts) — \(reaction)"
        } else {
            rawDetail = reaction ?? action.narrative
        }
        return InstantNarrativeResolution(
            detail: NarrativeVibeResolver.flavor(rawDetail, state: state),
            reaction: reaction,
            personalityContext: contexts.isEmpty ? nil : contexts
        )
    }

    /// A short account of the action that actually resolved. No invented
    /// encounter, named person, or mechanical effect.
    private static func concreteMoment(
        action: DomainAction, social: SocialActionResolution, deltas: DeltaSummary, before: LifeState, state: LifeState
    ) -> String {
        let person = social.npc
        let opening: String
        switch action.id {
        case .seeFriends:
            if let person, person.role == .friend {
                opening = "You spent time with \(person.name), your friend."
            } else { opening = "You made time to see friends." }
        case .pursueHobby:
            opening = "You spent time on a hobby of your own."
        case .reachOut:
            if let person { opening = "You reached out to \(person.name) (\(person.role.title.lowercased()))." }
            else if let name = social.partnerName { opening = "You checked in with \(name), your partner." }
            else { opening = "You reached out to someone in your life." }
        default: opening = action.narrative
        }
        var candidates: [String] = []
        if let person, let previous = before.npcs.member(id: person.memberID) {
            let gap = before.character.age - previous.lastInteractionAge
            if gap > 1 { candidates.append("It's been \(gap) years since your last contact.") }
            else if gap == 1 { candidates.append("You hadn't connected since last year.") }
            if let updated = state.npcs.member(id: person.memberID), updated.rapport != previous.rapport {
                candidates.append(updated.rapport > previous.rapport
                    ? "You're a little closer than you were before."
                    : "The distance between you grew.")
            }
        }
        // The authored response belongs to the resolved cast member, not a partner.
        if person != nil, let response = social.npcReaction { candidates.append(response) }
        if let partnerName = social.partnerName, person == nil {
            if let previous = before.partner, before.character.age - previous.lastInteractionAge > 1 {
                candidates.append("It's been a while since you made time for each other.")
            }
            if deltas.resentment < 0 { candidates.append("The tension with \(partnerName) eased.") }
            if deltas.resentment > 0 { candidates.append("The tension with \(partnerName) hasn't passed.") }
            if deltas.bond > 0 { candidates.append("You two are closer now.") }
            if deltas.bond < 0 { candidates.append("You two feel further apart.") }
        }
        if action.id == .pursueHobby {
            if deltas.play > 0 && before.stats.play < 40 { candidates.append("A little enjoyment came back into your life.") }
            if deltas.play > 0 { candidates.append("It was time for something you actually enjoy.") }
            if deltas.health < 0 { candidates.append("It took some energy out of you.") }
        }
        let recent = before.history.prefix(8).filter { $0.actionKey == action.id.rawValue }
        // Prefer new grounded phrasing; do not invent a fact merely to vary prose.
        let line = candidates.first { candidate in !recent.contains { $0.detail.contains(candidate) } }
        if let line { return opening + " " + line }
        return opening
    }

    private static func reaction(for action: DomainAction, deltas: DeltaSummary, state: LifeState) -> String? {
        if action.id == .applyForBetterWork, state.education.credential, state.job.tier == .skilled {
            return "The application stuck. Skilled work is now your lane."
        }
        if action.id == .goOnDate, state.partner != nil, deltas.love > 0 {
            return "Something between you is no longer theoretical."
        }
        if action.id == .party, deltas.health <= -3 {
            return "Fun first. The body files the complaint later."
        }
        if action.id == .repairConflict, deltas.bond > 0 {
            return "The hard talk cost something. It also bought air."
        }
        if !action.partnerEffect.isEmpty, state.partner != nil {
            return action.narrative
        }
        return nil
    }
}

/// Sparse current-age records, shared across every route into the pilot.
struct ActivityCadenceLedger: Codable, Equatable {
    let age: Int
    var legacyBlocked = false
    var capacity: [String: Int] = [:]
    var spent: [String: Int] = [:]
}

enum ActivityCadenceStatus: String {
    case fresh = "Fresh"
    case productive = "Productive"
    case slowing = "Slowing down"
    case enough = "Enough for this year"
}

/// Equivalent practice and experience choices share annual windows and
/// accepted generic reward buckets across category routes.
enum AdaptiveActivityCadence {
    enum Profile {
        case practice(String), experience, sharedExperience(String)
    }

    enum Bucket: String, CaseIterable {
        case health, play, looks, love, school, rep

        var ceiling: Int {
            switch self {
            case .health, .play: 14
            case .looks: 5
            case .love, .rep: 3
            case .school: 6
            }
        }
    }

    static func profile(for id: ActionID) -> Profile? {
        switch id {
        case .exercise: .practice("fitness")
        case .pursueHobby: .practice("recreation")
        case .rest, .quietNight: .experience
        default:
            if let entry = ActivityContentPack.entry(for: id) {
                switch entry.family {
                case "fitness", "recreation", "learning": .practice(entry.family)
                default: .sharedExperience(entry.family)
                }
            } else { nil }
        }
    }

    /// Existing age-keyed action uses remain authoritative; no additional
    /// counters or new grant when a v65 save already used a canonical route.
    static func priorUses(for id: ActionID, in state: LifeState) -> Int {
        guard let profile = profile(for: id) else { return state.actionUseCount(for: id.rawValue) }
        switch profile {
        case .experience: return state.actionUseCount(for: id.rawValue)
        case .practice(let family), .sharedExperience(let family):
            let canonical: ActionID? = family == "fitness" ? .exercise : (family == "recreation" ? .pursueHobby : nil)
            return (canonical.map { state.actionUseCount(for: $0.rawValue) } ?? 0)
                + ActivityContentPack.members(of: family).reduce(0) { $0 + state.actionUseCount(for: $1.rawValue) }
        }
    }

    private static func acceptedBuckets(for effects: EffectRange) -> [Bucket] {
        [(Bucket.health, effects.health), (.play, effects.play), (.looks, effects.looks),
         (.love, effects.love), (.school, effects.school), (.rep, effects.rep)]
            .compactMap { $0.1.upperBound > 0 ? $0.0 : nil }
    }

    static func bypasses(_ id: ActionID, in state: LifeState) -> Bool {
        state.recovery?.kind == .health && (id == .exercise || id == .rest)
    }

    private static func currentLedger(in state: LifeState) -> ActivityCadenceLedger {
        if let ledger = state.activityCadence, ledger.age == state.character.age { return ledger }
        // Earlier saves cannot tell us which positive rewards were accepted.
        // Do not give them a second annual window or guess previous deltas.
        let alreadyUsed = [ActionID.exercise, .pursueHobby, .rest, .quietNight]
            .contains { state.usedActionThisAge($0) }
        return ActivityCadenceLedger(age: state.character.age, legacyBlocked: alreadyUsed)
    }

    static func status(for id: ActionID, in state: LifeState) -> ActivityCadenceStatus? {
        if AthleteSystem.isPractice(id) { return AthleteSystem.practiceStatus(in: state) }
        if let status = IncomeActivitySystem.status(for: id, in: state) { return status }
        guard let profile = profile(for: id), !bypasses(id, in: state) else { return nil }
        let ledger = currentLedger(in: state)
        if ledger.legacyBlocked { return .enough }
        let used = priorUses(for: id, in: state)
        if ActivityContentPack.entry(for: id) != nil {
            let benefits = acceptedBuckets(for: DomainActionRegistry.action(for: id).effects)
            if !benefits.isEmpty && benefits.allSatisfy({ (ledger.spent[$0.rawValue] ?? 0) >= $0.ceiling }) { return .enough }
        }
        switch profile {
        case .experience, .sharedExperience:
            return used == 0 ? .fresh : .enough
        case .practice(let family):
            if used >= (ledger.capacity[family] ?? 1) { return .enough }
            let buckets: [Bucket] = [.health, .play, .looks]
            if ActivityContentPack.entry(for: id) == nil && buckets.allSatisfy({ (ledger.spent[$0.rawValue] ?? 0) >= $0.ceiling }) { return .enough }
            return used == 0 ? .fresh : (used == 1 ? .productive : .slowing)
        }
    }

    /// Run before any rewards or reactions, on the candidate state only.
    /// Emergency treatment starts a ledger if needed but doesn't spend it.
    static func prepare(_ id: ActionID, state: inout LifeState) {
        if AthleteSystem.isPractice(id) {
            AthleteSystem.preparePractice(state: &state)
            return
        }
        guard let profile = profile(for: id) else { return }
        var ledger = currentLedger(in: state)
        if !bypasses(id, in: state), !ledger.legacyBlocked,
           case .practice(let family) = profile, ledger.capacity[family] == nil {
            let readiness: Int
            if family == "fitness" {
                readiness = state.health.overall + (state.personality.talent == .athletic ? 12 : 0) - state.career.burnout / 3
            } else if family == "learning" {
                readiness = (state.stats.school + state.health.overall) / 2 - state.career.burnout / 3
            } else {
                readiness = (state.stats.play + state.health.overall) / 2 - state.career.burnout / 3
            }
            let roll = state.randomStreams.action.next(in: -25...25)
            ledger.capacity[family] = capacity(readiness: readiness, variation: roll)
        }
        state.activityCadence = ledger
    }

    static func adjusts(_ id: ActionID, in state: LifeState) -> Bool {
        AthleteSystem.isPractice(id) || (profile(for: id) != nil && !bypasses(id, in: state))
    }

    static func capacity(readiness: Int, variation: Int) -> Int {
        let score = readiness + variation
        return score >= 85 ? 4 : (score >= 60 ? 3 : (score >= 35 ? 2 : 1))
    }

    static func practiceScale(priorUses: Int, random: inout SeededRandom) -> Int {
        switch priorUses {
        case 0: 100
        case 1: random.next(in: 60...85)
        case 2: random.next(in: 25...55)
        default: random.next(in: 0...30)
        }
    }

    /// Fixed ceilings apply to positive pilot components only. Costs and negative
    /// effects retain their original ranges. No exceptional roll defeats a cap.
    static func adjusted(_ effects: EffectRange, for id: ActionID, state: inout LifeState) -> EffectRange {
        if AthleteSystem.isPractice(id) {
            return AthleteSystem.practiceEffects(effects, action: id, state: state)
        }
        let used = priorUses(for: id, in: state)
        let scale = practiceScale(priorUses: used, random: &state.randomStreams.action)
        return bounded(effects, for: id, scale: scale, state: state)
    }

    /// Also bounds any authored reaction reward for new content against the
    /// remaining allowance, without consuming another cadence random draw.
    static func bounded(_ effects: EffectRange, for id: ActionID, scale: Int = 100, state: LifeState) -> EffectRange {
        let ledger = currentLedger(in: state)
        func bounded(_ range: ClosedRange<Int>, _ bucket: Bucket) -> ClosedRange<Int> {
            let remaining = ledger.legacyBlocked ? 0 : max(0, bucket.ceiling - (ledger.spent[bucket.rawValue] ?? 0))
            func point(_ value: Int) -> Int { value > 0 ? min(remaining, value * scale / 100) : value }
            return point(range.lowerBound)...point(range.upperBound)
        }
        var result = effects
        result.health = bounded(effects.health, .health)
        result.play = bounded(effects.play, .play)
        result.looks = bounded(effects.looks, .looks)
        result.love = bounded(effects.love, .love)
        if ActivityContentPack.entry(for: id) != nil {
            result.school = bounded(effects.school, .school)
            result.rep = bounded(effects.rep, .rep)
        }
        return result
    }

    static func record(_ accepted: DeltaSummary, state: inout LifeState) {
        guard var ledger = state.activityCadence, ledger.age == state.character.age else { return }
        for (bucket, gain) in [(Bucket.health, accepted.health), (.play, accepted.play),
                              (.looks, accepted.looks), (.love, accepted.love),
                              (.school, accepted.school), (.rep, accepted.rep)] where gain > 0 {
            ledger.spent[bucket.rawValue, default: 0] += gain
        }
        state.activityCadence = ledger
    }
}

/// A bounded, action-specific repeat window; no global action counter exists.
enum ActionCadenceSystem {
    private static let incomeActions: Set<ActionID> = [.workShift, .sideHustle]
    private static let routineActions: Set<ActionID> = [
        .study, .attendClass, .networkContacts, .developSkill,
        .reachOut, .seeFriends, .pursueHobby, .party, .quietNight, .familyDinner,
        .exercise, .rest, .seekCare, .therapySupport, .manageCondition,
        .buildHealthyRoutine, .trainHard,
        .preventiveCare, .cutBack, .parentingPresence, .caregiving,
        .buildProfessionalNetwork, .buildWorkplaceRelationship
    ]

    static func policy(for id: ActionID) -> ActionRepeatPolicy {
        if incomeActions.contains(id) { return .repeatable(maxPerAge: 2) }
        if routineActions.contains(id) { return .repeatable(maxPerAge: 3) }
        if id == .gatherStreetEvidence { return .repeatable(maxPerAge: 3) }
        if id == .makeStreetArrest { return .repeatable(maxPerAge: 2) }
        if id == .runSurveillance { return .repeatable(maxPerAge: 2) }
        return .oncePerAge
    }

    /// Exceptional rolls are possible only inside the finite repeat window.
    /// Negative costs are never discounted by repeating an action.
    static func adjusted(_ effects: EffectRange, for action: ActionID, state: inout LifeState) -> EffectRange {
        if IncomeActivitySystem.includes(action), IncomeActivitySystem.uses(in: state) > 0 {
            var result = effects
            result.rep = min(0, effects.rep.lowerBound)...min(0, effects.rep.upperBound)
            return result
        }
        let priorUses = state.actionUseCount(for: action.rawValue)
        guard priorUses > 0, policy(for: action).maxPerAge > 1 else { return effects }
        let roll = state.randomStreams.action.next(in: 1...100)
        let scale: Int
        if roll <= 4 { scale = 115 }
        else if priorUses == 1 { scale = roll <= 35 ? 45 : (roll <= 75 ? 65 : 85) }
        else { scale = roll <= 45 ? 20 : (roll <= 85 ? 40 : 65) }
        func adjust(_ range: ClosedRange<Int>) -> ClosedRange<Int> {
            func point(_ value: Int) -> Int { value > 0 ? value * scale / 100 : value }
            return point(range.lowerBound)...point(range.upperBound)
        }
        var result = effects
        result.school = adjust(effects.school)
        result.cash = adjust(effects.cash)
        result.love = adjust(effects.love)
        result.play = adjust(effects.play)
        result.health = adjust(effects.health)
        result.looks = adjust(effects.looks)
        result.rep = adjust(effects.rep)
        return result
    }

    static func adjustedIncome(_ gross: Int, for action: ActionID, state: inout LifeState) -> Int {
        guard IncomeActivitySystem.includes(action), IncomeActivitySystem.uses(in: state) > 1 else { return gross }
        let percent = state.randomStreams.finance.next(in: 40...75)
        return max(0, gross * percent / 100)
    }
}

struct ContextActionResolution {
    let headline: String
    let detail: String
    let deltas: DeltaSummary
    let impacts: [ActionImpact]
}

/// Context selection reads state only. Its five commands delegate their effects
/// to the domains that already own school, money, relationships, and health.
enum ContextActionSystem {
    static func title(for id: ContextActionID, target: PersonReference?, state: LifeState) -> String {
        let name = target.flatMap { state.name(for: $0) }
        return switch id {
        case .teacherHelp: "Ask \(name ?? "a teacher") for help"
        case .hardshipExtension: "Request payment extension"
        case .makeAmends: "Make amends with \(name ?? "someone")"
        case .friendInvitation: "Join \(name ?? "a friend")'s plan"
        case .adjustCarePlan: "Adjust your care plan"
        }
    }

    static func domain(for id: ContextActionID) -> Domain {
        return switch id {
        case .teacherHelp: .school
        case .hardshipExtension: .cash
        case .makeAmends: .love
        case .friendInvitation: .play
        case .adjustCarePlan: .health
        }
    }

    static func availability(_ id: ContextActionID, target: PersonReference?, state: LifeState) -> Availability {
        guard !state.isGameOver, state.pendingEvent == nil else { return .locked("Finish the current moment first") }
        guard state.actionUseCount(for: "context:\(id.rawValue)") == 0 else { return .locked("Spent for this year") }
        switch id {
        case .teacherHelp:
            guard state.flags.attendsSchool, state.stats.school < 75,
                  case .some(.cast(let memberID)) = target,
                  state.npcs.member(id: memberID)?.role == .teacher else { return .locked("Needs a current teacher and room to improve") }
        case .hardshipExtension:
            guard state.finance.totalDebt > 0, state.finance.financialStress >= 35 else { return .locked("Needs active debt pressure") }
        case .makeAmends:
            guard let target else { return .locked("Choose a person first") }
            switch target {
            case .partner:
                guard let partner = state.partner, partner.resentment >= 20 || partner.bond <= 50 else { return .locked("There is no active conflict to repair") }
            case .cast(let memberID):
                guard let member = state.npcs.member(id: memberID), member.rapport <= -8 else { return .locked("This connection is not strained") }
            case .family(let contactID):
                guard let contact = state.family.contacts.first(where: { $0.id == contactID }), contact.bond <= 40 else { return .locked("This family connection is not strained") }
            case .child:
                return .locked("Choose a family contact for this action")
            }
        case .friendInvitation:
            guard case .some(.cast(let memberID)) = target,
                  let friend = state.npcs.member(id: memberID), friend.role == .friend,
                  friend.rapport >= 7 else { return .locked("Choose a friend who wants to spend time") }
        case .adjustCarePlan:
            guard !state.health.conditions.isEmpty else { return .locked("No condition needs a care plan") }
        }
        return .available
    }

    static func resolve(_ id: ContextActionID, target: PersonReference?, state: inout LifeState) -> ContextActionResolution? {
        guard availability(id, target: target, state: state) == .available else { return nil }
        let before = state
        var impacts: [ActionImpact] = []
        let detail: String
        switch id {
        case .teacherHelp:
            guard case .some(.cast(let memberID)) = target else { return nil }
            _ = EducationSystem.resolveTeacherHelp(state: &state)
            SocialReactivitySystem.recordContextContact(memberID: memberID, rapport: 2, state: &state)
            impacts = [ActionImpact(domain: .relationships, label: "Teacher rapport", change: 2)]
            detail = "The extra time made the material clearer and the teacher noticed your effort."
        case .hardshipExtension:
            FinanceSystem.requestHardshipExtension(state: &state)
            impacts = [ActionImpact(domain: .finance, label: "Debt", change: 200), ActionImpact(domain: .finance, label: "Financial stress", change: -12)]
            detail = "The payment pressure eased this year, but the lender added a fee to the balance."
        case .makeAmends:
            guard let target else { return nil }
            let result = SocialReactivitySystem.makeAmends(with: target, state: &state)
            impacts = [ActionImpact(domain: .relationships, label: result.label, change: result.change)]
            detail = result.detail
        case .friendInvitation:
            guard case .some(.cast(let memberID)) = target else { return nil }
            let welcomed = SocialReactivitySystem.joinFriendInvitation(memberID: memberID, state: &state)
            _ = EffectResolutionSystem.apply(
                EffectRange(love: welcomed ? 2...4 : 0...1, play: welcomed ? 3...5 : 1...2), state: &state
            )
            impacts = [ActionImpact(domain: .relationships, label: "Friend rapport", change: welcomed ? 2 : -1)]
            detail = welcomed ? "You went along and the friendship had room to grow." : "The plan was awkward, but you learned where the friendship stands."
        case .adjustCarePlan:
            _ = ConditionHealthSystem.resolve(.manage, state: &state, world: WorldSystem.modifiers(for: state.world))
            impacts = [ActionImpact(domain: .health, label: "Care plan revised", change: nil)]
            detail = "The plan changed to fit the condition you are actually living with."
        }
        state.markActionUsed(key: "context:\(id.rawValue)")
        state.clamp()
        return ContextActionResolution(
            headline: title(for: id, target: target, state: state),
            detail: detail,
            deltas: DeltaSummary(
                school: state.stats.school - before.stats.school,
                cash: state.cash - before.cash,
                love: state.stats.love - before.stats.love,
                play: state.stats.play - before.stats.play,
                health: state.stats.health - before.stats.health,
                looks: state.stats.looks - before.stats.looks,
                rep: state.stats.rep - before.stats.rep,
                bond: (state.partner?.bond ?? 0) - (before.partner?.bond ?? 0),
                resentment: (state.partner?.resentment ?? 0) - (before.partner?.resentment ?? 0)
            ),
            impacts: impacts
        )
    }
}

extension LifeState {
    func name(for person: PersonReference) -> String? {
        return switch person {
        case .partner: partner?.name
        case .cast(let id): npcs.member(id: id)?.name
        case .family(let id): family.contacts.first(where: { $0.id == id })?.name
        case .child(let id): family.children.first(where: { $0.id == id })?.name
        }
    }
}

extension EducationSystem {
    static func resolveTeacherHelp(state: inout LifeState) -> DeltaSummary {
        EffectResolutionSystem.apply(EffectRange(school: 2...5, health: -1 ... -1), state: &state)
    }
}

extension FinanceSystem {
    static func requestHardshipExtension(state: inout LifeState) {
        if state.finance.consumerDebt > 0 { state.finance.consumerDebt += 200 }
        else if state.finance.studentDebt > 0 { state.finance.studentDebt += 200 }
        else { state.finance.medicalDebt += 200 }
        state.finance.financialStress = max(0, state.finance.financialStress - 12)
        state.finance.hardshipExtensionAge = state.character.age
        LifeThreadSystem.stabilize(kind: .debt, amount: 1, state: &state)
    }
}

extension SocialReactivitySystem {
    /// Distance affects current rapport, not shared history or the date of last contact.
    static func applyMovingDistance(_ points: Int, to contacts: inout NPCDirectory) -> Int {
        var changed = 0
        for var friend in contacts.members(for: .friend)
            where friend.rapport > 0 && (friend.activity == .active || friend.activity == .pivotal) {
            friend.rapport = max(0, friend.rapport - points)
            contacts.update(friend)
            changed += 1
        }
        return changed
    }

    static func recordContextContact(memberID: String, rapport: Int, state: inout LifeState) {
        guard var member = state.npcs.member(id: memberID) else { return }
        member.rapport += rapport
        member.lastInteractionAge = state.character.age
        member.clamp()
        state.npcs.update(member)
    }

    static func makeAmends(with target: PersonReference, state: inout LifeState) -> (label: String, change: Int, detail: String) {
        let roll = state.randomStreams.social.next(in: 1...100)
        switch target {
        case .partner:
            guard var partner = state.partner else { return ("Bond", 0, "The moment passed.") }
            let chance = min(85, max(20, 45 + partner.personality.current[.empathy] / 4 - partner.resentment / 5))
            let success = roll <= chance
            let oldBond = partner.bond
            partner.bond += success ? 5 : -2
            partner.resentment += success ? -7 : 2
            partner.lastInteractionAge = state.character.age
            partner.clamp()
            state.partner = partner
            return ("Bond", partner.bond - oldBond, success ? "You named the hurt and they heard the effort." : "You tried to repair it, but they were not ready to trust the words.")
        case .cast(let id):
            guard var member = state.npcs.member(id: id) else { return ("Rapport", 0, "The person was no longer reachable.") }
            let chance = min(85, max(20, 45 + member.personality.current[.empathy] / 4 + member.rapport / 6))
            let old = member.rapport
            member.rapport += roll <= chance ? 5 : -2
            member.lastInteractionAge = state.character.age
            member.clamp()
            state.npcs.update(member)
            return ("Rapport", member.rapport - old, roll <= chance ? "You owned your part and they gave the connection another chance." : "The apology landed, but the trust did not return yet.")
        case .family(let id):
            guard let index = state.family.contacts.firstIndex(where: { $0.id == id }) else { return ("Family bond", 0, "The person was no longer reachable.") }
            let old = state.family.contacts[index].bond
            let chance = min(85, max(20, 45 + state.family.contacts[index].personality.current[.empathy] / 4 + (old - 50) / 5))
            state.family.contacts[index].bond += roll <= chance ? 5 : -2
            state.family.contacts[index].lastResolvedAge = state.character.age
            state.family.clamp()
            return ("Family bond", state.family.contacts[index].bond - old, roll <= chance ? "You made room for a harder, more honest conversation." : "The history between you did not loosen in one talk.")
        case .child:
            return ("Family bond", 0, "Choose an adult child action suited to their situation.")
        }
    }

    static func joinFriendInvitation(memberID: String, state: inout LifeState) -> Bool {
        guard var member = state.npcs.member(id: memberID) else { return false }
        let chance = min(90, max(35, 55 + member.rapport / 3 + member.personality.current[.sociability] / 6))
        let welcomed = state.randomStreams.social.next(in: 1...100) <= chance
        member.rapport += welcomed ? 2 : -1
        member.lastInteractionAge = state.character.age
        member.clamp()
        state.npcs.update(member)
        return welcomed
    }
}

enum SuggestedActionSystem {
    static func suggestions(
        in domain: Domain,
        state: LifeState,
        focus: PersonReference?,
        registeredAvailability: (ActionID, PersonReference?) -> Availability
    ) -> [ActionSuggestion] {
        var candidates: [ActionSuggestion] = []
        func rankedScore(_ base: Int, key: String, title: String) -> Int {
            let recent = state.history.prefix(5).filter { $0.headline == title }.count
            let priorUses = state.actionUseCount(for: key)
            let personality: Int = switch domain {
            case .school, .cash: (state.personality.current[.drive] - 50) / 10
            case .love: (state.personality.current[.empathy] - 50) / 10
            case .play: (state.personality.current[.sociability] - 50) / 10
            case .health: (state.personality.current[.adaptability] - 50) / 10
            }
            return base + personality - recent * 5 - priorUses * 7
        }
        func offer(_ id: ActionID, score: Int, reason: String, target: PersonReference? = nil) {
            guard registeredAvailability(id, target) == .available else { return }
            let title = DomainActionRegistry.action(for: id).name
            candidates.append(ActionSuggestion(
                request: .registered(id, target: target),
                title: title,
                reason: reason,
                score: rankedScore(score, key: id.rawValue, title: title)
            ))
        }
        func context(_ id: ContextActionID, target: PersonReference?, score: Int, reason: String) {
            guard ContextActionSystem.availability(id, target: target, state: state) == .available else { return }
            let title = ContextActionSystem.title(for: id, target: target, state: state)
            candidates.append(ActionSuggestion(
                request: .contextual(id, target: target),
                title: title,
                reason: reason,
                score: rankedScore(score, key: "context:\(id.rawValue)", title: title)
            ))
        }
        switch domain {
        case .school:
            if let teacher = state.npcs[.teacher] {
                context(.teacherHelp, target: .cast(teacher.memberID), score: 80 + max(0, 65 - state.stats.school) / 2, reason: "Grades need support")
            }
            if state.flags.attendsSchool, state.stats.school < 65 { offer(.study, score: 72, reason: "School is slipping") }
            if !state.flags.attendsSchool, state.career.level == .unemployed { offer(.networkContacts, score: 68, reason: "Work needs an opening") }
        case .cash:
            if state.finance.financialStress >= 35 {
                context(.hardshipExtension, target: nil, score: 85 + min(10, state.finance.financialStress / 10), reason: "Debt pressure is rising")
            }
            if state.cash < 2_000 { offer(.workShift, score: 80, reason: "Cash runway is thin") }
            if state.finance.totalDebt > 0 { offer(.payDebt, score: 67, reason: "Debt still has a cost") }
            if state.career.burnout >= 55 { offer(.protectBoundaries, score: 70, reason: "Work is wearing you down") }
        case .love:
            let person = focus ?? (state.partner == nil ? state.npcs.all.first.map { .cast($0.memberID) } : .partner)
            context(.makeAmends, target: person, score: 90, reason: "Repair a strained connection")
            if let focus {
                switch focus {
                case .partner:
                    if let partner = state.partner {
                        if partner.resentment >= 35, partner.personality.has(.reserved) {
                            offer(.planLowPressureNight, score: 88, reason: "A lower-pressure plan fits this moment", target: focus)
                        }
                        if partner.flags.contains(.supportive), max(state.career.workload, state.family.caregivingLoad) >= 45 {
                            offer(.askPartnerForHelp, score: 86, reason: "You are carrying a heavy week", target: focus)
                        }
                    }
                case .cast(let id):
                    if state.npcs.member(id: id)?.currentCircumstance?.kind == .jealous {
                        offer(.addressJealousy, score: 92, reason: "Jealousy is shaping this connection", target: focus)
                    }
                case .family(let id):
                    if state.family.caregivingLoad >= 8,
                       ((state.family.contacts.first(where: { $0.id == id })?.bond) ?? 0) >= 40 {
                        offer(.askFamilyQuietly, score: 82, reason: "Care is taking more than one person can carry", target: focus)
                    }
                case .child(let id):
                    if let child = state.family.children.first(where: { $0.id == id }), !child.dependent {
                        let hasGrandchildren = child.grandchildren?.isEmpty == false
                        if hasGrandchildren || child.adultOutcome == .findingFooting || child.adultOutcome == .needsSupport {
                            offer(.callChildWithoutAdvice, score: 90, reason: "They may need to be heard before they need advice", target: focus)
                        }
                        if hasGrandchildren || child.adultOutcome == .needsSupport, state.cash >= 500 {
                            offer(.sendMoneyQuietly, score: 84, reason: "Practical help could ease their current strain", target: focus)
                        }
                    }
                }
            }
            if state.partner != nil { offer(.familyDinner, score: 60, reason: "Make time together") }
            else { offer(.reachOut, score: 55, reason: "Keep a connection alive") }
        case .play:
            let friend = focus ?? state.npcs[.friend].map { .cast($0.memberID) }
            context(.friendInvitation, target: friend, score: 82, reason: "A friend has room for you")
            if state.stats.play < 55 { offer(.pursueHobby, score: 72, reason: "Make room for yourself") }
            if state.stats.love < 55 { offer(.seeFriends, score: 65, reason: "Your social life is thin") }
        case .health:
            if !state.health.conditions.isEmpty {
                context(.adjustCarePlan, target: nil, score: 88, reason: "A condition needs attention")
            }
            if state.stats.health < 55 { offer(.seekCare, score: 78, reason: "Health is under pressure") }
            if state.health.bodyLoad >= 25 { offer(.rest, score: 70, reason: "Your body needs recovery") }
        }
        return Array(candidates.sorted {
            $0.score == $1.score ? $0.id < $1.id : $0.score > $1.score
        }.prefix(3))
    }
}

enum OutcomeSignalSystem {
    static func severity(for deltas: DeltaSummary, isYearly: Bool, state: LifeState) -> OutcomeSeverity {
        if state.isGameOver { return .critical }
        let largest = deltas.semanticLines.map { line in
            line.label == "Cash" ? abs(line.value) / 100 : abs(line.value)
        }.max() ?? 0
        if largest >= 12 || (isYearly && state.lastYearSummary?.importance == .critical) { return .major }
        if largest >= 3 { return .minor }
        return .micro
    }
}

/// Flavor is drawn only after a domain has resolved. It has its own persisted
/// random lane and bounded recent-use memory, so prose never changes outcomes.
enum NarrativeFlavorSystem {
    static func compose(detail: String, key: String, state: inout LifeState) -> String {
        let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return detail }
        let sentenceCount = trimmed.filter { ".!?".contains($0) }.count
        guard sentenceCount < 2 else { return trimmed }
        var pool: [(String, String)] = []
        if state.health.mentalWellbeing < 40 || state.career.burnout >= 65 {
            pool += [("strained-1", "It took more out of you than you expected."),
                     ("strained-2", "Even the useful parts felt heavy.")]
        } else if state.finance.financialStress >= 55 {
            pool += [("money-1", "The cost stayed on your mind."),
                     ("money-2", "You still counted what it cost.")]
        } else if state.personality.current[.drive] >= 65 {
            pool += [("driven-1", "You were already thinking about what comes next."),
                     ("driven-2", "You did not let the moment stand still.")]
        } else {
            pool += [("grounded-1", "The ordinary details made it real."),
                     ("grounded-2", "It stayed with you longer than the moment did.")]
        }
        let available = pool.filter { !state.recentFlavorIDs.contains($0.0) }
        let choices = available.isEmpty ? pool : available
        let selected = choices[state.randomStreams.narrative.next(in: 0...(choices.count - 1))]
        state.rememberFlavor(selected.0)
        return "\(trimmed) \(selected.1)"
    }
}

enum YearMomentQueueSystem {
    static func isStillRelevant(_ event: PresentedEvent, state: LifeState) -> Bool {
        if event.isPartnerEvent && state.partner == nil { return false }
        return event.choices.contains { choice in
            if let memberID = choice.castMemberID, state.npcs.member(id: memberID) == nil { return false }
            if let memberID = choice.secondaryCastMemberID, state.npcs.member(id: memberID) == nil { return false }
            if let contactID = choice.familyContactID,
               !state.family.contacts.contains(where: { $0.id == contactID }) { return false }
            return true
        }
    }
}

// MARK: - State-contingent system registry

enum SimulationSystemID: String, CaseIterable, Hashable {
    case world, education, athlete, progression, career, finance, assets, legal, prison, health, influence, mortality, social, cast
}

enum InstantSimulationSystemID: String, CaseIterable, Hashable {
    case effects, narrative, education, athlete, progression, influence, personality, social, recovery
}

/// The declaration order documents dependencies in the yearly tick.
/// Execution stays explicit where one phase consumes another phase's result.
enum YearlySimulationPhase: String, CaseIterable, Hashable {
    case world, education, athlete, progression, career, enterprise
    case criminalLegal, propertyPreparation, finance, propertySettlement
    case legal, prison, health, family, threads, personality
    case cast, mortality, influence, social, familyAppraisal, burnout

    var activationSystem: SimulationSystemID? {
        switch self {
        case .athlete: .athlete
        case .career, .enterprise: .career
        case .propertyPreparation, .propertySettlement: .assets
        case .finance: .finance
        case .legal: .legal
        case .prison: .prison
        case .cast: .cast
        case .mortality: .mortality
        case .social: .social
        case .world, .education, .progression, .criminalLegal, .health,
             .family, .threads, .personality, .influence, .familyAppraisal, .burnout: nil
        }
    }
}

/// A domain owns its mutations. Shared stat changes and cross-domain pressure
/// are returned for the coordinator to settle once. A plugin's `owner` is
/// descriptive only: the registry does not limit what `resolve` can change, so
/// each plugin needs a test of its writes.
struct YearlyDomainOutcome {
    var deltas = DeltaSummary()
    var bullets: [String] = []
    var consequences: [DomainConsequence] = []
}

struct YearlyDomainPlugin {
    let id: String
    let owner: ConsequenceDomain
    let after: YearlySimulationPhase
    let dependencies: [String]
    let isActive: (LifeState) -> Bool
    let resolve: (inout LifeState, YearContext) -> YearlyDomainOutcome
}

enum YearlyDomainRegistrationError: Error, Equatable {
    case emptyID
    case duplicateID(String)
    case unknownDependency(String, String)
    case laterPhaseDependency(String, String)
    case dependencyCycle(String)
}

/// Explicit registrations are validated once and executed at phase boundaries.
/// Dependencies order plugins within a phase and may refer to earlier phases.
struct YearlyDomainRegistry {
    private let pluginsByPhase: [YearlySimulationPhase: [YearlyDomainPlugin]]

    // Add production domain adapters here. Registration is explicit so release
    // builds and replay use the same set of systems.
    static let registeredPlugins: [YearlyDomainPlugin] = [
        YearlyDomainPlugin(
            id: "personality", owner: .identity, after: .personality, dependencies: [],
            isActive: { _ in true },
            resolve: { state, context in
                guard let change = PersonalitySystem.resolveYear(profile: &state.personality, age: context.age) else {
                    return YearlyDomainOutcome()
                }
                return YearlyDomainOutcome(bullets: ["Personality: \(change.flag.title)"])
            }
        ),
        YearlyDomainPlugin(
            id: "grandchildren", owner: .family, after: .family, dependencies: [],
            isActive: { GrandchildSystem.active($0) },
            resolve: { state, _ in GrandchildSystem.resolveYear(state: &state) }
        ),
        YearlyDomainPlugin(
            id: "loss", owner: .family, after: .family, dependencies: [],
            isActive: { LossSystem.active($0) },
            resolve: { state, _ in LossSystem.resolveYear(state: &state) }
        ),
        YearlyDomainPlugin(
            id: "activity-opportunities", owner: .career, after: .burnout, dependencies: [],
            isActive: { ActivityOpportunitySystem.active($0) },
            resolve: { state, _ in ActivityOpportunitySystem.resolveYear(state: &state) }
        )
    ]

    static let live: YearlyDomainRegistry = {
        do {
            return try YearlyDomainRegistry(plugins: registeredPlugins)
        } catch {
            preconditionFailure("Invalid yearly domain registration: \(error)")
        }
    }()

    init(plugins: [YearlyDomainPlugin]) throws {
        let phases = YearlySimulationPhase.allCases
        let ranks = Dictionary(uniqueKeysWithValues: phases.enumerated().map { ($0.element, $0.offset) })
        var byID: [String: YearlyDomainPlugin] = [:]
        for plugin in plugins {
            guard !plugin.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw YearlyDomainRegistrationError.emptyID
            }
            guard byID.updateValue(plugin, forKey: plugin.id) == nil else {
                throw YearlyDomainRegistrationError.duplicateID(plugin.id)
            }
        }
        for plugin in plugins {
            for dependency in plugin.dependencies {
                guard let other = byID[dependency] else {
                    throw YearlyDomainRegistrationError.unknownDependency(plugin.id, dependency)
                }
                guard ranks[other.after]! <= ranks[plugin.after]! else {
                    throw YearlyDomainRegistrationError.laterPhaseDependency(plugin.id, dependency)
                }
            }
        }
        var visiting: Set<String> = []
        var visited: Set<String> = []
        var ordered: [YearlySimulationPhase: [YearlyDomainPlugin]] = [:]
        func visit(_ plugin: YearlyDomainPlugin) throws {
            if visited.contains(plugin.id) { return }
            guard visiting.insert(plugin.id).inserted else {
                throw YearlyDomainRegistrationError.dependencyCycle(plugin.id)
            }
            for dependency in plugin.dependencies.sorted() {
                try visit(byID[dependency]!)
            }
            visiting.remove(plugin.id)
            visited.insert(plugin.id)
            ordered[plugin.after, default: []].append(plugin)
        }
        for phase in phases {
            for plugin in plugins.filter({ $0.after == phase }).sorted(by: { $0.id < $1.id }) {
                try visit(plugin)
            }
        }
        pluginsByPhase = ordered
    }

    func execute(after phase: YearlySimulationPhase, state: inout LifeState, world: WorldModifierSnapshot) -> YearlyPluginResults {
        var results = YearlyPluginResults()
        for plugin in pluginsByPhase[phase] ?? [] where plugin.isActive(state) {
            let context = YearContext(state: state, world: world)
            let outcome = plugin.resolve(&state, context)
            let applied = outcome.deltas.isEmpty
                ? DeltaSummary()
                : EffectResolutionSystem.apply(outcome.deltas, state: &state)
            if !outcome.consequences.isEmpty {
                LifeThreadSystem.open(outcome.consequences, state: &state)
            }
            results.deltas = results.deltas + applied
            results.bullets += outcome.bullets
        }
        return results
    }
}

struct YearlyPluginResults {
    var deltas = DeltaSummary()
    var bullets: [String] = []

    mutating func run(_ phase: YearlySimulationPhase, registry: YearlyDomainRegistry, state: inout LifeState, world: WorldModifierSnapshot) {
        let result = registry.execute(after: phase, state: &state, world: world)
        deltas = deltas + result.deltas
        bullets += result.bullets
    }
}

struct YearlySystemPlan: Equatable {
    let activeSystems: Set<SimulationSystemID>

    func runs(_ phase: YearlySimulationPhase) -> Bool {
        guard let system = phase.activationSystem else { return true }
        return activeSystems.contains(system)
    }

    /// Property ownership can change during finance settlement.
    func runs(_ phase: YearlySimulationPhase, in state: LifeState) -> Bool {
        if phase == .propertySettlement { return SystemRegistry.isActive(.assets, in: state) }
        return runs(phase)
    }
}

enum SystemRegistry {
    static let coreSystems: Set<SimulationSystemID> = [.world, .education, .progression, .health, .influence]

    static func isActive(_ system: SimulationSystemID, in state: LifeState) -> Bool {
        if coreSystems.contains(system) { return true }
        switch system {
        case .career, .finance:
            return state.lifeStage != .adolescence
        case .mortality:
            return state.character.age >= LifeLimits.lateLifeStart
        case .social:
            // Lightweight NPCs resolve only when a matching action/event asks
            // for them. The yearly social phase exists solely for partnership
            // drift and must not wake just because a background contact exists.
            return state.partner != nil
        case .cast:
            return state.npcs.hasYearlyWork(at: state.character.age)
        case .athlete:
            return state.athlete.isActive
        case .assets:
            return !state.assets.properties.isEmpty || state.assets.movableAssets.contains { $0.vehicle != nil }
        case .legal:
            return state.legal.firearmHeat > 0
                || state.legal.isUnderSupervision
                || AssetSystem.firearmExposure(assets: state.assets, legal: state.legal).totalRisk > 0
        case .prison:
            return state.prison.isIncarcerated
        case .world, .education, .progression, .health, .influence:
            return true
        }
    }

    static func activeSystems(in state: LifeState) -> Set<SimulationSystemID> {
        Set(SimulationSystemID.allCases.filter { isActive($0, in: state) })
    }

    static func yearlyPlan(in state: LifeState) -> YearlySystemPlan {
        YearlySystemPlan(activeSystems: activeSystems(in: state))
    }

    static func activeInstantSystems(for action: DomainAction, in state: LifeState) -> Set<InstantSimulationSystemID> {
        var active: Set<InstantSimulationSystemID> = [.effects, .narrative, .personality]
        if !action.influence.isEmpty { active.insert(.influence) }
        if let recovery = state.recovery {
            let canAffectRecovery = switch recovery.kind {
            case .financial: action.effects.cash != 0...0 || action.domainEffects?.finance != nil
            case .health: action.effects.health != 0...0 || action.domainEffects?.health != nil
            }
            if canAffectRecovery { active.insert(.recovery) }
        }
        if progressionActionIDs.contains(action.id) { active.insert(.progression) }
        if action.domainEffects?.education != nil { active.insert(.education) }
        if action.domainEffects?.athlete != nil { active.insert(.athlete) }
        let partnerRelevant = (state.partner != nil
            && (!action.partnerEffect.isEmpty || !action.personalityBranches.isEmpty))
            || (state.partner == nil && action.effects.gainsPartner)
        let npcRelevant = action.npcRole != nil || !action.npcPersonalityBranches.isEmpty || action.id == .addressJealousy
        if partnerRelevant || npcRelevant {
            active.insert(.social)
        }
        return active
    }

    private static let progressionActionIDs: Set<ActionID> = [
        .study, .attendClass, .joinClub, .skillCourse, .applyToCollege, .returnToEducation,
        .applyForBetterWork, .workShift
    ]
}

// MARK: - Education (high-school identity and postsecondary footing)

struct EducationYearOutcome: Equatable {
    var deltas = DeltaSummary()
    var bullets: [String] = []
    var milestoneHeadline: String?
    var milestoneDetail: String?
    var graduationTransition: SchoolGraduationTransition?
    var graduationOffers: [PostSchoolOffer] = []
    var followUp: EducationFollowUp?
    var consequences: [DomainConsequence] = []
}

enum AthleteTransitionEffect: Codable, Equatable {
    case chooseSport(AthleteSport)
}

enum EducationTransitionEffect: Codable, Equatable {
    case enroll(CollegeInstitution)
    case enrollAdultCommunity
    case chooseField(CollegeField)
    case choosePath(PostSchoolPath)
    case beginRecovery(EducationRecoveryKind)
    case resumeCollege
    case keepCurrentPath
    case transferToUniversity
    case finishCommunityCollege
    case recoverProbation
    case withdrawFromCollege
}

enum EducationFollowUp: Equatable {
    case chooseField
    case communityCompletion
    case probation
}

struct PostSchoolOffer: Equatable {
    let title: String
    let detail: String
    let transition: EducationTransitionEffect
}

struct EducationTransitionOutcome: Equatable {
    var finance = SchoolFinanceTransition()
    var career = SchoolCareerTransition()
    var headline: String?
    var detail: String?
    var followUp: EducationFollowUp?
}

struct SchoolFinanceTransition: Equatable {
    var studentDebtDelta = 0
    var cashDelta = 0
}

struct SchoolCareerTransition: Equatable {
    var beginsEntryWork = false
    var performanceDelta = 0
    var securityDelta = 0
}

struct SchoolGraduationTransition: Equatable {
    var finance = SchoolFinanceTransition()
    var career = SchoolCareerTransition()
}

struct SchoolLegacyModifiers: Codable, Equatable {
    var studyProgressBonus = 0
    var skillProgressBonus = 0
    var jobSearchChanceDelta = 0
    var socialActionDelta = 0
    var mentorEventWeight = 0
    var secondChanceEventWeight = 0
    var familyObligationEventWeight = 0
    var opportunityAccess = 0
    var socialConfidence = 0
    var burnoutPressure = 0
    var mentorAvailability = 0
    var familyObligationPressure = 0
    var recoveryResilience = 0
    var yearsRemaining = 0

    var isActive: Bool { yearsRemaining > 0 }

    private enum CodingKeys: String, CodingKey {
        case studyProgressBonus, skillProgressBonus, jobSearchChanceDelta, socialActionDelta
        case mentorEventWeight, secondChanceEventWeight, familyObligationEventWeight
        case opportunityAccess, socialConfidence, burnoutPressure, mentorAvailability
        case familyObligationPressure, recoveryResilience, yearsRemaining
    }

    init(
        studyProgressBonus: Int = 0,
        skillProgressBonus: Int = 0,
        jobSearchChanceDelta: Int = 0,
        socialActionDelta: Int = 0,
        mentorEventWeight: Int = 0,
        secondChanceEventWeight: Int = 0,
        familyObligationEventWeight: Int = 0,
        opportunityAccess: Int = 0,
        socialConfidence: Int = 0,
        burnoutPressure: Int = 0,
        mentorAvailability: Int = 0,
        familyObligationPressure: Int = 0,
        recoveryResilience: Int = 0,
        yearsRemaining: Int = 0
    ) {
        self.studyProgressBonus = studyProgressBonus
        self.skillProgressBonus = skillProgressBonus
        self.jobSearchChanceDelta = jobSearchChanceDelta
        self.socialActionDelta = socialActionDelta
        self.mentorEventWeight = mentorEventWeight
        self.secondChanceEventWeight = secondChanceEventWeight
        self.familyObligationEventWeight = familyObligationEventWeight
        self.opportunityAccess = opportunityAccess
        self.socialConfidence = socialConfidence
        self.burnoutPressure = burnoutPressure
        self.mentorAvailability = mentorAvailability
        self.familyObligationPressure = familyObligationPressure
        self.recoveryResilience = recoveryResilience
        self.yearsRemaining = yearsRemaining
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            studyProgressBonus: try c.decodeIfPresent(Int.self, forKey: .studyProgressBonus) ?? 0,
            skillProgressBonus: try c.decodeIfPresent(Int.self, forKey: .skillProgressBonus) ?? 0,
            jobSearchChanceDelta: try c.decodeIfPresent(Int.self, forKey: .jobSearchChanceDelta) ?? 0,
            socialActionDelta: try c.decodeIfPresent(Int.self, forKey: .socialActionDelta) ?? 0,
            mentorEventWeight: try c.decodeIfPresent(Int.self, forKey: .mentorEventWeight) ?? 0,
            secondChanceEventWeight: try c.decodeIfPresent(Int.self, forKey: .secondChanceEventWeight) ?? 0,
            familyObligationEventWeight: try c.decodeIfPresent(Int.self, forKey: .familyObligationEventWeight) ?? 0,
            opportunityAccess: try c.decodeIfPresent(Int.self, forKey: .opportunityAccess) ?? 0,
            socialConfidence: try c.decodeIfPresent(Int.self, forKey: .socialConfidence) ?? 0,
            burnoutPressure: try c.decodeIfPresent(Int.self, forKey: .burnoutPressure) ?? 0,
            mentorAvailability: try c.decodeIfPresent(Int.self, forKey: .mentorAvailability) ?? 0,
            familyObligationPressure: try c.decodeIfPresent(Int.self, forKey: .familyObligationPressure) ?? 0,
            recoveryResilience: try c.decodeIfPresent(Int.self, forKey: .recoveryResilience) ?? 0,
            yearsRemaining: try c.decodeIfPresent(Int.self, forKey: .yearsRemaining) ?? 0
        )
    }
}

struct EducationCredentialModifiers: Equatable {
    let kind: EducationCredentialKind
    let field: CollegeField?

    func jobSearchDelta(for track: CareerTrack) -> Int {
        let base: Int = switch kind {
        case .bachelorsDegree: 3
        case .associateDegree: 2
        case .professionalCertificate, .alternativeCredential, .legacyCredential: 1
        case .none: 0
        }
        guard let field else { return base }
        let matches: Bool = switch field {
        case .appliedTechnical: track == .office || track == .trades
        case .business: track == .office || track == .freelance
        case .peopleCreative: track == .careService || track == .freelance
        case .generalStudies: false
        }
        return base + (matches ? (kind == .bachelorsDegree ? 3 : 2) : 0)
    }

    var promotionDelta: Int {
        switch kind {
        case .bachelorsDegree: 4
        case .associateDegree: 2
        case .professionalCertificate, .alternativeCredential, .legacyCredential: 1
        case .none: 0
        }
    }
}

struct EducationChoiceEffect: Codable, Equatable {
    var academicStanding = 0
    var schoolBelonging = 0
    var teacherSupport = 0
    var futureReadiness = 0
    var schoolReputation = 0
    var activityStage: SchoolActivityStage? = nil
    var memoryKind: SchoolMemoryKind? = nil
    var memorySignificance = 0
    var flagsToAdd: Set<SchoolLegacyFlag>? = nil
    var collegeStanding = 0
    var campusBelonging = 0

    var isEmpty: Bool {
        academicStanding == 0 && schoolBelonging == 0 && teacherSupport == 0 && futureReadiness == 0
            && schoolReputation == 0 && activityStage == nil && memoryKind == nil && memorySignificance == 0
            && (flagsToAdd?.isEmpty ?? true) && collegeStanding == 0 && campusBelonging == 0
    }
}

extension EducationChoiceEffect {
    private enum CodingKeys: String, CodingKey {
        case academicStanding, schoolBelonging, teacherSupport, futureReadiness
        case schoolReputation, activityStage, memoryKind, memorySignificance, flagsToAdd
        case collegeStanding, campusBelonging
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        academicStanding = try c.decodeIfPresent(Int.self, forKey: .academicStanding) ?? 0
        schoolBelonging = try c.decodeIfPresent(Int.self, forKey: .schoolBelonging) ?? 0
        teacherSupport = try c.decodeIfPresent(Int.self, forKey: .teacherSupport) ?? 0
        futureReadiness = try c.decodeIfPresent(Int.self, forKey: .futureReadiness) ?? 0
        schoolReputation = try c.decodeIfPresent(Int.self, forKey: .schoolReputation) ?? 0
        activityStage = try c.decodeIfPresent(SchoolActivityStage.self, forKey: .activityStage)
        memoryKind = try c.decodeIfPresent(SchoolMemoryKind.self, forKey: .memoryKind)
        memorySignificance = try c.decodeIfPresent(Int.self, forKey: .memorySignificance) ?? 0
        flagsToAdd = try c.decodeIfPresent(Set<SchoolLegacyFlag>.self, forKey: .flagsToAdd)
        collegeStanding = try c.decodeIfPresent(Int.self, forKey: .collegeStanding) ?? 0
        campusBelonging = try c.decodeIfPresent(Int.self, forKey: .campusBelonging) ?? 0
    }
}

enum EducationSystem {
    private static let schoolEventIDs: Set<String> = [
        "freshman-lunch-table", "bullying-line-crossed", "sophomore-name-sticks", "school-date-invitation",
        "discipline-office", "junior-future-pressure", "part-time-school-week", "family-needs-school-hours",
        "activity-injury", "academic-burnout-week", "senior-last-night", "prom-cost",
        "activity-leadership", "activity-pushed-out", "hallway-rumor", "teacher-stays-late",
        "school-trip-cost", "activity-tryout", "friend-group-fracture", "recommendation-window"
    ]

    static func isHighSchoolEvent(_ id: String) -> Bool { schoolEventIDs.contains(id) }

    static func schoolEnvironment(for runSeed: UInt64) -> SchoolEnvironment {
        var mixed = runSeed &+ 0x9E3779B97F4A7C15
        mixed ^= mixed >> 30
        mixed &*= 0xBF58476D1CE4E5B9
        mixed ^= mixed >> 27
        mixed &*= 0x94D049BB133111EB
        mixed ^= mixed >> 31
        return SchoolEnvironment.allCases[Int(mixed % UInt64(SchoolEnvironment.allCases.count))]
    }

    static func schoolEnvironment(for runSeed: UInt64, birthplace: CityID?) -> SchoolEnvironment {
        guard let birthplace else { return schoolEnvironment(for: runSeed) }
        var rng = SimulationRandomStreams.npcStream(runSeed: runSeed, identity: "birthplace-school")
        let roll = rng.next(in: 1...100)
        // All school types remain possible in every settlement.
        let thresholds: (competitive: Int, affluent: Int, underfunded: Int, closeKnit: Int)
        switch birthplace.settlement {
        case .metro: thresholds = (40, 60, 80, 85)
        case .regionalCity: thresholds = (20, 35, 55, 85)
        case .smallTown: thresholds = (10, 20, 50, 90)
        }
        if roll <= thresholds.competitive { return .competitive }
        if roll <= thresholds.affluent { return .affluent }
        if roll <= thresholds.underfunded { return .underfunded }
        if roll <= thresholds.closeKnit { return .closeKnit }
        return .chaotic
    }

    static func generatedActivity(for state: LifeState) -> SchoolActivity {
        if state.personality.talent == .athletic { return .athletics }
        if state.personality.talent == .publicLeadership { return .service }
        if state.personality.current.drive >= 65 { return .academicTeam }
        if state.personality.current.sociability >= 60 { return .arts }
        let choices: [SchoolActivity] = [.athletics, .arts, .service, .academicTeam]
        return choices[Int((state.runSeed ^ 0x5343484F4F4C) % UInt64(choices.count))]
    }

    static func configureStartingScenario(environment: SchoolEnvironment, effect: EducationChoiceEffect, state: inout LifeState) {
        state.education.schoolEnvironment = environment
        apply(effect, state: &state)
    }

    static func currentSchoolPressure(for state: LifeState) -> String {
        let education = state.education
        switch education.schoolEnvironment {
        case .competitive where education.academicStanding < 60:
            return "Keeping up in a competitive school"
        case .underfunded where state.cash < 22000:
            return "Making do with less"
        case .closeKnit where education.schoolReputation < 40:
            return "Everyone knowing the same story"
        case .affluent where state.cash < 26000:
            return "The cost of fitting in"
        case .chaotic where education.schoolBelonging < 50:
            return "Staying out of the crossfire"
        default:
            break
        }
        switch min(3, max(0, state.character.age - 14)) {
        case 0:
            return education.schoolBelonging < 45 ? "Finding a place" : "Learning the social map"
        case 1:
            return education.schoolReputation < 40 ? "A reputation sticking" : "Deciding who to be"
        case 2:
            return education.academicStanding < 50 ? "Keeping the future open" : "Pressure about what comes next"
        default:
            return education.futureReadiness < 50 ? "Leaving without a clear map" : "Endings and next steps"
        }
    }

    static func primarySchoolRelationship(for state: LifeState) -> String {
        let peer = state.npcs[.friend]
        let adult = state.npcs[.teacher]
        if let peer, abs(peer.rapport) >= max(8, abs(adult?.rapport ?? 0)) {
            return "\(peer.rapport < 0 ? "Rival" : "Friend") · \(peer.name)"
        }
        if let adult {
            let role = state.education.activityStage == .leader || state.education.activityStage == .committed
                ? "Coach" : "Mentor"
            return "\(role) · \(adult.name)"
        }
        return "No defining relationship yet"
    }

    static func schoolEventWeight(eventID: String, baseWeight: Int, state: LifeState) -> Int {
        guard state.education.phase == .highSchool, state.lifeStage == .adolescence,
              schoolEventIDs.contains(eventID), baseWeight > 0 else { return baseWeight }
        var weight = baseWeight
        let grade = HighSchoolYear.allCases.firstIndex(of: state.education.highSchoolYear(for: state.character.age)) ?? 0
        let gradeEvents: [[String]] = [
            ["freshman-lunch-table", "bullying-line-crossed", "teacher-stays-late"],
            ["sophomore-name-sticks", "school-date-invitation", "hallway-rumor", "discipline-office"],
            ["junior-future-pressure", "part-time-school-week", "family-needs-school-hours", "activity-injury", "academic-burnout-week"],
            ["senior-last-night", "prom-cost", "recommendation-window", "activity-leadership"]
        ]
        if gradeEvents[grade].contains(eventID) { weight += 4 }

        let environmentEvents: [SchoolEnvironment: Set<String>] = [
            .competitive: ["junior-future-pressure", "academic-burnout-week", "recommendation-window", "activity-leadership"],
            .underfunded: ["school-trip-cost", "prom-cost", "part-time-school-week", "family-needs-school-hours", "discipline-office"],
            .closeKnit: ["freshman-lunch-table", "friend-group-fracture", "school-date-invitation", "teacher-stays-late", "senior-last-night"],
            .affluent: ["prom-cost", "school-trip-cost", "recommendation-window", "sophomore-name-sticks"],
            .chaotic: ["hallway-rumor", "bullying-line-crossed", "discipline-office", "activity-pushed-out", "friend-group-fracture"]
        ]
        if environmentEvents[state.education.schoolEnvironment]?.contains(eventID) == true { weight += 3 }
        if state.education.schoolReputation >= 65,
           ["school-date-invitation", "activity-leadership", "senior-last-night"].contains(eventID) { weight += 2 }
        if state.education.schoolReputation < 40,
           ["hallway-rumor", "bullying-line-crossed", "discipline-office", "sophomore-name-sticks"].contains(eventID) { weight += 2 }
        if state.education.activityStage == .joined || state.education.activityStage == .committed,
           ["activity-tryout", "activity-leadership", "activity-injury", "activity-pushed-out"].contains(eventID) { weight += 2 }
        if let friend = state.npcs[.friend], friend.rapport < -8,
           ["hallway-rumor", "bullying-line-crossed", "friend-group-fracture"].contains(eventID) { weight += 2 }
        if let teacher = state.npcs[.teacher], teacher.rapport >= 8,
           ["teacher-stays-late", "recommendation-window", "junior-future-pressure"].contains(eventID) { weight += 2 }
        return weight
    }

    static func resolve(_ effect: EducationActionEffect, state: inout LifeState) -> DomainActionResolution {
        var result = DomainActionResolution()
        guard state.education.phase == .highSchool, state.education.commitment == nil else { return result }
        switch effect {
        case .openCollegeOffers, .openRecoveryOffers:
            break
        case .focusGrades:
            state.education.commitment = .academics
            apply(EducationChoiceEffect(academicStanding: 8, teacherSupport: 2, futureReadiness: 5), state: &state)
            result.headline = "Grades Became The Priority"
            result.detail = "You organized the year around the transcript. The work is visible; so is the cost."
        case .findYourPeople:
            state.education.commitment = .belonging
            apply(EducationChoiceEffect(schoolBelonging: 10, futureReadiness: 1, schoolReputation: 3), state: &state)
            result.headline = "You Chose To Be Known"
            result.detail = "The social map still shifts, but you are no longer standing outside it."
        case .commitActivity:
            guard state.education.activityStage != .ended else { return result }
            state.education.commitment = .activity
            if state.education.activity == .none {
                state.education.activity = generatedActivity(for: state)
                state.education.activityStage = .joined
            } else if state.education.activityStage == .joined {
                state.education.activityStage = .committed
            }
            apply(EducationChoiceEffect(academicStanding: 1, schoolBelonging: 7, futureReadiness: 5, schoolReputation: 2), state: &state)
            result.headline = "Something After School Became Yours"
            result.detail = "The commitment takes time and gives your week an identity."
        case .helpAtHome:
            state.education.commitment = .home
            apply(EducationChoiceEffect(academicStanding: -4, schoolBelonging: -2, futureReadiness: -1), state: &state)
            result.headline = "Home Needed More From You"
            result.detail = "You carried real responsibility that the school record will never fully explain."
        }
        state.education.clamp()
        return result
    }

    static func apply(_ effect: EducationChoiceEffect?, state: inout LifeState) {
        guard let effect, !effect.isEmpty else { return }
        state.education.academicStanding += effect.academicStanding
        state.education.schoolBelonging += effect.schoolBelonging
        state.education.teacherSupport += effect.teacherSupport
        state.education.futureReadiness += effect.futureReadiness
        state.education.schoolReputation += effect.schoolReputation
        if let activityStage = effect.activityStage { state.education.activityStage = activityStage }
        state.education.legacyFlags.formUnion(effect.flagsToAdd ?? [])
        state.education.college.academicStanding += effect.collegeStanding
        state.education.college.campusBelonging += effect.campusBelonging
        state.education.clamp()
    }

    static func recordSchoolChoice(event: PresentedEvent, choice: EventChoice, state: inout LifeState) {
        guard state.education.phase == .highSchool,
              let kind = choice.educationEffect?.memoryKind else { return }
        let memory = SchoolMemory(
            eventID: event.id,
            headline: event.headline,
            choiceID: choice.id,
            choiceTitle: choice.title,
            age: state.character.age,
            kind: kind,
            significance: min(5, max(1, choice.educationEffect?.memorySignificance ?? 1))
        )
        state.education.schoolMemories.removeAll { $0.eventID == memory.eventID }
        state.education.schoolMemories.append(memory)
        state.education.clamp()
    }

    static func resolveYear(state: inout LifeState) -> EducationYearOutcome {
        var outcome = EducationYearOutcome()
        guard state.education.phase == .highSchool else {
            state.education.launchInfluenceYearsRemaining = state.character.age >= 18 && state.character.age <= 24
                ? max(0, 25 - state.character.age)
                : 0
            if state.education.college.isEnrolled {
                return resolveCollegeYear(state: &state)
            }
            if state.education.recovery.isActive {
                return resolveRecoveryYear(state: &state)
            }
            return outcome
        }
        let completedGrade = min(12, max(9, state.character.age - 6))
        let commitment = state.education.commitment
        if let commitment {
            state.education.commitmentYears[commitment, default: 0] += 1
        }
        switch commitment {
        case .academics:
            apply(EducationChoiceEffect(academicStanding: 4, schoolBelonging: -2, teacherSupport: 2, futureReadiness: 5), state: &state)
            outcome.deltas = DeltaSummary(health: -1)
        case .belonging:
            apply(EducationChoiceEffect(academicStanding: -1, schoolBelonging: 5, futureReadiness: 1), state: &state)
            outcome.deltas = DeltaSummary(love: 2, play: 1)
        case .activity:
            apply(EducationChoiceEffect(academicStanding: 1, schoolBelonging: 4, teacherSupport: 1, futureReadiness: 4), state: &state)
            outcome.deltas = DeltaSummary(play: 1, health: -1, rep: 1)
        case .home:
            apply(EducationChoiceEffect(academicStanding: -4, schoolBelonging: -2, futureReadiness: -1, flagsToAdd: [.carriedHomeLoad]), state: &state)
            outcome.deltas = DeltaSummary(cash: 2500, play: -2, health: -1)
        case nil:
            apply(EducationChoiceEffect(academicStanding: -6, schoolBelonging: -2, teacherSupport: -1, futureReadiness: -3), state: &state)
            outcome.deltas = DeltaSummary(play: 1)
        }
        outcome.bullets.append("Completed grade \(completedGrade)")
        outcome.bullets.append("Grades \(state.education.academicStanding) · belonging \(state.education.schoolBelonging) · future \(state.education.futureReadiness)")
        state.education.commitment = nil

        guard state.character.age >= 18 else { return outcome }
        let diploma = state.education.academicStanding >= 45
        state.education.highSchoolDiploma = diploma
        var transition = SchoolGraduationTransition()
        state.education.postSchoolPath = .undecided
        state.education.phase = .awaitingDecision
        state.flags.attendsSchool = false
        outcome.milestoneHeadline = diploma ? "High School Is Behind You" : "High School Did Not End Cleanly"
        outcome.milestoneDetail = diploma
            ? "Your record created real options. None of them chooses the life for you."
            : "You leave without the standard diploma. The detour is real, but work and a second chance remain open."
        finalizeLegacy(state: &state, transition: &transition)
        if state.education.legacyFlags.contains(.academicBurnout) {
            outcome.consequences.append(DomainConsequence(
                source: .education,
                target: .health,
                kind: .burnout,
                magnitude: .minor,
                openedAge: state.character.age,
                yearsRemaining: 4,
                headline: "Achievement Left A Health Cost",
                detail: "The record is strong, but the pressure you carried into graduation may still need recovery."
            ))
        }
        if state.education.legacyFlags.contains(.carriedHomeLoad) {
            outcome.consequences.append(DomainConsequence(
                source: .education,
                target: .family,
                kind: .familyConflict,
                magnitude: .minor,
                openedAge: state.character.age,
                yearsRemaining: 4,
                headline: "Home Still Counts On You",
                detail: "Responsibility learned in school can keep following you after the schedule changes."
            ))
        }
        outcome.graduationOffers = graduationOffers(for: state)
        outcome.graduationTransition = transition
        outcome.bullets.append("High school: \(diploma ? "diploma earned" : "alternative path")")
        outcome.bullets.append("Post-school decision waiting")
        if !diploma {
            outcome.consequences.append(DomainConsequence(
                source: .education,
                target: .career,
                kind: .majorDecision,
                magnitude: .major,
                openedAge: state.character.age,
                yearsRemaining: 5,
                headline: "Leaving School Narrowed The First Doors",
                detail: "Work remains possible, but the missing credential will shape early applications until you recover it."
            ))
        }
        return outcome
    }

    static func graduationOffers(for state: LifeState) -> [PostSchoolOffer] {
        guard state.education.highSchoolDiploma else {
            return [
                PostSchoolOffer(title: "Pursue an alternative credential", detail: "Keep a second-chance route alive.", transition: .choosePath(.alternativeCredential)),
                PostSchoolOffer(title: "Start working", detail: "Take immediate entry-level footing.", transition: .choosePath(.work)),
                PostSchoolOffer(title: "Stay undecided", detail: "Leave without inventing a permanent answer.", transition: .choosePath(.undecided))
            ]
        }
        let backed = state.education.teacherSupport >= 55
            || state.education.legacyFlags.contains(.recommendationEarned)
            || state.education.legacyFlags.contains(.mentorBacked)
        let scholarship = state.education.academicStanding >= 75
            && state.education.futureReadiness >= 70 && backed
        let publicQualified = state.education.academicStanding >= 55
            && state.education.futureReadiness >= 50
        let primary: PostSchoolOffer
        if scholarship {
            primary = PostSchoolOffer(title: "Take the scholarship", detail: "Begin university with two credits and minimal annual debt.", transition: .enroll(.scholarshipUniversity))
        } else if publicQualified {
            primary = PostSchoolOffer(title: "Choose public university", detail: "Take the direct degree route and its yearly cost.", transition: .enroll(.publicUniversity))
        } else {
            primary = PostSchoolOffer(title: "Choose community college", detail: "Start locally with a shorter credential target.", transition: .enroll(.communityCollege))
        }
        let alternatePath: PostSchoolPath = state.education.commitmentYears[.activity, default: 0] > 0
            ? .training : .work
        var offers = [primary]
        if primary.transition != .enroll(.communityCollege) {
            offers.append(PostSchoolOffer(title: "Start at community college", detail: "Take the lower-cost route with transfer still possible.", transition: .enroll(.communityCollege)))
        }
        offers.append(PostSchoolOffer(
            title: alternatePath == .training ? "Choose practical training" : "Start working",
            detail: alternatePath == .training ? "Build skills outside a degree track." : "Take immediate entry-level footing.",
            transition: .choosePath(alternatePath)
        ))
        if offers.count < 3 {
            offers.append(PostSchoolOffer(
                title: "Stay undecided",
                detail: "Keep every route open without adding debt.",
                transition: .choosePath(.undecided)
            ))
        }
        return Array(offers.prefix(3))
    }

    static func collegeOffers(for state: LifeState) -> [PostSchoolOffer] {
        guard state.education.highSchoolDiploma || state.education.hasAlternativeCredential,
              state.character.age <= 24 else { return [] }
        let publicQualified = state.education.academicStanding >= 55 && state.education.futureReadiness >= 50
        var offers: [PostSchoolOffer] = []
        if publicQualified {
            offers.append(PostSchoolOffer(title: "Enter public university", detail: "$45 student debt per enrolled year.", transition: .enroll(.publicUniversity)))
        }
        offers.append(PostSchoolOffer(title: "Enter community college", detail: "$20 student debt per enrolled year.", transition: .enroll(.communityCollege)))
        offers.append(PostSchoolOffer(title: "Keep your current path", detail: "Do not enroll this year.", transition: .keepCurrentPath))
        return Array(offers.prefix(3))
    }

    static func recoveryOffers(for state: LifeState) -> [PostSchoolOffer] {
        var offers: [PostSchoolOffer] = []
        if state.education.college.status == .withdrawn,
           state.education.college.institution != nil {
            offers.append(PostSchoolOffer(
                title: "Resume college",
                detail: "Keep every earned credit and the debt already created.",
                transition: .resumeCollege
            ))
        } else if state.education.highSchoolDiploma || state.education.hasAlternativeCredential {
            offers.append(PostSchoolOffer(
                title: "Enter community college",
                detail: "Start or restart a degree at the lower annual cost.",
                transition: .enrollAdultCommunity
            ))
        } else {
            offers.append(PostSchoolOffer(
                title: "Earn an alternative credential",
                detail: "Complete one short second-chance track without annual debt.",
                transition: .beginRecovery(.alternativeCredential)
            ))
        }
        if state.education.credentialKind != .professionalCertificate {
            offers.append(PostSchoolOffer(
                title: "Earn a technical certificate",
                detail: "Take a shorter applied route with $10 annual debt.",
                transition: .beginRecovery(.technicalCertificate)
            ))
        }
        offers.append(PostSchoolOffer(
            title: "Keep your current path",
            detail: "Leave the record open without enrolling now.",
            transition: .keepCurrentPath
        ))
        return Array(offers.prefix(3))
    }

    static func resolve(_ transition: EducationTransitionEffect, state: inout LifeState) -> EducationTransitionOutcome {
        var outcome = EducationTransitionOutcome()
        switch transition {
        case .enroll(let institution):
            state.education.college = CollegeState(
                status: .awaitingField,
                institution: institution,
                credits: institution == .scholarshipUniversity ? 2 : (institution == .publicUniversity ? 1 : 0),
                academicStanding: min(80, max(40, (state.education.academicStanding + state.education.futureReadiness) / 2)),
                campusBelonging: state.education.schoolBelonging
            )
            state.education.progress = state.education.college.credits
            state.education.phase = .postsecondary
            state.education.postSchoolPath = institution == .scholarshipUniversity ? .scholarship : .college
            state.flags.attendsSchool = true
            outcome.headline = "College Became A Real Commitment"
            outcome.detail = "The offer is accepted. Now you have to decide what the work is for."
            outcome.followUp = .chooseField
        case .enrollAdultCommunity:
            state.education.college = CollegeState(
                status: .awaitingField,
                institution: .communityCollege,
                academicStanding: min(70, max(45, state.stats.school)),
                campusBelonging: 45,
                adultReentryAge: state.character.age
            )
            state.education.recovery = EducationRecoveryState()
            state.education.phase = .postsecondary
            state.education.postSchoolPath = .college
            state.flags.attendsSchool = true
            outcome.headline = "School Became Possible Again"
            outcome.detail = "Community college begins with a clean schedule, not a clean history."
            outcome.followUp = .chooseField
        case .chooseField(let field):
            guard state.education.college.status == .awaitingField else { break }
            state.education.college.field = field
            state.education.college.status = .enrolled
            outcome.headline = "You Chose A Direction"
            outcome.detail = "\(field.title) becomes the center of the degree without deciding every job that follows."
        case .choosePath(let path):
            state.education.postSchoolPath = path
            state.education.phase = .leftSchool
            state.flags.attendsSchool = false
            switch path {
            case .training:
                outcome.career.performanceDelta = 5
                outcome.career.securityDelta = 8
            case .work:
                outcome.finance.cashDelta = EconomyPolicy.dollars(75)
                outcome.career.beginsEntryWork = true
                outcome.career.securityDelta = 5
            case .alternativeCredential:
                beginRecovery(.alternativeCredential, state: &state)
            case .undecided, .scholarship, .college:
                break
            }
            outcome.headline = "You Chose \(path.title)"
            outcome.detail = "The choice creates footing, not a permanent lock."
        case .beginRecovery(let kind):
            beginRecovery(kind, state: &state)
            outcome.headline = "A Second Chance Became Concrete"
            outcome.detail = "\(kind.title) is one short progress track. Study or attend class; no separate course ledger appears."
        case .resumeCollege:
            guard state.education.college.status == .withdrawn,
                  state.education.college.institution != nil else { break }
            state.education.college.status = .enrolled
            state.education.college.academicStanding = max(45, state.education.college.academicStanding)
            state.education.college.lastTuitionAge = nil
            state.education.college.adultReentryAge = state.character.age
            state.education.recovery = EducationRecoveryState()
            state.education.phase = .postsecondary
            state.flags.attendsSchool = true
            outcome.headline = "Your Credits Were Still There"
            outcome.detail = "The old credits and debt remain. A narrower schedule gives the degree another chance."
        case .keepCurrentPath:
            outcome.headline = "You Kept Your Current Path"
            outcome.detail = "The application closes without rewriting the footing you already built."
        case .transferToUniversity:
            state.education.college.institution = .publicUniversity
            state.education.college.status = .enrolled
            state.education.college.lastTuitionAge = nil
            state.education.phase = .postsecondary
            state.education.postSchoolPath = .college
            state.flags.attendsSchool = true
            outcome.headline = "Your Credits Moved With You"
            outcome.detail = "Eight credits transfer. The bachelor’s target and the higher yearly cost are now real."
        case .finishCommunityCollege:
            state.education.college.status = .completed
            state.education.phase = .leftSchool
            state.flags.attendsSchool = false
            outcome.headline = "The Associate Degree Is Yours"
            outcome.detail = "You leave college with a completed credential and the debt already created."
        case .recoverProbation:
            state.education.college.status = .enrolled
            state.education.college.academicStanding += 8
            outcome.headline = "You Stayed In The Program"
            outcome.detail = "The plan is narrower now, but the degree remains recoverable."
        case .withdrawFromCollege:
            state.education.college.status = .withdrawn
            state.education.phase = .leftSchool
            state.flags.attendsSchool = false
            outcome.headline = "You Stepped Away From College"
            outcome.detail = "The credits and debt remain. The unfinished degree does not become an invented credential."
        }
        state.education.clamp()
        return outcome
    }

    private static func beginRecovery(_ kind: EducationRecoveryKind, state: inout LifeState) {
        state.education.recovery = EducationRecoveryState(
            status: .active,
            kind: kind,
            startedAge: state.character.age
        )
        state.education.phase = .postsecondary
        state.education.postSchoolPath = kind == .alternativeCredential ? .alternativeCredential : .training
        state.flags.attendsSchool = true
    }

    static func credentialModifiers(for state: LifeState) -> EducationCredentialModifiers {
        EducationCredentialModifiers(kind: state.education.credentialKind, field: state.education.credentialField)
    }

    static func offerEvent(
        id: String,
        headline: String,
        detail: String,
        offers: [PostSchoolOffer]
    ) -> LifeEvent {
        let ids: [EventChoiceID] = [.focus, .accept, .decline]
        return LifeEvent(
            id: id,
            headline: headline,
            detail: detail,
            weight: { _ in 0 },
            choices: zip(ids, offers.prefix(3)).map { choiceID, offer in
                EventChoice(
                    id: choiceID,
                    title: offer.title,
                    detail: offer.detail,
                    effects: EffectRange(),
                    partnerEffect: PartnerEffect(),
                    narrative: offer.detail,
                    educationTransitionEffect: offer.transition
                )
            }
        )
    }

    static func followUpEvent(_ followUp: EducationFollowUp, state: LifeState) -> LifeEvent {
        switch followUp {
        case .chooseField:
            let ids: [EventChoiceID] = [.focus, .accept, .decline]
            return LifeEvent(
                id: "college-field-\(state.character.age)",
                headline: "Choose What You Will Study",
                detail: "A field changes which doors open more easily. It does not decide your whole career.",
                weight: { _ in 0 },
                choices: zip(ids, CollegeField.playerChoices).map { choiceID, field in
                    EventChoice(
                        id: choiceID,
                        title: field.title,
                        detail: "Build a credential around \(field.title.lowercased()).",
                        effects: EffectRange(),
                        partnerEffect: PartnerEffect(),
                        narrative: "You choose \(field.title.lowercased()) and accept the work that comes with it.",
                        educationTransitionEffect: .chooseField(field)
                    )
                }
            )
        case .communityCompletion:
            return LifeEvent(
                id: "community-completion-\(state.character.age)",
                headline: "Your Associate Degree Is Complete",
                detail: "Eight credits became a credential. Every credit can move with you, but the next cost is larger.",
                weight: { _ in 0 },
                choices: [
                    EventChoice(id: .accept, title: "Enter adult life", detail: "Leave college with the completed degree.", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You leave with a real credential and the debt already created.", educationTransitionEffect: .finishCommunityCollege),
                    EventChoice(id: .focus, title: "Transfer every credit", detail: "Continue toward a bachelor’s degree at public-university cost.", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "The credits transfer. The larger target and cost begin now.", educationTransitionEffect: .transferToUniversity)
                ]
            )
        case .probation:
            return LifeEvent(
                id: "college-probation-\(state.character.age)",
                headline: "College Put You On Probation",
                detail: "The record is slipping. The degree is still recoverable, but pretending otherwise is no longer an option.",
                weight: { _ in 0 },
                choices: [
                    EventChoice(id: .focus, title: "Narrow the plan", detail: "Accept support and stay enrolled.", effects: EffectRange(health: -1...0), partnerEffect: PartnerEffect(), narrative: "The plan gets smaller and more honest.", educationTransitionEffect: .recoverProbation),
                    EventChoice(id: .decline, title: "Withdraw", detail: "Stop adding tuition before the record gets worse.", effects: EffectRange(play: 1...2), partnerEffect: PartnerEffect(), narrative: "The credits and debt remain after the schedule disappears.", educationTransitionEffect: .withdrawFromCollege)
                ]
            )
        }
    }

    private static func resolveCollegeYear(state: inout LifeState) -> EducationYearOutcome {
        var outcome = EducationYearOutcome()
        guard state.education.college.status != .awaitingField else { return outcome }
        if state.character.age >= 25, state.education.college.adultReentryAge == nil {
            state.education.college.status = .withdrawn
            state.education.phase = .leftSchool
            state.flags.attendsSchool = false
            outcome.milestoneHeadline = "College Time Ran Out"
            outcome.milestoneDetail = "The credits remain on the record. No degree appears where the work did not finish."
            outcome.bullets.append("Left college with \(state.education.college.credits) credits")
            return outcome
        }
        guard let institution = state.education.college.institution else { return outcome }
        if state.education.college.lastTuitionAge != state.character.age {
            state.education.college.lastTuitionAge = state.character.age
            state.education.college.yearsEnrolled += 1
            var transition = SchoolGraduationTransition()
            transition.finance.studentDebtDelta = institution.annualDebt
            outcome.graduationTransition = transition
            outcome.bullets.append("College cost added $\(institution.annualDebt) student debt")
        }
        let priorAge = state.character.age - 1
        let studied = state.actionUsage[ActionID.study.rawValue] == priorAge
        let attended = state.actionUsage[ActionID.attendClass.rawValue] == priorAge
        if studied && attended {
            state.education.college.academicStanding += 4
        } else if !studied && !attended {
            state.education.college.academicStanding -= 8
        }
        state.education.college.clamp()
        state.education.progress = state.education.college.credits
        if state.education.college.credits >= institution.creditTarget,
           state.education.college.academicStanding >= 50 {
            state.education.credential = true
            state.education.credentialField = state.education.college.field
            state.education.college.status = .completed
            state.education.phase = .leftSchool
            state.flags.attendsSchool = false
            if institution == .communityCollege {
                state.education.credentialKind = .associateDegree
                outcome.milestoneHeadline = "Your Associate Degree Is Complete"
                outcome.milestoneDetail = "Eight credits became a real credential. You can enter adult life or transfer every credit."
                outcome.followUp = .communityCompletion
            } else {
                state.education.credentialKind = .bachelorsDegree
                outcome.milestoneHeadline = "You Finished The Degree"
                outcome.milestoneDetail = "The bachelor’s degree is real. The field helps, but it does not guarantee the life after it."
            }
            outcome.deltas.rep += institution == .communityCollege ? 1 : 2
        } else if state.education.college.academicStanding < 40 {
            state.education.college.status = .probation
            outcome.milestoneHeadline = "College Put You On Probation"
            outcome.milestoneDetail = "The record is slipping. You can narrow the plan, or leave before more debt accumulates."
            outcome.followUp = .probation
        }
        return outcome
    }

    private static func resolveRecoveryYear(state: inout LifeState) -> EducationYearOutcome {
        var outcome = EducationYearOutcome()
        guard let kind = state.education.recovery.kind else { return outcome }
        if state.education.recovery.lastCostAge != state.character.age {
            state.education.recovery.lastCostAge = state.character.age
            if kind.annualDebt > 0 {
                var transition = SchoolGraduationTransition()
                transition.finance.studentDebtDelta = kind.annualDebt
                outcome.graduationTransition = transition
                outcome.bullets.append("Education cost added $\(kind.annualDebt) student debt")
            }
        }
        outcome.bullets.append("\(kind.title): \(state.education.recovery.progress)/\(kind.target)")
        guard state.education.recovery.progress >= kind.target else { return outcome }

        state.education.recovery.status = .completed
        state.education.phase = .leftSchool
        state.flags.attendsSchool = false
        state.education.credential = true
        switch kind {
        case .alternativeCredential:
            if state.education.credentialKind == .none || state.education.credentialKind == .legacyCredential {
                state.education.credentialKind = .alternativeCredential
            }
            outcome.milestoneHeadline = "Your Second Chance Became Official"
            outcome.milestoneDetail = "The alternative credential is complete. Community college is now a real option, not an invented guarantee."
        case .technicalCertificate:
            if state.education.credentialKind != .associateDegree && state.education.credentialKind != .bachelorsDegree {
                state.education.credentialKind = .professionalCertificate
                state.education.credentialField = .appliedTechnical
            }
            outcome.milestoneHeadline = "The Technical Certificate Is Yours"
            outcome.milestoneDetail = "A short applied credential is complete. It helps matching work without locking every other route."
        }
        outcome.deltas.rep = 1
        state.education.clamp()
        return outcome
    }

    static func legacyModifiers(for state: LifeState) -> SchoolLegacyModifiers {
        let education = state.education
        let years = education.launchInfluenceYearsRemaining
        guard (18...24).contains(state.character.age), years > 0,
              education.hasSchoolLegacy, let snapshot = education.legacySnapshot else {
            return SchoolLegacyModifiers()
        }
        func scaled(_ value: Int) -> Int {
            Int((Double(value) * Double(years) / 7.0).rounded())
        }
        return SchoolLegacyModifiers(
            studyProgressBonus: min(2, max(-1, scaled(snapshot.studyProgressBonus))),
            skillProgressBonus: min(2, max(0, scaled(snapshot.skillProgressBonus))),
            jobSearchChanceDelta: min(8, max(-8, scaled(snapshot.jobSearchChanceDelta))),
            socialActionDelta: min(1, max(-1, scaled(snapshot.socialActionDelta))),
            mentorEventWeight: max(0, scaled(snapshot.mentorEventWeight)),
            secondChanceEventWeight: max(0, scaled(snapshot.secondChanceEventWeight)),
            familyObligationEventWeight: max(0, scaled(snapshot.familyObligationEventWeight)),
            opportunityAccess: min(12, max(-12, scaled(snapshot.opportunityAccess))),
            socialConfidence: min(8, max(-8, scaled(snapshot.socialConfidence))),
            burnoutPressure: min(8, max(0, scaled(snapshot.burnoutPressure))),
            mentorAvailability: min(10, max(0, scaled(snapshot.mentorAvailability))),
            familyObligationPressure: min(10, max(0, scaled(snapshot.familyObligationPressure))),
            recoveryResilience: min(8, max(0, scaled(snapshot.recoveryResilience))),
            yearsRemaining: years
        )
    }

    static func allowsPivotalReturn(role: NPCRole, eventID: String, state: LifeState) -> Bool {
        guard state.character.age >= 18, state.npcs[role]?.importance == .pivotal else { return false }
        switch role {
        case .teacher:
            return ["mentor-referral", "second-chance-application"].contains(eventID)
                && (state.education.legacyFlags.contains(.mentorBacked)
                    || state.education.legacyFlags.contains(.recommendationEarned))
        case .friend:
            return ["school-reunion", "old-rumor-resurfaces"].contains(eventID)
        case .boss:
            return false
        }
    }

    private static func finalizeLegacy(
        state: inout LifeState,
        transition: inout SchoolGraduationTransition
    ) {
        state.education.launchInfluenceYearsRemaining = 7
        if state.education.teacherSupport >= 55 { state.education.legacyFlags.insert(.mentorBacked) }
        if state.education.schoolBelonging >= 65 { state.education.legacyFlags.insert(.sociallyRooted) }
        if state.education.activity != .none { state.education.legacyFlags.insert(.activityIdentity) }
        if state.education.commitmentYears[.home, default: 0] >= 2 {
            state.education.legacyFlags.insert(.carriedHomeLoad)
            transition.career.securityDelta += 4
        }
        if state.education.commitmentYears[.academics, default: 0] >= 3, state.stats.health <= 55 {
            state.education.legacyFlags.insert(.academicBurnout)
        }
        if var teacher = state.npcs[.teacher], state.education.legacyFlags.contains(.mentorBacked) {
            teacher.importance = .pivotal
            state.npcs[.teacher] = teacher
        }
        if var friend = state.npcs[.friend], state.education.schoolBelonging >= 60 {
            friend.importance = .pivotal
            state.npcs[.friend] = friend
        }
        state.education.frozenDefiningMemory = state.education.schoolMemories.max {
            if $0.significance == $1.significance { return $0.age < $1.age }
            return $0.significance < $1.significance
        }
        state.education.clamp()
        state.education.legacySnapshot = makeLegacySnapshot(for: state)
    }

    private static func makeLegacySnapshot(for state: LifeState) -> SchoolLegacyModifiers {
        let education = state.education
        let academic: Int = if education.academicStanding >= 75 { 2 }
            else if education.academicStanding >= 60 { 1 }
            else if education.academicStanding < 45 { -1 }
            else { 0 }
        var jobSearch: Int = switch education.postSchoolPath {
        case .training: 8
        case .work: 4
        case .scholarship, .college: 2
        case .alternativeCredential: -8
        case .undecided: 0
        }
        if education.futureReadiness >= 75 { jobSearch += 2 }
        if education.futureReadiness < 40 { jobSearch -= 2 }
        let social = education.schoolBelonging >= 65 ? 1 : (education.schoolBelonging < 40 ? -1 : 0)
        let mentor = education.legacyFlags.contains(.mentorBacked) || education.legacyFlags.contains(.recommendationEarned) ? 8 : 0
        let training = education.postSchoolPath == .training ? 1 : 0
        let opportunity = jobSearch + (education.legacyFlags.contains(.recommendationEarned) ? 3 : 0)
        let socialConfidence = education.schoolBelonging >= 65 ? 6 : (education.schoolBelonging < 40 ? -6 : 0)
        let burnout = education.legacyFlags.contains(.academicBurnout) ? 6 : 0
        let mentorAvailability = mentor + (education.teacherSupport >= 70 ? 2 : 0)
        let familyPressure = education.legacyFlags.contains(.carriedHomeLoad) ? 7 : 0
        let resilience = education.futureReadiness >= 65 || education.legacyFlags.contains(.mentorBacked) ? 4 : 0
        return SchoolLegacyModifiers(
            studyProgressBonus: min(2, max(-1, academic)),
            skillProgressBonus: min(2, max(0, max(0, academic) + training)),
            jobSearchChanceDelta: min(8, max(-8, jobSearch)),
            socialActionDelta: min(1, max(-1, social)),
            mentorEventWeight: mentor,
            secondChanceEventWeight: education.postSchoolPath == .alternativeCredential ? 10 : 0,
            familyObligationEventWeight: education.commitmentYears[.home, default: 0] * 3,
            opportunityAccess: min(12, max(-12, opportunity)),
            socialConfidence: socialConfidence,
            burnoutPressure: burnout,
            mentorAvailability: min(10, max(0, mentorAvailability)),
            familyObligationPressure: familyPressure,
            recoveryResilience: resilience,
            yearsRemaining: 7
        )
    }
}

enum InfluenceSystem {
    static func record(action: DomainAction, state: inout LifeState) {
        state.influenceLedger.record(action: action, partnerExists: state.partner != nil)
        guard !action.influence.isEmpty else { return }
        let probe = state.influenceLedger.current
        let peak = max(probe.work, probe.family, probe.stability, probe.risk)
        state.momentum.intensity = min(5, max(state.momentum.intensity, peak))
    }

    static func closeYear(state: inout LifeState) -> YearInfluenceSnapshot {
        state.influenceLedger.closeYear(age: state.character.age)
    }

    static func focusNote(for snapshot: YearInfluenceSnapshot) -> String? {
        guard let actionID = snapshot.influentialAction else {
            if snapshot.scores.isEmpty { return "You did not push a clear focus this year." }
            return "Because of your focus on \(snapshot.scores.dominantLabel)."
        }
        let name = DomainActionRegistry.action(for: actionID).name.lowercased()
        return "Because of your focus — you kept choosing to \(name)."
    }
}

// MARK: - Athlete (high-school sport development)

struct AthleteYearOutcome: Equatable {
    var deltas = DeltaSummary()
    var bullets: [String] = []
    var graduationNote: String?
}

enum AthleteSystem {
    static func recreationalAvailability(in state: LifeState) -> Availability {
        guard ActivityOpportunitySystem.accessible(state), state.character.age >= 18 else { return .locked("Recreational sport opens after school") }
        guard state.health.physicalWellbeing >= 35 else { return .locked("Recover before playing") }
        guard state.athlete.recreationalRecord?.lastAge != state.character.age else { return .locked("Enough for this year — Age Up to refresh") }
        return .available
    }
    static func playRecreationally(state: inout LifeState) -> DomainActionResolution? {
        guard recreationalAvailability(in: state) == .available else { return nil }
        var history = state.athlete.recreationalRecord ?? ActivityExperienceRecord(skill: state.athlete.phase == .graduated ? state.athlete.skill / 2 : 0)
        let gain = state.randomStreams.action.next(in: 6...9) + (ActivityOpportunitySystem.hasAccess(.sport, in: state) ? 1 : 0)
        history.practice(age: state.character.age, gain: gain)
        state.athlete.recreationalRecord = history
        let delta = EffectResolutionSystem.apply(DeltaSummary(health: -1), state: &state)
        return DomainActionResolution(deltas: delta, headline: "You Played Outside Work", detail: "Recreational practice developed sporting experience. The physical effort took a little out of you.")
    }

    private static let sportActions: [AthleteActionEffect] = [
        .extraPractice, .filmStudy, .strengthWork
    ]

    static let practiceActions: [ActionID] = [.extraPractice, .filmStudy, .strengthWork]
    static let skillBudget = 10

    static func isPractice(_ id: ActionID) -> Bool {
        practiceActions.contains(id)
    }

    private static func practiceUses(in state: LifeState) -> Int {
        practiceActions.reduce(0) { $0 + state.actionUseCount(for: $1.rawValue) }
    }

    static func practiceStatus(in state: LifeState) -> ActivityCadenceStatus? {
        guard state.athlete.isActive else { return nil }
        let used = practiceUses(in: state)
        guard let window = state.athlete.practiceWindow, window.age == state.character.age else {
            // A pre-v63 season may already contain training. Let the old
            // year resolve it; never give a second grant mid-season.
            return used == 0 ? .fresh : .enough
        }
        if used >= window.capacity { return .enough }
        return used == 0 ? .fresh : (used == 1 ? .productive : .slowing)
    }

    static func practiceLockReason(for id: ActionID, in state: LifeState) -> String? {
        guard isPractice(id) else { return nil }
        if state.isGameOver || state.pendingEvent != nil { return "Finish the current moment first" }
        guard state.athlete.isActive, state.flags.attendsSchool,
              state.education.phase == .highSchool, state.lifeStage == .adolescence,
              (14...17).contains(state.character.age) else { return "Requires an active school sport" }
        if state.prison.isIncarcerated { return "Unavailable in prison" }
        if state.recovery != nil { return "Stabilize your recovery first" }
        if id != .filmStudy && (state.health.physicalWellbeing < 35 || state.athlete.injuryRisk >= 80) {
            return "Your body needs recovery — try film study or rest"
        }
        return nil
    }

    /// Athlete owns readiness and the earned-skill budget. The canonical action
    /// records supply family use counts; no second attempt counter is persisted.
    static func preparePractice(state: inout LifeState) {
        guard practiceStatus(in: state) == .fresh,
              state.athlete.practiceWindow?.age != state.character.age else { return }
        let readiness = (2 * state.health.physicalWellbeing + state.athlete.skill + state.athlete.practiceConsistency) / 4
            + (state.personality.talent == .athletic ? 8 : 0)
            - state.athlete.injuryRisk / 4 - state.career.burnout / 4
        let variation = state.randomStreams.action.next(in: -25...25)
        state.athlete.practiceWindow = AthletePracticeWindow(
            age: state.character.age,
            capacity: AdaptiveActivityCadence.capacity(readiness: readiness, variation: variation)
        )
    }

    /// Film still yields a small academic benefit once per year. Repeated
    /// film sessions develop sport skill, not grades. Physical costs remain.
    static func practiceEffects(_ effects: EffectRange, action: ActionID, state: LifeState) -> EffectRange {
        guard action == .filmStudy, state.usedActionThisAge(action) else { return effects }
        var result = effects
        result.school = min(0, effects.school.lowerBound)...min(0, effects.school.upperBound)
        return result
    }

    private static func developPractice(
        _ effect: AthleteActionEffect, state: inout LifeState
    ) -> (gain: Int, scale: Int)? {
        guard var window = state.athlete.practiceWindow, window.age == state.character.age else { return nil }
        // The coordinator has already marked the authoritative action use.
        let used = practiceUses(in: state)
        guard used > 0, used <= window.capacity else { return nil }
        let scale = AdaptiveActivityCadence.practiceScale(priorUses: used - 1, random: &state.randomStreams.action)
        let potential = state.athlete.naturalPotential ?? 35
        let headroom = max(0, potential - state.athlete.skill)
        let masteryScale = headroom <= 5 ? 50 : (headroom <= 15 ? 75 : 100)
        let base = state.randomStreams.action.next(in: effect == .extraPractice ? 4...6 : 3...5)
        let wellbeingScale = state.health.physicalWellbeing < 45 ? 75 : 100
        let rawGain = base * scale * masteryScale * wellbeingScale / 1_000_000
        let gain = min(headroom, max(0, skillBudget - window.earnedSkill), max(0, rawGain))
        state.athlete.skill += gain
        window.earnedSkill += gain
        state.athlete.practiceWindow = window
        return (gain, scale)
    }

    static func resolve(_ effect: AthleteActionEffect, state: inout LifeState) -> DomainActionResolution {
        var result = DomainActionResolution()
        guard state.education.phase == .highSchool,
              state.lifeStage == .adolescence,
              (14...17).contains(state.character.age) else { return result }

        var development: (gain: Int, scale: Int)?
        if sportActions.contains(effect) {
            guard let progress = developPractice(effect, state: &state) else {
                result.rejectionReason = "No practice opportunity remains this year"
                return result
            }
            development = progress
        }
        let scale = development?.scale ?? 100
        func scaled(_ value: Int) -> Int { value * scale / 100 }
        switch effect {
        case .openSportPicker:
            guard !state.athlete.isActive, state.education.commitment == nil else { return result }
            result.headline = "Choose Your Sport"
            result.detail = "Pick one team to commit to this school year. The work and tradeoffs start here."
        case .extraPractice:
            guard state.athlete.isActive else { return result }
            state.athlete.currentForm += scaled(3)
            state.athlete.injuryRisk += 8
            result.headline = "You Stayed After Practice"
            result.detail = "The extra reps helped. Your body has less room for another hard day."
        case .filmStudy:
            guard state.athlete.isActive else { return result }
            state.athlete.currentForm += scaled(2)
            state.athlete.coachTrust += scaled(3)
            state.athlete.injuryRisk -= scaled(3)
            result.headline = "The Game Slowed Down"
            result.detail = "You saw the next read sooner, and the staff noticed the preparation."
        case .strengthWork:
            guard state.athlete.isActive else { return result }
            state.athlete.currentForm += scaled(2)
            state.athlete.practiceConsistency += scaled(5)
            state.athlete.injuryRisk += 10
            result.headline = "Strength Work Added Up"
            result.detail = "You built a base for the season and asked more from your body."
        case .playForCoach:
            guard state.athlete.isActive else { return result }
            state.athlete.coachTrust += 12
            result.headline = "You Made The Coach's Trust"
            result.detail = "You took the role the team needed. Your own numbers may not be the whole story."
        case .protectBody:
            guard state.athlete.isActive else { return result }
            state.athlete.injuryRisk -= 20
            state.athlete.currentForm += 1
            result.headline = "You Gave Your Body Room"
            result.detail = "Recovery protects the season, even when it means missing some extra work."
        case .balanceSportsAndSchool:
            guard state.athlete.isActive else { return result }
            state.athlete.injuryRisk -= 8
            state.athlete.currentForm -= 2
            result.headline = "You Made Room For Life"
            result.detail = "School and friends got more of the week. Your place on the team may have to wait."
        }
        if let development {
            result.detail = (result.detail ?? "") + (development.gain > 0
                ? " Your sport skill improved." : " Your sport skill held steady.")
        }
        state.athlete.clamp()
        return result
    }

    static func sportSelectionEvent(state: LifeState) -> PresentedEvent? {
        guard !state.athlete.isActive,
              state.education.phase == .highSchool,
              state.education.commitment == nil,
              state.flags.attendsSchool,
              (14...17).contains(state.character.age) else { return nil }
        let choices = AthleteSport.allCases.enumerated().map { index, sport in
            let detail: String
            switch sport {
            case .football: detail = "A physical team game with a demanding weekly load."
            case .basketball: detail = "A high-visibility team game built around repeated movement."
            case .baseball: detail = "A long season where repetition and patience matter."
            }
            return EventChoice(
                id: [.accept, .focus, .decline][index],
                title: sport.title,
                detail: detail,
                effects: EffectRange(),
                partnerEffect: PartnerEffect(),
                narrative: "You committed to \(sport.title.lowercased()) this school year.",
                athleteTransitionEffect: .chooseSport(sport)
            )
        }
        let event = LifeEvent(
            id: "athlete-sport-selection-\(state.character.age)",
            headline: "Choose Your Sport",
            detail: "Choose one primary team. School and recovery still compete for your time.",
            weight: { _ in 0 },
            choices: choices
        )
        return PresentedEvent(event)
    }

    static func apply(_ transition: AthleteTransitionEffect, state: inout LifeState) {
        guard state.education.phase == .highSchool,
              state.education.commitment == nil,
              state.flags.attendsSchool,
              state.lifeStage == .adolescence,
              (14...17).contains(state.character.age),
              !state.athlete.isActive else { return }

        switch transition {
        case .chooseSport(let sport):
            var potentialRandom = SimulationRandomStreams.npcStream(
                runSeed: state.runSeed,
                identity: "athlete-potential-\(sport.rawValue)"
            )
            let talentBonus = state.personality.talent == .athletic ? 8 : 0
            let potential = min(98, potentialRandom.next(in: 22...88) + talentBonus)
            let startingSkill = min(potential, potentialRandom.next(in: 26...40) + (talentBonus > 0 ? 4 : 0))
            state.athlete = AthleteState(
                phase: .highSchool,
                sport: sport,
                naturalPotential: potential,
                skill: startingSkill,
                currentForm: startingSkill,
                previousForm: startingSkill,
                practiceConsistency: 20,
                coachTrust: min(75, max(25, state.education.teacherSupport)),
                injuryRisk: 12,
                teamRole: .bench,
                collegeInterest: .none,
                accolades: [],
                seasonsPlayed: 0,
                lastResolvedAge: 0
            )
            state.education.commitment = .activity
            state.education.activity = .athletics
            state.education.activityStage = .committed
            state.education.legacyFlags.insert(.activityIdentity)
        }
        state.athlete.clamp()
    }

    static func resolveYear(state: inout LifeState) -> AthleteYearOutcome {
        var outcome = AthleteYearOutcome()
        guard state.athlete.isActive else { return outcome }
        let seasonAge = state.character.age - 1
        guard (14...17).contains(seasonAge), state.athlete.lastResolvedAge != seasonAge else { return outcome }

        let actionCounts = Dictionary(uniqueKeysWithValues: (practiceActions + [.protectAthleteBody, .playForCoach]).map { action in
            (action, useCount(action, age: seasonAge, state: state))
        })
        let immediatePractice = state.athlete.practiceWindow?.age == seasonAge
        let trainingCount = sportActions.reduce(0) { total, effect in
            total + useCount(for: effect, counts: actionCounts)
        }
        let restCount = actionCounts[.protectAthleteBody, default: 0]
        let consistencyChange = trainingCount > 0
            ? (immediatePractice ? 16 + (trainingCount - 1) * 8 : trainingCount * 16)
            : -12
        state.athlete.practiceConsistency += consistencyChange

        let potential = state.athlete.naturalPotential ?? 35
        let health = state.health.physicalWellbeing
        let academics = state.education.academicStanding
        let potentialFactor = 0.62 + Double(potential) / 260
        let consistencyFactor = 0.55 + Double(state.athlete.practiceConsistency) / 220
        let healthFactor = 0.58 + Double(health) / 240
        let coachFactor = 0.72 + Double(state.education.teacherSupport + state.athlete.coachTrust) / 520
        let eligibilityFactor = academics < 38 ? 0.72 : 1.0
        var seasonRandom = SimulationRandomStreams.npcStream(
            runSeed: state.runSeed,
            identity: "athlete-season-\(seasonAge)-\(state.athlete.sport?.rawValue ?? "none")"
        )
        let headroom = max(0, potential - state.athlete.skill)
        // New seasons already settled training at the moment of practice.
        // Keep ordinary season experience, not a second reward for the taps.
        // Old in-progress seasons retain their original deferred development.
        let baseGrowth = immediatePractice ? 1 : 1 + trainingCount * 3
        let growth = min(
            headroom,
            max(0, Int((Double(baseGrowth) * potentialFactor * consistencyFactor * healthFactor * coachFactor * eligibilityFactor).rounded()) + seasonRandom.next(in: -2...3))
        )
        state.athlete.skill += growth
        state.athlete.previousForm = state.athlete.currentForm
        let formNoise = seasonRandom.next(in: -7...7)
        state.athlete.currentForm = state.athlete.skill
            + (health - 50) / 4
            + (state.athlete.coachTrust - 50) / 12
            + formNoise

        let physicalCount = immediatePractice
            ? actionCounts[.extraPractice, default: 0] + actionCounts[.strengthWork, default: 0]
            : trainingCount
        let exposure = physicalCount * 5 + max(0, state.athlete.injuryRisk - 35) / 4
        state.athlete.injuryRisk += exposure - restCount * 16 - (trainingCount == 0 ? 4 : 0)
        let injuryChance = min(72, max(0, state.athlete.injuryRisk + max(0, 50 - health) / 2 + (physicalCount > 2 ? 6 : 0)))
        if injuryChance >= 25, seasonRandom.next(in: 1...100) <= injuryChance {
            state.athlete.skill -= 3
            state.athlete.currentForm -= 12
            state.athlete.injuryRisk -= 18
            outcome.deltas.health -= health < 50 ? 3 : 1
            outcome.bullets.append("A strain disrupted the season")
        }

        if actionCounts[.playForCoach, default: 0] > 0 { state.athlete.coachTrust += 4 }
        if trainingCount > 0, state.athlete.currentForm >= state.athlete.previousForm { state.athlete.coachTrust += 2 }
        let performance = (state.athlete.skill + state.athlete.currentForm) / 2
            - (academics < 38 ? 10 : 0)
        state.athlete.teamRole = role(for: performance)
        if performance >= 60, seasonRandom.next(in: 1...100) <= 35 {
            state.athlete.accolades.append(.allConference)
        }
        if performance >= 74, seasonRandom.next(in: 1...100) <= 12 {
            state.athlete.accolades.append(.stateChampion)
        }
        updateInterest(state: &state.athlete, performance: performance, potential: potential, random: &seasonRandom)
        state.athlete.seasonsPlayed += 1
        state.athlete.lastResolvedAge = seasonAge
        state.athlete.practiceWindow = nil

        if trainingCount > 0 { outcome.bullets.append("Sport practice · skill \(state.athlete.skill) · form \(state.athlete.currentForm)") }
        outcome.bullets.append("Team role: \(state.athlete.teamRole.title.lowercased())")

        if seasonAge == 17 {
            state.athlete.phase = .graduated
            if state.education.highSchoolDiploma {
                updateInterest(state: &state.athlete, performance: performance, potential: potential, random: &seasonRandom, graduation: true)
                outcome.graduationNote = switch state.athlete.collegeInterest {
                case .strong: "Your senior season drew strong college interest. It is a signal, not an offer."
                case .local: "A few local programs may be watching. Interest is not an offer."
                case .none: "No college sports interest came through this season."
                }
            } else {
                state.athlete.collegeInterest = .none
                outcome.graduationNote = "The sports season ended with high school; no college sports interest is recorded."
            }
            outcome.bullets.append("High-school sports record closed")
        }
        state.athlete.clamp()
        return outcome
    }

    static func coachNote(for athlete: AthleteState, state: LifeState) -> String {
        if athlete.injuryRisk >= 65 || state.health.physicalWellbeing < 40 {
            return "Coach: Take recovery seriously before the next hard stretch."
        }
        if athlete.practiceConsistency >= 65 && athlete.currentForm >= athlete.previousForm {
            return "Coach: Your steady work is starting to show."
        }
        if athlete.coachTrust >= 65 {
            return "Coach: The staff trusts you with more responsibility."
        }
        if athlete.practiceConsistency < 35 {
            return "Coach: The flashes are there; consistency still matters."
        }
        return "Coach: Keep earning your place one week at a time."
    }

    static func ceilingDescription(for athlete: AthleteState) -> String {
        switch athlete.naturalPotential ?? 0 {
        case 78...: "High ceiling"
        case 55..<78: "Room to grow"
        default: "Ceiling is still unclear"
        }
    }

    private static func useCount(_ action: ActionID, age: Int, state: LifeState) -> Int {
        if let record = state.actionUseRecords[action.rawValue], record.age == age { return record.count }
        return state.actionUsage[action.rawValue] == age ? 1 : 0
    }

    private static func useCount(for effect: AthleteActionEffect, counts: [ActionID: Int]) -> Int {
        switch effect {
        case .extraPractice: counts[.extraPractice, default: 0]
        case .filmStudy: counts[.filmStudy, default: 0]
        case .strengthWork: counts[.strengthWork, default: 0]
        default: 0
        }
    }

    private static func role(for performance: Int) -> AthleteTeamRole {
        switch performance {
        case 75...: .star
        case 58..<75: .starter
        case 42..<58: .rotation
        default: .bench
        }
    }

    private static func updateInterest(
        state athlete: inout AthleteState,
        performance: Int,
        potential: Int,
        random: inout SeededRandom,
        graduation: Bool = false
    ) {
        if performance >= 72, potential >= 72, random.next(in: 1...100) <= (graduation ? 55 : 35) {
            athlete.collegeInterest = .strong
        } else if performance >= 50, potential >= 48,
                  athlete.collegeInterest == .none,
                  random.next(in: 1...100) <= (graduation ? 65 : 45) {
            athlete.collegeInterest = .local
        }
    }
}

// MARK: - Progression (life stage, school exit, work ladder)

struct ProgressionOutcome: Equatable {
    var deltas = DeltaSummary()
    var bullets: [String] = []
    var stageTransition: LifeStage?
    var milestoneHeadline: String?
    var milestoneDetail: String?
}

enum ProgressionSystem {
    /// Apply education and career consequences owned by an instant action.
    static func resolve(action: DomainAction, state: inout LifeState) {
        switch action.id {
        case .study, .attendClass:
            let gain = max(1, 2 + EducationSystem.legacyModifiers(for: state).studyProgressBonus)
            if state.education.college.isEnrolled {
                state.education.college.credits += gain
                state.education.progress = state.education.college.credits
            } else if state.education.recovery.isActive {
                state.education.recovery.progress += gain
                state.education.recovery.clamp()
                state.education.progress = state.education.recovery.progress
            } else {
                state.education.progress += gain
                if state.education.progress >= 12, state.stats.school >= 60 {
                    state.education.credential = true
                    if state.education.credentialKind == .none { state.education.credentialKind = .legacyCredential }
                }
            }
        case .joinClub:
            if state.education.college.isEnrolled {
                state.education.college.campusBelonging += 5
                state.education.college.clamp()
            }
        case .skillCourse:
            state.education.progress += 1 + EducationSystem.legacyModifiers(for: state).skillProgressBonus
            if state.education.progress >= 12, state.stats.school >= 55 {
                state.education.credential = true
                state.education.credentialKind = .professionalCertificate
            }
        case .applyForBetterWork:
            guard state.education.credential else { return }
            state.flags.hasJob = true
            state.career.level = .established
            state.career.lastTransition = .promoted
            if var boss = state.npcs[.boss] {
                boss.importance = .pivotal
                state.npcs[.boss] = boss
            }
        case .workShift:
            if state.job.tier == .unemployed || (action.id == .workShift && state.job.tier == .retired) {
                state.career.level = .entry
                state.career.lastTransition = .hired
            }
            state.flags.hasJob = true
        default:
            break
        }
    }

    /// Apply age-driven stage, graduation, retirement, and light career drift.
    static func resolveYear(state: inout LifeState) -> ProgressionOutcome {
        var outcome = ProgressionOutcome()
        let previous = state.lifeStage
        let next = LifeStage.stage(for: state.character.age)
        if next != previous {
            state.lifeStage = next
            outcome.stageTransition = next
            outcome.bullets.append("Entered \(next.title) (\(next.ageBand))")
        } else {
            state.lifeStage = next
        }

        // Education → leave school
        if state.flags.attendsSchool, state.education.phase == .postsecondary,
           !state.education.college.isEnrolled {
            let ready = state.education.credential
                || state.character.age >= 24
            if ready {
                state.flags.attendsSchool = false
                if state.education.credential || state.education.progress >= 12 {
                    outcome.milestoneHeadline = "You Graduated Into The World"
                    outcome.milestoneDetail = "School closed behind you. The credential — or the hours — now have to earn their keep."
                    outcome.bullets.append("Left school")
                    if state.education.credential { outcome.deltas.rep += 2 }
                } else {
                    outcome.milestoneHeadline = "You Stepped Away From School"
                    outcome.milestoneDetail = "The classroom is no longer the center. Work and life take the open hours."
                    outcome.bullets.append("Left school without a full credential")
                }
            }
        }

        return outcome
    }

    static func stageTransitionEvent(_ stage: LifeStage) -> LifeEvent {
        LifeEvent(
            id: "stage-\(stage.rawValue)",
            headline: stage.transitionHeadline,
            detail: stage.transitionDetail,
            weight: { _ in 0 },
            choices: [
                EventChoice(
                    id: .accept,
                    title: "Face this chapter",
                    detail: stage.focusLine,
                    effects: EffectRange(),
                    partnerEffect: PartnerEffect(),
                    narrative: "You step into \(stage.title.lowercased()) with your eyes open."
                )
            ]
        )
    }
}

// MARK: - Finance

enum FinanceSystem {
    static func applyStoryAdjustment(stress: Int, setBudget: Bool, state: inout LifeState) {
        state.finance.financialStress += stress
        if setBudget { state.finance.economy.budgetAge = state.character.age }
        state.finance.clamp()
    }

    static func applyPropertySettlement(_ outcome: AssetYearOutcome, state: inout LifeState) {
        _ = transact(.init(amount: outcome.cashSettlement, purpose: .household), state: &state)
        if outcome.lostPrimary { state.finance.economy.temporaryHousing = true }
    }

    static func applySchoolTransition(
        _ transition: SchoolFinanceTransition,
        state: inout LifeState
    ) -> DeltaSummary {
        state.finance.studentDebt += transition.studentDebtDelta
        state.finance.clamp()
        return EffectResolutionSystem.apply(DeltaSummary(cash: transition.cashDelta), state: &state)
    }

    @discardableResult
    static func applyMedicalImpact(
        _ impact: MedicalFinanceImpact,
        state: inout LifeState,
        world: WorldModifierSnapshot
    ) -> Int {
        let charge = max(0, Int((Double(impact.requestedDebtCharge) * world.medicalDebtMultiplier).rounded()))
        state.finance.medicalDebt += charge
        state.finance.clamp()
        return charge
    }

    static func yearlySettlement(
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil,
        assets: AssetFinancialSnapshot? = nil
    ) -> SystemYearDeltas {
        let trace = SimulationTrace.begin("Finance Settlement")
        defer { SimulationTrace.end("Finance Settlement", trace) }
        return settleEconomy(state: &state, world: world ?? WorldSystem.modifiers(for: state.world))
    }

    static func scaledPay(state: LifeState, world: WorldModifierSnapshot? = nil) -> (income: Int, cost: Int) {
        let policy = world ?? WorldSystem.modifiers(for: state.world)
        return (EconomyCalculator.grossHousehold(state, world: policy), EconomyCalculator.essentialCost(state, world: policy))
    }

    static func projection(state: LifeState, world: WorldModifierSnapshot) -> (income: Int, costs: Int) {
        let d = EconomyCalculator.forecast(state).detail
        let income = d.earnings + d.partnerEarnings + d.support + d.pension + d.rentalIncome + d.retirementDraw
        return (income, income - d.expectedNet)
    }

    static func openFinancialRecoveryIfNeeded(state: inout LifeState) -> Bool {
        if state.recovery?.kind == .financial { state.recovery = nil }
        return false
    }
}

// MARK: - Health (yearly decay, not mortality)

enum HealthSystem {
    static func applyVentureImpact(_ outcome: VentureYearOutcome, state: inout LifeState) {
        state.stats.health += outcome.health
    }

    static func yearlyDrift(
        state: inout LifeState,
        world: WorldModifierSnapshot? = nil
    ) -> SystemYearDeltas {
        var result = SystemYearDeltas()
        let policy = world ?? WorldSystem.modifiers(for: state.world)
        var healthChange: Int
        var playChange = -1
        var looksChange = 0

        switch state.lifeStage {
        case .adolescence:
            healthChange = 0
            playChange = 0
        case .launch:
            healthChange = -1
        case .build:
            healthChange = state.character.age >= 35 ? -2 : -1
        case .pressure:
            healthChange = -2
            looksChange = state.character.age >= 50 ? -1 : 0
            playChange = -1
        case .legacy:
            healthChange = state.stats.health < 40 ? -3 : -2
            looksChange = -1
            playChange = -1
        }
        healthChange += policy.annualHealthDrift
        let continuityPressure = LifeThreadSystem.pressure(on: .health, state: state)
        if continuityPressure > 0 {
            healthChange -= min(3, max(1, continuityPressure / 3))
            result.notes.append("An unresolved life pressure is wearing on your health.")
        }

        result.deltas = EffectResolutionSystem.apply(
            DeltaSummary(play: playChange, health: healthChange, looks: looksChange),
            state: &state
        )
        let appliedHealth = result.deltas.health
        result.bullets.append("Health \(appliedHealth > 0 ? "+" : "")\(appliedHealth)")
        if state.health.overall <= 30 {
            result.consequences.append(contentsOf: [
                DomainConsequence(
                    source: .health, target: .career, kind: .illness, magnitude: .major,
                    openedAge: state.character.age, yearsRemaining: 3,
                    headline: "Health is limiting work capacity",
                    detail: "Low physical and mental margin are narrowing what you can sustain at work."
                ),
                DomainConsequence(
                    source: .health, target: .family, kind: .illness, magnitude: .minor,
                    openedAge: state.character.age, yearsRemaining: 3,
                    headline: "Illness changed the family load",
                    detail: "The household is absorbing more care and less available energy than before."
                )
            ])
        }
        return result
    }

    static func openHealthRecoveryIfNeeded(state: inout LifeState) -> Bool {
        if state.stats.health <= 0 {
            state.stats.health = 0
            state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
            return true
        }
        // Late-life critical also opens recovery if health very low
        if state.lifeStage == .legacy, state.stats.health <= 12 {
            state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
            return true
        }
        return false
    }

    static func resolveRecoveryIfPossible(state: inout LifeState) -> String? {
        guard let recovery = state.recovery else { return nil }
        // One strong stabilizing action should clear a crisis (no multi-shift farm required).
        let recovered = recovery.kind == .financial ? state.cash > -350 : state.stats.health > 12
        if recovered {
            state.recovery = nil
            return "You created enough room to keep going."
        }
        return nil
    }
}

// MARK: - Mortality

struct MortalityOutcome: Equatable {
    var pressure: MortalityPressure
    var died = false
    var endReason: EndReason?
    var warning: String?
    var bullets: [String] = []
}

enum MortalitySystem {
    static func deathNarrative(reason: EndReason, state: LifeState) -> String {
        switch reason {
        case .naturalCauses:
            return "The years ran out gently and completely. Health \(state.stats.health) at age \(state.character.age)."
        case .maximumAge:
            return "You reached the far edge of a long life. The story closes at \(LifeLimits.maximumAge)."
        case .unresolvedHealthCrisis:
            return "Your health crisis could not be stabilized."
        case .unresolvedFinancialCrisis:
            return "Your financial crisis could not be stabilized."
        case .prisonKilling:
            return "A rival found you inside. The institution became the final chapter."
        }
    }

    static func evaluate(state: inout LifeState) -> MortalityOutcome {
        var outcome = MortalityOutcome(pressure: .stable)
        let age = state.character.age
        let health = state.stats.health

        // Hard ceiling
        if age >= LifeLimits.maximumAge {
            outcome.died = true
            outcome.endReason = .maximumAge
            outcome.pressure = .critical
            outcome.bullets.append("Maximum age reached")
            state.mortalityPressure = .critical
            return outcome
        }

        if age < LifeLimits.lateLifeStart {
            outcome.pressure = .stable
            state.mortalityPressure = .stable
            return outcome
        }

        // Visible pressure band
        if health <= 25 || age >= 85 {
            outcome.pressure = .critical
        } else if health <= 45 || age >= 75 {
            outcome.pressure = .vulnerable
        } else {
            outcome.pressure = .stable
        }
        state.mortalityPressure = outcome.pressure

        if outcome.pressure == .vulnerable {
            outcome.warning = "Mortality pressure is rising — health \(health) at age \(age)."
            outcome.bullets.append("Vulnerable")
        } else if outcome.pressure == .critical {
            outcome.warning = "Critical mortality pressure — the next hard year may be the last."
            outcome.bullets.append("Critical")
        }

        // Seeded natural death chance (telegraphed by pressure)
        var chance = 0
        switch outcome.pressure {
        case .stable:
            chance = age >= 80 ? 4 : 1
        case .vulnerable:
            chance = 8 + (age - 65) / 3
        case .critical:
            chance = 18 + (age - 65) / 2 + max(0, 30 - health)
        }
        chance = min(55, chance)
        let roll = state.randomStreams.mortality.next(in: 1...100)
        if roll <= chance {
            outcome.died = true
            outcome.endReason = .naturalCauses
            outcome.bullets.append("Natural death")
        }
        return outcome
    }
}

// MARK: - What matters this year (glance helper)

struct WhatMattersItem: Identifiable, Equatable {
    let id: String
    let pressureLabel: String
    let actionName: String
    let reason: String
    /// Domain to open when the player taps this row.
    let domain: Domain
    /// Preferred instant to run (if available).
    let suggestedAction: ActionID?
}

enum WhatMattersResolver {
    static func items(for state: LifeState, limit: Int = 3) -> [WhatMattersItem] {
        var items: [WhatMattersItem] = []

        if state.recovery?.kind == .financial {
            items.append(item("rec-f", "Cash crisis", "Work a shift", "Recover before advancing another year.", .cash, .workShift))
        }
        if state.recovery?.kind == .health {
            items.append(item("rec-h", "Health crisis", "Rest", "Recover before advancing another year.", .health, .rest))
        }
        if state.mortalityPressure != .stable {
            items.append(item("mort", state.mortalityPressure == .critical ? "Critical health" : "Health at risk", "Seek care", state.mortalityPressure.detail, .health, .seekCare))
        }
        if state.cash < 8000 && state.lifeStage != .adolescence {
            let action: ActionID = state.job.tier.isEmployed && state.job.tier != .retired ? .workShift : .budget
            items.append(item("cash", "Low cash", DomainActionRegistry.action(for: action).name, "You have \(MoneyText.exact(state.cash)) available.", .cash, action))
        }
        if state.stats.health < 45 {
            items.append(item("health", "Low health", "Rest", "Health \(state.stats.health).", .health, .rest))
        }
        if let partner = state.partner, partner.resentment >= 40 || partner.bond < 40 {
            let action: ActionID = partner.resentment >= 50 ? .repairConflict : .reachOut
            items.append(item("love", "Home tension", DomainActionRegistry.action(for: action).name, "\(partner.name) needs presence.", .love, action))
        }
        if state.flags.attendsSchool, state.stats.school < 50 {
            let action: ActionID = state.lifeStage == .adolescence ? .focusGrades : .study
            items.append(item("school", "Grades slipping", DomainActionRegistry.action(for: action).name, "Smart \(state.stats.school).", .school, action))
        }
        if state.education.phase == .highSchool, state.education.commitment == nil {
            let action: ActionID = state.education.schoolBelonging < state.education.academicStanding ? .findYourPeople : .focusGrades
            items.append(item("school-focus", "This school year", DomainActionRegistry.action(for: action).name, "Choose what gets your limited time.", .school, action))
        }
        if state.education.college.isEnrolled {
            items.append(item("cred", "College credits", "Study", "Progress \(state.education.college.credits)/\(state.education.college.creditTarget).", .school, .study))
        } else if state.education.recovery.isActive, let kind = state.education.recovery.kind {
            items.append(item("recovery-education", kind.title, "Study", "Progress \(state.education.recovery.progress)/\(kind.target).", .school, .study))
        } else if state.education.phase == .postsecondary, !state.education.credential, state.flags.attendsSchool {
            items.append(item("cred", "Credential", "Study", "Progress \(state.education.progress)/12.", .school, .study))
        }
        if !state.flags.attendsSchool, state.stats.school < 55, state.lifeStage != .launch {
            items.append(item("skills", "Build skills", "Skill course", "Learn a skill to improve your job prospects.", .school, .skillCourse))
        }
        if state.job.tier == .unemployed && !state.flags.attendsSchool {
            items.append(item("job", "Unemployed", "Search for work", "Find a paying job.", .cash, .jobSearch))
        }
        if state.stats.play < 35 {
            let action: ActionID = state.lifeStage == .legacy ? .quietNight : .seeFriends
            items.append(item("play", "Joy", DomainActionRegistry.action(for: action).name, "Fun \(state.stats.play).", .play, action))
        }

        var seen = Set<String>()
        return Array(items.filter { seen.insert($0.suggestedAction?.rawValue ?? $0.id).inserted }.prefix(limit))
    }

    private static func item(
        _ id: String,
        _ pressure: String,
        _ actionName: String,
        _ reason: String,
        _ domain: Domain,
        _ action: ActionID?
    ) -> WhatMattersItem {
        WhatMattersItem(
            id: id,
            pressureLabel: pressure,
            actionName: actionName,
            reason: reason,
            domain: domain,
            suggestedAction: action
        )
    }
}

// MARK: - Deterministic diagnostic policy

/// Chooses intentful actions for automated complete-life probes. This is not a
/// gameplay AI; it exists so release scenarios genuinely traverse the domain
/// paths their policy names instead of repeatedly taking the first grid item.
enum SimulationPolicySystem {
    static func preferredAction(policy: String, completedYears: Int, state: LifeState) -> ActionID? {
        if state.character.age >= 18 {
            if state.character.age >= RetirementRules.standardAge, state.career.level.isEmployed,
               RetirementRules.issue(in: state) == nil { return .retire }
            if policy == "grind" && state.flags.attendsSchool { return .study }
            if FinanceSystem.workoutEligible(state) { return .negotiateDebt }
            if state.career.track == .undecided { return .chooseOffice }
            if state.career.level == .unemployed { return .jobSearch }
            if policy == "balanced" || policy == "grind" {
                if state.finance.totalDebt > 0 && state.cash > 5_000 && completedYears.isMultiple(of: 3) { return .payDebt }
                if state.finance.retirementContributionPercent == 0 && state.cash > 10_000 && completedYears.isMultiple(of: 4) { return .adjustRetirement }
                if state.assets.properties.isEmpty && state.cash > 40_000 && completedYears.isMultiple(of: 5) { return .buyHome }
                if state.career.level == .entry && state.career.performance >= 60 { return .pursuePromotion }
                if state.career.performance < 60 && completedYears.isMultiple(of: 3) { return .developSkill }
            }
        }

        switch policy {
        case "social":
            if let partner = state.partner {
                if partner.resentment >= 45 || partner.bond <= 40 { return .repairConflict }
                return completedYears.isMultiple(of: 2) ? .goOnDate : .reachOut
            }
            return .goOnDate
        case "survival":
            if state.stats.health < 45, state.cash >= 4000 { return .seekCare }
            return completedYears.isMultiple(of: 2) ? .exercise : .rest
        case "landlord":
            if state.career.level == .entry && state.career.performance >= 60 { return .pursuePromotion }
            return state.assets.properties.isEmpty && state.cash > 50_000 ? .buyHome : .workShift
        case "specialist", "diamond-seeking":
            if policy == "diamond-seeking", state.career.careerClass == .special, CareerOpportunitySystem.diamondEligibilityIssue(in: state) == nil { return .buildDiamondCareer }
            if CareerOpportunitySystem.specialEligibilityIssue(in: state) == nil { return .pursueSpecialCareer }
            if state.career.level == .entry && state.career.performance >= 60 { return .pursuePromotion }
            return state.career.performance < 75 ? .developSkill : .workShift
        case "drifter": return completedYears.isMultiple(of: 3) ? .party : .rest
        case "criminal": return completedYears.isMultiple(of: 3) ? .jobSearch : .workShift
        case "grind":
            if state.education.phase == .highSchool { return .focusGrades }
            if state.flags.attendsSchool { return .study }
            if state.education.credential, state.job.tier != .skilled { return .applyForBetterWork }
            return .workShift
        default:
            return nil
        }
    }

    static func preferredDomainCommand(policy: String, completedYears: Int, state: LifeState) -> DomainCommandRequest? {
        if policy == "landlord", state.character.age >= 18 {
            if let property = state.assets.properties.first(where: { !$0.isPrimaryResidence && $0.use != .rental }) {
                return .rentProperty(property.id, .market)
            }
            if state.assets.properties.contains(where: \.isPrimaryResidence), state.assets.properties.filter({ !$0.isPrimaryResidence }).isEmpty, state.cash >= 30_000 {
                return .purchaseAsset("house-starter-condo")
            }
        }
        if policy == "criminal", state.character.age >= 18 {
            let operations = CrimeSystem.soloOperations
            guard !operations.isEmpty else { return nil }
            return .soloCrime(operations[completedYears % operations.count])
        }
        return nil
    }
}
