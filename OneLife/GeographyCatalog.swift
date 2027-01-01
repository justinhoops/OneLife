import Foundation

enum USJurisdiction: String {
    case az = "AZ"
    case ca = "CA"
    case co = "CO"
    case dc = "DC"
    case fl = "FL"
    case ga = "GA"
    case ia = "IA"
    case il = "IL"
    case la = "LA"
    case ma = "MA"
    case mi = "MI"
    case nc = "NC"
    case nv = "NV"
    case ny = "NY"
    case or = "OR"
    case pa = "PA"
    case tn = "TN"
    case tx = "TX"
    case wa = "WA"
    case wv = "WV"

    var title: String {
        switch self {
        case .az: "Arizona"
        case .ca: "California"
        case .co: "Colorado"
        case .dc: "District of Columbia"
        case .fl: "Florida"
        case .ga: "Georgia"
        case .ia: "Iowa"
        case .il: "Illinois"
        case .la: "Louisiana"
        case .ma: "Massachusetts"
        case .mi: "Michigan"
        case .nc: "North Carolina"
        case .nv: "Nevada"
        case .ny: "New York"
        case .or: "Oregon"
        case .pa: "Pennsylvania"
        case .tn: "Tennessee"
        case .tx: "Texas"
        case .wa: "Washington"
        case .wv: "West Virginia"
        }
    }
}

/// Stable save identifiers. Keep existing raw values even if display names change.
enum CityID: String, CaseIterable, Codable, Identifiable {
    case atlanta = "us.ga.atlanta"
    case austin = "us.tx.austin"
    case beckley = "us.wv.beckley"
    case boston = "us.ma.boston"
    case charlotte = "us.nc.charlotte"
    case chicago = "us.il.chicago"
    case dallas = "us.tx.dallas"
    case decorah = "us.ia.decorah"
    case denver = "us.co.denver"
    case detroit = "us.mi.detroit"
    case elko = "us.nv.elko"
    case fortWorth = "us.tx.fort-worth"
    case houston = "us.tx.houston"
    case lasVegas = "us.nv.las-vegas"
    case losAngeles = "us.ca.los-angeles"
    case marfa = "us.tx.marfa"
    case miami = "us.fl.miami"
    case nashville = "us.tn.nashville"
    case newOrleans = "us.la.new-orleans"
    case newYorkCity = "us.ny.new-york-city"
    case odessa = "us.tx.odessa"
    case orlando = "us.fl.orlando"
    case philadelphia = "us.pa.philadelphia"
    case phoenix = "us.az.phoenix"
    case pittsburgh = "us.pa.pittsburgh"
    case portland = "us.or.portland"
    case sanDiego = "us.ca.san-diego"
    case sanFrancisco = "us.ca.san-francisco"
    case seattle = "us.wa.seattle"
    case washington = "us.dc.washington"

    // Pre-G1 saves retain their original names, regions and economic profiles.
    case harborPoint, breakwater, mapleJunction, ironwood, mesaGrove, cedarFlats

    var id: String { rawValue }

    // Weights and economic conditions are authored gameplay values.
    var definition: CityDefinition {
        switch self {
        case .atlanta: .init("Atlanta", .ga, .metro, .standard, .resilient, .thin, 6, "Film, music and logistics")
        case .austin: .init("Austin", .tx, .metro, .expensive, .balanced, .thin, 5, "Technology, music and startups")
        case .beckley: .init("Beckley", .wv, .smallTown, .affordable, .volatile, .standard, 2, "Mining and healthcare")
        case .boston: .init("Boston", .ma, .metro, .expensive, .resilient, .strong, 6, "Education, medicine and research")
        case .charlotte: .init("Charlotte", .nc, .metro, .standard, .resilient, .standard, 5, "Banking and corporate services")
        case .chicago: .init("Chicago", .il, .metro, .standard, .resilient, .strong, 9, "Finance, logistics and manufacturing")
        case .dallas: .init("Dallas", .tx, .metro, .standard, .resilient, .thin, 8, "Corporate services, technology and finance")
        case .decorah: .init("Decorah", .ia, .smallTown, .affordable, .balanced, .standard, 2, "Agriculture and education")
        case .denver: .init("Denver", .co, .metro, .expensive, .balanced, .standard, 5, "Outdoor recreation and aerospace")
        case .detroit: .init("Detroit", .mi, .metro, .affordable, .volatile, .standard, 5, "Automotive and manufacturing")
        case .elko: .init("Elko", .nv, .smallTown, .affordable, .volatile, .thin, 2, "Mining and ranching")
        case .fortWorth: .init("Fort Worth", .tx, .metro, .standard, .balanced, .thin, 5, "Aviation, logistics and manufacturing")
        case .houston: .init("Houston", .tx, .metro, .standard, .balanced, .thin, 8, "Energy, engineering and healthcare")
        case .lasVegas: .init("Las Vegas", .nv, .metro, .standard, .volatile, .thin, 5, "Hospitality and entertainment")
        case .losAngeles: .init("Los Angeles", .ca, .metro, .expensive, .balanced, .strong, 10, "Acting, film and entertainment")
        case .marfa: .init("Marfa", .tx, .smallTown, .standard, .volatile, .thin, 2, "Art, ranching and tourism")
        case .miami: .init("Miami", .fl, .metro, .expensive, .volatile, .thin, 6, "Tourism, real estate and nightlife")
        case .nashville: .init("Nashville", .tn, .regionalCity, .standard, .balanced, .thin, 4, "Music and live entertainment")
        case .newOrleans: .init("New Orleans", .la, .regionalCity, .standard, .volatile, .standard, 4, "Music, hospitality and shipping")
        case .newYorkCity: .init("New York City", .ny, .metro, .expensive, .resilient, .strong, 12, "Finance, theater, fashion and media")
        case .odessa: .init("Odessa", .tx, .regionalCity, .affordable, .volatile, .thin, 3, "Oil, trades and industrial services")
        case .orlando: .init("Orlando", .fl, .regionalCity, .standard, .volatile, .thin, 4, "Tourism and hospitality")
        case .philadelphia: .init("Philadelphia", .pa, .metro, .standard, .balanced, .strong, 7, "Healthcare and education")
        case .phoenix: .init("Phoenix", .az, .metro, .standard, .balanced, .thin, 7, "Construction and real estate")
        case .pittsburgh: .init("Pittsburgh", .pa, .regionalCity, .affordable, .balanced, .standard, 4, "Healthcare, engineering and manufacturing")
        case .portland: .init("Portland", .or, .metro, .expensive, .balanced, .strong, 4, "Creative industries and small business")
        case .sanDiego: .init("San Diego", .ca, .metro, .expensive, .resilient, .strong, 6, "Defense and biotechnology")
        case .sanFrancisco: .init("San Francisco", .ca, .metro, .expensive, .volatile, .strong, 6, "Technology and startups")
        case .seattle: .init("Seattle", .wa, .metro, .expensive, .resilient, .strong, 6, "Technology and aerospace")
        case .washington: .init("Washington", .dc, .metro, .expensive, .resilient, .strong, 5, "Government, politics and law")
        case .harborPoint: .init("Harbor Point", nil, .metro, .expensive, .resilient, .strong, 0, "Coastal region")
        case .breakwater: .init("Breakwater", nil, .regionalCity, .standard, .volatile, .strong, 0, "Coastal region")
        case .mapleJunction: .init("Maple Junction", nil, .regionalCity, .standard, .balanced, .standard, 0, "Interior region")
        case .ironwood: .init("Ironwood", nil, .smallTown, .affordable, .volatile, .standard, 0, "Interior region")
        case .mesaGrove: .init("Mesa Grove", nil, .metro, .standard, .resilient, .thin, 0, "Southern belt")
        case .cedarFlats: .init("Cedar Flats", nil, .smallTown, .affordable, .balanced, .thin, 0, "Southern belt")
        }
    }

    var title: String { definition.name }
    var settlement: SettlementKind { definition.settlement }
    var profile: WorldProfile { definition.profile }
    var summary: String {
        let city = definition
        guard let state = city.jurisdiction else { return "\(city.name) · \(city.detail)" }
        return "\(city.name), \(state.rawValue)"
    }
    var tradeoffs: String {
        let p = profile
        return "\(p.costEnvironment.rawValue.capitalized) costs · \(p.laborStructure.rawValue) job market · \(p.safetyNet.rawValue) safety net"
    }
}

struct CityDefinition {
    let name: String
    let jurisdiction: USJurisdiction?
    let settlement: SettlementKind
    let profile: WorldProfile
    let weight: Int
    let detail: String

    init(_ name: String, _ jurisdiction: USJurisdiction?, _ settlement: SettlementKind,
         _ cost: WorldCostEnvironment, _ labor: WorldLaborStructure, _ safety: WorldSafetyNet,
         _ weight: Int, _ detail: String) {
        self.name = name
        self.jurisdiction = jurisdiction
        self.settlement = settlement
        profile = WorldProfile(costEnvironment: cost, laborStructure: labor, safetyNet: safety)
        self.weight = weight
        self.detail = detail
    }
}

enum GeographyCatalog {
    static let cities = CityID.allCases.filter { $0.definition.jurisdiction != nil }
    private static let totalWeight = cities.reduce(0) { $0 + $1.definition.weight }

    static func generated(runSeed: UInt64) -> CityID {
        var rng = SimulationRandomStreams.npcStream(runSeed: runSeed, identity: "birthplace")
        var roll = rng.next(in: 1...totalWeight)
        for city in cities {
            roll -= city.definition.weight
            if roll <= 0 { return city }
        }
        preconditionFailure("City weights must cover every roll")
    }

    static func matching(_ query: String) -> [CityID] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return cities }
        // A complete postal code takes precedence over partial city names.
        let state = USJurisdiction(rawValue: term.uppercased())
        return cities.filter { city in
            if let state { return city.definition.jurisdiction == state }
            return city.summary.localizedCaseInsensitiveContains(term)
                || city.definition.jurisdiction?.title.localizedCaseInsensitiveContains(term) == true
        }
    }
}

// MARK: - G2 regional economy

/// Fictional game policy. Marginal rate on income above the per-earner allowance.
extension USJurisdiction {
    var incomeTaxPercent: Int {
        switch self {
        case .tx, .fl, .nv, .tn, .wa: 0
        case .az, .pa: 3
        case .co, .ia, .la, .mi, .nc, .wv: 4
        case .ga, .il, .ma: 5
        case .ca, .dc, .ny, .or: 6
        }
    }
}

/// Percent of national base, with independent wage indices for local jobs.
/// Purchase prices already determine carrying costs, so rent never scales those costs.
struct RegionalEconomy: Codable, Equatable {
    let office: Int
    let trades: Int
    let services: Int
    let essentials: Int
    let rent: Int
    let homes: Int
    let incomeTaxPercent: Int

    var generalWage: Int { (office + trades + services + 1) / 3 }

    func wagePercent(for track: CareerTrack) -> Int {
        switch track {
        case .office: office
        case .trades: trades
        case .careService: services
        case .undecided: generalWage
        case .freelance: 100
        }
    }

    func incomeTax(on income: Int) -> Int {
        EconomyPolicy.rate(max(0, income - EconomyPolicy.incomeAllowance), incomeTaxPercent * 100)
    }
}

extension CityID {
    var economy: RegionalEconomy? {
        guard let jurisdiction = definition.jurisdiction else { return nil }
        func market(_ office: Int, _ trades: Int, _ services: Int,
                    _ essentials: Int, _ rent: Int, _ homes: Int) -> RegionalEconomy {
            RegionalEconomy(office: office, trades: trades, services: services, essentials: essentials,
                            rent: rent, homes: homes, incomeTaxPercent: jurisdiction.incomeTaxPercent)
        }
        //                         Office, trades, services, essentials, rent, home price
        return switch self {
        case .atlanta:       market(105, 102, 101, 101, 108, 106)
        case .austin:        market(115, 107, 105, 108, 123, 136)
        case .beckley:       market( 88,  96,  93,  92,  72,  66)
        case .boston:        market(124, 116, 126, 110, 152, 171)
        case .charlotte:     market(107,  99, 100,  99, 104, 105)
        case .chicago:       market(112, 114, 110, 105, 119, 117)
        case .dallas:        market(100, 104, 100, 100, 100, 100)
        case .decorah:       market( 92,  96,  98,  93,  77,  76)
        case .denver:        market(114, 110, 107, 109, 128, 140)
        case .detroit:       market( 98, 109,  99,  94,  82,  75)
        case .elko:          market( 94, 111,  96,  97,  86,  88)
        case .fortWorth:     market( 98, 106,  99,  98,  95,  94)
        case .houston:       market(105, 110, 106, 100,  98,  96)
        case .lasVegas:      market(101, 104, 106, 103, 111, 115)
        case .losAngeles:    market(125, 120, 122, 118, 165, 175)
        case .marfa:         market( 91,  99,  94, 100,  95, 101)
        case .miami:         market(110, 109, 109, 112, 144, 149)
        case .nashville:     market(103, 103, 104, 103, 110, 116)
        case .newOrleans:    market( 98, 101, 102, 101, 102,  98)
        case .newYorkCity:   market(139, 128, 131, 125, 190, 210)
        case .odessa:        market( 95, 117,  96,  95,  88,  83)
        case .orlando:       market(100, 103, 104, 103, 112, 109)
        case .philadelphia:  market(108, 108, 112, 103, 109, 103)
        case .phoenix:       market(101, 108, 100, 102, 109, 114)
        case .pittsburgh:    market( 99, 101, 104,  95,  86,  82)
        case .portland:      market(112, 111, 112, 109, 125, 134)
        case .sanDiego:      market(119, 117, 119, 115, 153, 167)
        case .sanFrancisco:  market(145, 131, 134, 128, 195, 225)
        case .seattle:       market(132, 122, 120, 115, 150, 170)
        case .washington:    market(127, 114, 116, 114, 146, 152)
        case .harborPoint, .breakwater, .mapleJunction, .ironwood, .mesaGrove, .cedarFlats: nil
        }
    }
}

// MARK: - G3 career opportunities

/// Ordered so a broad search has a stable local suggestion without another random draw.
struct RegionalJobMarket {
    let lead: CareerOccupation
    let related: [CareerOccupation]
    let special: SpecialCareerID?

    init(_ lead: CareerOccupation, _ related: [CareerOccupation], special: SpecialCareerID? = nil) {
        self.lead = lead
        self.related = related
        self.special = special
    }

    func preferredRole(for track: CareerTrack) -> CareerOccupation? {
        lead.track == track ? lead : related.first { $0.track == track }
    }

    func demand(for role: CareerOccupation) -> Demand? {
        if lead == role { return .high }
        return related.contains(role) ? .strong : nil
    }

    enum Demand {
        case high, strong
        // Replaces the general local adjustment while preserving economic cycles.
        var hiringPoints: Int { self == .high ? 14 : 8 }
        var layoffRelief: Int { self == .high ? 2 : 1 }
    }

    static let markets: [CityID: RegionalJobMarket] = [
        .atlanta: .init(.actor, [.designer, .officeAdministrator], special: .performance),
        .austin: .init(.developer, [.engineer, .designer], special: .entrepreneurship),
        .beckley: .init(.nurse, [.caregiver, .electrician, .mechanic]),
        .boston: .init(.nurse, [.teacher, .engineer, .caregiver]),
        .charlotte: .init(.accountant, [.officeAdministrator, .humanResourcesSpecialist]),
        .chicago: .init(.accountant, [.engineer, .officeAdministrator, .mechanic]),
        .dallas: .init(.officeAdministrator, [.accountant, .developer, .humanResourcesSpecialist]),
        .decorah: .init(.teacher, [.mechanic, .independentContractor]),
        .denver: .init(.engineer, [.mechanic, .salesRepresentative]),
        .detroit: .init(.mechanic, [.engineer, .electrician]),
        .elko: .init(.mechanic, [.electrician, .independentContractor]),
        .fortWorth: .init(.engineer, [.mechanic, .electrician, .officeAdministrator]),
        .houston: .init(.engineer, [.electrician, .plumber, .nurse]),
        .lasVegas: .init(.restaurantManager, [.actor, .salesRepresentative], special: .performance),
        .losAngeles: .init(.actor, [.designer, .independentContractor], special: .performance),
        .marfa: .init(.designer, [.independentContractor, .restaurantManager]),
        .miami: .init(.salesRepresentative, [.restaurantManager, .designer]),
        .nashville: .init(.independentContractor, [.designer, .actor], special: .performance),
        .newOrleans: .init(.restaurantManager, [.independentContractor, .mechanic], special: .performance),
        .newYorkCity: .init(.accountant, [.actor, .designer, .consultant], special: .performance),
        .odessa: .init(.electrician, [.mechanic, .constructionWorker, .engineer]),
        .orlando: .init(.restaurantManager, [.actor, .salesRepresentative]),
        .philadelphia: .init(.nurse, [.caregiver, .teacher]),
        .phoenix: .init(.constructionWorker, [.plumber, .electrician, .salesRepresentative]),
        .pittsburgh: .init(.engineer, [.nurse, .mechanic, .electrician]),
        .portland: .init(.designer, [.independentContractor, .consultant], special: .entrepreneurship),
        .sanDiego: .init(.engineer, [.developer, .nurse]),
        .sanFrancisco: .init(.developer, [.engineer, .designer, .consultant], special: .entrepreneurship),
        .seattle: .init(.developer, [.engineer, .mechanic]),
        .washington: .init(.officeAdministrator, [.consultant, .humanResourcesSpecialist])
    ]
}

extension CityID {
    var jobMarket: RegionalJobMarket? { RegionalJobMarket.markets[self] }
}

// MARK: - G4 relocation

struct RelocationQuote: Equatable {
    struct Budget: Equatable {
        let pay: Int
        let householdIncome: Int
        let monthlyRent: Int
        let annualPropertyCosts: Int
        let essentials: Int
        let stateTax: Int?
        let taxes: Int
        let annualNet: Int
        let hiringChance: Int

        init(_ state: LifeState, comparing role: CareerOccupation) {
            let world = WorldSystem.modifiers(for: state.world)
            let ledger = EconomyCalculator.forecast(state).detail
            pay = ledger.earnings + ledger.pension
            householdIncome = pay + ledger.partnerEarnings + ledger.support + ledger.rentalIncome
            monthlyRent = state.assets.primaryProperty == nil
                ? EconomyCalculator.annualRent(world: world, temporary: state.finance.economy.temporaryHousing) / 12 : 0
            annualPropertyCosts = state.assets.properties.reduce(0) { total, property in
                let flow = AssetSystem.propertyCashFlow(property, world: world)
                return total + flow.mortgagePayments + flow.operatingCosts
            }
            essentials = ledger.essentials
            stateTax = ledger.stateIncomeTax
            taxes = ledger.totalTaxes
            annualNet = ledger.expectedNet
            var applicant = state
            applicant.career.track = role.track
            applicant.career.occupation = role
            hiringChance = CareerSystem.jobSearchChance(state: applicant, world: world)
        }
    }

    let seed: UInt64
    let sequence: UInt64
    let age: Int
    let origin: CityID?
    let destination: CityID
    let role: CareerOccupation
    let current: Budget
    let proposed: Budget
    let transport: Int
    let setup: Int
    let additionalPeople: Int
    let cash: Int
    let formerHome: String?
    let returningHome: String?
    let friendsAffected: Int
    let rapportLoss: Int
    let workAdjustment: Int
    let blocker: String?

    var householdCost: Int { additionalPeople * RelocationSystem.perPerson }
    var cost: Int { transport + setup + householdCost }
    var remainingCash: Int { cash - cost }
    var firstYearDifference: Int { proposed.annualNet - current.annualNet - cost }
}

enum RelocationSystem {
    static let perPerson = 300

    static func restriction(in state: LifeState, to city: CityID) -> String? {
        if state.isGameOver { return "This life has ended." }
        if state.character.age < 18 { return "You can move independently at 18." }
        if state.pendingEvent != nil || state.finance.economy.conversionNotice { return "Finish the current decision first." }
        if state.recovery != nil { return "Finish recovery before moving." }
        if state.prison.isIncarcerated { return "You cannot move while incarcerated." }
        if state.legal.cases.contains(where: { $0.isOpen && ($0.travelRestricted || $0.pretrialStatus == .detained) }) {
            return "Resolve your travel restrictions first."
        }
        if state.world.lastMoveAge == state.character.age { return "You’ve already moved this year." }
        if let office = state.career.politics, office.active {
            switch office.office {
            case .cityCouncil, .mayor: return "Finish your local term before leaving the city."
            case .governor where state.world.residence?.definition.jurisdiction != city.definition.jurisdiction:
                return "Stay in your state while serving as governor."
            default: break
            }
        }
        return nil
    }
}
