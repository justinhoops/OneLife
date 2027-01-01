import Foundation

private func politicsBound(_ value: Int) -> Int { min(100, max(0, value)) }

enum PoliticalOffice: String, Codable, CaseIterable, Identifiable {
    case cityCouncil
    case mayor
    case governor
    case president

    var id: String { rawValue }
    var title: String {
        switch self {
        case .cityCouncil: "City Council Member"
        case .mayor: "Mayor"
        case .governor: "Governor"
        case .president: "President"
        }
    }
    var annualSalary: Int {
        switch self {
        case .cityCouncil: 65_000
        case .mayor: 125_000
        case .governor: 210_000
        case .president: 400_000
        }
    }
    /// Donors give more to higher offices. Scales the yearly growth of the campaign fund.
    var fundraisingMultiplier: Int {
        switch self {
        case .cityCouncil: 1
        case .mayor: 3
        case .governor: 8
        case .president: 20
        }
    }
    var campaignCost: Int {
        switch self {
        case .cityCouncil: 8_000
        case .mayor: 18_000
        case .governor: 35_000
        case .president: 150_000
        }
    }
    /// Scales positive scandal gains. Council is the quiet seat; the presidency is the loud one.
    var scrutinyPercent: Int {
        switch self {
        case .cityCouncil: 100
        case .mayor: 135
        case .governor: 175
        case .president: 220
        }
    }
    /// Scandal heat at or above this level can trigger a legal finding.
    var legalThreshold: Int {
        switch self {
        case .cityCouncil: 80
        case .mayor: 70
        case .governor: 60
        case .president: 55
        }
    }
    /// Passed to LegalSystem.applyPoliticalFinding. Governor and presidential findings are felonies.
    var findingSeverity: Int {
        switch self {
        case .cityCouncil, .mayor: 1
        case .governor, .president: 2
        }
    }
    /// Campaign fund required to run for the next office. Higher than holding this seat.
    /// The presidency has no next office; its bid uses presidentialEntryIssue instead.
    var stepUpCost: Int {
        switch self {
        case .cityCouncil: 24_000
        case .mayor: 48_000
        case .governor: 80_000
        case .president: 0
        }
    }
    var next: PoliticalOffice? {
        switch self {
        case .cityCouncil: .mayor
        case .mayor: .governor
        case .governor: .president
        case .president: nil
        }
    }
    var rank: Int {
        switch self {
        case .cityCouncil: 0
        case .mayor: 1
        case .governor: 2
        case .president: 3
        }
    }
    /// Governor races are a primary and a general. The presidency uses its own two-beat.
    var usesSplitBallot: Bool { self == .governor }
}

enum VoterMood: String, Codable, CaseIterable, Identifiable {
    case populist
    case statusQuo
    case antiEstablishment
    case economicAnxiety

    var id: String { rawValue }
    var title: String {
        switch self {
        case .populist: "Populist"
        case .statusQuo: "Status Quo"
        case .antiEstablishment: "Anti-Establishment"
        case .economicAnxiety: "Economic Anxiety"
        }
    }
}

enum PressIntensity: String, Codable, CaseIterable, Identifiable {
    case quiet
    case standard
    case cutthroat

    var id: String { rawValue }
    var title: String {
        switch self {
        case .quiet: "Quiet"
        case .standard: "Standard"
        case .cutthroat: "Cutthroat"
        }
    }
    /// Applied with office scrutiny to every scandal-heat gain.
    var percent: Int {
        switch self {
        case .quiet: 85
        case .standard: 100
        case .cutthroat: 125
        }
    }
}

struct PoliticalClimate: Codable, Equatable {
    var voterMood: VoterMood = .statusQuo
    var pressIntensity: PressIntensity = .standard
}

enum CampaignStyle: Equatable {
    case grassroots
    case media
    case patron
    case stepUp
}

struct PoliticalOpponent: Codable, Equatable {
    enum Archetype: String, Codable, CaseIterable, Identifiable {
        case machineInsider
        case charismaticOutsider
        case cleanReformer
        case partyFirebrand

        var id: String { rawValue }
        var title: String {
            switch self {
            case .machineInsider: "Machine Insider"
            case .charismaticOutsider: "Charismatic Outsider"
            case .cleanReformer: "Clean Reformer"
            case .partyFirebrand: "Party Firebrand"
            }
        }
    }

    var archetype: Archetype
    var strength: Int

    mutating func clamp() {
        strength = min(75, max(35, strength))
    }
}

enum PoliticalAffiliation: String, Codable, CaseIterable, Identifiable {
    case democrat
    case republican
    case independent

    var id: String { rawValue }
    var title: String {
        switch self {
        case .democrat: "Democrat"
        case .republican: "Republican"
        case .independent: "Independent"
        }
    }
    var answersToAParty: Bool { self != .independent }
    /// Democrat and Republican trade places. An independent enters the Democratic lane.
    var switched: PoliticalAffiliation {
        switch self {
        case .democrat: .republican
        case .republican: .democrat
        case .independent: .democrat
        }
    }
}

enum CabinetRole: String, Codable, CaseIterable, Identifiable {
    case chiefOfStaff
    case treasury
    case defense
    case attorneyGeneral

    var id: String { rawValue }
    var title: String {
        switch self {
        case .chiefOfStaff: "Chief of Staff"
        case .treasury: "Treasury"
        case .defense: "Defense"
        case .attorneyGeneral: "Attorney General"
        }
    }
}

struct CabinetMember: Codable, Equatable {
    var role: CabinetRole
    var competence: Int
    var loyalty: Int
    var scandalRisk: Int
    var crossParty: Bool

    mutating func clamp() {
        competence = politicsBound(competence)
        loyalty = politicsBound(loyalty)
        scandalRisk = politicsBound(scandalRisk)
    }
}

enum PresidentialAgenda: String, Codable, CaseIterable, Identifiable {
    case economy
    case infrastructure
    case nationalSecurity
    case reform

    var id: String { rawValue }
    var title: String {
        switch self {
        case .economy: "Economy"
        case .infrastructure: "Infrastructure"
        case .nationalSecurity: "National Security"
        case .reform: "Reform"
        }
    }
}

struct PresidencyState: Codable, Equatable {
    var cabinet: [CabinetMember] = []
    var politicalCapital = 40
    var congressSupport = 45
    var agenda: PresidentialAgenda = .economy
    var agendaProgress = 0
    var legacyScore = 0
    var impeachmentPressure = 0
    var removedByImpeachment = false

    mutating func clamp() {
        for index in cabinet.indices { cabinet[index].clamp() }
        politicalCapital = politicsBound(politicalCapital)
        congressSupport = politicsBound(congressSupport)
        agendaProgress = politicsBound(agendaProgress)
        legacyScore = politicsBound(legacyScore)
        impeachmentPressure = politicsBound(impeachmentPressure)
    }

    func member(_ role: CabinetRole) -> CabinetMember? {
        cabinet.first { $0.role == role }
    }

    static func inaugural(_ politics: PoliticsState, random: inout SeededRandom) -> PresidencyState {
        func rolledSeat(_ role: CabinetRole) -> CabinetMember {
            let roll = random.next(in: 1...100)
            return CabinetMember(
                role: role,
                competence: 25 + (roll - 1) % 71,
                loyalty: 25 + ((roll * 3) - 1) % 71,
                scandalRisk: 25 + ((roll * 5) - 1) % 71,
                crossParty: roll >= 80
            )
        }
        let partisanCongress = 42 + politics.partyStanding / 5
        let congress = politics.affiliation == .independent
            ? politicsBound(partisanCongress - 12 + politics.nationalProfile / 10 - politics.partyStanding / 5)
            : politicsBound(partisanCongress)
        let agendaRoll = random.next(in: 1...100)
        let agenda = PresidentialAgenda.allCases[(agendaRoll - 1) % PresidentialAgenda.allCases.count]
        var presidency = PresidencyState(
            cabinet: [
                rolledSeat(.chiefOfStaff),
                rolledSeat(.treasury),
                rolledSeat(.defense),
                rolledSeat(.attorneyGeneral)
            ],
            politicalCapital: politicsBound(30 + politics.approval / 3),
            congressSupport: congress,
            agenda: agenda,
            agendaProgress: 0,
            legacyScore: politicsBound(politics.policyLegacy / 3),
            impeachmentPressure: politicsBound(politics.scandalHeat / 4),
            removedByImpeachment: false
        )
        presidency.clamp()
        return presidency
    }
}

enum PoliticalOfficeAction: Equatable {
    case workDistrict
    case cityHallBriefing
    case statewideTour

    var office: PoliticalOffice {
        switch self {
        case .workDistrict: .cityCouncil
        case .cityHallBriefing: .mayor
        case .statewideTour: .governor
        }
    }
}

/// Political progression data is owned by Career; PoliticsSystem is its only processor.
struct PoliticsState: Codable, Equatable {
    var office: PoliticalOffice = .cityCouncil
    var term = 1
    var yearsInTerm = 0
    var active = true
    var approval = 50
    var scandalHeat = 0
    var policyLegacy = 0
    var donorBase = 35
    var campaignFund = 12_000
    var ethics = 65
    var voterBase = 35
    var charisma = 50
    var burnout = 18
    var electionsWon = 1
    /// Council board, city departments, or the state legislature, depending on the seat.
    var coalitionSupport = 45
    /// Built mostly as governor. The presidential gate reads it.
    var nationalProfile = 0
    var affiliation: PoliticalAffiliation = .independent
    /// Standing with the party that would nominate you. A switch resets this to 30.
    var partyStanding = 50
    var highestOffice: PoliticalOffice = .cityCouncil
    var presidency: PresidencyState? = nil
    var foundationLaunched = false
    var publishedPresidentialBook = false
    var publishedTellAll = false
    var legalDrainRemaining = 0
    /// Rolled on entry and again at the end of every four-year term.
    var climate = PoliticalClimate()
    /// Last three governing events, newest first. Used to avoid an immediate repeat.
    var recentEventIDs: [String] = []
    var pendingEventID: String? = nil
    /// The opponent rolled for the latest primary or general.
    var opponent: PoliticalOpponent? = nil
    /// Stories bought off the record. Each one has a seeded chance to surface as a whistleblower on a later governing year.
    var buriedStories = 0
    /// Extra election edge from a dark-money chest. Spent by the next race.
    var darkMoneyEdge = 0
    var syndicateBacking = false
    var loyalistShield = false
    var shieldCracks = 0
    var kingmakerLegacy = false
    var pleaDeal = false
    var imprisonedInOffice = false

    mutating func clamp() {
        term = min(2, max(1, term))
        yearsInTerm = min(4, max(0, yearsInTerm))
        approval = politicsBound(approval)
        scandalHeat = politicsBound(scandalHeat)
        policyLegacy = politicsBound(policyLegacy)
        donorBase = politicsBound(donorBase)
        campaignFund = min(PoliticsSystem.campaignFundCap, max(0, campaignFund))
        ethics = politicsBound(ethics)
        voterBase = politicsBound(voterBase)
        charisma = politicsBound(charisma)
        burnout = politicsBound(burnout)
        electionsWon = max(0, electionsWon)
        coalitionSupport = politicsBound(coalitionSupport)
        nationalProfile = politicsBound(nationalProfile)
        partyStanding = politicsBound(partyStanding)
        legalDrainRemaining = max(0, legalDrainRemaining)
        recentEventIDs = Array(recentEventIDs.prefix(3))
        buriedStories = min(5, max(0, buriedStories))
        darkMoneyEdge = min(30, max(0, darkMoneyEdge))
        shieldCracks = min(5, max(0, shieldCracks))
        opponent?.clamp()
        presidency?.clamp()
    }
}

extension PoliticsState {
    enum CodingKeys: String, CodingKey {
        case office, term, yearsInTerm, active, approval, scandalHeat, policyLegacy
        case donorBase, campaignFund, ethics, voterBase, charisma, burnout, electionsWon
        case coalitionSupport, nationalProfile, affiliation, partyStanding, highestOffice, presidency
        case foundationLaunched, publishedPresidentialBook, publishedTellAll, legalDrainRemaining
        case climate, recentEventIDs, pendingEventID, opponent
        case buriedStories, darkMoneyEdge, syndicateBacking, loyalistShield, shieldCracks
        case kingmakerLegacy, pleaDeal, imprisonedInOffice
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            office: try c.decodeIfPresent(PoliticalOffice.self, forKey: .office) ?? .cityCouncil,
            term: try c.decodeIfPresent(Int.self, forKey: .term) ?? 1,
            yearsInTerm: try c.decodeIfPresent(Int.self, forKey: .yearsInTerm) ?? 0,
            active: try c.decodeIfPresent(Bool.self, forKey: .active) ?? true,
            approval: try c.decodeIfPresent(Int.self, forKey: .approval) ?? 50,
            scandalHeat: try c.decodeIfPresent(Int.self, forKey: .scandalHeat) ?? 0,
            policyLegacy: try c.decodeIfPresent(Int.self, forKey: .policyLegacy) ?? 0,
            donorBase: try c.decodeIfPresent(Int.self, forKey: .donorBase) ?? 35,
            campaignFund: try c.decodeIfPresent(Int.self, forKey: .campaignFund) ?? 12_000,
            ethics: try c.decodeIfPresent(Int.self, forKey: .ethics) ?? 65,
            voterBase: try c.decodeIfPresent(Int.self, forKey: .voterBase) ?? 35,
            charisma: try c.decodeIfPresent(Int.self, forKey: .charisma) ?? 50,
            burnout: try c.decodeIfPresent(Int.self, forKey: .burnout) ?? 18,
            electionsWon: try c.decodeIfPresent(Int.self, forKey: .electionsWon) ?? 1,
            coalitionSupport: try c.decodeIfPresent(Int.self, forKey: .coalitionSupport) ?? 45,
            nationalProfile: try c.decodeIfPresent(Int.self, forKey: .nationalProfile) ?? 0,
            affiliation: try c.decodeIfPresent(PoliticalAffiliation.self, forKey: .affiliation) ?? .independent,
            partyStanding: try c.decodeIfPresent(Int.self, forKey: .partyStanding) ?? 50,
            highestOffice: try c.decodeIfPresent(PoliticalOffice.self, forKey: .highestOffice) ?? .cityCouncil,
            presidency: try c.decodeIfPresent(PresidencyState.self, forKey: .presidency),
            foundationLaunched: try c.decodeIfPresent(Bool.self, forKey: .foundationLaunched) ?? false,
            publishedPresidentialBook: try c.decodeIfPresent(Bool.self, forKey: .publishedPresidentialBook) ?? false,
            publishedTellAll: try c.decodeIfPresent(Bool.self, forKey: .publishedTellAll) ?? false,
            legalDrainRemaining: try c.decodeIfPresent(Int.self, forKey: .legalDrainRemaining) ?? 0,
            climate: try c.decodeIfPresent(PoliticalClimate.self, forKey: .climate) ?? PoliticalClimate(),
            recentEventIDs: try c.decodeIfPresent([String].self, forKey: .recentEventIDs) ?? [],
            pendingEventID: try c.decodeIfPresent(String.self, forKey: .pendingEventID),
            opponent: try c.decodeIfPresent(PoliticalOpponent.self, forKey: .opponent),
            buriedStories: try c.decodeIfPresent(Int.self, forKey: .buriedStories) ?? 0,
            darkMoneyEdge: try c.decodeIfPresent(Int.self, forKey: .darkMoneyEdge) ?? 0,
            syndicateBacking: try c.decodeIfPresent(Bool.self, forKey: .syndicateBacking) ?? false,
            loyalistShield: try c.decodeIfPresent(Bool.self, forKey: .loyalistShield) ?? false,
            shieldCracks: try c.decodeIfPresent(Int.self, forKey: .shieldCracks) ?? 0,
            kingmakerLegacy: try c.decodeIfPresent(Bool.self, forKey: .kingmakerLegacy) ?? false,
            pleaDeal: try c.decodeIfPresent(Bool.self, forKey: .pleaDeal) ?? false,
            imprisonedInOffice: try c.decodeIfPresent(Bool.self, forKey: .imprisonedInOffice) ?? false
        )
        clamp()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(office, forKey: .office)
        try c.encode(term, forKey: .term)
        try c.encode(yearsInTerm, forKey: .yearsInTerm)
        try c.encode(active, forKey: .active)
        try c.encode(approval, forKey: .approval)
        try c.encode(scandalHeat, forKey: .scandalHeat)
        try c.encode(policyLegacy, forKey: .policyLegacy)
        try c.encode(donorBase, forKey: .donorBase)
        try c.encode(campaignFund, forKey: .campaignFund)
        try c.encode(ethics, forKey: .ethics)
        try c.encode(voterBase, forKey: .voterBase)
        try c.encode(charisma, forKey: .charisma)
        try c.encode(burnout, forKey: .burnout)
        try c.encode(electionsWon, forKey: .electionsWon)
        try c.encode(coalitionSupport, forKey: .coalitionSupport)
        try c.encode(nationalProfile, forKey: .nationalProfile)
        try c.encode(affiliation, forKey: .affiliation)
        try c.encode(partyStanding, forKey: .partyStanding)
        try c.encode(highestOffice, forKey: .highestOffice)
        try c.encodeIfPresent(presidency, forKey: .presidency)
        try c.encode(foundationLaunched, forKey: .foundationLaunched)
        try c.encode(publishedPresidentialBook, forKey: .publishedPresidentialBook)
        try c.encode(publishedTellAll, forKey: .publishedTellAll)
        try c.encode(legalDrainRemaining, forKey: .legalDrainRemaining)
        try c.encode(climate, forKey: .climate)
        try c.encode(recentEventIDs, forKey: .recentEventIDs)
        try c.encodeIfPresent(pendingEventID, forKey: .pendingEventID)
        try c.encodeIfPresent(opponent, forKey: .opponent)
        try c.encode(buriedStories, forKey: .buriedStories)
        try c.encode(darkMoneyEdge, forKey: .darkMoneyEdge)
        try c.encode(syndicateBacking, forKey: .syndicateBacking)
        try c.encode(loyalistShield, forKey: .loyalistShield)
        try c.encode(shieldCracks, forKey: .shieldCracks)
        try c.encode(kingmakerLegacy, forKey: .kingmakerLegacy)
        try c.encode(pleaDeal, forKey: .pleaDeal)
        try c.encode(imprisonedInOffice, forKey: .imprisonedInOffice)
    }
}

extension PoliticsState {
    var annualLegalBill: Int { 12_000 + scandalHeat * 50 }

    var pendingLegalBills: String? {
        guard !active, legalDrainRemaining > 0 else { return nil }
        let years = legalDrainRemaining == 1 ? "year" : "years"
        return "$\(annualLegalBill) a year for \(legalDrainRemaining) more \(years)"
    }

    var postOfficeHistory: String {
        var record = ""
        if publishedPresidentialBook { record += " Published a presidential book." }
        if publishedTellAll { record += " Published a tell-all that cost you reputation and brought legal bills." }
        if let bills = pendingLegalBills { record += " Legal bills still due from your time as \(office.title) were \(bills)." }
        return record
    }
}

enum PoliticsSystem {
    static let entryCapital = 25_000
    static let entryCampaignCost = 15_000
    static let presidentialMinimumFund = 500_000
    /// A fully funded presidential run, paid when the campaign fund can cover it.
    static let presidentialFullCampaign = 1_500_000
    static let campaignFundCap = 5_000_000
    static let presidentialBookPayout = 400_000
    static let presidentialMemoirPayout = 160_000
    static let presidentialMemoirDrainYears = 4

    private static let findingEffects: Set<PoliticsChoiceEffect> = [
        .donorContract, .protectDonor, .acceptBribe, .appointRelative, .funnelFamilyContract,
        .voteForDeveloper, .dealForDonor, .quietTheContract, .ignoreMisconduct, .downplayEmergency,
        .buryTheWhistleblower
    ]

    static func entryIssue(in state: LifeState) -> String? {
        guard state.career.careerClass == .normal else { return "Requires a normal career foundation" }
        guard state.career.level == .established || state.career.level == .senior else { return "Requires an established career" }
        guard state.career.performance >= CareerPolicy.specialMinimumPerformance else { return "Requires a proven career record" }
        guard state.stats.rep >= CareerPolicy.specialMinimumReputation else { return "Requires stronger public reputation" }
        guard state.cash >= entryCapital else { return "Requires $25,000 in campaign capital" }
        let publicService = [.government, .nonprofit, .school].contains(state.career.workplace.employer)
        let credentialed = state.education.credential || state.career.credentialProgress >= 30
        let leadershipRecord = state.personality.talent == .publicLeadership && state.career.skill >= 60
        guard publicService || credentialed || leadershipRecord else {
            return "Requires a relevant credential or public-service record"
        }
        return nil
    }

    static func enter(state: inout LifeState) -> DomainActionResolution {
        if let issue = entryIssue(in: state) {
            return DomainActionResolution(rejectionReason: issue)
        }
        let payment = FinanceSystem.transact(
            .init(amount: -entryCampaignCost, purpose: .optionalPurchase),
            state: &state
        )
        guard payment.accepted else {
            return DomainActionResolution(rejectionReason: "Campaign funding could not be paid")
        }
        state.career.careerClass = .special
        state.career.specialCareerID = .politics
        state.career.diamondCareerID = nil
        state.career.specialMomentum = 20
        state.career.security = 35
        state.career.burnout += 10
        var politics = PoliticsState(
            approval: min(75, max(35, state.stats.rep)),
            donorBase: min(75, max(25, state.career.negotiationLeverage / 2 + 30)),
            campaignFund: 12_000,
            ethics: min(85, max(35, 55 + (state.personality.talent == .publicLeadership ? 10 : 0))),
            voterBase: min(70, max(20, state.stats.rep - 10)),
            charisma: min(85, max(25, state.stats.rep + (state.personality.talent == .publicLeadership ? 10 : 0))),
            burnout: min(55, state.career.burnout + 10)
        )
        politics.climate = rollClimate(&state.randomStreams.career)
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Won A Seat On Council",
            detail: "Your record and campaign capital carried you into local office as an Independent. Party standing starts at 50. The climate is \(politics.climate.voterMood.title.lowercased()) and the press is \(politics.climate.pressIntensity.title.lowercased())."
        )
    }

    static func resolveYear(state: inout LifeState) -> SystemYearDeltas {
        guard var politics = state.career.politics else { return SystemYearDeltas() }
        if !politics.active { return resolvePostOfficeYear(&politics, state: &state) }
        if politics.office == .president, shouldRemoveFromOffice(politics, state: state) {
            return removeByImpeachment(&politics, state: &state)
        }
        politics.burnout = min(politics.burnout, state.career.burnout)
        politics.yearsInTerm += 1
        politics.campaignFund += (politics.donorBase * 55 + politics.approval * 35) * politics.office.fundraisingMultiplier
        let pressure = politics.approval < 42 || politics.scandalHeat >= 65
        var burnoutChange = pressure ? 7 : (politics.approval >= 65 && politics.scandalHeat < 30 ? -2 : 2)
        let gridlock = politics.office != .cityCouncil && politics.coalitionSupport < 40
        if gridlock { burnoutChange += 4 }
        let partyRevolt = politics.affiliation.answersToAParty && politics.office.usesSplitBallot && politics.partyStanding < 35
        if partyRevolt {
            burnoutChange += 3
            politics.coalitionSupport -= 2
        } else if politics.affiliation.answersToAParty && politics.office.usesSplitBallot && politics.partyStanding >= 70 {
            politics.coalitionSupport += 1
        }
        if politics.office == .president, var presidency = politics.presidency, politics.yearsInTerm == 2 {
            var shift = (politics.approval - 50) / 5
            if politics.affiliation.answersToAParty {
                shift += (politics.partyStanding - 50) / 10
            }
            switch politics.climate.voterMood {
            case .statusQuo:
                break
            case .populist:
                shift += politics.affiliation.answersToAParty ? -1 : 1
            case .antiEstablishment:
                shift += politics.affiliation.answersToAParty ? -1 : 2
            case .economicAnxiety:
                shift -= 1
            }
            presidency.congressSupport = politicsBound(presidency.congressSupport + shift)
            politics.presidency = presidency
        }
        politics.burnout += burnoutChange
        state.career.burnout += burnoutChange
        var result = SystemYearDeltas()
        if politics.approval >= 62 && politics.scandalHeat < 35 {
            politics.policyLegacy += politics.coalitionSupport >= 60 ? 3 : 2
            state.career.specialMomentum += 2
        } else if politics.approval < 40 {
            politics.approval -= 2
            state.career.specialMomentum -= 3
            if politics.coalitionSupport < 35 { politics.policyLegacy = max(0, politics.policyLegacy - 1) }
        } else if politics.coalitionSupport >= 60 {
            politics.policyLegacy += 1
        } else if politics.coalitionSupport < 35 {
            politics.policyLegacy = max(0, politics.policyLegacy - 1)
        }
        let profileBefore = politics.nationalProfile
        if politics.office == .governor, politics.coalitionSupport >= 60, politics.scandalHeat < 45 {
            politics.nationalProfile += 3
        }
        if politics.yearsInTerm >= 4 {
            politics.climate = rollClimate(&state.randomStreams.career)
            politics.pendingEventID = nil
            result.bullets.append("The political climate shifted")
        } else {
            drawGoverningEvent(&politics, state: &state)
        }
        if politics.burnout >= 70 {
            result.deltas.health -= 1
            result.deltas.love -= 1
        }
        politics.clamp()
        state.career.politics = politics
        result.bullets.append("\(politics.office.title) · approval \(politics.approval)")
        result.bullets.append("Political burnout \(burnoutChange >= 0 ? "+" : "")\(burnoutChange)")
        if gridlock { result.bullets.append("Coalition gridlock added pressure") }
        if partyRevolt { result.bullets.append("The party is in revolt") }
        if politics.nationalProfile > profileBefore { result.bullets.append("National profile \(politics.nationalProfile)") }
        if politics.office == .president, politics.yearsInTerm == 2, let congress = politics.presidency?.congressSupport {
            result.bullets.append("Midterm congress support \(congress)")
        }
        if politics.office == .president, shouldRemoveFromOffice(politics, state: state) {
            return removeByImpeachment(&politics, state: &state, prior: result)
        }
        if politics.burnout >= 75 {
            result.consequences.append(contentsOf: [
                DomainConsequence(source: .career, target: .health, kind: .burnout, magnitude: .major, openedAge: state.character.age, yearsRemaining: 3, headline: "Public office is consuming your health", detail: "The pressure of holding office is following you into recovery."),
                DomainConsequence(source: .career, target: .relationships, kind: .burnout, magnitude: .minor, openedAge: state.character.age, yearsRemaining: 3, headline: "Politics keeps arriving at home", detail: "The campaign and office leave less of you for the people closest to you.")
            ])
        }
        return result
    }

    static func annualEvent(state: LifeState) -> LifeEvent? {
        guard let politics = state.career.politics, politics.active else { return nil }
        if politics.yearsInTerm >= 4 { return electionEvent(politics, state: state) }
        if let pending = politics.pendingEventID, let event = eventByID(pending, politics: politics) {
            return event
        }
        let pool = governingEvents(for: politics.office)
        return pool[politics.yearsInTerm % pool.count]
    }

    /// Each buried file adds 30 points, the middle of the 25–35 band. Four files make the year certain.
    static func buriedStoryChance(stories: Int, ethics: Int) -> Int {
        guard stories > 0, ethics < 50 else { return 0 }
        return min(100, 30 * stories)
    }

    /// A hit plants the whistleblower and skips the year's ordinary event, so that event never enters the recent list.
    private static func surfaceBuriedStory(_ politics: inout PoliticsState, state: inout LifeState) -> Bool {
        let chance = buriedStoryChance(stories: politics.buriedStories, ethics: politics.ethics)
        guard chance > 0 else { return false }
        guard state.randomStreams.career.next(in: 1...100) <= chance else { return false }
        let planted = whistleblowerEvent()
        guard !politics.recentEventIDs.contains(planted.id) else { return false }
        politics.buriedStories -= 1
        remember(planted, politics: &politics)
        return true
    }

    private static func drawGoverningEvent(_ politics: inout PoliticsState, state: inout LifeState) {
        if surfaceBuriedStory(&politics, state: &state) { return }
        let gate = state.randomStreams.career.next(in: 1...100)
        if gate <= 10 {
            let wildcard = wildcardEvent(politics, roll: gate)
            if !politics.recentEventIDs.contains(wildcard.id) {
                remember(wildcard, politics: &politics)
                return
            }
        }
        let candidates = weightedPool(for: politics)
        let total = candidates.reduce(0) { $0 + $1.weight }
        guard total > 0, let first = candidates.first else { return }
        let pick = state.randomStreams.career.next(in: 1...100)
        let target = (pick - 1) * total / 100
        var cursor = 0
        var chosen = first.event
        for candidate in candidates {
            cursor += candidate.weight
            if target < cursor {
                chosen = candidate.event
                break
            }
        }
        remember(chosen, politics: &politics)
    }

    private static func remember(_ event: LifeEvent, politics: inout PoliticsState) {
        politics.pendingEventID = event.id
        politics.recentEventIDs.removeAll { $0 == event.id }
        politics.recentEventIDs.insert(event.id, at: 0)
        politics.recentEventIDs = Array(politics.recentEventIDs.prefix(3))
    }

    private struct WeightedPoliticsEvent {
        var event: LifeEvent
        var weight: Int
    }

    private static func weightedPool(for politics: PoliticsState) -> [WeightedPoliticsEvent] {
        let tagged = taggedEvents(for: politics.office)
        let fresh = tagged.filter { !politics.recentEventIDs.contains($0.event.id) }
        let candidates = fresh.isEmpty ? tagged : fresh
        return candidates.map { item in
            WeightedPoliticsEvent(
                event: item.event,
                weight: eventWeight(
                    leak: item.leak,
                    gridlock: item.gridlock,
                    challenger: item.challenger,
                    scandalHeat: politics.scandalHeat,
                    coalitionSupport: politics.coalitionSupport,
                    approval: politics.approval
                )
            )
        }
    }

    private struct TaggedPoliticsEvent {
        var event: LifeEvent
        var leak: Bool
        var gridlock: Bool
        var challenger: Bool
    }

    private static func taggedEvents(for office: PoliticalOffice) -> [TaggedPoliticsEvent] {
        func tag(_ event: LifeEvent, leak: Bool = false, gridlock: Bool = false, challenger: Bool = false) -> TaggedPoliticsEvent {
            TaggedPoliticsEvent(event: event, leak: leak, gridlock: gridlock, challenger: challenger)
        }
        switch office {
        case .cityCouncil:
            return [tag(zoningEvent()), tag(districtEvent(), challenger: true), tag(committeeEvent(), gridlock: true)]
        case .mayor:
            return [tag(budgetEvent(), gridlock: true), tag(emergencyEvent(), challenger: true), tag(misconductEvent(), leak: true)]
        case .governor:
            return [tag(billEvent(), gridlock: true), tag(crisisEvent()), tag(nationalEvent(), challenger: true)]
        case .president:
            return [tag(recessionEvent()), tag(standoffEvent()), tag(disasterEvent()), tag(probeEvent(), leak: true)]
        }
    }

    private static func wildcardEvent(_ politics: PoliticsState, roll: Int) -> LifeEvent {
        if politics.ethics < 45 { return whistleblowerEvent() }
        if roll <= 5 { return opponentScandalEvent() }
        return endorsementEvent()
    }

    private static func eventByID(_ id: String, politics: PoliticsState) -> LifeEvent? {
        let known = taggedEvents(for: politics.office).map(\.event)
            + [opponentScandalEvent(), endorsementEvent(), whistleblowerEvent()]
        return known.first { $0.id == id }
    }

    static func performOfficeAction(_ action: PoliticalOfficeAction, state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.office == action.office else {
            return DomainActionResolution()
        }
        politics.burnout = min(politics.burnout, state.career.burnout)
        let roll = state.randomStreams.career.next(in: 0...4)
        var result = DomainActionResolution()
        let cashBefore = state.cash
        switch action {
        case .workDistrict:
            politics.voterBase += 4 + roll / 2
            politics.coalitionSupport += 4 + (4 - roll) / 2
            politics.burnout += 2
            state.career.burnout += 2
            result.headline = "You Worked The District"
            result.detail = "Doors, calls, and a committee chair who now returns yours. The week still cost you."
        case .cityHallBriefing:
            let relief = 4 + roll
            if politics.coalitionSupport >= 12 {
                politics.coalitionSupport -= 10
                politics.approval += relief
                politics.scandalHeat = max(0, politics.scandalHeat - relief)
                result.headline = "You Spent Coalition Support In The Briefing"
                result.detail = "Department heads closed ranks. Approval steadied, and the loudest story cooled."
            } else if FinanceSystem.transact(.init(amount: -6_000, purpose: .optionalPurchase), state: &state).accepted {
                politics.approval += max(2, relief - 1)
                politics.scandalHeat = max(0, politics.scandalHeat - max(2, relief - 2))
                result.headline = "You Paid For A Quieter City Hall"
                result.detail = "The briefing cost $6,000. The story got smaller, and the city looked steadier."
            } else {
                politics.burnout += 2
                state.career.burnout += 2
                result.headline = "The Briefing Had No Backing"
                result.detail = "Neither the departments nor the cash were there. The meeting added to the week and changed little else."
            }
        case .statewideTour:
            politics.nationalProfile += 4 + roll
            politics.donorBase += 2 + roll / 2
            let strain = 4 + roll / 2
            politics.burnout += strain
            state.career.burnout += strain
            politics.scandalHeat += scaledScandalGain(4 + roll / 2, office: .governor, press: politics.climate.pressIntensity)
            result.headline = "You Took The Record Statewide"
            result.detail = "Donors and national desks noticed. So did everyone waiting for a mistake."
        }
        politics.clamp()
        state.career.politics = politics
        state.career.burnout = max(state.career.burnout, politics.burnout)
        result.deltas.cash = state.cash - cashBefore
        return result
    }

    static func switchPoliticalParty(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active else { return DomainActionResolution() }
        let previous = politics.affiliation
        politics.affiliation = previous.switched
        politics.partyStanding = 30
        politics.scandalHeat += scaledScandalGain(8, office: politics.office, press: politics.climate.pressIntensity)
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Switched Parties",
            detail: "You left the \(previous.title) label for the \(politics.affiliation.title) one. Party standing reset to 30, and the switch added heat."
        )
    }

    static func apply(_ effect: PoliticsChoiceEffect, state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics else { return DomainActionResolution() }
        let presidentialEffects: Set<PoliticsChoiceEffect> = [.runForNextOffice, .presidentialGrassroots, .presidentialMedia, .presidentialDonors]
        let comebackBid = !politics.active && presidentialEffects.contains(effect) && politics.highestOffice == .governor
        guard politics.active || comebackBid else { return DomainActionResolution() }
        politics.burnout = min(politics.burnout, state.career.burnout)
        var result = DomainActionResolution()
        func addHeat(_ base: Int) { politics.scandalHeat += scaledScandalGain(base, office: politics.office, press: politics.climate.pressIntensity) }
        func coolHeat(_ base: Int) { politics.scandalHeat = max(0, politics.scandalHeat - base) }
        func noteMood(partisan: Bool) {
            switch politics.climate.voterMood {
            case .statusQuo:
                break
            case .populist:
                if partisan {
                    politics.approval -= 1
                    if politics.affiliation.answersToAParty { politics.partyStanding += 1 }
                } else {
                    politics.approval += 1
                }
            case .antiEstablishment:
                if partisan {
                    politics.approval -= 1
                } else {
                    politics.approval += 1
                    politics.nationalProfile += 1
                }
            case .economicAnxiety:
                if partisan { politics.donorBase += 1 } else { politics.approval += 1 }
            }
        }
        func backTheBase(standing: Int, coalition: Int, approval: Int) {
            if politics.affiliation == .independent {
                politics.approval -= 2
                politics.coalitionSupport -= 2
                noteMood(partisan: true)
                return
            }
            politics.partyStanding += standing
            politics.coalitionSupport += coalition
            politics.approval += approval
            noteMood(partisan: true)
        }
        func courtTheSwing(approval: Int, voters: Int, standing: Int, coalition: Int) {
            politics.approval += approval
            politics.voterBase += voters
            if politics.affiliation == .independent {
                politics.nationalProfile += 1
                noteMood(partisan: false)
                return
            }
            politics.partyStanding -= standing
            politics.coalitionSupport -= coalition
            noteMood(partisan: false)
        }
        switch effect {
        case .publicInvestment:
            politics.approval += 7; politics.policyLegacy += 5; politics.burnout += 4
            result.headline = "You Put Residents First"
            result.detail = "Services improved. The work and expense landed on your office."
        case .budgetDiscipline:
            politics.approval += 2; politics.donorBase += 3; politics.policyLegacy += 2
            result.headline = "You Kept The Budget In Check"
            result.detail = "The compromise was less dramatic than a promise. It was easier to defend."
        case .donorContract:
            politics.donorBase += 8
            politics.campaignFund += corruptPayout(office: politics.office, ethics: politics.ethics, share: 32)
            politics.approval -= 3; addHeat(5)
            result.headline = "A Donor Got A Favor"
            result.detail = "The contract brought political backing and made the decision harder to explain."
        case .discloseMisconduct:
            politics.approval += 5; politics.ethics += 5; coolHeat(8); politics.donorBase -= 4
            result.headline = "You Opened The Investigation"
            result.detail = "The facts became public. Some allies stopped returning your calls."
        case .protectDonor:
            politics.campaignFund += corruptPayout(office: politics.office, ethics: politics.ethics, share: 64)
            politics.donorBase += 8; politics.approval -= 5; addHeat(12); politics.ethics -= 8
            result.headline = "You Let The Story Die"
            result.detail = "A powerful donor stayed close. So did the risk that someone would talk."
        case .acceptBribe:
            let payout = corruptPayout(office: politics.office, ethics: politics.ethics, share: 100)
            addHeat(20); politics.ethics -= 14; politics.approval -= 3
            result.deltas.cash += payout
            result.headline = "You Took The Envelope"
            result.detail = "The envelope is $\(payout). The decision leaves a trail and another person who can expose you."
        case .recuseFamily:
            politics.approval += 4; politics.ethics += 4; coolHeat(3)
            result.headline = "You Kept Family At Arm’s Length"
            result.detail = "You stepped aside from the decision and let the contract face open scrutiny."
        case .appointRelative:
            politics.approval -= 3; addHeat(10); politics.ethics -= 5
            result.deltas.love += 4
            result.headline = "You Put Family On The Payroll"
            result.detail = "Your relative gained a foothold. Critics called the appointment what it looked like."
        case .funnelFamilyContract:
            let payout = corruptPayout(office: politics.office, ethics: politics.ethics, share: 72)
            politics.approval -= 5; addHeat(18); politics.ethics -= 10; politics.donorBase += 3
            result.deltas.cash += payout
            result.deltas.love += 5
            result.headline = "You Routed A Contract To Family"
            result.detail = "The family business took $\(payout). The paper trail could reach all of you."
        case .grassrootsCampaign:
            politics.campaignFund = max(0, politics.campaignFund - min(politics.campaignFund, politics.office.campaignCost / 2))
            politics.voterBase += 7; politics.approval += 3
            result = resolveElection(&politics, state: &state, campaignBonus: 10, bonusFeedsPrimary: false, style: .grassroots)
        case .mediaCampaign:
            politics.campaignFund = max(0, politics.campaignFund - min(politics.campaignFund, politics.office.campaignCost))
            politics.charisma += 5; politics.approval += 1
            result = resolveElection(&politics, state: &state, campaignBonus: 8, bonusFeedsPrimary: false, style: .media)
        case .patronCampaign:
            politics.campaignFund = max(0, politics.campaignFund - min(politics.campaignFund, politics.office.campaignCost * 2))
            politics.donorBase += 5; addHeat(3)
            result = resolveElection(&politics, state: &state, campaignBonus: min(18, 8 + politics.donorBase / 10), bonusFeedsPrimary: true, style: .patron)
        case .voteForNeighborhood:
            politics.voterBase += 4; politics.coalitionSupport += 1; politics.burnout += 2
            courtTheSwing(approval: 4, voters: 2, standing: 3, coalition: 1)
            result.headline = "You Voted With The Neighborhood"
            result.detail = politics.affiliation.answersToAParty
                ? "Residents remembered the vote. The caucus noticed you spent standing to get it."
                : "Residents remembered the vote. There is no caucus to bill you for it."
        case .voteForDeveloper:
            politics.donorBase += 6
            politics.campaignFund += corruptPayout(office: politics.office, ethics: politics.ethics, share: 16)
            politics.coalitionSupport += 2; politics.approval -= 2; addHeat(4)
            result.headline = "You Sided With The Developer"
            result.detail = "The project moved. So did a donation, and a story about who it was for."
        case .stallZoningVote:
            politics.coalitionSupport -= 3; politics.approval -= 1
            result.headline = "You Stalled The Zoning Vote"
            result.detail = "Nothing passed. The board noticed you would not spend a vote."
        case .holdTownHalls:
            politics.voterBase += 5; politics.coalitionSupport += 5; politics.burnout += 3
            result.headline = "You Held The Town Halls"
            result.detail = "The district got a room and a real answer. Your week got smaller."
        case .assignDistrictStaff:
            politics.coalitionSupport += 4; politics.voterBase += 2; politics.burnout += 1
            result.headline = "You Sent Staff Into The District"
            result.detail = "Constituent calls landed with someone who could return them."
        case .ignoreDistrict:
            politics.voterBase -= 6; politics.approval -= 4; politics.coalitionSupport -= 2
            result.headline = "You Let The District Wait"
            result.detail = "The calls piled up. The people who vote in a ward noticed."
        case .tradeCommitteeVote:
            politics.policyLegacy += 3; addHeat(2); politics.burnout += 1
            backTheBase(standing: 5, coalition: 5, approval: -1)
            result.headline = "You Traded A Committee Vote"
            result.detail = politics.affiliation.answersToAParty
                ? "The caucus got its trade. Swing voters were not in the room."
                : "You traded the vote without a caucus behind it. The board still felt the deal."
        case .holdCommitteeLine:
            politics.ethics += 4; politics.coalitionSupport -= 2; politics.approval += 2
            result.headline = "You Held The Committee Line"
            result.detail = "You refused the trade. The bill you wanted is still waiting."
        case .dealForDonor:
            politics.donorBase += 7
            politics.campaignFund += corruptPayout(office: politics.office, ethics: politics.ethics, share: 24)
            addHeat(8); politics.ethics -= 4
            result.headline = "You Dealt For A Donor"
            result.detail = "The committee favor came with a check and a harder explanation."
        case .fundPolice:
            politics.burnout += 2
            backTheBase(standing: 7, coalition: 4, approval: -2)
            result.headline = "You Funded The Police Budget"
            result.detail = politics.affiliation.answersToAParty
                ? "The partisan base heard a loyalty vote. Swing approval paid for it."
                : "You funded the department without a party. Approval slipped, and no standing was banked."
        case .fundSchools:
            politics.burnout += 2
            backTheBase(standing: 7, coalition: 4, approval: -2)
            result.headline = "You Funded The Schools"
            result.detail = politics.affiliation.answersToAParty
                ? "The partisan base heard a loyalty vote. Swing approval paid for it."
                : "Classrooms got the year. Without a party, the credit and the criticism are both yours."
        case .fundInfrastructure:
            politics.donorBase += 2; politics.policyLegacy += 3; politics.burnout += 3
            courtTheSwing(approval: 4, voters: 3, standing: 5, coalition: 2)
            result.headline = "You Funded The Infrastructure"
            result.detail = politics.affiliation.answersToAParty
                ? "The bipartisan project courted the middle. Party standing paid for the approval."
                : "Roads and water moved. The choice did not hand you a party."
        case .commandEmergency:
            politics.burnout += 6
            courtTheSwing(approval: 6, voters: 2, standing: 4, coalition: 2)
            result.headline = "You Took Command Of The Emergency"
            result.detail = politics.affiliation.answersToAParty
                ? "The city saw you in the room. The caucus called it a performance for swing voters."
                : "The city saw you in the room. There is no caucus to call it a performance."
        case .delegateEmergency:
            politics.coalitionSupport -= 6; politics.approval += 2; politics.burnout += 1
            result.headline = "You Left The Emergency With The Departments"
            result.detail = "The response still happened. The people who ran it spent capital you will need later."
        case .downplayEmergency:
            politics.approval -= 6; addHeat(6)
            result.headline = "You Downplayed The Emergency"
            result.detail = "The statement asked the city to stay calm. The outage, the spike, or the strike did not."
        case .openTheBooks:
            politics.ethics += 5; coolHeat(6); politics.donorBase -= 4; politics.approval += 3
            result.headline = "You Opened The Contract File"
            result.detail = "The city hall deal became public. A donor stopped taking your calls."
        case .quietTheContract:
            politics.donorBase += 6
            politics.campaignFund += corruptPayout(office: politics.office, ethics: politics.ethics, share: 28)
            addHeat(10); politics.ethics -= 6
            result.headline = "You Quieted The Contract"
            result.detail = "The leak lost its second document. The donor kept the work."
        case .ignoreMisconduct:
            addHeat(7); politics.ethics -= 3; politics.donorBase += 2; politics.approval -= 2
            result.headline = "You Looked The Other Way"
            result.detail = "The alliance held. The scandal still has a path to your office."
        case .signTheBill:
            politics.policyLegacy += 5; politics.nationalProfile += 1; politics.burnout += 3
            backTheBase(standing: 7, coalition: 5, approval: -2)
            result.headline = "You Signed With The Party"
            result.detail = politics.affiliation.answersToAParty
                ? "The caucus and the legislature moved with the signature. Swing approval did not."
                : "You signed without a caucus. The legislature did not line up behind an independent."
        case .vetoTheBill:
            politics.ethics += 2; politics.nationalProfile += 2; politics.donorBase -= 2
            courtTheSwing(approval: 5, voters: 3, standing: 8, coalition: 6)
            result.headline = "You Vetoed For The Middle"
            result.detail = politics.affiliation.answersToAParty
                ? "Swing voters heard the no. The caucus treated it as a revolt."
                : "The veto traveled. There was no caucus left to revolt."
        case .compromiseBill:
            politics.policyLegacy += 3; politics.burnout += 2
            courtTheSwing(approval: 3, voters: 2, standing: 4, coalition: 2)
            result.headline = "You Cut A Compromise"
            result.detail = politics.affiliation.answersToAParty
                ? "The compromise picked up swing voters and cost standing with your own party."
                : "You cut a deal with no party to trade. A little approval, and no standing to spend."
        case .leadStateResponse:
            politics.nationalProfile += 4; politics.burnout += 7
            courtTheSwing(approval: 6, voters: 3, standing: 5, coalition: 2)
            result.headline = "You Led The State Response"
            result.detail = politics.affiliation.answersToAParty
                ? "The state saw you lead. The base called the broadcasts a play for swing voters."
                : "The state saw you lead. The profile grew without a party to answer to."
        case .requestOutsideAid:
            politics.nationalProfile += 2; politics.donorBase += 2
            courtTheSwing(approval: 2, voters: 1, standing: 5, coalition: 2)
            result.headline = "You Asked For Outside Aid"
            result.detail = politics.affiliation.answersToAParty
                ? "Help arrived with someone else's conditions. Your caucus heard you look past them."
                : "Help arrived with someone else's conditions. No caucus had to approve the ask."
        case .protectTheBudget:
            politics.donorBase += 4; politics.policyLegacy += 2
            backTheBase(standing: 6, coalition: 3, approval: -4)
            result.headline = "You Protected The Party Budget"
            result.detail = politics.affiliation.answersToAParty
                ? "The base and its donors kept the line. People waiting on relief heard the delay."
                : "You held the balance sheet without a base to thank you. The people waiting still heard the delay."
        case .breakWithParty:
            politics.nationalProfile += 6; politics.ethics += 3; addHeat(4)
            courtTheSwing(approval: 4, voters: 3, standing: 10, coalition: 8)
            result.headline = "You Broke With The Party Line"
            result.detail = politics.affiliation.answersToAParty
                ? "National desks ran the split. Swing voters moved, and the caucus revolted."
                : "You broke a line you do not belong to. The cameras still treated it as news."
        case .holdPartyLine:
            politics.donorBase += 4; politics.nationalProfile += 1; addHeat(2)
            backTheBase(standing: 8, coalition: 6, approval: -2)
            result.headline = "You Held The Party Line"
            result.detail = politics.affiliation.answersToAParty
                ? "The caucus and its donors stayed. Swing voters heard a reliable, familiar no."
                : "There is no line to hold. The gesture cost approval and lined up no legislature."
        case .courtNationalPress:
            politics.donorBase += 2; politics.burnout += 4; addHeat(5)
            politics.nationalProfile += 6
            courtTheSwing(approval: 3, voters: 2, standing: 5, coalition: 2)
            result.headline = "You Courted The National Press"
            result.detail = "The profile grew with swing voters watching. The party read the same stories."
        case .steadyTheEconomy:
            applyCabinetCrisis(&politics, state: &state, role: .treasury, strongApproval: 3, weakApproval: -7, pressure: 6)
            result.headline = "You Steadied The Economy"
            result.detail = crisisDetail(politics, role: .treasury, strong: "Treasury kept the recession from becoming the story.", weak: "Treasury could not hold the recession. Approval and impeachment pressure both moved.")
        case .stimulusTheEconomy:
            politics.campaignFund = max(0, politics.campaignFund - 12_000)
            applyCabinetCrisis(&politics, state: &state, role: .treasury, strongApproval: 5, weakApproval: -4, pressure: 4)
            result.headline = "You Passed A Stimulus"
            result.detail = crisisDetail(politics, role: .treasury, strong: "The stimulus landed because Treasury could carry it.", weak: "The stimulus went out anyway. Treasury was not strong enough to make it look competent.")
        case .austerityTheEconomy:
            applyCabinetCrisis(&politics, state: &state, role: .treasury, strongApproval: 1, weakApproval: -8, pressure: 7)
            if politics.affiliation.answersToAParty { politics.partyStanding += 3 } 
            politics.approval -= 1
            result.headline = "You Chose Austerity"
            result.detail = "The party heard discipline. The country heard a cut, and Treasury decided how bad it looked."
        case .standFirmAbroad:
            applyCabinetCrisis(&politics, state: &state, role: .defense, strongApproval: 4, weakApproval: -6, pressure: 5)
            result.headline = "You Stood Firm Abroad"
            result.detail = crisisDetail(politics, role: .defense, strong: "Defense made the standoff look controlled.", weak: "Defense could not make the standoff look controlled.")
        case .negotiateTheStandoff:
            applyCabinetCrisis(&politics, state: &state, role: .defense, strongApproval: 3, weakApproval: -3, pressure: 3)
            courtTheSwing(approval: 2, voters: 1, standing: 3, coalition: 1)
            result.headline = "You Negotiated The Standoff"
            result.detail = "Talks bought time. Defense competence decided whether the country believed them."
        case .escalateTheStandoff:
            applyCabinetCrisis(&politics, state: &state, role: .defense, strongApproval: 2, weakApproval: -8, pressure: 8)
            addHeat(4)
            result.headline = "You Escalated The Standoff"
            result.detail = "The show of force raised the temperature. A weak defense shop made that heat political."
        case .directTheDisaster:
            politics.burnout += 5
            state.career.burnout += 5
            applyCabinetCrisis(&politics, state: &state, role: .chiefOfStaff, strongApproval: 5, weakApproval: -6, pressure: 5)
            result.headline = "You Directed The Disaster Response"
            result.detail = crisisDetail(politics, role: .chiefOfStaff, strong: "The chief of staff kept the response moving.", weak: "The chief of staff could not keep the response moving.")
        case .deferTheDisaster:
            applyCabinetCrisis(&politics, state: &state, role: .chiefOfStaff, strongApproval: 1, weakApproval: -5, pressure: 4)
            result.headline = "You Left The Disaster With The Staff"
            result.detail = "The building ran the response. Its competence showed up in the approval number."
        case .downplayTheDisaster:
            politics.approval -= 4
            addHeat(5)
            applyCabinetCrisis(&politics, state: &state, role: .chiefOfStaff, strongApproval: 0, weakApproval: -4, pressure: 6)
            result.headline = "You Downplayed The Disaster"
            result.detail = "The statement asked the country to stay calm. The damage did not."
        case .containTheLeak, .cooperateWithTheProbe, .attackTheProbe:
            let probe = applyAttorneyGeneralProbe(&politics, result: &result)
            switch effect {
            case .containTheLeak:
                result.headline = "You Tried To Contain The Leak"
                result.detail = probe
            case .cooperateWithTheProbe:
                politics.ethics += 3
                result.headline = "You Cooperated With The Probe"
                result.detail = probe
            default:
                addHeat(4)
                politics.ethics -= 3
                result.headline = "You Attacked The Probe"
                result.detail = probe
            }
        case .bankOpponentScandal:
            politics.approval += 4
            politics.scandalHeat = max(0, politics.scandalHeat - 6)
            result.headline = "An Opponent's Scandal Broke"
            result.detail = "The other campaign spent the week explaining itself. Your own heat cooled."
        case .stayOutOfOpponentScandal:
            politics.approval += 1
            politics.ethics += 1
            result.headline = "You Stayed Out Of The Opponent's Scandal"
            result.detail = "The story ran without your fingerprints. The gain was smaller, and cleaner."
        case .acceptSurpriseEndorsement:
            politics.approval += 3
            politics.donorBase += 4
            if politics.affiliation.answersToAParty { politics.partyStanding += 2 }
            result.headline = "A Surprise Endorsement Landed"
            result.detail = "An outside name moved donors and approval. The climate decided how long it lasted."
        case .declineSurpriseEndorsement:
            politics.ethics += 2
            result.headline = "You Declined The Endorsement"
            result.detail = "You left the surprise on the table. Ethics moved. The donors did not."
        case .answerTheWhistleblower:
            politics.ethics += 4
            politics.approval -= 2
            politics.scandalHeat = max(0, politics.scandalHeat - 4)
            result.headline = "You Answered The Whistleblower"
            result.detail = "The file went public on your terms. Ethics rose, and approval paid for the week."
        case .buryTheWhistleblower:
            addHeat(8)
            politics.ethics -= 6
            politics.approval -= 3
            result.headline = "You Buried The Whistleblower"
            result.detail = "The story was pushed down. Heat and the ethics record both kept it."
        case .leaveAtTermLimit:
            politics.active = false
            let purse = bankKingmaker(&politics, state: state)
            result.deltas.cash += purse
            result.headline = "The Constitution Ended The Term"
            result.detail = purse > 0
                ? "Two terms are the limit. You left unindicted, and the kingmaker purse is $\(purse)."
                : "Two terms are the limit. Legacy score \(politics.presidency?.legacyScore ?? 0) stays with the record."
        case .presidentialGrassroots, .presidentialMedia, .presidentialDonors:
            if politics.active, politics.term < 2 {
                result.headline = "The First Term Is Not Over"
                result.detail = "A higher office waits until this term has a record behind it."
                break
            }
            if let issue = presidentialEntryIssue(in: state) {
                result.headline = "The Presidential Bid Is Not Open"
                result.detail = issue
                break
            }
            let style = applyPresidentialStyle(effect, to: &politics)
            let cashCost = spendPresidentialCampaign(&politics)
            result = resolvePresidentialRace(&politics, state: &state, stepUp: true, style: style)
            result.deltas.cash -= cashCost
        case .runForNextOffice:
            if !politics.active {
                if let issue = presidentialEntryIssue(in: state) {
                    result.headline = "The Presidential Bid Is Not Open"
                    result.detail = issue
                    break
                }
                let cashCost = spendPresidentialCampaign(&politics)
                result = resolvePresidentialRace(&politics, state: &state, stepUp: true, style: .stepUp)
                result.deltas.cash -= cashCost
                break
            }
            guard politics.term >= 2 else {
                result.headline = "The First Term Is Not Over"
                result.detail = "A higher office waits until this term has a record behind it."
                break
            }
            guard let next = politics.office.next else {
                result.headline = "No Higher Office Is Open"
                result.detail = "The presidency is the last office on this ballot. The term limit is what ends it."
                break
            }
            if next == .president {
                if let issue = presidentialEntryIssue(in: state) {
                    result.headline = "The Presidential Bid Is Not Open"
                    result.detail = issue
                    break
                }
                let cashCost = spendPresidentialCampaign(&politics)
                result = resolvePresidentialRace(&politics, state: &state, stepUp: true, style: .stepUp)
                result.deltas.cash -= cashCost
                break
            }
            let cost = politics.office.stepUpCost
            let paid = min(politics.campaignFund, cost)
            politics.campaignFund -= paid
            let shortfallPenalty = paid < cost ? 12 : 0
            result = resolveStepUp(&politics, state: &state, extraPenalty: 18 + shortfallPenalty, style: .stepUp)
        case .stepDownFromOffice:
            let office = politics.office
            let legacy = politics.policyLegacy
            let profile = politics.nationalProfile
            politics.active = false
            let purse = bankKingmaker(&politics, state: state)
            result.deltas.cash += purse
            if office == .governor {
                result.headline = "You Left The Governorship"
                result.detail = "You stepped down with the record intact. National profile \(profile) stays banked for a future presidential campaign."
            } else {
                result.headline = "You Stepped Down"
                result.detail = "You left \(office.title) without another campaign. Policy legacy \(legacy) and the rest of the record stay with you."
            }
            if purse > 0 {
                result.detail = (result.detail ?? "") + " You left unindicted. The kingmaker purse is $\(purse)."
            }
        }
        if findingEffects.contains(effect), politics.scandalHeat >= politics.office.legalThreshold {
            result.politicalFindingSeverity = politics.office.findingSeverity
        }
        let filedFelony = (result.politicalFindingSeverity ?? 0) >= 2
        if politics.active, politics.office == .president, filedFelony || shouldRemoveFromOffice(politics, state: state) {
            let severity = result.politicalFindingSeverity
            var repAdjust = 0
            result = impeach(&politics, state: &state, repAdjust: &repAdjust)
            result.politicalFindingSeverity = severity
            result.deltas.rep += repAdjust
        }
        imprisonIfIndicted(&politics, state: &state, result: &result)
        politics.clamp()
        state.career.politics = politics
        state.career.burnout = max(state.career.burnout, politics.burnout)
        result.deltas.rep += (politics.approval - 50) / 20
        return result
    }

    private static func scaledScandalGain(_ base: Int, office: PoliticalOffice, press: PressIntensity) -> Int {
        guard base > 0 else { return 0 }
        return base * office.scrutinyPercent * press.percent / 10_000
    }

    /// Personal and campaign skims. Ethics at 50 or above take the floor. Dirtier ethics slide toward the ceiling.
    static func corruptCashBand(for office: PoliticalOffice) -> (low: Int, high: Int) {
        switch office {
        case .cityCouncil: (15_000, 25_000)
        case .mayor: (50_000, 100_000)
        case .governor: (200_000, 400_000)
        case .president: (500_000, 1_200_000)
        }
    }

    static func corruptPayout(office: PoliticalOffice, ethics: Int, share: Int) -> Int {
        let band = corruptCashBand(for: office)
        let dirt = min(50, max(0, 50 - ethics))
        let amount = band.low + (band.high - band.low) * dirt / 50
        return max(0, amount * max(0, share) / 100)
    }

    static func buryStoryCost(for office: PoliticalOffice) -> Int {
        switch office {
        case .cityCouncil: 8_000
        case .mayor: 25_000
        case .governor: 80_000
        case .president: 200_000
        }
    }

    private static func darkMoneyEdge(for office: PoliticalOffice) -> Int {
        switch office {
        case .cityCouncil: 8
        case .mayor: 12
        case .governor: 16
        case .president: 20
        }
    }

    /// A raw chance already at the ceiling ignores the swing. Close calls still move.
    static func adjustedChance(raw: Int, floor: Int, ceiling: Int, extra: Int) -> Int {
        if raw >= ceiling { return ceiling }
        return min(ceiling, max(floor, raw + extra))
    }

    static func eventWeight(leak: Bool, gridlock: Bool, challenger: Bool, scandalHeat: Int, coalitionSupport: Int, approval: Int) -> Int {
        var weight = 10
        if scandalHeat >= 55, leak { weight *= 3 }
        if coalitionSupport < 40, gridlock { weight = weight * 5 / 2 }
        if approval < 45, challenger { weight *= 2 }
        return weight
    }

    private static func rollClimate(_ random: inout SeededRandom) -> PoliticalClimate {
        let moodRoll = random.next(in: 1...100)
        let pressRoll = random.next(in: 1...100)
        let mood = VoterMood.allCases[(moodRoll - 1) % VoterMood.allCases.count]
        let press: PressIntensity
        switch pressRoll {
        case 1...34: press = .quiet
        case 35...67: press = .standard
        default: press = .cutthroat
        }
        return PoliticalClimate(voterMood: mood, pressIntensity: press)
    }

    private static func rollOpponent(_ random: inout SeededRandom) -> PoliticalOpponent {
        let roll = random.next(in: 1...100)
        let archetype = PoliticalOpponent.Archetype.allCases[(roll - 1) % PoliticalOpponent.Archetype.allCases.count]
        return PoliticalOpponent(archetype: archetype, strength: 35 + (roll % 41))
    }

    private static func rollSwing(_ random: inout SeededRandom) -> Int {
        let roll = random.next(in: 1...100)
        return (roll % 11) - 5
    }

    private static func moodElectionAdjust(_ politics: PoliticsState) -> Int {
        switch politics.climate.voterMood {
        case .statusQuo: 0
        case .populist: politics.affiliation == .independent ? 3 : 1
        case .antiEstablishment: politics.affiliation == .independent ? 4 : -2
        case .economicAnxiety: -2
        }
    }

    private static func opponentEdge(_ opponent: PoliticalOpponent, style: CampaignStyle, politics: PoliticsState) -> Int {
        var edge = -((opponent.strength - 55) / 10)
        switch opponent.archetype {
        case .machineInsider:
            if style == .grassroots { edge += 6 }
            if style == .patron { edge -= 4 }
        case .charismaticOutsider:
            if style == .media { edge += 6 }
            if style == .grassroots { edge -= 3 }
        case .cleanReformer:
            if politics.ethics < 50 { edge -= 6 }
            if style == .grassroots || style == .media { edge += 2 }
        case .partyFirebrand:
            if politics.climate.voterMood == .populist || politics.climate.voterMood == .antiEstablishment {
                edge -= 4
            }
            if style == .patron { edge += 2 }
        }
        if style == .stepUp { edge /= 2 }
        return edge
    }

    private static func beatExtra(_ politics: inout PoliticsState, state: inout LifeState, style: CampaignStyle) -> Int {
        let opponent = rollOpponent(&state.randomStreams.career)
        politics.opponent = opponent
        let swing = rollSwing(&state.randomStreams.career)
        return moodElectionAdjust(politics) + opponentEdge(opponent, style: style, politics: politics) + swing + politics.darkMoneyEdge
    }

    private static func electionRaw(_ politics: PoliticsState, state: LifeState, campaignBonus: Int) -> Int {
        18 + politics.approval * 35 / 100 + politics.voterBase / 8 + politics.charisma / 10
            + state.stats.rep / 12 + min(10, politics.campaignFund / 10_000) + campaignBonus
            - politics.scandalHeat * 30 / 100 - politics.burnout / 10
    }

    private static func resolveElection(_ politics: inout PoliticsState, state: inout LifeState, campaignBonus: Int, bonusFeedsPrimary: Bool, style: CampaignStyle) -> DomainActionResolution {
        defer { politics.darkMoneyEdge = 0 }
        if politics.office == .president {
            return resolvePresidentialRace(&politics, state: &state, stepUp: false, style: style)
        }
        if politics.office.usesSplitBallot {
            let primaryBonus = bonusFeedsPrimary ? campaignBonus : 0
            let generalBonus = bonusFeedsPrimary ? campaignBonus / 3 : campaignBonus
            return resolveSplitBallot(&politics, state: &state, primaryBonus: primaryBonus, generalBonus: generalBonus, stepUp: false, style: style)
        }
        let extra = beatExtra(&politics, state: &state, style: style)
        let chance = adjustedChance(raw: electionRaw(politics, state: state, campaignBonus: campaignBonus), floor: 20, ceiling: 90, extra: extra)
        let roll = state.randomStreams.career.next(in: 1...100)
        if roll <= chance {
            return winCurrentOffice(&politics)
        }
        return loseOffice(&politics, state: &state)
    }

    private static func resolveStepUp(_ politics: inout PoliticsState, state: inout LifeState, extraPenalty: Int, style: CampaignStyle) -> DomainActionResolution {
        defer { politics.darkMoneyEdge = 0 }
        if politics.office.next?.usesSplitBallot == true {
            let penalty = extraPenalty / 2
            return resolveSplitBallot(&politics, state: &state, primaryBonus: -penalty, generalBonus: -penalty, stepUp: true, style: style)
        }
        let extra = beatExtra(&politics, state: &state, style: style)
        let chance = adjustedChance(raw: electionRaw(politics, state: state, campaignBonus: -extraPenalty), floor: 5, ceiling: 68, extra: extra)
        let roll = state.randomStreams.career.next(in: 1...100)
        guard roll <= chance, politics.office.next != nil else {
            return loseOffice(&politics, state: &state)
        }
        return winNextOffice(&politics, state: &state)
    }

    /// Partisans roll a primary, then a general. Independents skip the primary.
    private static func resolveSplitBallot(_ politics: inout PoliticsState, state: inout LifeState, primaryBonus: Int, generalBonus: Int, stepUp: Bool, style: CampaignStyle) -> DomainActionResolution {
        defer { politics.darkMoneyEdge = 0 }
        if politics.affiliation.answersToAParty {
            let extra = beatExtra(&politics, state: &state, style: style)
            let chance = adjustedChance(raw: primaryRaw(politics, bonus: primaryBonus), floor: 6, ceiling: 80, extra: extra)
            let roll = state.randomStreams.career.next(in: 1...100)
            if roll > chance {
                return loseOffice(
                    &politics,
                    state: &state,
                    headline: "You Lost The Primary",
                    detail: "Party standing and the donor network were not enough. The general never happened, and the office ended."
                )
            }
        }
        let extra = beatExtra(&politics, state: &state, style: style)
        let raw = politics.affiliation == .independent
            ? independentGeneralRaw(politics, bonus: generalBonus)
            : generalRaw(politics, bonus: generalBonus)
        let chance = adjustedChance(
            raw: raw,
            floor: politics.affiliation == .independent ? 4 : 8,
            ceiling: politics.affiliation == .independent ? 78 : 86,
            extra: extra
        )
        let roll = state.randomStreams.career.next(in: 1...100)
        guard roll <= chance else {
            let detail = politics.affiliation == .independent
                ? "Without a party, the general rested on your name, your charm, and the war chest. The voters chose someone else."
                : "The primary was won. The general was not. Approval, voters, and the war chest did not close it."
            return loseOffice(&politics, state: &state, headline: "The Voters Chose Someone Else", detail: detail)
        }
        return stepUp ? winNextOffice(&politics, state: &state) : winCurrentOffice(&politics)
    }

    private static func primaryRaw(_ politics: PoliticsState, bonus: Int) -> Int {
        14 + politics.partyStanding * 42 / 100 + politics.donorBase * 22 / 100
            + min(8, politics.campaignFund / 15_000) + bonus - politics.scandalHeat / 10
    }

    private static func generalRaw(_ politics: PoliticsState, bonus: Int) -> Int {
        16 + politics.approval * 30 / 100 + politics.voterBase * 18 / 100
            + min(12, politics.campaignFund / 12_000) + politics.charisma / 12 + bonus
            - politics.scandalHeat * 25 / 100 - politics.burnout / 12
    }

    private static func independentGeneralRaw(_ politics: PoliticsState, bonus: Int) -> Int {
        let donorGap = max(0, 30 - politics.donorBase) / 3
        let legislatureGap = max(0, 30 - politics.coalitionSupport) / 3
        return 6 + politics.nationalProfile * 30 / 100 + politics.charisma * 24 / 100
            + min(16, politics.campaignFund / 8_000) + politics.approval * 12 / 100
            + politics.voterBase / 8 + bonus - donorGap - legislatureGap - politics.scandalHeat / 8
    }

    private static func winCurrentOffice(_ politics: inout PoliticsState) -> DomainActionResolution {
        politics.electionsWon += 1
        politics.approval = min(100, politics.approval + 5)
        let split = politics.office.usesSplitBallot
        let path = politics.affiliation == .independent
            ? "There was no primary. The general carried the seat."
            : "The primary and the general both held."
        if politics.term == 1 {
            politics.term = 2
            politics.yearsInTerm = 0
            let detail = split
                ? "\(path) The second term brings less room for excuses."
                : "Your record carried you back into office. The second term brings less room for excuses."
            return DomainActionResolution(headline: "You Won A Second Term", detail: detail)
        }
        politics.yearsInTerm = 0
        let detail = split
            ? "\(path) Moving up takes its own race."
            : "The campaign defended the office you already hold. Moving up takes its own race."
        return DomainActionResolution(headline: "You Held The Seat", detail: detail)
    }

    private static func winNextOffice(_ politics: inout PoliticsState, state: inout LifeState) -> DomainActionResolution {
        guard let nextOffice = politics.office.next else {
            return DomainActionResolution(headline: "No Higher Office Is Open", detail: "The race had nowhere left to go.")
        }
        let independent = politics.affiliation == .independent
        politics.electionsWon += 1
        politics.office = nextOffice
        politics.active = true
        politics.term = 1
        politics.yearsInTerm = 0
        politics.approval = min(100, politics.approval + 4)
        politics.campaignFund = min(PoliticsSystem.campaignFundCap, politics.campaignFund + 8_000)
        if nextOffice.rank > politics.highestOffice.rank {
            politics.highestOffice = nextOffice
        }
        if nextOffice == .president {
            state.career.careerClass = .diamond
            politics.presidency = .inaugural(politics, random: &state.randomStreams.career)
            let path = independent
                ? "There was no primary. National profile and charisma carried the general."
                : "The primary and the general both held."
            return DomainActionResolution(
                headline: "You Won The Presidency",
                detail: "\(path) The office is Diamond now: a cabinet, a congress, and an agenda sit on top of the record."
            )
        }
        let detail = nextOffice.usesSplitBallot && independent
            ? "You took \(nextOffice.title) with no primary. The general rested on your name, your charm, and the war chest."
            : nextOffice.usesSplitBallot
                ? "You took \(nextOffice.title) through a primary and a general. The stakes and the scrutiny both grew."
                : "You moved up to \(nextOffice.title). The stakes, the scrutiny, and the cost of the next race all grew."
        return DomainActionResolution(headline: "You Won The Next Office", detail: detail)
    }

    private static func loseOffice(_ politics: inout PoliticsState, state: inout LifeState, headline: String = "The Voters Chose Someone Else", detail: String = "You lost the race. The office ended, but the money spent and pressure carried into the rest of your life.") -> DomainActionResolution {
        politics.active = false
        state.career.security = 15
        state.career.burnout += 12
        return DomainActionResolution(headline: headline, detail: detail)
    }

    private static func governingEvents(for office: PoliticalOffice) -> [LifeEvent] {
        switch office {
        case .cityCouncil: [zoningEvent(), districtEvent(), committeeEvent()]
        case .mayor: [budgetEvent(), emergencyEvent(), misconductEvent()]
        case .governor: [billEvent(), crisisEvent(), nationalEvent()]
        case .president: [recessionEvent(), standoffEvent(), disasterEvent(), probeEvent()]
        }
    }

    private static func zoningEvent() -> LifeEvent {
        LifeEvent(id: "politics-council-zoning", headline: "A Zoning Vote Splits The Ward", detail: "A developer wants the parcel. The neighborhood wants it left alone. Your vote is the one still public.", weight: { _ in 0 }, choices: [
            choice(.accept, "Vote with the neighborhood", "Build the voter base and keep the board relationship workable.", .voteForNeighborhood),
            choice(.focus, "Vote with the developer", "Take the donation and the favoritism risk.", .voteForDeveloper),
            choice(.decline, "Stall the vote", "Refuse to spend the vote. The coalition notices.", .stallZoningVote)
        ])
    }
    private static func districtEvent() -> LifeEvent {
        LifeEvent(id: "politics-council-district", headline: "The District Wants An Answer", detail: "Constituents are done waiting on a staff reply. This is the seat where a voter base is actually built.", weight: { _ in 0 }, choices: [
            choice(.accept, "Hold town halls", "Show up in the ward. It costs the week and grows support.", .holdTownHalls),
            choice(.focus, "Send district staff", "Keep the constituent work moving without taking every meeting yourself.", .assignDistrictStaff),
            choice(.decline, "Let the calls wait", "Protect the calendar and lose the people who vote here.", .ignoreDistrict)
        ])
    }
    private static func committeeEvent() -> LifeEvent {
        LifeEvent(id: "politics-council-committee", headline: "The Committee Wants A Trade", detail: "A chair will move your project if you move theirs. Council is still the place where a coalition is assembled one vote at a time.", weight: { _ in 0 }, choices: [
            choice(.accept, "Trade the vote", "Get the project and owe the chair.", .tradeCommitteeVote),
            choice(.focus, "Hold the line", "Keep the vote clean and leave the project waiting.", .holdCommitteeLine),
            choice(.decline, "Deal for a donor", "Turn the trade into campaign money and a record someone can quote.", .dealForDonor)
        ])
    }
    private static func budgetEvent() -> LifeEvent {
        LifeEvent(id: "politics-mayor-budget", headline: "The City Budget Forces A Choice", detail: "Police, schools, and infrastructure cannot all get the year they were promised. Police and schools are partisan. Infrastructure courts the middle.", weight: { _ in 0 }, choices: [
            choice(.accept, "Fund the police", "A partisan budget. Party standing rises and swing approval pays for it.", .fundPolice),
            choice(.focus, "Fund the schools", "A partisan budget. Party standing rises and swing approval pays for it.", .fundSchools),
            choice(.decline, "Fund infrastructure", "A bipartisan budget. Approval rises and party standing pays for it.", .fundInfrastructure)
        ])
    }
    private static func emergencyEvent() -> LifeEvent {
        LifeEvent(id: "politics-mayor-emergency", headline: "The City Hits A Local Emergency", detail: "A blackout, a crime spike, or a transit strike is now your afternoon. Departments are waiting to see who owns it.", weight: { _ in 0 }, choices: [
            choice(.accept, "Take command", "Be the face of the response and spend the week doing it.", .commandEmergency),
            choice(.focus, "Leave it with the departments", "Spend coalition support so the response does not all sit on you.", .delegateEmergency),
            choice(.decline, "Downplay it", "Ask the city to stay calm while the emergency is still happening.", .downplayEmergency)
        ])
    }
    private static func misconductEvent() -> LifeEvent {
        LifeEvent(id: "politics-mayor-leak", headline: "A City Hall Contract Reaches The Press", detail: "A reporter has the draft, and a staffer can still bury the rest of the file.", weight: { _ in 0 }, choices: [
            choice(.accept, "Open the books", "Publish the contract and take the donor hit.", .openTheBooks),
            choice(.focus, "Quiet the contract", "Keep the contribution and hope the draft stays incomplete.", .quietTheContract),
            choice(.decline, "Look the other way", "Keep the alliance intact; the scandal may reach your office.", .ignoreMisconduct)
        ])
    }
    private static func billEvent() -> LifeEvent {
        LifeEvent(id: "politics-governor-bill", headline: "The Legislature Sends You A Bill", detail: "Signing holds the party line. A veto and a compromise court the middle and spend standing.", weight: { _ in 0 }, choices: [
            choice(.accept, "Sign with your party", "Party standing and the legislature move with you. Swing approval does not.", .signTheBill),
            choice(.focus, "Veto for the middle", "Approval and voters move. The party treats it as a revolt.", .vetoTheBill),
            choice(.decline, "Force a compromise", "Swing voters move. Party standing pays for the deal.", .compromiseBill)
        ])
    }
    private static func crisisEvent() -> LifeEvent {
        LifeEvent(id: "politics-governor-crisis", headline: "A Statewide Crisis Lands", detail: "A disaster or a downturn does not stay in one city. Leading in public courts swing voters. Protecting the budget keeps the base.", weight: { _ in 0 }, choices: [
            choice(.accept, "Lead the response in public", "Swing voters see you. The base may call it a performance.", .leadStateResponse),
            choice(.focus, "Request outside aid", "Bring in help. Your caucus hears you looking past them.", .requestOutsideAid),
            choice(.decline, "Protect the party budget", "Keep the base and the donors. People waiting on relief hear the delay.", .protectTheBudget)
        ])
    }
    private static func nationalEvent() -> LifeEvent {
        LifeEvent(id: "politics-governor-national", headline: "National Media Tests The Party Line", detail: "A desk outside the state wants a position. The legislature wants loyalty. This is where a national profile is built, under heavier scrutiny.", weight: { _ in 0 }, choices: [
            choice(.accept, "Break with the party", "Take the national story and lose the chamber.", .breakWithParty),
            choice(.focus, "Hold the party line", "Keep the legislature and the donors. The national story stays small.", .holdPartyLine),
            choice(.decline, "Court the national press", "Grow the profile on purpose and invite the scrutiny.", .courtNationalPress)
        ])
    }
    private static func electionEvent(_ politics: PoliticsState, state: LifeState) -> LifeEvent {
        if politics.office == .president, politics.term >= 2 {
            return LifeEvent(id: "politics-election-president-2", headline: "The Constitution Ends The Term", detail: "Two terms are the limit. Leaving office keeps the legacy score. It is not an impeachment and it is not a loss.", weight: { _ in 0 }, choices: [
                choice(.accept, "Leave office at the term limit", "The record, the cabinet, and the legacy score stay with you.", .leaveAtTermLimit)
            ])
        }
        if politics.term >= 2, politics.office == .governor, presidentialEntryIssue(in: state) == nil {
            let styles: [(EventChoiceID, PoliticsChoiceEffect)] = [(.accept, .presidentialGrassroots), (.focus, .presidentialMedia), (.decline, .presidentialDonors)]
            var choices = styles.map { id, effect in
                choice(id, presidentialTitle(effect), presidentialPreview(effect, state: state) ?? "", effect)
            }
            choices.append(choice(.dismiss, "Step down with your record intact", "Leave without another campaign. You can still run later from Work.", .stepDownFromOffice))
            return LifeEvent(id: "politics-election-governor-\(politics.term)", headline: "Two Terms As Governor Face A Presidential Bid", detail: "Choose how to campaign for president, or step down. A loss ends the office.", weight: { _ in 0 }, choices: choices)
        }
        if politics.term >= 2 {
            var choices: [EventChoice] = []
            if let next = politics.office.next {
                let runDetail = next == .president
                    ? "The bid needs a governorship on your record, national profile 55, approval 45, $500,000 in funds or cash, and no active felony. Partisans face a primary, then a general. Independents skip the primary. A loss ends the office."
                    : next.usesSplitBallot
                    ? "Spend $\(politics.office.stepUpCost) from the campaign fund. A partisan faces a primary on party standing and donors, then a general on approval, voters, and cash. An independent skips the primary. A loss ends the office."
                    : "Spend $\(politics.office.stepUpCost) from the campaign fund. The odds are harder than holding this seat, and a loss ends the office."
                choices.append(choice(.accept, "Run for \(next.title)", runDetail, .runForNextOffice))
                choices.append(choice(.decline, "Step down with your record intact", "Leave without another campaign. Policy legacy and national profile stay with you.", .stepDownFromOffice))
            } else {
                choices.append(choice(.accept, "Step down with your record intact", "Two terms are done. The record stays with you.", .stepDownFromOffice))
            }
            let headline = politics.office == .governor ? "Two Terms As Governor Face A Presidential Bid" : "Your Second Term Faces A Choice"
            let detail = politics.office == .governor
                ? "A presidential campaign is open if the record can carry it. Stepping down keeps the national profile you built."
                : "Four more years in this seat are not the offer. Run up, or leave with the record intact."
            return LifeEvent(id: "politics-election-\(politics.office.rawValue)-\(politics.term)", headline: headline, detail: detail, weight: { _ in 0 }, choices: choices)
        }
        let presidential = politics.office == .president
        let split = politics.office.usesSplitBallot || presidential
        let headline = presidential ? "The Country Votes" : (split ? "Your Record Faces A Primary And A General" : "Your Record Faces The Voters")
        let detail = presidential
            ? "Party standing, donors, national profile, and charisma carry the primary. Approval, voters, national profile, and the war chest carry the general. Independents skip the primary and face a harder general."
            : split
            ? "Party standing and donors carry the primary. Approval, the voter base, and the war chest carry the general. Independents skip the primary."
            : "The four-year term is over. Choose how to spend your remaining campaign support."
        return LifeEvent(id: "politics-election-\(politics.office.rawValue)-\(politics.term)", headline: headline, detail: detail, weight: { _ in 0 }, choices: [
            choice(.accept, "Organize neighborhood support", split ? "Help the general with volunteers. The primary still belongs to the base." : "Stretch funds through volunteers and local trust.", .grassrootsCampaign),
            choice(.focus, "Buy a broader media reach", split ? "Buy reach for the general. Donors do not get you through a primary." : "Spend heavily to make your record visible.", .mediaCampaign),
            choice(.decline, "Lean on major donors", split ? "Buy the primary with donors. Swing voters still decide the general." : "Trade access and influence for a stronger campaign.", .patronCampaign)
        ])
    }
    private static func recessionEvent() -> LifeEvent {
        LifeEvent(id: "politics-president-recession", headline: "A Recession Tests The Treasury", detail: "Treasury competence decides whether the downturn stays economic or becomes political.", weight: { _ in 0 }, choices: [
            choice(.accept, "Steady the economy", "Lean on Treasury competence.", .steadyTheEconomy),
            choice(.focus, "Pass a stimulus", "Spend campaign funds and ask Treasury to make it land.", .stimulusTheEconomy),
            choice(.decline, "Choose austerity", "Hold a partisan line and let Treasury absorb the anger.", .austerityTheEconomy)
        ])
    }
    private static func standoffEvent() -> LifeEvent {
        LifeEvent(id: "politics-president-standoff", headline: "A Foreign Standoff Reaches The White House", detail: "Defense competence decides whether the standoff looks controlled.", weight: { _ in 0 }, choices: [
            choice(.accept, "Stand firm", "Let Defense carry a public line.", .standFirmAbroad),
            choice(.focus, "Negotiate", "Buy time and spend a little party standing.", .negotiateTheStandoff),
            choice(.decline, "Escalate", "Raise the temperature and the heat.", .escalateTheStandoff)
        ])
    }
    private static func disasterEvent() -> LifeEvent {
        LifeEvent(id: "politics-president-disaster", headline: "A Domestic Disaster Needs A Chief Of Staff", detail: "The chief of staff's competence decides whether the response looks like a government.", weight: { _ in 0 }, choices: [
            choice(.accept, "Direct the response", "Spend the week and lean on the chief of staff.", .directTheDisaster),
            choice(.focus, "Leave it with the staff", "The building runs it. Competence still shows.", .deferTheDisaster),
            choice(.decline, "Downplay it", "Ask the country to stay calm while the damage is still happening.", .downplayTheDisaster)
        ])
    }
    private static func probeEvent() -> LifeEvent {
        LifeEvent(id: "politics-president-probe", headline: "A White House Leak Becomes A Probe", detail: "A high-competence, low-loyalty attorney general can feed impeachment pressure. At scandal heat 55 or higher, that probe can become a federal felony finding.", weight: { _ in 0 }, choices: [
            choice(.accept, "Contain the leak", "Ask the attorney general to keep it inside the building.", .containTheLeak),
            choice(.focus, "Cooperate", "Open the file and take the ethics credit.", .cooperateWithTheProbe),
            choice(.decline, "Attack the probe", "Fight it in public and add heat.", .attackTheProbe)
        ])
    }
    private static func opponentScandalEvent() -> LifeEvent {
        LifeEvent(id: "politics-wildcard-opponent-scandal", headline: "An Opponent's Scandal Breaks Open", detail: "Someone on the other side left a trail. Using it is a gift. Leaving it alone keeps your hands clean.", weight: { _ in 0 }, choices: [
            choice(.accept, "Let it land", "Take the approval and the cooler week.", .bankOpponentScandal),
            choice(.decline, "Stay out of it", "Leave the story to the press.", .stayOutOfOpponentScandal)
        ])
    }
    private static func endorsementEvent() -> LifeEvent {
        LifeEvent(id: "politics-wildcard-endorsement", headline: "A Surprise Endorsement Arrives", detail: "A name you did not recruit is willing to stand with you. Donors will notice either answer.", weight: { _ in 0 }, choices: [
            choice(.accept, "Accept the endorsement", "Take the donors and the approval.", .acceptSurpriseEndorsement),
            choice(.decline, "Decline it", "Keep the ethics and skip the favor.", .declineSurpriseEndorsement)
        ])
    }
    private static func whistleblowerEvent() -> LifeEvent {
        LifeEvent(id: "politics-wildcard-whistleblower", headline: "A Whistleblower Has Your File", detail: "Ethics are already low enough for someone inside to talk. Answering it costs approval. Burying it costs heat.", weight: { _ in 0 }, choices: [
            choice(.accept, "Answer it in public", "Take the ethics credit and the approval hit.", .answerTheWhistleblower),
            choice(.decline, "Bury the file", "Push the story down and accept the heat.", .buryTheWhistleblower)
        ])
    }

    private static func choice(_ id: EventChoiceID, _ title: String, _ detail: String, _ effect: PoliticsChoiceEffect) -> EventChoice {
        EventChoice(id: id, title: title, detail: detail, effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: detail, politicsEffect: effect)
    }

    static func presidentialEntryIssue(in state: LifeState) -> String? {
        guard let politics = state.career.politics else { return "Requires political office" }
        let sittingGovernor = politics.active && politics.office == .governor
        let retiredGovernor = !politics.active && politics.highestOffice == .governor
        guard sittingGovernor || retiredGovernor else {
            return politics.active ? "Requires the governor's office" : "Requires political office"
        }
        guard politics.highestOffice == .governor else { return "Requires a completed governorship" }
        guard politics.nationalProfile >= 55 else { return "Requires national profile 55" }
        guard politics.approval >= 45 else { return "Requires approval 45" }
        let available = politics.campaignFund + max(0, state.cash)
        guard politics.campaignFund >= presidentialMinimumFund || state.cash >= presidentialMinimumFund || available >= presidentialMinimumFund else {
            return "Requires $500,000 in campaign funds or cash"
        }
        if state.legal.felonyConvictions > 0, state.legal.supervisionYearsRemaining > 0 {
            return "An active felony conviction blocks a presidential bid"
        }
        return nil
    }

    private static func spendPresidentialCampaign(_ politics: inout PoliticsState) -> Int {
        let full = presidentialFullCampaign
        let target = politics.campaignFund >= full ? full : presidentialMinimumFund
        let fromFund = min(politics.campaignFund, target)
        politics.campaignFund -= fromFund
        return target - fromFund
    }

    private static func resolvePresidentialRace(_ politics: inout PoliticsState, state: inout LifeState, stepUp: Bool, style: CampaignStyle) -> DomainActionResolution {
        defer { politics.darkMoneyEdge = 0 }
        if politics.affiliation.answersToAParty {
            let extra = beatExtra(&politics, state: &state, style: style)
            let chance = adjustedChance(raw: presidentialPrimaryRaw(politics), floor: 8, ceiling: 100, extra: extra)
            let roll = state.randomStreams.career.next(in: 1...100)
            if roll > chance {
                return loseOffice(
                    &politics,
                    state: &state,
                    headline: "You Lost The Primary",
                    detail: "Party standing, donors, national profile, and charisma were not enough. The general never happened, and the office ended."
                )
            }
        }
        let extra = beatExtra(&politics, state: &state, style: style)
        let independent = politics.affiliation == .independent
        let chance = adjustedChance(
            raw: independent ? presidentialIndependentGeneralRaw(politics) : presidentialGeneralRaw(politics),
            floor: independent ? 4 : 6,
            ceiling: independent ? 78 : 100,
            extra: extra
        )
        let roll = state.randomStreams.career.next(in: 1...100)
        guard roll <= chance else {
            let detail = independent
                ? "Without a party, the general needed national profile and charisma to clear a harder line. The voters chose someone else."
                : "The primary was won. The general was not. Approval, voters, national profile, and the war chest did not close it."
            return loseOffice(&politics, state: &state, headline: "The Voters Chose Someone Else", detail: detail)
        }
        return stepUp ? winNextOffice(&politics, state: &state) : winCurrentOffice(&politics)
    }

    private static func presidentialPrimaryRaw(_ politics: PoliticsState) -> Int {
        20 + politics.partyStanding * 45 / 100 + politics.donorBase * 20 / 100
            + politics.nationalProfile * 25 / 100 + politics.charisma * 15 / 100
            - politics.scandalHeat * 40 / 100
    }

    private static func presidentialGeneralRaw(_ politics: PoliticsState) -> Int {
        16 + politics.approval * 35 / 100 + politics.voterBase * 20 / 100
            + politics.nationalProfile * 25 / 100 + min(24, politics.campaignFund / 40_000)
            - politics.scandalHeat * 35 / 100 - politics.burnout / 8
    }

    private static func presidentialIndependentGeneralRaw(_ politics: PoliticsState) -> Int {
        4 + politics.nationalProfile * 30 / 100 + politics.charisma * 28 / 100
            + politics.approval * 8 / 100 + politics.voterBase / 12
            + min(12, politics.campaignFund / 80_000)
            - politics.scandalHeat / 4 - politics.burnout / 6
    }

    private static func applyCabinetCrisis(_ politics: inout PoliticsState, state: inout LifeState, role: CabinetRole, strongApproval: Int, weakApproval: Int, pressure: Int) {
        let swing = rollSwing(&state.randomStreams.career)
        guard var presidency = politics.presidency else {
            politics.approval += weakApproval + swing
            return
        }
        let skill = presidency.member(role)?.competence ?? 40
        if skill >= 65 {
            politics.approval += strongApproval + swing
            presidency.legacyScore += 1
            presidency.agendaProgress += 2
        } else {
            politics.approval += weakApproval + swing
            presidency.impeachmentPressure += pressure
        }
        presidency.clamp()
        politics.presidency = presidency
    }

    private static func crisisDetail(_ politics: PoliticsState, role: CabinetRole, strong: String, weak: String) -> String {
        let skill = politics.presidency?.member(role)?.competence ?? 40
        return skill >= 65 ? strong : weak
    }

    private static func applyAttorneyGeneralProbe(_ politics: inout PoliticsState, result: inout DomainActionResolution) -> String {
        guard var presidency = politics.presidency else { return "There is no attorney general on the record." }
        let attorney = presidency.member(.attorneyGeneral)
        let competence = attorney?.competence ?? 0
        let loyalty = attorney?.loyalty ?? 100
        if politics.loyalistShield, loyalty >= 80 {
            if politics.shieldCracks >= 1 || politics.scandalHeat >= 75 {
                politics.loyalistShield = false
                presidency.impeachmentPressure = max(90, presidency.impeachmentPressure + 28)
                politics.presidency = presidency
                if politics.scandalHeat >= 55 {
                    result.politicalFindingSeverity = 2
                    return "The loyalist attorney general's file leaked. Impeachment pressure hit the removal line, and the heat is high enough for a federal felony."
                }
                return "The loyalist attorney general's file leaked. Impeachment pressure hit the removal line."
            }
            politics.shieldCracks += 1
            politics.scandalHeat = max(0, politics.scandalHeat - 4)
            presidency.impeachmentPressure = politicsBound(presidency.impeachmentPressure - 6)
            politics.presidency = presidency
            return "The loyalist attorney general sat on the probe. Heat cooled, and the shield picked up a crack."
        }
        if competence >= 70, loyalty <= 40 {
            presidency.impeachmentPressure = politicsBound(presidency.impeachmentPressure + 24)
            politics.presidency = presidency
            if politics.scandalHeat >= 55 {
                result.politicalFindingSeverity = 2
                return "A competent attorney general with low loyalty fed the probe. Impeachment pressure jumped, and the heat is high enough for a federal felony finding."
            }
            return "A competent attorney general with low loyalty fed the probe. Impeachment pressure jumped."
        }
        if competence >= 65 {
            politics.scandalHeat = max(0, politics.scandalHeat - 6)
            presidency.impeachmentPressure = politicsBound(presidency.impeachmentPressure - 4)
            politics.presidency = presidency
            return "The attorney general kept the probe inside the building. Heat and impeachment pressure both cooled."
        }
        presidency.impeachmentPressure = politicsBound(presidency.impeachmentPressure + 8)
        politics.scandalHeat += scaledScandalGain(4, office: .president, press: politics.climate.pressIntensity)
        politics.presidency = presidency
        return "The attorney general could not control the leak. Impeachment pressure rose with the story."
    }

    private static func shouldRemoveFromOffice(_ politics: PoliticsState, state: LifeState) -> Bool {
        guard politics.office == .president, politics.active else { return false }
        if (politics.presidency?.impeachmentPressure ?? 0) >= 90 { return true }
        if state.legal.felonyConvictions > 0, state.legal.supervisionYearsRemaining > 0 { return true }
        return false
    }

    /// Unindicted and already dirty. The purse is the high end of the office band.
    private static func bankKingmaker(_ politics: inout PoliticsState, state: LifeState) -> Int {
        guard politics.ethics < 50 else { return 0 }
        guard !politics.pleaDeal, !politics.imprisonedInOffice else { return 0 }
        guard politics.presidency?.removedByImpeachment != true else { return 0 }
        guard state.legal.felonyConvictions == 0 else { return 0 }
        politics.kingmakerLegacy = true
        if var presidency = politics.presidency {
            presidency.legacyScore = politicsBound(presidency.legacyScore + 8)
            politics.presidency = presidency
        }
        return corruptCashBand(for: politics.highestOffice).high
    }

    private static func sendToFederalPrison(_ politics: inout PoliticsState, state: inout LifeState) -> String {
        let office = politics.office
        politics.active = false
        politics.imprisonedInOffice = true
        politics.kingmakerLegacy = false
        politics.loyalistShield = false
        if var presidency = politics.presidency, office == .president {
            presidency.legacyScore = max(0, presidency.legacyScore - 15)
            presidency.removedByImpeachment = true
            presidency.impeachmentPressure = max(90, presidency.impeachmentPressure)
            politics.presidency = presidency
        }
        let years = office == .president ? 6 : 4
        let level: PrisonSecurityLevel = office == .president ? .high : .medium
        PrisonSystem.sentence(level: level, years: years, role: .none, state: &state)
        state.career.security = 0
        return "\(level.title) for \(years) years"
    }

    private static func imprisonIfIndicted(_ politics: inout PoliticsState, state: inout LifeState, result: inout DomainActionResolution) {
        guard politics.office == .governor || politics.office == .president else { return }
        guard (result.politicalFindingSeverity ?? 0) >= 2 else { return }
        guard !politics.imprisonedInOffice else { return }
        let office = politics.office
        let sentence = sendToFederalPrison(&politics, state: &state)
        result.deltas.rep -= 12
        if office == .governor {
            result.headline = "You Were Sent To Federal Prison"
            result.detail = "The governorship ended in an indictment. \(sentence)."
        } else {
            let prior = result.detail ?? "The presidency ended in a conviction."
            result.detail = prior + " Federal prison follows: \(sentence)."
        }
    }

    private static func impeach(_ politics: inout PoliticsState, state: inout LifeState, repAdjust: inout Int) -> DomainActionResolution {
        politics.active = false
        var presidency = politics.presidency ?? .inaugural(politics, random: &state.randomStreams.career)
        presidency.removedByImpeachment = true
        presidency.legacyScore = max(0, presidency.legacyScore - 25)
        presidency.impeachmentPressure = max(90, presidency.impeachmentPressure)
        presidency.clamp()
        politics.presidency = presidency
        state.career.security = 8
        repAdjust -= 8
        return DomainActionResolution(
            headline: "You Were Removed From Office",
            detail: "Impeachment pressure or a felony conviction ended the presidency. The record stays, and it stays marked."
        )
    }

    private static func removeByImpeachment(_ politics: inout PoliticsState, state: inout LifeState, prior: SystemYearDeltas = SystemYearDeltas()) -> SystemYearDeltas {
        var repAdjust = 0
        let resolution = impeach(&politics, state: &state, repAdjust: &repAdjust)
        politics.clamp()
        state.career.politics = politics
        var result = prior
        result.deltas.rep += repAdjust
        result.milestoneHeadline = resolution.headline
        result.milestoneDetail = resolution.detail
        result.bullets.append("Removed from the presidency")
        if state.legal.felonyConvictions > 0, state.legal.supervisionYearsRemaining > 0, !politics.imprisonedInOffice {
            let sentence = sendToFederalPrison(&politics, state: &state)
            politics.clamp()
            state.career.politics = politics
            result.bullets.append("Federal prison: \(sentence)")
            result.milestoneDetail = (result.milestoneDetail ?? "") + " Federal prison follows: \(sentence)."
        }
        return result
    }

    private static func resolvePostOfficeYear(_ politics: inout PoliticsState, state: inout LifeState) -> SystemYearDeltas {
        guard politics.legalDrainRemaining > 0 else { return SystemYearDeltas() }
        let drain = politics.annualLegalBill
        politics.legalDrainRemaining -= 1
        politics.clamp()
        state.career.politics = politics
        var result = SystemYearDeltas()
        result.deltas.cash -= drain
        let outlook = politics.pendingLegalBills.map { "Still due · " + $0 } ?? "Final payment"
        result.bullets.append("Legal bills from your time as \(politics.office.title) cost $\(drain). \(outlook)")
        return result
    }

    static func pushPresidentialAgenda(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.office == .president, var presidency = politics.presidency else {
            return DomainActionResolution()
        }
        guard presidency.politicalCapital >= 12 else {
            return DomainActionResolution(headline: "There Is No Capital Left To Spend", detail: "Congress will not move an agenda that arrives with an empty account.")
        }
        let roll = state.randomStreams.career.next(in: 1...100)
        let chief = presidency.member(.chiefOfStaff)?.competence ?? 40
        let support = presidency.congressSupport + chief
        presidency.politicalCapital -= 12
        let before = presidency.agendaProgress
        let swing = rollSwing(&state.randomStreams.career)
        let baseGain = roll <= min(96, max(20, support / 2)) ? 10 + support / 20 : 4
        let gain = max(1, baseGain + swing)
        presidency.agendaProgress = politicsBound(before + gain)
        var headline = "You Pushed The Agenda"
        var detail = "Political capital moved the \(presidency.agenda.title.lowercased()) agenda to \(presidency.agendaProgress)."
        if before < 100, presidency.agendaProgress >= 100 {
            presidency.legacyScore = politicsBound(presidency.legacyScore + 18)
            politics.approval = politicsBound(politics.approval + 8)
            headline = "The Agenda Became Law"
            detail = "Congress and the chief of staff closed the \(presidency.agenda.title.lowercased()) agenda. Legacy score and approval both banked the win."
        }
        presidency.clamp()
        politics.presidency = presidency
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(headline: headline, detail: detail)
    }

    static func reshuffleCabinet(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.office == .president, var presidency = politics.presidency, !presidency.cabinet.isEmpty else {
            return DomainActionResolution()
        }
        guard presidency.politicalCapital >= 8 else {
            return DomainActionResolution(headline: "There Is No Capital Left To Spend", detail: "A cabinet reshuffle without political capital is only a press release.")
        }
        var weakest = 0
        for index in presidency.cabinet.indices.dropFirst() {
            let candidate = presidency.cabinet[index]
            let current = presidency.cabinet[weakest]
            let candidateScore = candidate.competence + candidate.loyalty
            let currentScore = current.competence + current.loyalty
            if candidateScore < currentScore || (candidateScore == currentScore && candidate.role.rawValue < current.role.rawValue) {
                weakest = index
            }
        }
        let competenceRoll = state.randomStreams.career.next(in: 1...100)
        let loyaltyRoll = state.randomStreams.career.next(in: 1...100)
        let riskRoll = state.randomStreams.career.next(in: 1...100)
        var member = presidency.cabinet[weakest]
        member.competence = 25 + (competenceRoll - 1) % 71
        member.loyalty = 25 + (loyaltyRoll - 1) % 71
        member.scandalRisk = 25 + (riskRoll - 1) % 71
        member.crossParty = competenceRoll >= 85
        presidency.cabinet[weakest] = member
        presidency.politicalCapital -= 8
        politics.scandalHeat += scaledScandalGain(5, office: .president, press: politics.climate.pressIntensity)
        presidency.clamp()
        politics.presidency = presidency
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Reshuffled The Cabinet",
            detail: "The \(member.role.title) seat was filled again. Political capital fell, and the short-term heat rose."
        )
    }

    static func addressNation(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.office == .president, var presidency = politics.presidency else {
            return DomainActionResolution()
        }
        guard presidency.politicalCapital >= 6 else {
            return DomainActionResolution(headline: "There Is No Capital Left To Spend", detail: "An address without political capital does not move the country.")
        }
        presidency.politicalCapital -= 6
        politics.burnout += 5
        state.career.burnout += 5
        politics.approval = politicsBound(politics.approval + 6)
        presidency.impeachmentPressure = politicsBound(presidency.impeachmentPressure - 8)
        presidency.clamp()
        politics.presidency = presidency
        politics.clamp()
        state.career.politics = politics
        state.career.burnout = max(state.career.burnout, politics.burnout)
        return DomainActionResolution(
            headline: "You Addressed The Nation",
            detail: "The address cost burnout and political capital. Approval steadied, and impeachment pressure cooled."
        )
    }

    static func resignPoliticalOffice(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.office == .president else { return DomainActionResolution() }
        if shouldRemoveFromOffice(politics, state: state) {
            var repAdjust = 0
            let resolution = impeach(&politics, state: &state, repAdjust: &repAdjust)
            state.stats.rep = max(0, state.stats.rep + repAdjust)
            politics.clamp()
            state.career.politics = politics
            return resolution
        }
        if var presidency = politics.presidency {
            presidency.legacyScore = max(0, presidency.legacyScore - 12)
            politics.presidency = presidency
        }
        politics.active = false
        let purse = bankKingmaker(&politics, state: state)
        if purse > 0 {
            _ = FinanceSystem.transact(.init(amount: purse, purpose: .income), state: &state)
        }
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Resigned The Presidency",
            detail: purse > 0
                ? "You left before a removal, unindicted. Legacy score paid 12 points, and the kingmaker purse is $\(purse)."
                : "You left before a removal. Legacy score paid 12 points for the early exit."
        )
    }

    private static func cleanExPresidency(_ politics: PoliticsState) -> Bool {
        guard !politics.active, politics.highestOffice == .president else { return false }
        guard politics.ethics >= 50 else { return false }
        guard (politics.presidency?.legacyScore ?? 0) >= 55 else { return false }
        guard politics.presidency?.removedByImpeachment != true else { return false }
        guard !politics.pleaDeal, !politics.imprisonedInOffice, !politics.kingmakerLegacy else { return false }
        return true
    }

    static func presidentialBookAndSpeaking(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, !politics.active, politics.highestOffice == .president else { return DomainActionResolution() }
        guard cleanExPresidency(politics) else {
            return DomainActionResolution(headline: "The Book Tour Is Not Open", detail: "A clean record, ethics of at least 50, and a legacy score of at least 55 are what the publishers asked for.")
        }
        guard !politics.publishedPresidentialBook else {
            return DomainActionResolution(headline: "The Book Is Already Out", detail: "The advance was paid once.")
        }
        politics.publishedPresidentialBook = true
        _ = FinanceSystem.transact(.init(amount: presidentialBookPayout, purpose: .income), state: &state)
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(headline: "You Sold The Presidential Book", detail: "The advance is $\(presidentialBookPayout). The record was clean enough to carry a Diamond payout.")
    }

    static func launchPresidentialFoundation(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, !politics.active, politics.highestOffice == .president else { return DomainActionResolution() }
        guard cleanExPresidency(politics) else {
            return DomainActionResolution(headline: "The Foundation Stayed On Paper", detail: "A foundation needs a clean exit, ethics of at least 50, and a legacy score of at least 55.")
        }
        guard !politics.foundationLaunched else {
            return DomainActionResolution(headline: "The Foundation Is Already Open", detail: "The reputation from it is already on the record.")
        }
        politics.foundationLaunched = true
        if var presidency = politics.presidency {
            presidency.legacyScore = politicsBound(presidency.legacyScore + 6)
            politics.presidency = presidency
        }
        state.stats.rep = min(100, state.stats.rep + 12)
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(headline: "You Launched A Presidential Foundation", detail: "The foundation is permanent reputation, and the life review will name it.")
    }

    static func writeTellAllMemoir(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, !politics.active, politics.highestOffice == .president else { return DomainActionResolution() }
        if cleanExPresidency(politics) {
            return DomainActionResolution(headline: "The Memoir Has No Audience", detail: "The clean record does not sell a tell-all. The book and the foundation are the open doors.")
        }
        guard !politics.publishedTellAll else {
            return DomainActionResolution(headline: "The Tell-All Is Already Out", detail: "The legal bills are what remain.")
        }
        politics.publishedTellAll = true
        politics.legalDrainRemaining = presidentialMemoirDrainYears
        state.stats.rep = max(0, state.stats.rep - 8)
        _ = FinanceSystem.transact(.init(amount: presidentialMemoirPayout, purpose: .income), state: &state)
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(headline: "You Published The Tell-All", detail: "The advance is $\(presidentialMemoirPayout). Reputation dropped. Legal bills will cost $\(politics.annualLegalBill) a year for \(presidentialMemoirDrainYears) years.")
    }

    static func consultingPayout(for politics: PoliticsState) -> Int {
        let base: Int
        let perLegacy: Int
        switch politics.highestOffice {
        case .cityCouncil: base = 12_000; perLegacy = 100
        case .mayor: base = 28_000; perLegacy = 250
        case .governor: base = 55_000; perLegacy = 500
        case .president: base = 0; perLegacy = 0
        }
        return base + politics.policyLegacy * perLegacy
    }

    static func runForPresident(_ effect: PoliticsChoiceEffect = .presidentialGrassroots, state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, !politics.active, politics.highestOffice == .governor else {
            return DomainActionResolution(headline: "The Presidential Bid Is Not Open", detail: presidentialEntryIssue(in: state) ?? "Requires a completed governorship")
        }
        if let issue = presidentialEntryIssue(in: state) {
            return DomainActionResolution(headline: "The Presidential Bid Is Not Open", detail: issue)
        }
        let before = politics
        let style = applyPresidentialStyle(effect, to: &politics)
        let cashCost = spendPresidentialCampaign(&politics)
        if cashCost > 0 {
            let receipt = FinanceSystem.transact(.init(amount: -cashCost, purpose: .optionalPurchase), state: &state)
            guard receipt.accepted else {
                politics = before
                return DomainActionResolution(headline: "The Presidential Bid Is Not Open", detail: "Requires $500,000 in campaign funds or cash")
            }
        }
        let result = resolvePresidentialRace(&politics, state: &state, stepUp: true, style: style)
        politics.clamp()
        state.career.politics = politics
        state.career.burnout = max(state.career.burnout, politics.burnout)
        let repDelta = (politics.approval - 50) / 20
        if repDelta != 0 {
            state.stats.rep = min(100, max(0, state.stats.rep + repDelta))
        }
        return result
    }

    static func presidentialTitle(_ effect: PoliticsChoiceEffect) -> String {
        switch effect {
        case .presidentialMedia: "Run a media campaign"
        case .presidentialDonors: "Run a donor campaign"
        default: "Run a grassroots campaign"
        }
    }

    /// The same boosts feed the real race and the preview.
    private static func applyPresidentialStyle(_ effect: PoliticsChoiceEffect, to politics: inout PoliticsState) -> CampaignStyle {
        let style: CampaignStyle
        switch effect {
        case .presidentialMedia:
            style = .media
            politics.charisma += 5
            politics.approval += 1
        case .presidentialDonors:
            style = .patron
            politics.donorBase += 5
            politics.scandalHeat += scaledScandalGain(3, office: politics.office, press: politics.climate.pressIntensity)
        default:
            style = .grassroots
            politics.voterBase += 7
            politics.approval += 3
        }
        politics.clamp()
        return style
    }

    /// Cost and win chance, averaged over every opponent and swing roll.
    /// Draws nothing from the life's random streams. Nil when no bid is open.
    static func presidentialPreview(_ effect: PoliticsChoiceEffect, state: LifeState) -> String? {
        guard var politics = state.career.politics, presidentialEntryIssue(in: state) == nil else { return nil }
        let style = applyPresidentialStyle(effect, to: &politics)
        let cashCost = spendPresidentialCampaign(&politics)
        let fundCost = (state.career.politics?.campaignFund ?? 0) - politics.campaignFund

        func average(raw: Int, floor: Int, ceiling: Int) -> Double {
            var total = 0
            for opponentRoll in 1...100 {
                let opponent = PoliticalOpponent(
                    archetype: PoliticalOpponent.Archetype.allCases[(opponentRoll - 1) % PoliticalOpponent.Archetype.allCases.count],
                    strength: 35 + (opponentRoll % 41)
                )
                let base = moodElectionAdjust(politics) + opponentEdge(opponent, style: style, politics: politics) + politics.darkMoneyEdge
                for swingRoll in 1...100 {
                    total += adjustedChance(raw: raw, floor: floor, ceiling: ceiling, extra: base + (swingRoll % 11) - 5)
                }
            }
            return Double(total) / 1_000_000
        }

        let independent = politics.affiliation == .independent
        let primary = politics.affiliation.answersToAParty
            ? average(raw: presidentialPrimaryRaw(politics), floor: 8, ceiling: 100)
            : 1
        let general = average(
            raw: independent ? presidentialIndependentGeneralRaw(politics) : presidentialGeneralRaw(politics),
            floor: independent ? 4 : 6,
            ceiling: independent ? 78 : 100
        )
        let boost = switch style {
        case .media: "Raises charisma."
        case .patron: "Raises donor support, adds scandal."
        default: "Raises your voter base and approval."
        }
        let percent = Int((primary * general * 100).rounded())
        return "\(boost) Costs \(MoneyText.exact(fundCost + cashCost)): \(MoneyText.exact(fundCost)) from the fund, \(MoneyText.exact(cashCost)) of your cash. About \(percent)% to win."
    }

    static func postOfficeRestriction(_ action: ActionID, record: PoliticsState) -> String? {
        switch action {
        case .politicalConsulting:
            return record.imprisonedInOffice || record.pleaDeal ? "A plea or a federal sentence closed the consulting door." : nil
        case .presidentialBookAndSpeaking, .launchPresidentialFoundation:
            guard cleanExPresidency(record) else {
                return "Requires a clean exit, ethics of 50 or higher and presidential legacy of 55 or higher."
            }
            if action == .presidentialBookAndSpeaking && record.publishedPresidentialBook { return "Book already published." }
            if action == .launchPresidentialFoundation && record.foundationLaunched { return "Foundation already launched." }
            return nil
        case .writeTellAllMemoir:
            if record.publishedTellAll { return "Tell-all already published." }
            return cleanExPresidency(record) ? "Publishers want a presidential book instead." : nil
        default:
            return nil
        }
    }

    static func politicalConsulting(state: inout LifeState) -> DomainActionResolution {
        guard let politics = state.career.politics, !politics.active, politics.highestOffice != .president else { return DomainActionResolution() }
        guard !politics.imprisonedInOffice, !politics.pleaDeal else {
            return DomainActionResolution(headline: "The Advice Has No Buyers", detail: "A plea or a federal sentence closed the consulting door.")
        }
        let payout = consultingPayout(for: politics)
        _ = FinanceSystem.transact(.init(amount: payout, purpose: .income), state: &state)
        return DomainActionResolution(
            headline: "You Sold Political Advice",
            detail: "The \(politics.highestOffice.title) record and policy legacy \(politics.policyLegacy) paid $\(payout)."
        )
    }

    static func buryPoliticalStory(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.ethics < 50 else {
            return DomainActionResolution(headline: "The Story Cannot Be Buried", detail: "That move is open only while you hold office with ethics below 50.")
        }
        let cost = buryStoryCost(for: politics.office)
        if state.cash >= cost {
            let receipt = FinanceSystem.transact(.init(amount: -cost, purpose: .optionalPurchase), state: &state)
            guard receipt.accepted else {
                return DomainActionResolution(headline: "You Cannot Afford To Bury The Story", detail: "The press wants cash or a donor network deep enough to lean on.")
            }
        } else if politics.donorBase >= 12 {
            politics.donorBase -= 12
        } else {
            return DomainActionResolution(headline: "You Cannot Afford To Bury The Story", detail: "The press wants cash or a donor network deep enough to lean on.")
        }
        politics.scandalHeat = max(0, politics.scandalHeat - 16)
        politics.ethics -= 3
        politics.approval -= 2
        politics.buriedStories += 1
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Buried The Story",
            detail: "Scandal heat dropped. Someone kept a copy, and a whistleblower can still surface it."
        )
    }

    static func buildDarkMoneyChest(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.ethics < 50 else {
            return DomainActionResolution(headline: "The Dark Money Is Not Open", detail: "That chest is open only while you hold office with ethics below 50.")
        }
        if politics.donorBase >= 12 {
            politics.donorBase -= 10
        } else {
            let cost = buryStoryCost(for: politics.office) / 2
            let receipt = FinanceSystem.transact(.init(amount: -cost, purpose: .optionalPurchase), state: &state)
            guard receipt.accepted else {
                return DomainActionResolution(headline: "The Chest Has No Source", detail: "Dark money needs donors or cash.")
            }
        }
        let skim = corruptPayout(office: politics.office, ethics: politics.ethics, share: 80)
        politics.campaignFund = min(PoliticsSystem.campaignFundCap, politics.campaignFund + skim)
        politics.darkMoneyEdge = darkMoneyEdge(for: politics.office)
        politics.ethics -= 5
        politics.scandalHeat += scaledScandalGain(6, office: politics.office, press: politics.climate.pressIntensity)
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Built A Dark-Money Chest",
            detail: "Dirty money moved into the campaign. The next race can spend an edge of \(politics.darkMoneyEdge), and the heat came with it."
        )
    }

    static func takeSyndicateBacking(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.ethics < 50 else {
            return DomainActionResolution(headline: "The Syndicate Is Not Offering", detail: "Backing is open only while you hold office with ethics below 50.")
        }
        guard politics.office != .cityCouncil else {
            return DomainActionResolution(headline: "The Syndicate Wants A Bigger Office", detail: "A council seat is too small for cartel money.")
        }
        guard !politics.syndicateBacking else {
            return DomainActionResolution(headline: "The Syndicate Is Already In", detail: "The campaign fund and the federal heat are already on the record.")
        }
        let purse = corruptCashBand(for: politics.office).high
        politics.campaignFund = min(PoliticsSystem.campaignFundCap, politics.campaignFund + purse)
        let federalHeat: Int
        switch politics.office {
        case .cityCouncil: federalHeat = 0
        case .mayor: federalHeat = 34
        case .governor: federalHeat = 42
        case .president: federalHeat = 46
        }
        politics.scandalHeat += federalHeat
        politics.ethics -= 8
        politics.syndicateBacking = true
        state.world.drugPressure = min(80, state.world.drugPressure + 10)
        if var path = state.career.criminalPath {
            path.heat = max(0, path.heat - 18)
            path.notoriety = min(100, path.notoriety + 6)
            path.clamp()
            state.career.criminalPath = path
        }
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Took Syndicate Backing",
            detail: "The campaign fund jumped by $\(purse). Drug pressure rose, and federal heat came with the money."
        )
    }

    static func tradePoliceCover(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.ethics < 50 else {
            return DomainActionResolution(headline: "Police Cover Is Not Yours To Trade", detail: "Cover and pardons are open only while you hold office with ethics below 50.")
        }
        guard politics.office != .cityCouncil else {
            return DomainActionResolution(headline: "The Department Does Not Answer To Council", detail: "Police cover starts at the mayor's office.")
        }
        politics.buriedStories += 1
        politics.ethics -= 6
        state.world.drugPressure = min(80, state.world.drugPressure + 6)
        if var path = state.career.criminalPath {
            path.heat = max(0, path.heat - 15)
            path.clamp()
            state.career.criminalPath = path
        }
        if politics.office == .president {
            let payout = corruptPayout(office: .president, ethics: politics.ethics + 6, share: 100)
            politics.scandalHeat += scaledScandalGain(10, office: .president, press: politics.climate.pressIntensity)
            state.legal.supervisionYearsRemaining = 0
            _ = FinanceSystem.transact(.init(amount: payout, purpose: .income), state: &state)
            politics.clamp()
            state.career.politics = politics
            state.legal.clamp()
            return DomainActionResolution(
                headline: "You Sold A Pardon",
                detail: "Supervision cleared and the pardon paid $\(payout). The heat and a buried file stayed behind."
            )
        }
        politics.scandalHeat = max(0, politics.scandalHeat - 14)
        if state.legal.supervisionYearsRemaining > 0 {
            state.legal.supervisionYearsRemaining -= 1
        }
        politics.clamp()
        state.career.politics = politics
        state.legal.clamp()
        return DomainActionResolution(
            headline: "You Traded Police Cover",
            detail: "Scandal heat cooled and drug pressure rose. A future whistleblower kept the file."
        )
    }

    static func appointLoyalistAttorneyGeneral(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.office == .president, politics.ethics < 50, var presidency = politics.presidency else {
            return DomainActionResolution(headline: "The Loyalist Shield Is Not Open", detail: "A loyalist attorney general is a presidential move, and only while ethics are below 50.")
        }
        guard presidency.politicalCapital >= 8 else {
            return DomainActionResolution(headline: "There Is No Capital For A Shield", detail: "Installing a loyalist attorney general costs political capital.")
        }
        presidency.politicalCapital -= 8
        presidency.cabinet.removeAll { $0.role == .attorneyGeneral }
        presidency.cabinet.append(CabinetMember(role: .attorneyGeneral, competence: 48, loyalty: 94, scandalRisk: 88, crossParty: false))
        presidency.clamp()
        politics.presidency = presidency
        politics.loyalistShield = true
        politics.shieldCracks = 0
        politics.ethics -= 4
        politics.scandalHeat += scaledScandalGain(5, office: .president, press: politics.climate.pressIntensity)
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Appointed A Loyalist Attorney General",
            detail: "A high-loyalty, low-ethics attorney general will sit on federal probes until the file leaks."
        )
    }

    static func resignAndPleaDeal(state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active, politics.ethics < 50 else {
            return DomainActionResolution(headline: "The Plea Is Not Open", detail: "A plea is open only while you hold office with ethics below 50.")
        }
        let pressure = politics.presidency?.impeachmentPressure ?? 0
        let hot = politics.scandalHeat + 15 >= politics.office.legalThreshold || pressure >= 60 || state.legal.supervisionYearsRemaining > 0
        guard hot else {
            return DomainActionResolution(headline: "The Plea Is Not Open", detail: "Prosecutors are not close enough for a flip to buy your way out.")
        }
        politics.active = false
        politics.pleaDeal = true
        politics.loyalistShield = false
        politics.donorBase = 0
        politics.campaignFund = 0
        politics.partyStanding = max(0, politics.partyStanding - 25)
        politics.ethics = min(100, politics.ethics + 6)
        politics.legalDrainRemaining = max(politics.legalDrainRemaining, 3)
        if var presidency = politics.presidency {
            presidency.legacyScore = max(0, presidency.legacyScore - 40)
            presidency.impeachmentPressure = min(presidency.impeachmentPressure, 40)
            politics.presidency = presidency
        }
        state.stats.rep = max(0, state.stats.rep - 30)
        state.legal.supervisionYearsRemaining = 0
        state.legal.clamp()
        politics.clamp()
        state.career.politics = politics
        return DomainActionResolution(
            headline: "You Flipped On The Donors",
            detail: "The office ended without a cell. You lost donors and reputation. Legal bills will cost $\(politics.annualLegalBill) a year for \(politics.legalDrainRemaining) years."
        )
    }
}
