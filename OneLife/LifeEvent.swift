import Foundation

enum EventChoiceID: String, Codable, Identifiable {
    case focus, accept, recover, talk, decline
    case makeTime, negotiate, dismiss, prioritizeFamily, compromise, chooseWork
    case vehicleRepair, vehicleDefer, vehicleSell, vehicleKeepSettlement, vehicleReplace
    case assetRecover, assetReport, assetAccept
    var id: String { rawValue }
}

enum FinanceChoiceEffect: String, Codable {
    case startWorkout
}

enum PoliticsChoiceEffect: String, Codable {
    case publicInvestment, budgetDiscipline, donorContract
    case discloseMisconduct, protectDonor, acceptBribe
    case recuseFamily, appointRelative, funnelFamilyContract
    case grassrootsCampaign, mediaCampaign, patronCampaign
    case voteForNeighborhood, voteForDeveloper, stallZoningVote
    case holdTownHalls, assignDistrictStaff, ignoreDistrict
    case tradeCommitteeVote, holdCommitteeLine, dealForDonor
    case fundPolice, fundSchools, fundInfrastructure
    case commandEmergency, delegateEmergency, downplayEmergency
    case openTheBooks, quietTheContract, ignoreMisconduct
    case signTheBill, vetoTheBill, compromiseBill
    case leadStateResponse, requestOutsideAid, protectTheBudget
    case breakWithParty, holdPartyLine, courtNationalPress
    case runForNextOffice, stepDownFromOffice, leaveAtTermLimit
    case presidentialGrassroots, presidentialMedia, presidentialDonors
    case steadyTheEconomy, stimulusTheEconomy, austerityTheEconomy
    case standFirmAbroad, negotiateTheStandoff, escalateTheStandoff
    case directTheDisaster, deferTheDisaster, downplayTheDisaster
    case containTheLeak, cooperateWithTheProbe, attackTheProbe
    case bankOpponentScandal, stayOutOfOpponentScandal
    case acceptSurpriseEndorsement, declineSurpriseEndorsement
    case answerTheWhistleblower, buryTheWhistleblower
}

/// Presentation-only categorization for the shared life-moment sheet. It is
/// derived from existing event metadata and never enters persistence or game
/// resolution, so new content retains a safe generic fallback by default.
enum LifeMomentPresentationStyle: Equatable {
    case relationship
    case finance
    case recovery
    case school
    case play
    case yearly
    case general

    static func resolve(for event: PresentedEvent) -> Self {
        if event.isPartnerEvent { return .relationship }

        let identifier = event.id.lowercased()
        if containsAny(identifier, ["economy", "debt", "bill", "rent", "mortgage", "foreclosure", "cash", "cost", "workout", "housing", "property", "insurance"]) {
            return .finance
        }
        if containsAny(identifier, ["recovery", "health", "medical", "body", "sleep", "burnout", "care", "condition"]) {
            return .recovery
        }
        if containsAny(identifier, ["school", "exam", "study", "scholarship", "teacher", "college", "credential", "grade", "activity", "athlete", "sport"]) {
            return .school
        }
        if containsAny(identifier, ["party", "friend", "club", "night", "open-mic", "creative", "weekend"]) {
            return .play
        }
        return event.kind == .yearly ? .yearly : .general
    }

    private static func containsAny(_ value: String, _ terms: [String]) -> Bool {
        terms.contains { value.contains($0) }
    }
}

struct EventChoice: Codable, Equatable, Identifiable {
    let id: EventChoiceID
    let title: String
    let detail: String
    let effects: EffectRange
    let partnerEffect: PartnerEffect
    let narrative: String
    var educationEffect: EducationChoiceEffect? = nil
    var educationTransitionEffect: EducationTransitionEffect? = nil
    var athleteTransitionEffect: AthleteTransitionEffect? = nil
    var personalityImpulse: PersonalityImpulse? = nil
    var relationshipRole: SimulationRole? = nil
    var npcRapportDelta: Int? = nil
    var propertyEffect: PropertyEventEffect? = nil
    var vehicleEffect: VehicleEventEffect? = nil
    var assetLossEffect: AssetLossEffect? = nil
    var financeEffect: FinanceChoiceEffect? = nil
    var financialPurpose: FinancialPurpose? = nil
    /// Dynamic-cast situations target one identity rather than whichever NPC
    /// currently occupies a broad contextual role.
    var castMemberID: String? = nil
    var castRapportDelta: Int? = nil
    /// Some decisions materially involve two people in the cast—for example,
    /// a friend risking their standing to introduce the player to a boss.
    var secondaryCastMemberID: String? = nil
    var secondaryCastRapportDelta: Int? = nil
    /// Family remains a distinct domain from the dynamic cast, but authored
    /// family moments still need to resolve against one exact contact.
    var familyContactID: String? = nil
    var familyBondDelta: Int? = nil
    var burnoutCrisisEffect: BurnoutCrisisEffect? = nil
    /// Optional so choices already stored in older saves remain neutral.
    var decisionEffort: BurnoutDecisionEffort? = nil
    var politicsEffect: PoliticsChoiceEffect? = nil
    var storyDecision: StoryArcDecision? = nil
    /// Optional for older pending events and stories without career effects.
    var careerAdjustment: StoryCareerAdjustment? = nil
    var familyCareAdjustment: Int? = nil
    var domainAdjustment: ContentDomainAdjustment? = nil
    var connectedStory: ConnectedStoryDecision? = nil
}

struct LifeEvent: Identifiable {
    let id: String
    let headline: String
    let detail: String
    let weight: (LifeState) -> Int
    let choices: [EventChoice]
}

struct PresentedEvent: Codable, Equatable, Identifiable {
    enum Kind: String, Codable {
        case instant
        case yearly
    }

    let id: String
    let headline: String
    let detail: String
    let choices: [EventChoice]
    let yearDeltas: DeltaSummary
    let isPartnerEvent: Bool
    var kind: Kind

    init(
        _ event: LifeEvent,
        yearDeltas: DeltaSummary = DeltaSummary(),
        isPartnerEvent: Bool = false,
        kind: Kind = .instant
    ) {
        id = event.id
        headline = event.headline
        detail = event.detail
        choices = event.choices
        self.yearDeltas = yearDeltas
        self.isPartnerEvent = isPartnerEvent
        self.kind = kind
    }

    init(
        id: String,
        headline: String,
        detail: String,
        choices: [EventChoice],
        yearDeltas: DeltaSummary,
        isPartnerEvent: Bool,
        kind: Kind = .instant
    ) {
        self.id = id
        self.headline = headline
        self.detail = detail
        self.choices = choices
        self.yearDeltas = yearDeltas
        self.isPartnerEvent = isPartnerEvent
        self.kind = kind
    }

    private enum CodingKeys: String, CodingKey {
        case id, headline, detail, choices, yearDeltas, isPartnerEvent, kind
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        headline = try container.decode(String.self, forKey: .headline)
        detail = try container.decode(String.self, forKey: .detail)
        choices = try container.decode([EventChoice].self, forKey: .choices)
        yearDeltas = try container.decodeIfPresent(DeltaSummary.self, forKey: .yearDeltas) ?? DeltaSummary()
        isPartnerEvent = try container.decodeIfPresent(Bool.self, forKey: .isPartnerEvent) ?? false
        kind = try container.decodeIfPresent(Kind.self, forKey: .kind) ?? .instant
    }
}

// MARK: - Cross-domain story arcs

enum StoryArcID: String, Codable, CaseIterable {
    case promotionCare, debtTrust, retirementIdentity
}

enum StoryArcDecision: String, Codable, CaseIterable {
    case promotionTake, promotionFlexible, promotionProtect
    case debtDisclose, debtPayQuietly, debtDelay
    case retirementMentor, retirementConsult, retirementRest
    case promotionRenew, promotionRedistribute
    case debtSharedBudget, debtExtraPayment
    case retirementCommit, retirementSimplify

    var arc: StoryArcID {
        switch self {
        case .promotionTake, .promotionFlexible, .promotionProtect, .promotionRenew, .promotionRedistribute: .promotionCare
        case .debtDisclose, .debtPayQuietly, .debtDelay, .debtSharedBudget, .debtExtraPayment: .debtTrust
        case .retirementMentor, .retirementConsult, .retirementRest, .retirementCommit, .retirementSimplify: .retirementIdentity
        }
    }

    var isFollowUp: Bool {
        switch self {
        case .promotionRenew, .promotionRedistribute, .debtSharedBudget, .debtExtraPayment,
             .retirementCommit, .retirementSimplify: true
        default: false
        }
    }

    var personalityImpulse: PersonalityImpulse? {
        switch self {
        case .retirementMentor, .retirementCommit:
            return PersonalityImpulse(empathy: 2, sociability: 2)
        case .retirementConsult:
            return PersonalityImpulse(drive: 2, adaptability: 1)
        case .retirementRest, .retirementSimplify:
            return PersonalityImpulse(drive: -1, adaptability: 2)
        default:
            return nil
        }
    }

    var followUpDetail: String {
        switch self {
        case .promotionTake: "The new responsibilities stayed. The people who covered care still need a break."
        case .promotionFlexible: "The flexible arrangement survived its first test. Your team wants a longer commitment."
        case .promotionProtect: "You protected the care schedule. The next opening is approaching without a clear plan."
        case .debtDisclose: "The shared numbers are still on the table. Your partner wants to know what comes next."
        case .debtPayQuietly: "The balance fell, but the missing cash raised questions at home."
        case .debtDelay: "The debt stayed out of conversation. The strain at home did not."
        case .retirementMentor: "Someone you mentored now runs the room. They still call when the stakes get personal."
        case .retirementConsult: "Your former workplace keeps asking for one more favor."
        case .retirementRest: "The empty calendar feels different now. You can see which routines you actually miss."
        default: ""
        }
    }
}

struct StoryArcRecord: Codable, Equatable {
    let arc: StoryArcID
    let firstDecision: StoryArcDecision
    let decisionAge: Int
    let partnerStartedAge: Int?
    let careerTrack: CareerTrack?
    var followUpResolved = false
}

struct StoryCareerAdjustment: Codable, Equatable {
    var performance = 0
    var promotion = 0
    var workload = 0
    var burnout = 0
    var flexibility = 0
    var mentorship = 0
    var readiness = 0
}

struct StoryArcAdjustment {
    var career: StoryCareerAdjustment? = nil
    var careLoad = 0
    var financialStress = 0
    var setBudget = false
}
