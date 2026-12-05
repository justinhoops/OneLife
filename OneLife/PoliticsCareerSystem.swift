import Foundation

private func politicsBound(_ value: Int) -> Int { min(100, max(0, value)) }

enum PoliticalOffice: String, Codable, CaseIterable, Identifiable {
    case cityCouncil
    case mayor
    case governor

    var id: String { rawValue }
    var title: String {
        switch self {
        case .cityCouncil: "City Council Member"
        case .mayor: "Mayor"
        case .governor: "Governor"
        }
    }
    var annualSalary: Int {
        switch self {
        case .cityCouncil: 65_000
        case .mayor: 125_000
        case .governor: 210_000
        }
    }
    var campaignCost: Int {
        switch self {
        case .cityCouncil: 8_000
        case .mayor: 18_000
        case .governor: 35_000
        }
    }
    var next: PoliticalOffice? {
        switch self {
        case .cityCouncil: .mayor
        case .mayor: .governor
        case .governor: nil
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

    mutating func clamp() {
        term = min(2, max(1, term))
        yearsInTerm = min(4, max(0, yearsInTerm))
        approval = politicsBound(approval)
        scandalHeat = politicsBound(scandalHeat)
        policyLegacy = politicsBound(policyLegacy)
        donorBase = politicsBound(donorBase)
        campaignFund = min(150_000, max(0, campaignFund))
        ethics = politicsBound(ethics)
        voterBase = politicsBound(voterBase)
        charisma = politicsBound(charisma)
        burnout = politicsBound(burnout)
        electionsWon = max(0, electionsWon)
    }
}

enum PoliticsSystem {
    static let entryCapital = 25_000
    static let entryCampaignCost = 15_000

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
        guard entryIssue(in: state) == nil else { return DomainActionResolution() }
        state.career.careerClass = .special
        state.career.specialCareerID = .politics
        state.career.diamondCareerID = nil
        state.career.specialMomentum = 20
        state.career.security = 35
        state.career.burnout += 10
        state.career.politics = PoliticsState(
            approval: min(75, max(35, state.stats.rep)),
            donorBase: min(75, max(25, state.career.negotiationLeverage / 2 + 30)),
            campaignFund: 12_000,
            ethics: min(85, max(35, 55 + (state.personality.talent == .publicLeadership ? 10 : 0))),
            voterBase: min(70, max(20, state.stats.rep - 10)),
            charisma: min(85, max(25, state.stats.rep + (state.personality.talent == .publicLeadership ? 10 : 0))),
            burnout: min(55, state.career.burnout + 10)
        )
        return DomainActionResolution(
            headline: "You Won A Seat On Council",
            detail: "Your record and campaign capital carried you into local office. Public trust, money, and the work ahead are now tied together."
        )
    }

    static func resolveYear(state: inout LifeState) -> SystemYearDeltas {
        guard var politics = state.career.politics, politics.active else { return SystemYearDeltas() }
        politics.burnout = min(politics.burnout, state.career.burnout)
        politics.yearsInTerm += 1
        politics.campaignFund += politics.donorBase * 55 + politics.approval * 35
        let pressure = politics.approval < 42 || politics.scandalHeat >= 65
        let burnoutChange = pressure ? 7 : (politics.approval >= 65 && politics.scandalHeat < 30 ? -2 : 2)
        politics.burnout += burnoutChange
        state.career.burnout += burnoutChange
        var result = SystemYearDeltas()
        if politics.approval >= 62 && politics.scandalHeat < 35 {
            politics.policyLegacy += 2
            state.career.specialMomentum += 2
        } else if politics.approval < 40 {
            politics.approval -= 2
            state.career.specialMomentum -= 3
        }
        if politics.burnout >= 70 {
            result.deltas.health -= 1
            result.deltas.love -= 1
        }
        politics.clamp()
        state.career.politics = politics
        result.bullets.append("\(politics.office.title) · approval \(politics.approval)")
        result.bullets.append("Political burnout \(burnoutChange >= 0 ? "+" : "")\(burnoutChange)")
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
        if politics.yearsInTerm >= 4 { return electionEvent(politics) }
        switch (politics.yearsInTerm + politics.office.ordinal) % 3 {
        case 0: return contractEvent()
        case 1: return misconductEvent()
        default: return familyEvent()
        }
    }

    static func apply(_ effect: PoliticsChoiceEffect, state: inout LifeState) -> DomainActionResolution {
        guard var politics = state.career.politics, politics.active else { return DomainActionResolution() }
        politics.burnout = min(politics.burnout, state.career.burnout)
        var result = DomainActionResolution()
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
            politics.donorBase += 8; politics.campaignFund += 8_000; politics.approval -= 3; politics.scandalHeat += 5
            result.headline = "A Donor Got A Favor"
            result.detail = "The contract brought political backing and made the decision harder to explain."
        case .discloseMisconduct:
            politics.approval += 5; politics.ethics += 5; politics.scandalHeat = max(0, politics.scandalHeat - 8); politics.donorBase -= 4
            result.headline = "You Opened The Investigation"
            result.detail = "The facts became public. Some allies stopped returning your calls."
        case .protectDonor:
            politics.campaignFund += 16_000; politics.donorBase += 8; politics.approval -= 5; politics.scandalHeat += 12; politics.ethics -= 8
            result.headline = "You Let The Story Die"
            result.detail = "A powerful donor stayed close. So did the risk that someone would talk."
        case .acceptBribe:
            politics.scandalHeat += 20; politics.ethics -= 14; politics.approval -= 3
            result.deltas.cash += 25_000
            if politics.scandalHeat >= 75 { result.politicalFindingSeverity = 1 }
            result.headline = "You Took The Envelope"
            result.detail = "The money is yours. The decision leaves a trail and another person who can expose you."
        case .recuseFamily:
            politics.approval += 4; politics.ethics += 4; politics.scandalHeat = max(0, politics.scandalHeat - 3)
            result.headline = "You Kept Family At Arm’s Length"
            result.detail = "You stepped aside from the decision and let the contract face open scrutiny."
        case .appointRelative:
            politics.approval -= 3; politics.scandalHeat += 10; politics.ethics -= 5
            result.deltas.love += 4
            result.headline = "You Put Family On The Payroll"
            result.detail = "Your relative gained a foothold. Critics called the appointment what it looked like."
        case .funnelFamilyContract:
            politics.approval -= 5; politics.scandalHeat += 18; politics.ethics -= 10; politics.donorBase += 3
            result.deltas.cash += 18_000
            result.deltas.love += 5
            if politics.scandalHeat >= 75 { result.politicalFindingSeverity = 1 }
            result.headline = "You Routed A Contract To Family"
            result.detail = "The family business profited. The paper trail could reach all of you."
        case .grassrootsCampaign:
            politics.campaignFund = max(0, politics.campaignFund - min(politics.campaignFund, politics.office.campaignCost / 2))
            politics.voterBase += 7; politics.approval += 3
            result = resolveElection(&politics, state: &state, campaignBonus: 10)
        case .mediaCampaign:
            politics.campaignFund = max(0, politics.campaignFund - min(politics.campaignFund, politics.office.campaignCost))
            politics.charisma += 5; politics.approval += 1
            result = resolveElection(&politics, state: &state, campaignBonus: 8)
        case .patronCampaign:
            politics.campaignFund = max(0, politics.campaignFund - min(politics.campaignFund, politics.office.campaignCost * 2))
            politics.donorBase += 5; politics.scandalHeat += 3
            result = resolveElection(&politics, state: &state, campaignBonus: min(18, 8 + politics.donorBase / 10))
        }
        if politics.scandalHeat >= 75, result.politicalFindingSeverity == nil {
            switch effect {
            case .donorContract, .protectDonor, .appointRelative:
                result.politicalFindingSeverity = 1
            default:
                break
            }
        }
        politics.clamp()
        state.career.politics = politics
        state.career.burnout = max(state.career.burnout, politics.burnout)
        result.deltas.rep += (politics.approval - 50) / 20
        return result
    }

    private static func resolveElection(_ politics: inout PoliticsState, state: inout LifeState, campaignBonus: Int) -> DomainActionResolution {
        let chance = min(90, max(20, 18 + politics.approval * 35 / 100 + politics.voterBase / 8 + politics.charisma / 10
            + state.stats.rep / 12 + min(10, politics.campaignFund / 10_000) + campaignBonus
            - politics.scandalHeat * 30 / 100 - politics.burnout / 10))
        let roll = state.randomStreams.career.next(in: 1...100)
        if roll <= chance {
            politics.electionsWon += 1
            politics.approval = min(100, politics.approval + 5)
            if politics.term == 1 {
                politics.term = 2
                politics.yearsInTerm = 0
                return DomainActionResolution(headline: "You Won A Second Term", detail: "Your record carried you back into office. The second term brings less room for excuses.")
            }
            if let nextOffice = politics.office.next {
                politics.office = nextOffice
                politics.term = 1
                politics.yearsInTerm = 0
                politics.campaignFund = min(150_000, politics.campaignFund + 10_000)
                return DomainActionResolution(headline: "You Won The Next Office", detail: "You moved up to \(nextOffice.title). The stakes and campaign costs both grew.")
            }
            politics.active = false
            return DomainActionResolution(headline: "Your Governorship Ended", detail: "You completed two terms as governor. Your approval, donor network, and record remain for a future national campaign.")
        }
        politics.active = false
        state.career.security = 15
        state.career.burnout += 12
        return DomainActionResolution(headline: "The Voters Chose Someone Else", detail: "You lost the race. The office ended, but the money spent and pressure carried into the rest of your life.")
    }

    private static func contractEvent() -> LifeEvent {
        LifeEvent(id: "politics-contract", headline: "A Contract Tests Your Public Record", detail: "A donor expects your office to steer a public contract toward their company.", weight: { _ in 0 }, choices: [
            choice(.accept, "Open a fair bidding process", "Protect the public contract and take the political hit.", .publicInvestment),
            choice(.focus, "Reward the donor's support", "Gain campaign backing and risk a favoritism story.", .donorContract),
            choice(.decline, "Take the private payment", "Put $25,000 in your pocket and give investigators a trail.", .acceptBribe)
        ])
    }
    private static func misconductEvent() -> LifeEvent {
        LifeEvent(id: "politics-misconduct", headline: "A Colleague’s Misconduct Surfaces", detail: "A staffer brings you evidence that a political ally has been taking favors.", weight: { _ in 0 }, choices: [
            choice(.accept, "Disclose the evidence", "Protect the public record and risk losing an ally.", .discloseMisconduct),
            choice(.focus, "Let the donor walk", "Keep campaign money flowing and hope no one leaks the story.", .protectDonor),
            choice(.decline, "Look the other way", "Keep the alliance intact; the scandal may reach your office.", .protectDonor)
        ])
    }
    private static func familyEvent() -> LifeEvent {
        LifeEvent(id: "politics-family-contract", headline: "Family Asks For A Public Favor", detail: "A relative wants work from a contract your office helps oversee.", weight: { _ in 0 }, choices: [
            choice(.accept, "Recuse yourself and disclose it", "Protect the process while making the family conversation harder.", .recuseFamily),
            choice(.focus, "Find them a public role", "Help your relative, while inviting a nepotism story.", .appointRelative),
            choice(.decline, "Route them the contract", "Put $18,000 in family hands and risk an investigation.", .funnelFamilyContract)
        ])
    }
    private static func electionEvent(_ politics: PoliticsState) -> LifeEvent {
        LifeEvent(id: "politics-election-\(politics.office.rawValue)-\(politics.term)", headline: "Your Record Faces The Voters", detail: "The four-year term is over. Choose how to spend your remaining campaign support.", weight: { _ in 0 }, choices: [
            choice(.accept, "Organize neighborhood support", "Stretch funds through volunteers and local trust.", .grassrootsCampaign),
            choice(.focus, "Buy a broader media reach", "Spend heavily to make your record visible.", .mediaCampaign),
            choice(.decline, "Lean on major donors", "Trade access and influence for a stronger campaign.", .patronCampaign)
        ])
    }
    private static func choice(_ id: EventChoiceID, _ title: String, _ detail: String, _ effect: PoliticsChoiceEffect) -> EventChoice {
        EventChoice(id: id, title: title, detail: detail, effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: detail, politicsEffect: effect)
    }
}

private extension PoliticalOffice {
    var ordinal: Int {
        switch self {
        case .cityCouncil: 0
        case .mayor: 1
        case .governor: 2
        }
    }
}
