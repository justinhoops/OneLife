import Foundation

// Police Officer foundation. Case files use the same 0...100 scales as criminal
// notoriety, heat, and trust. Trait numbers exist immediately and stay off the
// inspect layer until knownFacts contains them.

enum LERank: String, Codable, Equatable {
    case officer, detective, sergeant

    var title: String {
        switch self {
        case .officer: "Officer"
        case .detective: "Detective"
        case .sergeant: "Sergeant"
        }
    }

    var careerLevel: CareerLevel {
        switch self {
        case .officer: .entry
        case .detective: .established
        case .sergeant: .senior
        }
    }
}

enum LEMemberRole: String, Codable, Equatable {
    case street, lieutenant, hiddenBoss
}

enum LEVisibility: String, Codable, Equatable {
    case hidden, suspected, identified
}

enum LECaseStatus: String, Codable, Equatable {
    case active, frozen, closed, cold
}

enum LECaseKind: String, Codable, Equatable {
    case street, drug, intelligence, tactical

    var notorietyCap: Int {
        switch self {
        case .street: 28
        case .drug: 42
        case .intelligence, .tactical: 36
        }
    }
}

enum LECoworkerSpecialty: String, Codable, Equatable {
    case raid, interrogation, politicalCover

    var title: String {
        switch self {
        case .raid: "Raid"
        case .interrogation: "Interrogation"
        case .politicalCover: "Political cover"
        }
    }
}

struct LECaseMember: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var role: LEMemberRole
    var visibility: LEVisibility
    var loyalty: Int
    var flipDifficulty: Int
    var knownFacts: Set<String> = []
    var arrested = false
    var flipped = false

    mutating func clamp() {
        loyalty = min(100, max(0, loyalty))
        flipDifficulty = min(95, max(5, flipDifficulty))
    }
}

struct LECaseFile: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var notoriety: Int
    var heat: Int
    var organizationTrust: Int
    var studyCount = 0
    var caseKnowledge = 0
    var peakKnowledge = 0
    var yearsOpen = 0
    var status: LECaseStatus
    var members: [LECaseMember]
    var kind: LECaseKind = .street
    var knownFacts: Set<String> = []
    var successfulBuyBusts = 0
    var successfulBreaches = 0

    mutating func addKnowledge(_ delta: Int) {
        caseKnowledge = min(100, max(0, caseKnowledge + delta))
        peakKnowledge = max(peakKnowledge, caseKnowledge)
    }

    mutating func clamp() {
        notoriety = min(kind.notorietyCap, max(0, notoriety))
        heat = min(100, max(0, heat))
        organizationTrust = min(100, max(0, organizationTrust))
        studyCount = max(0, studyCount)
        caseKnowledge = min(100, max(0, caseKnowledge))
        peakKnowledge = min(100, max(peakKnowledge, caseKnowledge))
        yearsOpen = max(0, yearsOpen)
        successfulBuyBusts = max(0, successfulBuyBusts)
        successfulBreaches = max(0, successfulBreaches)
        members = Array(members.prefix(8))
        members.indices.forEach { members[$0].clamp() }
    }
}

struct LECoworker: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var specialty: LECoworkerSpecialty
    var favorOwed = 0

    mutating func clamp() {
        favorOwed = min(100, max(0, favorOwed))
    }
}

struct LawEnforcementState: Codable, Equatable {
    static let caseCap = 6

    var rank: LERank = .officer
    var yearsInRank = 0
    var skill = 22
    var experience = 0
    var trauma = 4
    var internalHeat = 0
    var publicTrust = 58
    var dirtyTier = 0
    var academyBoost = false
    var specializationUnlockRank: LERank = .sergeant
    var closures = 0
    var activeCaseID: String?
    var cases: [LECaseFile] = []
    var coworkers: [LECoworker] = []
    var actedThisYear = false
    var pressureThisYear = false
    var failedFlipThisYear = false
    var failedRaidThisYear = false
    var dirtyThisYear = false
    var raidCoworkerSpecialty: LECoworkerSpecialty?
    var workedDrugCase = false

    var activeCase: LECaseFile? {
        cases.first { $0.id == activeCaseID && $0.status == .active }
    }

    mutating func clamp() {
        skill = min(100, max(0, skill))
        experience = max(0, experience)
        trauma = min(100, max(0, trauma))
        internalHeat = min(100, max(0, internalHeat))
        publicTrust = min(100, max(0, publicTrust))
        dirtyTier = min(4, max(0, dirtyTier))
        yearsInRank = max(0, yearsInRank)
        closures = max(0, closures)
        cases = Array(cases.prefix(Self.caseCap))
        cases.indices.forEach { cases[$0].clamp() }
        coworkers = Array(coworkers.prefix(3))
        coworkers.indices.forEach { coworkers[$0].clamp() }
        if activeCaseID != nil, !cases.contains(where: { $0.id == activeCaseID }) {
            activeCaseID = cases.first { $0.status == .active }?.id
        }
    }
}

enum LawEnforcementCommand: Equatable {
    case join
    case switchStreetCase
    case gatherStreetEvidence
    case setStreetSting
    case makeStreetArrest(String)
    case attemptStreetFlip(String)
    case requestRaidSupport(String)
    case lookTheOtherWay
    case openDrugCase
    case runBuyBust
    case takeTheCut
    case tipTheTarget
    case runProtection
    case openIntelligenceCase
    case openTacticalCase
    case runSurveillance
    case executeBreach(String)

    var actionID: ActionID {
        switch self {
        case .join: .joinPoliceForce
        case .switchStreetCase: .switchStreetCase
        case .gatherStreetEvidence: .gatherStreetEvidence
        case .setStreetSting: .setStreetSting
        case .makeStreetArrest: .makeStreetArrest
        case .attemptStreetFlip: .attemptStreetFlip
        case .requestRaidSupport: .requestRaidSupport
        case .lookTheOtherWay: .lookTheOtherWay
        case .openDrugCase: .openDrugCase
        case .runBuyBust: .runBuyBust
        case .takeTheCut: .takeTheCut
        case .tipTheTarget: .tipTheTarget
        case .runProtection: .runProtection
        case .openIntelligenceCase: .openIntelligenceCase
        case .openTacticalCase: .openTacticalCase
        case .runSurveillance: .runSurveillance
        case .executeBreach: .executeBreach
        }
    }

    var annualLimit: Int {
        switch self {
        case .gatherStreetEvidence: 3
        case .makeStreetArrest: 2
        case .runSurveillance: 2
        default: 1
        }
    }
}

struct LawEnforcementActionResult: Equatable {
    var headline: String
    var detail: String
    var healthDelta = 0
}

struct LawEnforcementYearResult: Equatable {
    var bullets: [String] = []
    var notes: [String] = []
    var consequences: [DomainConsequence] = []
}

struct LawEnforcementCommandOffer: Identifiable, Equatable {
    var command: LawEnforcementCommand
    var title: String
    var id: String {
        switch command {
        case .makeStreetArrest(let memberID): "arrest-\(memberID)"
        case .attemptStreetFlip(let memberID): "flip-\(memberID)"
        case .requestRaidSupport(let coworkerID): "raid-\(coworkerID)"
        case .executeBreach(let coworkerID): "breach-\(coworkerID)"
        default: command.actionID.rawValue
        }
    }
}

enum LawEnforcementSystem {
    static let dirtyActionIDs: [ActionID] = [.lookTheOtherWay, .takeTheCut, .tipTheTarget, .runProtection]
    private static let loyaltyFact = "loyalty"
    private static let flipFact = "flip"
    private static let supplierFact = "supplier"
    private static let stashFact = "stash"
    private static let moneyPathFact = "moneyPath"
    private static let wireFact = "wire"
    private static let patternFact = "pattern"

    static func drugPressureHeat(_ pressure: Int) -> Int { pressure / 20 }

    static func yearlyTraumaRecovery(pressureThisYear: Bool) -> Int {
        pressureThisYear ? 1 : 4
    }

    static func clampChance(_ value: Int) -> Int { min(88, max(8, value)) }

    static func promotionEligible(_ law: LawEnforcementState) -> Bool {
        switch law.rank {
        case .officer:
            let years = law.academyBoost ? 1 : 2
            let record = law.closures >= 1 || (law.skill >= 35 && law.cases.contains { $0.peakKnowledge >= 50 })
            return law.yearsInRank >= years && record
        case .detective:
            return law.yearsInRank >= 2 && law.closures >= (law.academyBoost ? 1 : 2)
        case .sergeant:
            return false
        }
    }

    static func promotionChance(_ law: LawEnforcementState) -> Int {
        let sergeantGate = law.rank == .detective ? 8 : 0
        return clampChance(50 + law.publicTrust / 5 + law.skill / 4 - law.trauma / 5 - law.internalHeat / 4 + sergeantGate)
    }

    static func arrestChance(law: LawEnforcementState, file: LECaseFile, member: LECaseMember) -> Int {
        let penalty = loyaltyPenalty(member)
        return clampChance(36 + law.skill / 3 + file.caseKnowledge / 4 + law.experience / 8 + rankBonus(law.rank) - penalty - file.notoriety / 4)
    }

    static func flipChance(law: LawEnforcementState, file: LECaseFile, member: LECaseMember) -> Int {
        let bonus = law.raidCoworkerSpecialty == .interrogation ? 12 : 0
        return clampChance(30 + law.skill / 4 + file.caseKnowledge / 5 + bonus - flipPenalty(member) - file.organizationTrust / 8)
    }

    static func raidChance(law: LawEnforcementState, file: LECaseFile, coworker: LECoworker) -> Int {
        let support = coworker.specialty == .raid ? 18 : 4
        let sergeant = law.rank == .sergeant ? 8 : 0
        return clampChance(32 + law.skill / 4 + file.caseKnowledge / 4 + support + sergeant - file.notoriety / 3 - file.organizationTrust / 10)
    }

    static func buyBustChance(law: LawEnforcementState, file: LECaseFile, drugPressure: Int) -> Int {
        let stashTerm = file.knownFacts.contains(stashFact) ? 8 : 0
        let moneyTerm = file.knownFacts.contains(moneyPathFact) ? 6 : 0
        return clampChance(40 + law.skill / 4 + file.caseKnowledge / 5 + stashTerm + moneyTerm - file.notoriety / 4 - drugPressure / 10)
    }

    static func takeCutChance(law: LawEnforcementState, file: LECaseFile) -> Int {
        clampChance(52 + law.skill / 5 - law.internalHeat / 6 - file.notoriety / 5)
    }

    static func tipChance(law: LawEnforcementState, file: LECaseFile) -> Int {
        clampChance(46 + law.skill / 4 - file.organizationTrust / 8 - law.internalHeat / 8)
    }

    static func protectionChance(law: LawEnforcementState, file: LECaseFile) -> Int {
        clampChance(40 + law.skill / 4 + file.organizationTrust / 10 - file.notoriety / 4 - law.internalHeat / 5)
    }

    static func surveillanceChance(law: LawEnforcementState, file: LECaseFile) -> Int {
        clampChance(62 + law.skill / 5 - file.notoriety / 5 - file.heat / 8)
    }

    static func breachChance(law: LawEnforcementState, file: LECaseFile, coworker: LECoworker) -> Int {
        let support = coworker.specialty == .raid ? 16 : 4
        let sergeant = law.rank == .sergeant ? 6 : 0
        return clampChance(34 + law.skill / 4 + file.caseKnowledge / 5 + support + sergeant - file.notoriety / 4 - file.heat / 8)
    }

    static func loyaltyLabel(_ member: LECaseMember) -> String {
        member.knownFacts.contains(loyaltyFact) ? "loyalty \(member.loyalty) → −\(member.loyalty / 5)" : "loyalty unknown → −12"
    }

    static func flipLabel(_ member: LECaseMember) -> String {
        member.knownFacts.contains(flipFact) ? "flip \(member.flipDifficulty) → −\(member.flipDifficulty / 4)" : "flip unknown → −14"
    }

    static func canJoin(_ state: LifeState) -> Bool {
        state.character.age >= 18 && !state.prison.isIncarcerated && state.career.criminalPath == nil && state.career.lawEnforcement == nil
    }

    static func canArrest(_ member: LECaseMember) -> Bool {
        member.role != .hiddenBoss && member.visibility != .hidden && !member.arrested
    }

    static func canFlip(_ member: LECaseMember, law: LawEnforcementState) -> Bool {
        guard member.role != .hiddenBoss, !member.flipped else { return false }
        if member.arrested {
            return member.knownFacts.contains(flipFact) && law.raidCoworkerSpecialty == .interrogation
        }
        return member.visibility == .identified
    }

    static func availability(_ command: LawEnforcementCommand, state: LifeState, usesThisYear: Int) -> Availability {
        if let reason = refusal(command, state: state, usesThisYear: usesThisYear) { return .locked(reason) }
        return .available
    }

    static func commandOffers(in state: LifeState) -> [LawEnforcementCommandOffer] {
        guard let law = state.career.lawEnforcement, let file = law.activeCase else { return [] }
        var offers = [
            LawEnforcementCommandOffer(command: .gatherStreetEvidence, title: "Gather evidence"),
            LawEnforcementCommandOffer(command: .setStreetSting, title: "Set a sting"),
            LawEnforcementCommandOffer(command: .switchStreetCase, title: "Switch street case"),
            LawEnforcementCommandOffer(command: .lookTheOtherWay, title: "Look the other way")
        ]
        for member in file.members where canArrest(member) {
            offers.append(LawEnforcementCommandOffer(command: .makeStreetArrest(member.id), title: "Arrest \(displayName(member))"))
        }
        for member in file.members where canFlip(member, law: law) {
            offers.append(LawEnforcementCommandOffer(command: .attemptStreetFlip(member.id), title: "Flip \(displayName(member))"))
        }
        for coworker in law.coworkers {
            offers.append(LawEnforcementCommandOffer(command: .requestRaidSupport(coworker.id), title: "Raid with \(coworker.name)"))
        }
        if canOpenDrugCase(law), !law.cases.contains(where: { $0.kind == .drug }) {
            offers.insert(LawEnforcementCommandOffer(command: .openDrugCase, title: "Open a drug case"), at: 0)
        }
        if file.kind == .drug, file.caseKnowledge >= 30, file.knownFacts.contains(supplierFact) {
            offers.append(LawEnforcementCommandOffer(command: .runBuyBust, title: "Run the buy-bust"))
        }
        if canOpenIntelligence(law) {
            offers.insert(LawEnforcementCommandOffer(command: .openIntelligenceCase, title: "Open an intelligence case"), at: 0)
        }
        if canOpenTactical(law) {
            offers.insert(LawEnforcementCommandOffer(command: .openTacticalCase, title: "Open a tactical case"), at: 0)
        }
        if file.kind == .intelligence {
            offers.append(LawEnforcementCommandOffer(command: .runSurveillance, title: "Run surveillance"))
        }
        if file.kind == .tactical, file.caseKnowledge >= 15 {
            for coworker in law.coworkers {
                offers.append(LawEnforcementCommandOffer(command: .executeBreach(coworker.id), title: "Breach with \(coworker.name)"))
            }
        }
        if law.dirtyTier >= 1 {
            offers.append(LawEnforcementCommandOffer(command: .takeTheCut, title: "Take the cut"))
        }
        if law.dirtyTier >= 2 {
            offers.append(LawEnforcementCommandOffer(command: .tipTheTarget, title: "Tip the target"))
        }
        if law.dirtyTier >= 3 {
            offers.append(LawEnforcementCommandOffer(command: .runProtection, title: "Run protection"))
        }
        return offers
    }

    static func glanceValue(_ law: LawEnforcementState) -> String { law.rank.title }

    static func glanceDetail(_ law: LawEnforcementState) -> String {
        let knowledge = law.activeCase?.caseKnowledge ?? 0
        return "Case \(knowledge) · Trauma \(law.trauma) · Heat \(law.internalHeat) · Trust \(law.publicTrust)"
    }

    static func inspectLines(_ law: LawEnforcementState, drugPressure: Int) -> [String] {
        var lines = [
            "\(law.rank.title) · case \(law.activeCase?.caseKnowledge ?? 0) · trauma \(law.trauma) · heat \(law.internalHeat) · public trust \(law.publicTrust)"
        ]
        if let file = law.activeCase {
            lines.append("\(file.name) · notoriety \(file.notoriety) · heat \(file.heat)")
            lines.append(file.studyCount >= 3 ? "Cohesion \(file.organizationTrust)" : "Cohesion unknown")
            if file.kind == .drug {
                lines.append("Drug crew")
                lines.append("Pressure \(drugPressure)")
                lines.append(file.knownFacts.contains(supplierFact) ? "Supplier known" : "Supplier unknown")
                lines.append(file.knownFacts.contains(stashFact) ? "Stash known" : "Stash unknown")
                lines.append(file.knownFacts.contains(moneyPathFact) ? "Money path known" : "Money path unknown")
            }
            if file.kind == .intelligence {
                lines.append("Intelligence case")
                lines.append(file.knownFacts.contains(wireFact) ? "Wire known" : "Wire unknown")
                lines.append(file.knownFacts.contains(patternFact) ? "Pattern known" : "Pattern unknown")
            }
            if file.kind == .tactical {
                lines.append("Tactical case")
            }
            for member in file.members {
                lines.append(memberLine(member))
            }
        }
        for coworker in law.coworkers where coworker.favorOwed > 0 {
            lines.append("\(coworker.name) · \(coworker.specialty.title) · favor \(coworker.favorOwed)")
        }
        lines.append("Dirty tier \(law.dirtyTier)")
        if !rankReached(law.rank, unlock: law.specializationUnlockRank) {
            lines.append("FBI and SWAT open at \(law.specializationUnlockRank.title).")
        }
        return lines
    }

    @discardableResult
    static func perform(
        _ command: LawEnforcementCommand,
        state: inout LifeState,
        usesThisYear: Int,
        roll: Int
    ) -> LawEnforcementActionResult? {
        guard refusal(command, state: state, usesThisYear: usesThisYear) == nil else { return nil }
        switch command {
        case .join:
            return join(state: &state)
        case .switchStreetCase:
            return switchCase(state: &state)
        case .gatherStreetEvidence:
            return study(state: &state, sting: false, roll: roll)
        case .setStreetSting:
            return study(state: &state, sting: true, roll: roll)
        case .makeStreetArrest(let memberID):
            return arrest(memberID, state: &state, roll: roll)
        case .attemptStreetFlip(let memberID):
            return flip(memberID, state: &state, roll: roll)
        case .requestRaidSupport(let coworkerID):
            return raid(coworkerID, state: &state, roll: roll)
        case .lookTheOtherWay:
            return lookAway(state: &state)
        case .openDrugCase:
            return openDrugCase(state: &state)
        case .runBuyBust:
            return buyBust(state: &state, roll: roll)
        case .takeTheCut:
            return takeCut(state: &state, roll: roll)
        case .tipTheTarget:
            return tipTarget(state: &state, roll: roll)
        case .runProtection:
            return runProtection(state: &state, roll: roll)
        case .openIntelligenceCase:
            return openIntelligenceCase(state: &state)
        case .openTacticalCase:
            return openTacticalCase(state: &state)
        case .runSurveillance:
            return surveillance(state: &state, roll: roll)
        case .executeBreach(let coworkerID):
            return breach(coworkerID, state: &state, roll: roll)
        }
    }

    static func resolveYear(career: inout CareerState, drugPressure: inout Int, roll: Int, age: Int) -> LawEnforcementYearResult {
        guard var law = career.lawEnforcement else { return LawEnforcementYearResult() }
        var result = LawEnforcementYearResult()
        law.trauma = max(0, law.trauma - yearlyTraumaRecovery(pressureThisYear: law.pressureThisYear))
        if !law.actedThisYear, let index = activeIndex(law) {
            law.cases[index].addKnowledge(-5)
            if law.publicTrust > 55 { law.publicTrust -= 1 }
            else if law.publicTrust < 55 { law.publicTrust += 1 }
        }
        let originID = law.activeCaseID
        if let index = activeIndex(law) {
            let file = law.cases[index]
            if file.heat >= 50 || law.failedFlipThisYear || law.failedRaidThisYear {
                law.cases[index].organizationTrust = min(100, file.organizationTrust + 6)
                if let hiding = law.cases[index].members.indices
                    .filter({ law.cases[index].members[$0].role == .street && law.cases[index].members[$0].visibility == .suspected && law.cases[index].members[$0].loyalty >= 70 })
                    .max(by: { law.cases[index].members[$0].loyalty < law.cases[index].members[$1].loyalty }) {
                    law.cases[index].members[hiding].visibility = .hidden
                }
                result.notes.append("The crew got careful.")
            }
            let streetWins = law.cases[index].members.filter { $0.role == .street && ($0.arrested || $0.flipped) }.count
            let lieutenantVisible = law.cases[index].members.contains { $0.role == .lieutenant && $0.visibility != .hidden }
            let drugReady = law.cases[index].kind == .drug
                && law.cases[index].knownFacts.contains(supplierFact)
                && law.cases[index].knownFacts.contains(stashFact)
                && law.cases[index].successfulBuyBusts >= 1
                && lieutenantVisible
            let intelligenceReady = law.cases[index].kind == .intelligence
                && law.cases[index].knownFacts.contains(wireFact)
                && law.cases[index].knownFacts.contains(patternFact)
                && law.cases[index].caseKnowledge >= 50
                && law.cases[index].yearsOpen >= 2
            let tacticalReady = law.cases[index].kind == .tactical && law.cases[index].successfulBreaches >= 1
            if intelligenceReady {
                law.cases[index].status = .closed
                law.closures += 1
                law.publicTrust = min(100, law.publicTrust + 4)
                career.careerReputation += 6
                career.specialMomentum += 4
                law.trauma = min(100, law.trauma + 1)
                result.bullets.append("The wire held. Meridian is in the file.")
                activateFirstFrozen(in: &law)
            } else if tacticalReady {
                law.cases[index].status = .closed
                law.closures += 1
                law.publicTrust = min(100, law.publicTrust + 6)
                career.careerReputation += 6
                career.specialMomentum += 4
                law.trauma = min(100, law.trauma + 4)
                result.bullets.append("North stair is clear.")
                activateFirstFrozen(in: &law)
            } else if law.cases[index].kind == .drug, drugReady {
                law.cases[index].status = .closed
                law.closures += 1
                law.publicTrust = min(100, law.publicTrust + 8)
                career.careerReputation += 6
                career.specialMomentum += 4
                law.trauma = min(100, law.trauma + 2)
                drugPressure = max(8, drugPressure - 12)
                result.bullets.append("You worked the drug cases. The street supply got thinner.")
                activateFirstFrozen(in: &law)
            } else if law.cases[index].kind == .street, streetWins >= 2, lieutenantVisible {
                law.cases[index].status = .closed
                law.closures += 1
                law.publicTrust = min(100, law.publicTrust + 10)
                career.careerReputation += 6
                career.specialMomentum += 4
                law.trauma = min(100, law.trauma + 2)
                result.bullets.append("\(law.cases[index].name) case closed")
                seedReplacement(into: &law, closedNotoriety: law.cases[index].notoriety)
            } else if law.cases[index].yearsOpen + 1 >= 3, law.cases[index].studyCount < 3 {
                law.cases[index].status = .cold
                law.publicTrust = max(0, law.publicTrust - 6)
                result.bullets.append("\(law.cases[index].name) went cold")
                activateFirstFrozen(in: &law)
            }
        }
        if let originID, let index = law.cases.firstIndex(where: { $0.id == originID }) {
            law.cases[index].yearsOpen += 1
        }
        if career.level != .retired, promotionEligible(law) {
            if roll <= promotionChance(law) {
                switch law.rank {
                case .officer:
                    law.rank = .detective
                    result.bullets.append("Promoted to Detective")
                case .detective:
                    law.rank = .sergeant
                    result.bullets.append("Promoted to Sergeant")
                case .sergeant:
                    break
                }
                law.yearsInRank = 0
                career.careerReputation += 4
                career.level = law.rank.careerLevel
                career.lastTransition = .promoted
            } else {
                law.yearsInRank += 1
                result.bullets.append("The promotion board passed you over.")
            }
        } else {
            law.yearsInRank += 1
        }
        if !law.dirtyThisYear { law.internalHeat = max(0, law.internalHeat - 3) }
        if law.internalHeat >= 40 {
            result.bullets.append("Internal affairs has a file")
            law.publicTrust = max(0, law.publicTrust - 2)
        }
        result.consequences = consequences(for: law, age: age)
        for coworker in law.coworkers where coworker.favorOwed >= 40 {
            result.notes.append("\(coworker.name) is holding a favor from the raid.")
        }
        law.actedThisYear = false
        law.pressureThisYear = false
        law.failedFlipThisYear = false
        law.failedRaidThisYear = false
        law.dirtyThisYear = false
        law.raidCoworkerSpecialty = nil
        law.clamp()
        career.lawEnforcement = law
        return result
    }

    // MARK: - Actions

    private static func join(state: inout LifeState) -> LawEnforcementActionResult {
        let boost = state.career.credentialProgress >= 40
        var law = LawEnforcementState()
        law.academyBoost = boost
        law.skill = boost ? 30 : 22
        law.specializationUnlockRank = boost ? .detective : .sergeant
        law.cases = [eastYard(), lowline()]
        law.activeCaseID = law.cases[0].id
        law.coworkers = [
            LECoworker(id: "reyes", name: "Reyes", specialty: .raid),
            LECoworker(id: "okonkwo", name: "Okonkwo", specialty: .interrogation),
            LECoworker(id: "pell", name: "Pell", specialty: .politicalCover)
        ]
        law.actedThisYear = true
        law.clamp()
        state.career.lawEnforcement = law
        state.career.careerClass = .special
        state.career.specialCareerID = .lawEnforcement
        state.career.track = .careService
        state.career.level = .entry
        state.career.workplace.employer = .government
        state.career.workplace.culture = .demanding
        state.career.lastTransition = .hired
        state.flags.hasJob = true
        state.career.clamp()
        return LawEnforcementActionResult(
            headline: "You Joined The Force",
            detail: "East Yard is the active file. Lowline stays frozen until you switch. A drug case can open at \(law.specializationUnlockRank.title) after a street case closes. FBI and SWAT open at \(law.specializationUnlockRank.title)."
        )
    }

    private static func openDrugCase(state: inout LifeState) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, law.cases.count < LawEnforcementState.caseCap else { return nil }
        if let current = activeIndex(law) { law.cases[current].status = .frozen }
        let file = harborStep()
        law.cases.append(file)
        law.activeCaseID = file.id
        law.workedDrugCase = true
        law.actedThisYear = true
        law.clamp()
        state.career.lawEnforcement = law
        return LawEnforcementActionResult(
            headline: "You Opened A Drug Case",
            detail: "Harbor Step is the active file. Supplier, stash, and money path are still unknown."
        )
    }

    private static func openIntelligenceCase(state: inout LifeState) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, law.cases.count < LawEnforcementState.caseCap else { return nil }
        if let current = activeIndex(law) { law.cases[current].status = .frozen }
        let file = meridian()
        law.cases.append(file)
        law.activeCaseID = file.id
        law.actedThisYear = true
        law.clamp()
        state.career.lawEnforcement = law
        return LawEnforcementActionResult(
            headline: "You Opened An Intelligence Case",
            detail: "Meridian is the active file. The wire and the pattern are still unknown."
        )
    }

    private static func openTacticalCase(state: inout LifeState) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, law.cases.count < LawEnforcementState.caseCap else { return nil }
        if let current = activeIndex(law) { law.cases[current].status = .frozen }
        let file = northStair()
        law.cases.append(file)
        law.activeCaseID = file.id
        law.actedThisYear = true
        law.clamp()
        state.career.lawEnforcement = law
        return LawEnforcementActionResult(
            headline: "You Opened A Tactical Case",
            detail: "North stair is the active file."
        )
    }

    private static func buyBust(state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law) else { return nil }
        let file = law.cases[index]
        let pressure = state.world.drugPressure
        let chance = buyBustChance(law: law, file: file, drugPressure: pressure)
        let stashText = file.knownFacts.contains(stashFact) ? "stash known → +8" : "stash unknown → +0"
        let moneyText = file.knownFacts.contains(moneyPathFact) ? "money path known → +6" : "money path unknown → +0"
        let pressureText = "pressure \(pressure) → −\(pressure / 10)"
        let detail = "Chance \(chance). \(stashText). \(moneyText). \(pressureText)."
        law.actedThisYear = true
        let result: LawEnforcementActionResult
        if roll <= chance {
            law.cases[index].addKnowledge(14)
            law.cases[index].heat = min(100, file.heat + 6)
            law.publicTrust = min(100, law.publicTrust + 5)
            law.trauma = min(100, law.trauma + 3)
            law.experience += 1
            law.cases[index].successfulBuyBusts += 1
            law.cases[index].knownFacts.insert(stashFact)
            state.world.drugPressure = max(8, pressure - 6)
            result = LawEnforcementActionResult(headline: "The Buy-Bust Landed", detail: detail)
        } else {
            law.cases[index].heat = min(100, file.heat + 12)
            law.trauma = min(100, law.trauma + 6)
            law.publicTrust = max(0, law.publicTrust - 4)
            state.world.drugPressure = min(80, pressure + 4)
            result = LawEnforcementActionResult(headline: "The Buy-Bust Slipped", detail: detail, healthDelta: -4)
        }
        law.clamp()
        state.career.lawEnforcement = law
        state.stats.health += result.healthDelta
        return result
    }

    private static func switchCase(state: inout LifeState) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement,
              let frozen = law.cases.indices.first(where: { law.cases[$0].status == .frozen }) else { return nil }
        if let current = activeIndex(law) { law.cases[current].status = .frozen }
        law.cases[frozen].status = .active
        law.activeCaseID = law.cases[frozen].id
        law.publicTrust = max(0, law.publicTrust - 2)
        law.actedThisYear = true
        let name = law.cases[frozen].name
        law.clamp()
        state.career.lawEnforcement = law
        return LawEnforcementActionResult(headline: "You Switched Files", detail: "\(name) is the active street case. The other file keeps what you already learned.")
    }

    private static func study(state: inout LifeState, sting: Bool, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law) else { return nil }
        let file = law.cases[index]
        let previousStudy = file.studyCount
        let success: Bool
        let headline: String
        var detail: String
        if sting {
            let chance = clampChance(42 + law.skill / 4 + file.caseKnowledge / 5 + (file.studyCount >= 5 ? 8 : 0) - file.notoriety / 3 - file.heat / 10)
            success = roll <= chance
            if success {
                law.cases[index].addKnowledge(12)
                revealLowestHiddenStreet(in: &law.cases[index])
                law.experience += 1
                headline = "The Sting Held"
                detail = "Chance \(chance). A hidden street contact is now suspected."
            } else {
                law.cases[index].heat = min(100, file.heat + 10)
                law.cases[index].organizationTrust = min(100, file.organizationTrust + 6)
                law.publicTrust = max(0, law.publicTrust - 4)
                law.trauma = min(100, law.trauma + 4)
                headline = "The Sting Slipped"
                detail = "Chance \(chance). The crew noticed the setup."
            }
        } else {
            let chance = clampChance(58 + law.skill / 5 - file.notoriety / 4)
            success = roll <= chance
            if success {
                law.cases[index].addKnowledge(8)
                law.skill = min(100, law.skill + 1)
                law.experience += 1
                headline = "You Gathered Evidence"
                detail = "Chance \(chance). The file is thicker."
            } else {
                law.cases[index].addKnowledge(2)
                law.cases[index].heat = min(100, file.heat + 4)
                law.trauma = min(100, law.trauma + 2)
                headline = "The Canvas Came Up Thin"
                detail = "Chance \(chance). You still learned the block, and so did they."
            }
        }
        law.cases[index].studyCount += 1
        refreshTraits(in: &law.cases[index])
        if let note = traitNote(from: previousStudy, to: law.cases[index].studyCount) {
            detail += " \(note)"
        }
        law.actedThisYear = true
        law.clamp()
        state.career.lawEnforcement = law
        return LawEnforcementActionResult(headline: headline, detail: detail)
    }

    private static func arrest(_ memberID: String, state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let fileIndex = activeIndex(law),
              let memberIndex = law.cases[fileIndex].members.firstIndex(where: { $0.id == memberID }),
              canArrest(law.cases[fileIndex].members[memberIndex]) else { return nil }
        let member = law.cases[fileIndex].members[memberIndex]
        let chance = arrestChance(law: law, file: law.cases[fileIndex], member: member)
        let label = loyaltyLabel(member)
        law.pressureThisYear = true
        law.actedThisYear = true
        let result: LawEnforcementActionResult
        if roll <= chance {
            law.cases[fileIndex].members[memberIndex].arrested = true
            law.cases[fileIndex].addKnowledge(10)
            law.publicTrust = min(100, law.publicTrust + 6)
            law.trauma = min(100, law.trauma + 3)
            law.experience += 1
            if member.role == .lieutenant { revealLowestHiddenStreet(in: &law.cases[fileIndex]) }
            refreshTraits(in: &law.cases[fileIndex])
            result = LawEnforcementActionResult(
                headline: "You Made The Arrest",
                detail: "\(displayName(member)) is in custody. Chance \(chance). \(label)."
            )
        } else {
            law.trauma = min(100, law.trauma + 6)
            law.publicTrust = max(0, law.publicTrust - 3)
            law.cases[fileIndex].organizationTrust = min(100, law.cases[fileIndex].organizationTrust + 8)
            law.cases[fileIndex].members[memberIndex].loyalty = min(100, member.loyalty + 6)
            law.cases[fileIndex].heat = min(100, law.cases[fileIndex].heat + 6)
            result = LawEnforcementActionResult(
                headline: "The Arrest Fell Apart",
                detail: "\(displayName(member)) stayed on the street. Chance \(chance). \(label).",
                healthDelta: -4
            )
        }
        law.clamp()
        state.career.lawEnforcement = law
        state.stats.health += result.healthDelta
        return result
    }

    private static func flip(_ memberID: String, state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let fileIndex = activeIndex(law),
              let memberIndex = law.cases[fileIndex].members.firstIndex(where: { $0.id == memberID }),
              canFlip(law.cases[fileIndex].members[memberIndex], law: law) else { return nil }
        let member = law.cases[fileIndex].members[memberIndex]
        let chance = flipChance(law: law, file: law.cases[fileIndex], member: member)
        let label = flipLabel(member)
        law.pressureThisYear = true
        law.actedThisYear = true
        let result: LawEnforcementActionResult
        if roll <= chance {
            law.cases[fileIndex].members[memberIndex].flipped = true
            law.cases[fileIndex].addKnowledge(16)
            law.publicTrust = min(100, law.publicTrust + 3)
            law.experience += 1
            if let lieutenant = law.cases[fileIndex].members.firstIndex(where: { $0.role == .lieutenant && $0.visibility == .hidden }) {
                law.cases[fileIndex].members[lieutenant].visibility = .suspected
            }
            refreshTraits(in: &law.cases[fileIndex])
            result = LawEnforcementActionResult(
                headline: "The Flip Landed",
                detail: "\(displayName(member)) is talking. Chance \(chance). \(label)."
            )
        } else {
            let loyalty = min(100, member.loyalty + 10)
            law.cases[fileIndex].members[memberIndex].loyalty = loyalty
            law.cases[fileIndex].organizationTrust = min(100, law.cases[fileIndex].organizationTrust + 8)
            law.trauma = min(100, law.trauma + 4)
            if loyalty >= 80, member.visibility == .identified {
                law.cases[fileIndex].members[memberIndex].visibility = .suspected
            }
            law.failedFlipThisYear = true
            result = LawEnforcementActionResult(
                headline: "The Flip Closed Up",
                detail: "\(displayName(member)) kept the crew's side. Chance \(chance). \(label).",
                healthDelta: 0
            )
        }
        law.clamp()
        state.career.lawEnforcement = law
        return result
    }

    private static func raid(_ coworkerID: String, state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let fileIndex = activeIndex(law),
              let coworkerIndex = law.coworkers.firstIndex(where: { $0.id == coworkerID }),
              law.cases[fileIndex].caseKnowledge >= 40,
              law.cases[fileIndex].members.contains(where: { $0.visibility == .identified }) else { return nil }
        let coworker = law.coworkers[coworkerIndex]
        let file = law.cases[fileIndex]
        let chance = raidChance(law: law, file: file, coworker: coworker)
        let support = coworker.specialty == .raid ? 18 : 4
        law.pressureThisYear = true
        law.actedThisYear = true
        law.raidCoworkerSpecialty = coworker.specialty
        let result: LawEnforcementActionResult
        if roll <= chance {
            var arrestedIDs: [String] = []
            for index in law.cases[fileIndex].members.indices {
                let member = law.cases[fileIndex].members[index]
                let takesStreet = member.role == .street && member.visibility != .hidden && !member.arrested
                let takesLieutenant = member.role == .lieutenant && member.visibility == .identified && !member.arrested
                if takesStreet || takesLieutenant {
                    law.cases[fileIndex].members[index].arrested = true
                    arrestedIDs.append(member.id)
                }
            }
            law.cases[fileIndex].addKnowledge(18)
            law.publicTrust = min(100, law.publicTrust + 8)
            law.trauma = min(100, law.trauma + 8)
            law.coworkers[coworkerIndex].favorOwed = min(100, coworker.favorOwed + 15)
            if coworker.specialty == .interrogation,
               let informant = law.cases[fileIndex].members.indices
                .filter({ arrestedIDs.contains(law.cases[fileIndex].members[$0].id) && law.cases[fileIndex].members[$0].role == .street })
                .min(by: { lhs, rhs in
                    let left = law.cases[fileIndex].members[lhs]
                    let right = law.cases[fileIndex].members[rhs]
                    if left.flipDifficulty != right.flipDifficulty { return left.flipDifficulty < right.flipDifficulty }
                    return left.id < right.id
                }) {
                law.cases[fileIndex].members[informant].knownFacts.insert(loyaltyFact)
                law.cases[fileIndex].members[informant].knownFacts.insert(flipFact)
                law.cases[fileIndex].members[informant].flipDifficulty = max(5, law.cases[fileIndex].members[informant].flipDifficulty - 10)
            }
            if coworker.specialty == .politicalCover {
                law.internalHeat = max(0, law.internalHeat - 4)
                law.publicTrust = min(100, law.publicTrust + 4)
            }
            refreshTraits(in: &law.cases[fileIndex])
            result = LawEnforcementActionResult(
                headline: "The Raid Took The Street",
                detail: "\(coworker.name) went in with you. Chance \(chance). support +\(support).",
                healthDelta: -6
            )
        } else {
            law.trauma = min(100, law.trauma + 12)
            law.publicTrust = max(0, law.publicTrust - 8)
            law.cases[fileIndex].heat = min(100, file.heat + 12)
            law.cases[fileIndex].organizationTrust = min(100, file.organizationTrust + 10)
            law.coworkers[coworkerIndex].favorOwed = min(100, coworker.favorOwed + 8)
            law.failedRaidThisYear = true
            result = LawEnforcementActionResult(
                headline: "The Raid Went Sideways",
                detail: "\(coworker.name) still showed up. Chance \(chance). support +\(support).",
                healthDelta: -10
            )
        }
        law.clamp()
        state.career.lawEnforcement = law
        state.stats.health += result.healthDelta
        return result
    }

    private static func lookAway(state: inout LifeState) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law), law.cases[index].studyCount >= 3 else { return nil }
        law.cases[index].addKnowledge(-10)
        law.publicTrust = max(0, law.publicTrust - 2)
        law.internalHeat = min(100, law.internalHeat + 8)
        law.dirtyTier = max(law.dirtyTier, 1)
        law.cases[index].heat = max(0, law.cases[index].heat - 6)
        law.cases[index].organizationTrust = min(100, law.cases[index].organizationTrust + 4)
        law.dirtyThisYear = true
        law.actedThisYear = true
        law.clamp()
        state.career.lawEnforcement = law
        return LawEnforcementActionResult(
            headline: "You Looked The Other Way",
            detail: "The file got thinner. Internal heat is \(law.internalHeat). The on-ramp is open."
        )
    }

    private static func takeCut(state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law) else { return nil }
        let file = law.cases[index]
        let chance = takeCutChance(law: law, file: file)
        let detail = "Chance \(chance)."
        law.dirtyThisYear = true
        law.actedThisYear = true
        law.dirtyTier = max(law.dirtyTier, 2)
        let result: LawEnforcementActionResult
        if roll <= chance {
            state.cash += 800
            law.internalHeat = min(100, law.internalHeat + 10)
            law.publicTrust = max(0, law.publicTrust - 3)
            law.cases[index].organizationTrust = min(100, file.organizationTrust + 6)
            law.cases[index].heat = max(0, file.heat - 4)
            result = LawEnforcementActionResult(headline: "You Took The Cut", detail: detail)
        } else {
            law.internalHeat = min(100, law.internalHeat + 14)
            law.publicTrust = max(0, law.publicTrust - 6)
            law.trauma = min(100, law.trauma + 4)
            result = LawEnforcementActionResult(headline: "The Cut Went Wrong", detail: detail)
        }
        law.clamp()
        state.career.lawEnforcement = law
        return result
    }

    private static func tipTarget(state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law) else { return nil }
        let file = law.cases[index]
        let chance = tipChance(law: law, file: file)
        law.dirtyThisYear = true
        law.actedThisYear = true
        law.dirtyTier = max(law.dirtyTier, 3)
        let result: LawEnforcementActionResult
        if roll <= chance {
            law.cases[index].addKnowledge(-8)
            law.cases[index].heat = max(0, file.heat - 10)
            law.cases[index].organizationTrust = min(100, file.organizationTrust + 8)
            law.publicTrust = max(0, law.publicTrust - 6)
            law.internalHeat = min(100, law.internalHeat + 12)
            let hidden = hideCarefulStreetMember(in: &law.cases[index])
            let who = hidden.map { "\($0) went quiet." } ?? "Nobody suspected was left to warn."
            result = LawEnforcementActionResult(headline: "You Tipped The Crew", detail: "Chance \(chance). \(who)")
        } else {
            law.internalHeat = min(100, law.internalHeat + 16)
            law.publicTrust = max(0, law.publicTrust - 8)
            law.trauma = min(100, law.trauma + 4)
            law.cases[index].organizationTrust = min(100, file.organizationTrust + 6)
            law.cases[index].heat = min(100, file.heat + 6)
            result = LawEnforcementActionResult(headline: "The Tip Smelled Wrong", detail: "Chance \(chance).")
        }
        law.clamp()
        state.career.lawEnforcement = law
        return result
    }

    private static func runProtection(state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law) else { return nil }
        let file = law.cases[index]
        let chance = protectionChance(law: law, file: file)
        let detail = "Chance \(chance)."
        law.dirtyThisYear = true
        law.actedThisYear = true
        law.dirtyTier = max(law.dirtyTier, 4)
        let result: LawEnforcementActionResult
        if roll <= chance {
            state.cash += 500
            law.cases[index].organizationTrust = min(100, file.organizationTrust + 10)
            law.publicTrust = max(0, law.publicTrust - 8)
            law.internalHeat = min(100, law.internalHeat + 14)
            law.cases[index].heat = max(0, file.heat - 8)
            law.trauma = min(100, law.trauma + 2)
            result = LawEnforcementActionResult(headline: "You Ran Protection", detail: detail)
        } else {
            law.trauma = min(100, law.trauma + 6)
            law.publicTrust = max(0, law.publicTrust - 10)
            law.internalHeat = min(100, law.internalHeat + 18)
            law.cases[index].heat = min(100, file.heat + 8)
            result = LawEnforcementActionResult(headline: "Protection Broke Down", detail: detail, healthDelta: -4)
        }
        law.clamp()
        state.career.lawEnforcement = law
        state.stats.health += result.healthDelta
        return result
    }

    private static func surveillance(state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let index = activeIndex(law), law.cases[index].kind == .intelligence else { return nil }
        let file = law.cases[index]
        let chance = surveillanceChance(law: law, file: file)
        let detail = "Chance \(chance)."
        law.actedThisYear = true
        let result: LawEnforcementActionResult
        if roll <= chance {
            law.cases[index].addKnowledge(10)
            law.skill = min(100, law.skill + 1)
            law.experience += 1
            law.trauma = min(100, law.trauma + 1)
            law.publicTrust = min(100, law.publicTrust + 1)
            law.cases[index].heat = min(100, file.heat + 1)
            result = LawEnforcementActionResult(headline: "The Surveillance Held", detail: detail)
        } else {
            law.cases[index].addKnowledge(3)
            law.trauma = min(100, law.trauma + 2)
            law.internalHeat = min(100, law.internalHeat + 4)
            result = LawEnforcementActionResult(headline: "The Surveillance Slipped", detail: detail)
        }
        law.cases[index].studyCount += 1
        refreshTraits(in: &law.cases[index])
        law.clamp()
        state.career.lawEnforcement = law
        return result
    }

    private static func breach(_ coworkerID: String, state: inout LifeState, roll: Int) -> LawEnforcementActionResult? {
        guard var law = state.career.lawEnforcement, let fileIndex = activeIndex(law),
              let coworkerIndex = law.coworkers.firstIndex(where: { $0.id == coworkerID }),
              law.cases[fileIndex].kind == .tactical,
              law.cases[fileIndex].caseKnowledge >= 15 else { return nil }
        let coworker = law.coworkers[coworkerIndex]
        let file = law.cases[fileIndex]
        let chance = breachChance(law: law, file: file, coworker: coworker)
        let support = coworker.specialty == .raid ? 16 : 4
        law.actedThisYear = true
        let result: LawEnforcementActionResult
        if roll <= chance {
            for index in law.cases[fileIndex].members.indices {
                let member = law.cases[fileIndex].members[index]
                let takesStreet = member.role == .street && member.visibility != .hidden && !member.arrested
                let takesLieutenant = member.role == .lieutenant && member.visibility == .identified && !member.arrested
                if takesStreet || takesLieutenant {
                    law.cases[fileIndex].members[index].arrested = true
                }
            }
            law.cases[fileIndex].addKnowledge(8)
            law.publicTrust = min(100, law.publicTrust + 10)
            law.trauma = min(100, law.trauma + 10)
            law.experience += 1
            law.cases[fileIndex].successfulBreaches += 1
            if coworker.specialty == .raid {
                law.coworkers[coworkerIndex].favorOwed = min(100, coworker.favorOwed + 10)
            }
            result = LawEnforcementActionResult(
                headline: "The Breach Took The Stair",
                detail: "\(coworker.name) went in with you. Chance \(chance). support +\(support).",
                healthDelta: -8
            )
        } else {
            law.trauma = min(100, law.trauma + 16)
            law.publicTrust = max(0, law.publicTrust - 8)
            law.internalHeat = min(100, law.internalHeat + 6)
            law.cases[fileIndex].heat = min(100, file.heat + 10)
            result = LawEnforcementActionResult(
                headline: "The Breach Went Sideways",
                detail: "\(coworker.name) still showed up. Chance \(chance). support +\(support).",
                healthDelta: -12
            )
        }
        law.clamp()
        state.career.lawEnforcement = law
        state.stats.health += result.healthDelta
        return result
    }

    private static func hideCarefulStreetMember(in file: inout LECaseFile) -> String? {
        guard let hiding = file.members.indices
            .filter({ file.members[$0].role == .street && file.members[$0].visibility == .suspected })
            .max(by: { file.members[$0].loyalty < file.members[$1].loyalty }) else { return nil }
        let name = file.members[hiding].name
        file.members[hiding].visibility = .hidden
        return name
    }

    // MARK: - Traits and seeding

    private static func refreshTraits(in file: inout LECaseFile) {
        if file.kind == .drug {
            if file.studyCount >= 3 { file.knownFacts.insert(supplierFact) }
            if file.studyCount >= 5 { file.knownFacts.insert(stashFact) }
            if file.studyCount >= 7 { file.knownFacts.insert(moneyPathFact) }
        }
        if file.kind == .intelligence {
            if file.studyCount >= 2 { file.knownFacts.insert(wireFact) }
            if file.studyCount >= 4 { file.knownFacts.insert(patternFact) }
        }
        let visibleStreet = file.members.indices.filter {
            file.members[$0].role == .street && file.members[$0].visibility != .hidden
        }
        if file.studyCount >= 3 {
            for index in visibleStreet { file.members[index].knownFacts.insert(loyaltyFact) }
        }
        if file.studyCount >= 5 {
            for index in visibleStreet { file.members[index].knownFacts.insert(flipFact) }
        }
        guard file.studyCount >= 7, let lieutenant = file.members.firstIndex(where: { $0.role == .lieutenant }) else { return }
        let streetProgress = file.members.contains { $0.role == .street && ($0.arrested || $0.flipped) }
        if streetProgress {
            file.members[lieutenant].visibility = .identified
            file.members[lieutenant].knownFacts.insert(loyaltyFact)
            file.members[lieutenant].knownFacts.insert(flipFact)
        } else if file.members[lieutenant].visibility == .hidden {
            file.members[lieutenant].visibility = .suspected
        }
        if streetProgress, let boss = file.members.firstIndex(where: { $0.role == .hiddenBoss }), file.members[boss].visibility == .hidden {
            file.members[boss].visibility = .suspected
        }
    }

    private static func revealLowestHiddenStreet(in file: inout LECaseFile) {
        guard let index = file.members.indices
            .filter({ file.members[$0].role == .street && file.members[$0].visibility == .hidden })
            .min(by: { lhs, rhs in
                let left = file.members[lhs]
                let right = file.members[rhs]
                if left.loyalty != right.loyalty { return left.loyalty < right.loyalty }
                return left.id < right.id
            }) else { return }
        file.members[index].visibility = .suspected
    }

    private static func traitNote(from previous: Int, to current: Int) -> String? {
        if previous < 3, current >= 3 { return "Street loyalty is now on the file." }
        if previous < 5, current >= 5 { return "Flip difficulty is now on the file." }
        if previous < 7, current >= 7 { return "A hierarchy hole opened." }
        return nil
    }

    private static func activateFirstFrozen(in law: inout LawEnforcementState) {
        if let frozen = law.cases.indices.first(where: { law.cases[$0].status == .frozen }) {
            law.cases[frozen].status = .active
            law.activeCaseID = law.cases[frozen].id
        } else {
            law.activeCaseID = nil
        }
    }

    private static func seedReplacement(into law: inout LawEnforcementState, closedNotoriety: Int) {
        let nonClosed = law.cases.filter { $0.status != .closed }.count
        guard nonClosed < 2, law.cases.count < LawEnforcementState.caseCap else {
            if law.activeCase == nil, let frozen = law.cases.indices.first(where: { law.cases[$0].status == .frozen }) {
                law.cases[frozen].status = .active
                law.activeCaseID = law.cases[frozen].id
            }
            return
        }
        let file = replacementCrew(sequence: law.closures, notoriety: min(28, closedNotoriety + 4))
        law.cases.append(file)
        law.activeCaseID = file.id
    }

    private static func eastYard() -> LECaseFile {
        LECaseFile(
            id: "east-yard",
            name: "East Yard crew",
            notoriety: 14,
            heat: 8,
            organizationTrust: 46,
            status: .active,
            members: [
                member("east-luis", "Luis Ortega", .street, .suspected, 38, 27),
                member("east-amy", "Amy Cho", .street, .hidden, 55, 35),
                member("east-ben", "Ben Ruiz", .street, .hidden, 71, 43),
                member("east-inez", "Inez Calder", .lieutenant, .hidden, 64, 50),
                member("east-boss", "Unidentified senior", .hiddenBoss, .hidden, 82, 81)
            ]
        )
    }

    private static func harborStep() -> LECaseFile {
        LECaseFile(
            id: "harbor-step",
            name: "Harbor Step",
            notoriety: 32,
            heat: 16,
            organizationTrust: 58,
            status: .active,
            members: [
                member("harbor-marisol", "Marisol Vega", .street, .suspected, 44, flip(44, .street)),
                member("harbor-drew", "Drew Patel", .street, .hidden, 58, flip(58, .street)),
                member("harbor-chris", "Chris Lang", .street, .hidden, 74, flip(74, .street)),
                member("harbor-helen", "Helen Briggs", .lieutenant, .hidden, 68, flip(68, .lieutenant)),
                member("harbor-boss", "Unidentified senior", .hiddenBoss, .hidden, 84, flip(84, .hiddenBoss))
            ],
            kind: .drug
        )
    }

    private static func meridian() -> LECaseFile {
        LECaseFile(
            id: "meridian-wire",
            name: "Meridian",
            notoriety: 24,
            heat: 6,
            organizationTrust: 40,
            status: .active,
            members: [
                member("meridian-ruth", "Ruth Adeyemi", .street, .suspected, 36, flip(36, .street)),
                member("meridian-owen", "Owen Park", .street, .hidden, 52, flip(52, .street)),
                member("meridian-lila", "Lila Berg", .street, .hidden, 66, flip(66, .street)),
                member("meridian-nate", "Nate Cho", .lieutenant, .hidden, 60, flip(60, .lieutenant)),
                member("meridian-boss", "Unidentified senior", .hiddenBoss, .hidden, 80, flip(80, .hiddenBoss))
            ],
            kind: .intelligence
        )
    }

    private static func northStair() -> LECaseFile {
        LECaseFile(
            id: "north-stair",
            name: "North stair",
            notoriety: 26,
            heat: 18,
            organizationTrust: 44,
            status: .active,
            members: [
                member("north-vic", "Vic Ramos", .street, .suspected, 48, flip(48, .street)),
                member("north-erin", "Erin Shaw", .street, .hidden, 61, flip(61, .street)),
                member("north-paul", "Paul Ike", .street, .hidden, 77, flip(77, .street)),
                member("north-june", "June Hart", .lieutenant, .hidden, 70, flip(70, .lieutenant)),
                member("north-boss", "Unidentified senior", .hiddenBoss, .hidden, 86, flip(86, .hiddenBoss))
            ],
            kind: .tactical
        )
    }

    private static func lowline() -> LECaseFile {
        LECaseFile(
            id: "lowline",
            name: "Lowline runners",
            notoriety: 20,
            heat: 10,
            organizationTrust: 52,
            status: .frozen,
            members: lowlineMembers(prefix: "lowline")
        )
    }

    private static func replacementCrew(sequence: Int, notoriety: Int) -> LECaseFile {
        LECaseFile(
            id: "replacement-\(sequence)",
            name: "Replacement crew \(sequence)",
            notoriety: notoriety,
            heat: 12,
            organizationTrust: 50,
            status: .active,
            members: lowlineMembers(prefix: "replacement-\(sequence)")
        )
    }

    private static func lowlineMembers(prefix: String) -> [LECaseMember] {
        [
            member("\(prefix)-street-1", "Sam Ibarra", .street, .suspected, 44, flip(44, .street)),
            member("\(prefix)-street-2", "Rae Nguyen", .street, .hidden, 58, flip(58, .street)),
            member("\(prefix)-street-3", "Chris Dall", .street, .hidden, 74, flip(74, .street)),
            member("\(prefix)-lieutenant", "Owen Briggs", .lieutenant, .hidden, 68, flip(68, .lieutenant)),
            member("\(prefix)-boss", "Unidentified senior", .hiddenBoss, .hidden, 84, flip(84, .hiddenBoss))
        ]
    }

    private static func member(
        _ id: String,
        _ name: String,
        _ role: LEMemberRole,
        _ visibility: LEVisibility,
        _ loyalty: Int,
        _ flipDifficulty: Int
    ) -> LECaseMember {
        LECaseMember(id: id, name: name, role: role, visibility: visibility, loyalty: loyalty, flipDifficulty: flipDifficulty)
    }

    private static func flip(_ loyalty: Int, _ role: LEMemberRole) -> Int {
        let bonus: Int
        switch role {
        case .street: bonus = 8
        case .lieutenant: bonus = 18
        case .hiddenBoss: bonus = 40
        }
        return min(95, max(5, loyalty / 2 + bonus))
    }

    // MARK: - Presentation and gates

    private static func refusal(_ command: LawEnforcementCommand, state: LifeState, usesThisYear: Int) -> String? {
        if command == .join {
            if state.character.age < 18 { return "Available at age 18" }
            if state.prison.isIncarcerated { return "Unavailable while incarcerated" }
            if state.career.criminalPath != nil { return "A criminal path blocks the badge" }
            if state.career.lawEnforcement != nil { return "You are already on the force" }
            return nil
        }
        guard let law = state.career.lawEnforcement else { return "Join the force first" }
        if usesThisYear >= command.annualLimit { return "Spent for this year — Age Up to refresh" }
        guard let file = law.activeCase else { return "No active street case" }
        switch command {
        case .join:
            return nil
        case .switchStreetCase:
            return law.cases.contains { $0.status == .frozen } ? nil : "No frozen street case"
        case .gatherStreetEvidence:
            return nil
        case .setStreetSting:
            return file.caseKnowledge >= 25 ? nil : "Requires case knowledge 25"
        case .makeStreetArrest(let memberID):
            guard let member = file.members.first(where: { $0.id == memberID }) else { return "That person is not on the file" }
            return canArrest(member) ? nil : "That person cannot be arrested"
        case .attemptStreetFlip(let memberID):
            guard let member = file.members.first(where: { $0.id == memberID }) else { return "That person is not on the file" }
            return canFlip(member, law: law) ? nil : "That person cannot be flipped"
        case .requestRaidSupport(let coworkerID):
            guard law.coworkers.contains(where: { $0.id == coworkerID }) else { return "That coworker is not on the squad" }
            if file.caseKnowledge < 40 { return "Requires case knowledge 40" }
            return file.members.contains { $0.visibility == .identified } ? nil : "Requires an identified member"
        case .lookTheOtherWay:
            return file.studyCount >= 3 ? nil : "Study the crew before you look away"
        case .openDrugCase:
            if law.cases.contains(where: { $0.kind == .drug }) { return "A drug case is already on the file" }
            if !rankReached(law.rank, unlock: law.specializationUnlockRank) {
                return "Requires \(law.specializationUnlockRank.title)"
            }
            if law.closures < 1 { return "Close a street case first" }
            return law.cases.count >= LawEnforcementState.caseCap ? "The desk is full" : nil
        case .runBuyBust:
            if file.kind != .drug { return "Requires a drug case" }
            if !file.knownFacts.contains(supplierFact) { return "Supplier is still unknown" }
            return file.caseKnowledge >= 30 ? nil : "Requires case knowledge 30"
        case .takeTheCut:
            return law.dirtyTier >= 1 ? nil : "Look the other way before you take a cut"
        case .tipTheTarget:
            return law.dirtyTier >= 2 ? nil : "Take a cut before you tip the crew"
        case .runProtection:
            return law.dirtyTier >= 3 ? nil : "Tip the crew before you run protection"
        case .openIntelligenceCase:
            if law.cases.contains(where: { $0.kind == .intelligence }) { return "An intelligence case is already on the file" }
            if !rankReached(law.rank, unlock: law.specializationUnlockRank) {
                return "Requires \(law.specializationUnlockRank.title)"
            }
            return law.cases.count >= LawEnforcementState.caseCap ? "The desk is full" : nil
        case .openTacticalCase:
            if law.cases.contains(where: { $0.kind == .tactical }) { return "A tactical case is already on the file" }
            if !rankReached(law.rank, unlock: law.specializationUnlockRank) {
                return "Requires \(law.specializationUnlockRank.title)"
            }
            return law.cases.count >= LawEnforcementState.caseCap ? "The desk is full" : nil
        case .runSurveillance:
            return file.kind == .intelligence ? nil : "Requires an intelligence case"
        case .executeBreach(let coworkerID):
            guard law.coworkers.contains(where: { $0.id == coworkerID }) else { return "That coworker is not on the squad" }
            if file.kind != .tactical { return "Requires a tactical case" }
            return file.caseKnowledge >= 15 ? nil : "Requires case knowledge 15"
        }
    }

    private static func canOpenDrugCase(_ law: LawEnforcementState) -> Bool {
        rankReached(law.rank, unlock: law.specializationUnlockRank)
            && law.closures >= 1
            && !law.cases.contains(where: { $0.kind == .drug })
            && law.cases.count < LawEnforcementState.caseCap
    }

    private static func canOpenIntelligence(_ law: LawEnforcementState) -> Bool {
        rankReached(law.rank, unlock: law.specializationUnlockRank)
            && !law.cases.contains(where: { $0.kind == .intelligence })
            && law.cases.count < LawEnforcementState.caseCap
    }

    private static func canOpenTactical(_ law: LawEnforcementState) -> Bool {
        rankReached(law.rank, unlock: law.specializationUnlockRank)
            && !law.cases.contains(where: { $0.kind == .tactical })
            && law.cases.count < LawEnforcementState.caseCap
    }

    private static func rankReached(_ rank: LERank, unlock: LERank) -> Bool {
        rankOrder(rank) >= rankOrder(unlock)
    }

    private static func rankOrder(_ rank: LERank) -> Int {
        switch rank {
        case .officer: 0
        case .detective: 1
        case .sergeant: 2
        }
    }

    private static func consequences(for law: LawEnforcementState, age: Int) -> [DomainConsequence] {
        if law.trauma >= 70 {
            return [
                consequence(.health, .major, 2, age: age, headline: "The work is sitting in your body", detail: "Chronic trauma from the job is taking recovery with it."),
                homeConsequence(age: age)
            ]
        }
        if law.trauma >= 40 {
            var items = [consequence(.health, .minor, 1, age: age, headline: "The work is sitting in your body", detail: "The year left a physical mark the next shift will still feel.")]
            if law.trauma >= 50 { items.append(homeConsequence(age: age)) }
            return items
        }
        if law.trauma >= 50 || law.internalHeat >= 25 {
            return [homeConsequence(age: age)]
        }
        return []
    }

    private static func homeConsequence(age: Int) -> DomainConsequence {
        consequence(.relationships, .minor, 1, age: age, headline: "The job came home", detail: "Absence and the weight of the work reached the people who live with it.")
    }

    private static func consequence(
        _ target: ConsequenceDomain,
        _ magnitude: ConsequenceMagnitude,
        _ years: Int,
        age: Int,
        headline: String,
        detail: String
    ) -> DomainConsequence {
        DomainConsequence(
            source: .career, target: target, kind: .burnout, magnitude: magnitude,
            openedAge: age, yearsRemaining: years, headline: headline, detail: detail
        )
    }

    private static func memberLine(_ member: LECaseMember) -> String {
        if member.role == .hiddenBoss {
            return member.visibility == .suspected ? "Unidentified senior" : "Hidden senior"
        }
        if member.visibility == .hidden {
            return member.role == .lieutenant ? "Hidden lieutenant" : "Hidden street contact"
        }
        let loyalty = member.knownFacts.contains(loyaltyFact) ? "loyalty \(member.loyalty)" : "loyalty unknown"
        let flip = member.knownFacts.contains(flipFact) ? "flip \(member.flipDifficulty)" : "flip unknown"
        let state = member.flipped ? "flipped" : (member.arrested ? "arrested" : member.visibility.rawValue)
        return "\(displayName(member)) · \(state) · \(loyalty) · \(flip)"
    }

    private static func displayName(_ member: LECaseMember) -> String {
        member.role == .hiddenBoss && member.visibility != .hidden ? "Unidentified senior" : member.name
    }

    private static func activeIndex(_ law: LawEnforcementState) -> Int? {
        law.cases.firstIndex { $0.id == law.activeCaseID && $0.status == .active }
    }

    private static func loyaltyPenalty(_ member: LECaseMember) -> Int {
        member.knownFacts.contains(loyaltyFact) ? member.loyalty / 5 : 12
    }

    private static func flipPenalty(_ member: LECaseMember) -> Int {
        member.knownFacts.contains(flipFact) ? member.flipDifficulty / 4 : 14
    }

    private static func rankBonus(_ rank: LERank) -> Int {
        switch rank {
        case .officer: 0
        case .detective: 6
        case .sergeant: 10
        }
    }
}

extension LECaseFile {
    private enum CodingKeys: String, CodingKey {
        case id, name, notoriety, heat, organizationTrust, studyCount, caseKnowledge, peakKnowledge, yearsOpen, status, members
        case kind, knownFacts, successfulBuyBusts, successfulBreaches
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        notoriety = try c.decode(Int.self, forKey: .notoriety)
        heat = try c.decode(Int.self, forKey: .heat)
        organizationTrust = try c.decode(Int.self, forKey: .organizationTrust)
        studyCount = try c.decodeIfPresent(Int.self, forKey: .studyCount) ?? 0
        caseKnowledge = try c.decodeIfPresent(Int.self, forKey: .caseKnowledge) ?? 0
        peakKnowledge = try c.decodeIfPresent(Int.self, forKey: .peakKnowledge) ?? 0
        yearsOpen = try c.decodeIfPresent(Int.self, forKey: .yearsOpen) ?? 0
        status = try c.decode(LECaseStatus.self, forKey: .status)
        members = try c.decode([LECaseMember].self, forKey: .members)
        kind = try c.decodeIfPresent(LECaseKind.self, forKey: .kind) ?? .street
        knownFacts = try c.decodeIfPresent(Set<String>.self, forKey: .knownFacts) ?? []
        successfulBuyBusts = try c.decodeIfPresent(Int.self, forKey: .successfulBuyBusts) ?? 0
        successfulBreaches = try c.decodeIfPresent(Int.self, forKey: .successfulBreaches) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(notoriety, forKey: .notoriety)
        try c.encode(heat, forKey: .heat)
        try c.encode(organizationTrust, forKey: .organizationTrust)
        try c.encode(studyCount, forKey: .studyCount)
        try c.encode(caseKnowledge, forKey: .caseKnowledge)
        try c.encode(peakKnowledge, forKey: .peakKnowledge)
        try c.encode(yearsOpen, forKey: .yearsOpen)
        try c.encode(status, forKey: .status)
        try c.encode(members, forKey: .members)
        try c.encode(kind, forKey: .kind)
        try c.encode(knownFacts, forKey: .knownFacts)
        try c.encode(successfulBuyBusts, forKey: .successfulBuyBusts)
        try c.encode(successfulBreaches, forKey: .successfulBreaches)
    }
}

extension LawEnforcementState {
    private enum CodingKeys: String, CodingKey {
        case rank, yearsInRank, skill, experience, trauma, internalHeat, publicTrust, dirtyTier
        case academyBoost, specializationUnlockRank, closures, activeCaseID, cases, coworkers
        case actedThisYear, pressureThisYear, failedFlipThisYear, failedRaidThisYear, dirtyThisYear
        case raidCoworkerSpecialty, workedDrugCase
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        rank = try c.decodeIfPresent(LERank.self, forKey: .rank) ?? .officer
        yearsInRank = try c.decodeIfPresent(Int.self, forKey: .yearsInRank) ?? 0
        skill = try c.decodeIfPresent(Int.self, forKey: .skill) ?? 22
        experience = try c.decodeIfPresent(Int.self, forKey: .experience) ?? 0
        trauma = try c.decodeIfPresent(Int.self, forKey: .trauma) ?? 4
        internalHeat = try c.decodeIfPresent(Int.self, forKey: .internalHeat) ?? 0
        publicTrust = try c.decodeIfPresent(Int.self, forKey: .publicTrust) ?? 58
        dirtyTier = try c.decodeIfPresent(Int.self, forKey: .dirtyTier) ?? 0
        academyBoost = try c.decodeIfPresent(Bool.self, forKey: .academyBoost) ?? false
        specializationUnlockRank = try c.decodeIfPresent(LERank.self, forKey: .specializationUnlockRank) ?? .sergeant
        closures = try c.decodeIfPresent(Int.self, forKey: .closures) ?? 0
        activeCaseID = try c.decodeIfPresent(String.self, forKey: .activeCaseID)
        cases = try c.decodeIfPresent([LECaseFile].self, forKey: .cases) ?? []
        coworkers = try c.decodeIfPresent([LECoworker].self, forKey: .coworkers) ?? []
        actedThisYear = try c.decodeIfPresent(Bool.self, forKey: .actedThisYear) ?? false
        pressureThisYear = try c.decodeIfPresent(Bool.self, forKey: .pressureThisYear) ?? false
        failedFlipThisYear = try c.decodeIfPresent(Bool.self, forKey: .failedFlipThisYear) ?? false
        failedRaidThisYear = try c.decodeIfPresent(Bool.self, forKey: .failedRaidThisYear) ?? false
        dirtyThisYear = try c.decodeIfPresent(Bool.self, forKey: .dirtyThisYear) ?? false
        raidCoworkerSpecialty = try c.decodeIfPresent(LECoworkerSpecialty.self, forKey: .raidCoworkerSpecialty)
        workedDrugCase = try c.decodeIfPresent(Bool.self, forKey: .workedDrugCase) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(rank, forKey: .rank)
        try c.encode(yearsInRank, forKey: .yearsInRank)
        try c.encode(skill, forKey: .skill)
        try c.encode(experience, forKey: .experience)
        try c.encode(trauma, forKey: .trauma)
        try c.encode(internalHeat, forKey: .internalHeat)
        try c.encode(publicTrust, forKey: .publicTrust)
        try c.encode(dirtyTier, forKey: .dirtyTier)
        try c.encode(academyBoost, forKey: .academyBoost)
        try c.encode(specializationUnlockRank, forKey: .specializationUnlockRank)
        try c.encode(closures, forKey: .closures)
        try c.encodeIfPresent(activeCaseID, forKey: .activeCaseID)
        try c.encode(cases, forKey: .cases)
        try c.encode(coworkers, forKey: .coworkers)
        try c.encode(actedThisYear, forKey: .actedThisYear)
        try c.encode(pressureThisYear, forKey: .pressureThisYear)
        try c.encode(failedFlipThisYear, forKey: .failedFlipThisYear)
        try c.encode(failedRaidThisYear, forKey: .failedRaidThisYear)
        try c.encode(dirtyThisYear, forKey: .dirtyThisYear)
        try c.encodeIfPresent(raidCoworkerSpecialty, forKey: .raidCoworkerSpecialty)
        try c.encode(workedDrugCase, forKey: .workedDrugCase)
    }
}
