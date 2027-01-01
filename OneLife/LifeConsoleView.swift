import SwiftUI

enum CareerDomainPill: String, CaseIterable, Identifiable {
    case normal, special, diamond

    var id: String { rawValue }

    var title: String {
        switch self {
        case .normal: "Normal"
        case .special: "Special"
        case .diamond: "Diamond"
        }
    }

    var symbol: String {
        switch self {
        case .normal: "briefcase.fill"
        case .special: "star.fill"
        case .diamond: "crown.fill"
        }
    }
}

enum AssetDomainPill: String, CaseIterable, Identifiable {
    case overview, vehicles, property, jewelry, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .vehicles: "Vehicles"
        case .property: "Property"
        case .jewelry: "Jewelry"
        case .other: "Other"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2.fill"
        case .vehicles: "car.fill"
        case .property: "house.fill"
        case .jewelry: "diamond.fill"
        case .other: "scope"
        }
    }

    var assetCategory: AssetCategory? {
        switch self {
        case .overview: nil
        case .vehicles: .cars
        case .property: .houses
        case .jewelry: .jewelry
        case .other: .guns
        }
    }
}

struct DomainPillTab: Identifiable, Equatable {
    var id: String
    var title: String
    var symbol: String
}

struct DomainPillEntry: Identifiable, Equatable {
    var id: String
    var title: String
    var detail: String
    var actionID: ActionID?
    var sectionTitle: String = "Work"
    var isAvailable: Bool = true
}

struct DomainPillPage: Equatable {
    var tabs: [DomainPillTab]
    var selectedID: String
    var entries: [DomainPillEntry]
    var emptyState: String?
}

struct DomainPillSession: Equatable {
    var career: CareerDomainPill = .normal
    var asset: AssetDomainPill = .overview

    mutating func reset() {
        career = .normal
        asset = .overview
    }
}

enum DomainPillCatalog {
    static let careerEmptyState = "Build capital or finish a special career to see more paths"
    static let specialEmptyState = "A proven record opens a special track."
    static let assetEmptyState = "Nothing owned in this category."

    static var careerTabs: [DomainPillTab] { CareerDomainPill.allCases.map { tab($0) } }
    static var assetTabs: [DomainPillTab] { AssetDomainPill.allCases.map { tab($0) } }

    static func careerPage(in state: LifeState, selected: CareerDomainPill) -> DomainPillPage {
        let entries: [DomainPillEntry]
        let empty: String?
        switch selected {
        case .normal:
            entries = normalEntries(in: state)
            empty = nil
        case .special:
            entries = specialEntries(in: state)
            empty = entries.isEmpty ? specialEmptyState : nil
        case .diamond:
            entries = diamondEntries(in: state)
            empty = entries.isEmpty ? careerEmptyState : nil
        }
        return DomainPillPage(tabs: careerTabs, selectedID: selected.rawValue, entries: entries, emptyState: empty)
    }

    static func assetPage(in state: LifeState, selected: AssetDomainPill) -> DomainPillPage {
        let entries: [DomainPillEntry]
        let empty: String?
        switch selected {
        case .overview:
            entries = [
                DomainPillEntry(id: "net-worth", title: "Net worth", detail: "$\(state.assets.totalValue)", actionID: nil),
                DomainPillEntry(id: "owned", title: "Owned", detail: "\(state.assets.ownedCount)", actionID: nil),
                DomainPillEntry(id: "cash", title: "Cash", detail: "$\(state.cash)", actionID: nil)
            ]
            empty = nil
        case .vehicles, .property, .jewelry, .other:
            entries = ownedEntries(in: state, pill: selected)
            empty = entries.isEmpty ? assetEmptyState : nil
        }
        return DomainPillPage(tabs: assetTabs, selectedID: selected.rawValue, entries: entries, emptyState: empty)
    }

    static func respond(to args: [String], session: inout DomainPillSession, state: LifeState) -> String {
        if args.first == "reset" {
            session.reset()
            return "PILL RESET careers=\(session.career.rawValue) assets=\(session.asset.rawValue)"
        }
        switch args.first ?? "careers" {
        case "careers", "work":
            if args.count > 1 {
                guard let pill = CareerDomainPill(rawValue: args[1]) else { return "Unknown pill" }
                session.career = pill
            }
            return render("careers", careerPage(in: state, selected: session.career))
        case "assets":
            if args.count > 1 {
                guard let pill = AssetDomainPill(rawValue: args[1]) else { return "Unknown pill" }
                session.asset = pill
            }
            return render("assets", assetPage(in: state, selected: session.asset))
        default:
            return "Unknown pill domain"
        }
    }

    private static func tab(_ pill: CareerDomainPill) -> DomainPillTab {
        DomainPillTab(id: pill.rawValue, title: pill.title, symbol: pill.symbol)
    }

    private static func tab(_ pill: AssetDomainPill) -> DomainPillTab {
        DomainPillTab(id: pill.rawValue, title: pill.title, symbol: pill.symbol)
    }

    private static func render(_ domain: String, _ page: DomainPillPage) -> String {
        let titles = page.tabs.map(\.title).joined(separator: ", ")
        if let empty = page.emptyState {
            return "PILL \(domain) \(page.selectedID) | \(titles) | empty: \(empty)"
        }
        let entries = page.entries.map { "\($0.title) [\($0.detail)]" }.joined(separator: ", ")
        return "PILL \(domain) \(page.selectedID) | \(titles) | \(entries)"
    }

    private static func normalEntries(in state: LifeState) -> [DomainPillEntry] {
        var entries = [
            DomainPillEntry(
                id: "post",
                title: state.career.occupation?.title ?? state.career.track.title,
                detail: state.career.rankTitle,
                actionID: nil,
                sectionTitle: "Current role"
            )
        ]
        let policy = WorldSystem.modifiers(for: state.world)
        let occupationActions = DomainActionRegistry.all.filter { $0.previewTags.contains("Occupation") }
        entries += occupationActions.map { action in
            let occupation = occupation(for: action.id)
            let reason: String? = {
                if state.career.careerClass != .normal { return "Requires a normal career" }
                if state.career.occupation != nil { return "Change careers to choose another job" }
                return action.requirements.unmetReason(in: state)
            }()
            var detail = reason ?? action.shortDescription
            if let occupation, let market = policy.hiringMarket, reason == nil {
                if state.career.level == .unemployed {
                    var candidate = state
                    candidate.career.occupation = occupation
                    let search = CareerSystem.jobSearch(state: candidate, world: policy)
                    let demand = search.demand == nil ? "" : " · In demand"
                    detail = "\(search.chance)% hiring chance\(demand) · \(action.shortDescription)"
                } else if market.jobs?.demand(for: occupation) != nil {
                    detail = "In demand · Lower layoff risk"
                }
            }
            return DomainPillEntry(
                id: action.id.rawValue,
                title: occupation?.title ?? action.name,
                detail: detail,
                actionID: action.id,
                sectionTitle: occupation?.track.title ?? "Other work",
                isAvailable: reason == nil
            )
        }
        let actions = DomainActionRegistry.all.filter { action in
            action.category == .career
                && !action.isContextualOnly
                && !action.previewTags.contains("Occupation")
                && !action.previewTags.contains { ["Special", "Diamond", "Police"].contains($0) }
                && action.requirements.isRelevant(in: state)
                && action.requirements.unmetReason(in: state) == nil
        }
        entries += actions.map { action in
            let detail = action.id == .jobSearch && policy.hiringMarket != nil
                ? CareerSystem.jobSearch(state: state, world: policy).summary
                : action.shortDescription
            return DomainPillEntry(id: action.id.rawValue, title: action.name, detail: detail, actionID: action.id, sectionTitle: "Work actions")
        }
        return entries
    }

    private static func occupation(for actionID: ActionID) -> CareerOccupation? {
        switch actionID {
        case .chooseOfficeAdministrator: .officeAdministrator
        case .chooseAccountant: .accountant
        case .chooseHumanResourcesSpecialist: .humanResourcesSpecialist
        case .chooseSalesRepresentative: .salesRepresentative
        case .chooseElectrician: .electrician
        case .choosePlumber: .plumber
        case .chooseMechanic: .mechanic
        case .chooseConstructionWorker: .constructionWorker
        case .chooseTeacher: .teacher
        case .chooseNurse: .nurse
        case .chooseCaregiver: .caregiver
        case .chooseRestaurantManager: .restaurantManager
        case .chooseDesigner: .designer
        case .chooseActor: .actor
        case .chooseEngineer: .engineer
        case .chooseDeveloper: .developer
        case .chooseConsultant: .consultant
        case .chooseIndependentContractor: .independentContractor
        default: nil
        }
    }

    private static func specialEntries(in state: LifeState) -> [DomainPillEntry] {
        var entries: [DomainPillEntry] = []
        if state.career.careerClass == .special {
            entries.append(DomainPillEntry(
                id: "special-current",
                title: state.career.specialCareerID?.title ?? "Special career",
                detail: "In progress",
                actionID: nil
            ))
        }
        for id in [ActionID.pursueSpecialCareer, .pursuePerformanceCareer, .pursuePoliticalCareer] {
            let action = DomainActionRegistry.action(for: id)
            let reason = action.requirements.unmetReason(in: state)
            let category = id == .pursuePerformanceCareer ? "Performance" : (id == .pursuePoliticalCareer ? "Politics" : "Special opportunities")
            entries.append(DomainPillEntry(
                id: action.id.rawValue,
                title: action.name,
                detail: reason ?? action.shortDescription,
                actionID: action.id,
                sectionTitle: category,
                isAvailable: reason == nil
            ))
        }
        if let venture = state.career.venture {
            entries.append(DomainPillEntry(id: "venture", title: "Light venture", detail: venture.stage.rawValue.capitalized, actionID: nil, sectionTitle: "Entrepreneurship"))
        }
        if let law = state.career.lawEnforcement {
            entries.append(DomainPillEntry(id: "police", title: "Law enforcement", detail: law.rank.title, actionID: nil, sectionTitle: "Public service"))
        } else if LawEnforcementSystem.canJoin(state) {
            entries.append(DomainPillEntry(id: "police", title: "Law enforcement", detail: "Open", actionID: nil, sectionTitle: "Public service"))
        }
        if state.character.age >= 14 || state.career.criminalPath != nil {
            let detail = state.career.criminalPath == nil ? "Open" : "In progress"
            entries.append(DomainPillEntry(id: "crime", title: "Crime", detail: detail, actionID: nil, sectionTitle: "Crime"))
        }
        return entries
    }

    private static func diamondEntries(in state: LifeState) -> [DomainPillEntry] {
        if state.career.careerClass == .diamond {
            let title = state.career.diamondSector?.title ?? "Institution"
            let detail = state.career.diamondAcquired
                ? "Acquired"
                : (state.career.diamondUndercapitalized ? "Undercapitalized" : "Funded")
            return [DomainPillEntry(id: "institution", title: title, detail: detail, actionID: nil, sectionTitle: "Current institution")]
        }
        var entries: [DomainPillEntry] = []
        if let sector = DiamondFounderSystem.preferredStart(in: state),
           let terms = DiamondFounderSystem.terms(for: sector, in: state, acquired: false) {
            entries.append(DomainPillEntry(id: "founder", title: "Founder", detail: startDetail(terms), actionID: .buildDiamondCareer, sectionTitle: "Build an institution"))
        }
        for sector in DiamondSector.allCases {
            guard let terms = DiamondFounderSystem.terms(for: sector, in: state, acquired: false) else { continue }
            let action: ActionID = switch sector {
            case .videoGames: .foundVideoGameHouse
            case .consumerElectronics: .foundElectronicsHouse
            case .carManufacturing: .foundCarMaker
            case .teamOwnership: .foundSportsTeam
            case .productionCompany: .foundProductionCompany
            }
            entries.append(DomainPillEntry(id: sector.rawValue, title: sector.title, detail: startDetail(terms), actionID: action, sectionTitle: diamondCategory(for: sector)))
        }
        if let sector = DiamondFounderSystem.preferredAcquisition(in: state),
           DiamondFounderSystem.terms(for: sector, in: state, acquired: true) != nil {
            entries.append(DomainPillEntry(
                id: "acquire",
                title: "Acquire \(sector.title)",
                detail: "The company already has a team.",
                actionID: .acquireDiamondCompany,
                sectionTitle: "Acquisitions"
            ))
        }
        return entries
    }

    private static func diamondCategory(for sector: DiamondSector) -> String {
        switch sector {
        case .videoGames, .consumerElectronics: "Technology"
        case .carManufacturing: "Manufacturing"
        case .teamOwnership: "Sports"
        case .productionCompany: "Entertainment"
        }
    }

    private static func startDetail(_ terms: DiamondFounderSystem.Terms) -> String {
        var detail = terms.reducedElectronicsEntry ? "Lower threshold · tech career" : (terms.undercapitalized ? "Undercapitalized" : "Funded")
        if terms.unprovenCapital { detail += " · Unproven capital" }
        return detail
    }

    private static func ownedEntries(in state: LifeState, pill: AssetDomainPill) -> [DomainPillEntry] {
        switch pill {
        case .overview:
            return []
        case .property:
            return state.assets.properties.map {
                DomainPillEntry(id: "property-\($0.id)", title: $0.name, detail: "Property", actionID: nil)
            }
        case .vehicles, .jewelry, .other:
            guard let category = pill.assetCategory else { return [] }
            return state.assets.movableAssets.filter { $0.category == category }.map {
                DomainPillEntry(id: "asset-\($0.id)", title: $0.displayName, detail: category.title, actionID: nil)
            }
        }
    }
}

struct DomainPillBar: View {
    let tabs: [DomainPillTab]
    @Binding var selection: String
    @Namespace private var selectionSpace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(tabs) { tab in
                    let selected = selection == tab.id
                    Button {
                        if reduceMotion {
                            selection = tab.id
                        } else {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                selection = tab.id
                            }
                        }
                    } label: {
                        Label(tab.title, systemImage: tab.symbol)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .foregroundStyle(selected ? Color.white : Color.secondary)
                            .background {
                                if selected {
                                    Capsule()
                                        .fill(.tint)
                                        .matchedGeometryEffect(id: "domain-pill", in: selectionSpace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.title)
                    .accessibilityIdentifier("Pill \(tab.title)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(4)
        }
        .background(GamePalette.surface, in: Capsule())
        .accessibilityIdentifier("Domain Pill Bar")
    }
}

/// Primary simulator harness: intentionally plain so actions and annual events are quick to exercise.
struct LifeConsoleView: View {
    @ObservedObject var simulator: LifeSimulator
    let onNew: (String, UInt64) -> Void
    let onLoad: () -> Void
    let onQuit: () -> Void
    @State private var selectedDomain: Domain = .school
    @State private var pillSession = DomainPillSession()
    @State private var command = ""
    @State private var transcript: [String] = []

    var body: some View {
        NavigationStack {
            List {
                Section("\(simulator.state.character.displayName), age \(simulator.state.character.age)") {
                    Text("School \(simulator.state.stats.school) · Cash $\(simulator.state.cash) · Looks \(simulator.state.stats.looks)")
                    Text("Love \(simulator.state.stats.love) · Play \(simulator.state.stats.play) · Health \(simulator.state.stats.health) · \(simulator.state.job.tier.rawValue.capitalized)")
                    Text("Identity \(simulator.state.personality.identitySignature.title) · \(simulator.state.personality.salientFlags.map(\.title).joined(separator: ", "))")
                        .font(.caption).foregroundStyle(.secondary)
                    if let partner = simulator.state.partner {
                        Text("Partner \(partner.name) · Bond \(partner.bond) · Resentment \(partner.resentment) · \(partner.ruptureStage.rawValue)")
                        Text("Flags \(partner.flags.map(\.rawValue).joined(separator: ", "))").font(.caption).foregroundStyle(.secondary)
                    }
                    let influence = simulator.state.influenceLedger.current
                    Text("Influence W\(influence.work) F\(influence.family) R\(influence.risk) S\(influence.stability)").font(.caption.monospaced()).foregroundStyle(.secondary)
                }
                if !transcript.isEmpty { Section("Console") { ForEach(transcript.suffix(8), id: \.self) { Text($0).font(.caption.monospaced()) } } }
                Section("Actions") {
                    Picker("Domain", selection: $selectedDomain) {
                        ForEach(Domain.allCases) { Text($0.title).tag($0) }
                    }.pickerStyle(.segmented)
                    ForEach(DomainActionRegistry.actions(in: selectedDomain)) { action in
                        Button {
                            simulator.execute(action.id)
                        } label: {
                            VStack(alignment: .leading) {
                                Text(action.name)
                                Text(action.shortDescription).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .disabled(simulator.availability(for: action) != .available || simulator.state.pendingEvent != nil)
                    }
                }
                if let outcome = simulator.lastOutcome {
                    Section(outcome.headline) {
                        Text(outcome.narrative)
                        if !outcome.deltas.isEmpty { CommittedImpactIcons(deltas: outcome.deltas.semanticLines) }
                    }
                }
                Section("Recent history") {
                    ForEach(simulator.state.history.prefix(8)) { entry in
                        VStack(alignment: .leading) {
                            Text("Age \(entry.age): \(entry.headline)")
                            Text(entry.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Life Console")
            .safeAreaInset(edge: .bottom) {
                VStack { HStack { TextField("help · actions · do study · age", text: $command).textFieldStyle(.roundedBorder).onSubmit(runCommand); Button("Run") { runCommand() } }; Button("AGE UP") { simulator.ageUp(); transcript.append("AGE \(simulator.state.character.age) · seed \(simulator.state.runSeed)") }.buttonStyle(.borderedProminent).disabled(simulator.state.pendingEvent != nil).padding(.top, 4) }.padding()
            }
            .accessibilityElement(children: .contain)
            .allowsHitTesting(simulator.state.pendingEvent == nil)
            .accessibilityHidden(simulator.state.pendingEvent != nil)
            .overlay {
                if let event = simulator.state.pendingEvent {
                    DecisionMomentView(event: event, availability: { simulator.choiceAvailability($0, eventID: event.id) }) {
                        simulator.execute($0)
                    }
                }
            }
        }
    }

    private func runCommand() {
        let parts = command.lowercased().split(separator: " ").map(String.init); defer { command = "" }
        guard let head = parts.first else { return }
        switch head {
        case "age": simulator.ageUp(); transcript.append("AGE \(simulator.state.character.age)")
        case "actions": transcript.append(simulator.availableActions(in: selectedDomain).map(\.id.rawValue).joined(separator: ", "))
        case "help": transcript.append(parts.count > 1 ? "Requirements are shown for unavailable actions." : "age | actions | do <action> | pill [careers|assets] [id] | pill reset | partner | branches [action|domain] | simulate <years> [policy]")
        case "pill": transcript.append(DomainPillCatalog.respond(to: Array(parts.dropFirst()), session: &pillSession, state: simulator.state))
        case "status": transcript.append(simulator.statusLine())
        case "history": transcript.append(simulator.state.history.prefix(parts.count > 1 ? Int(parts[1]) ?? 4 : 4).map { "\($0.age): \($0.headline)" }.joined(separator: " | "))
        case "domain": if parts.count > 1, let domain = Domain(rawValue: parts[1]) { selectedDomain = domain; transcript.append("DOMAIN \(domain.rawValue)") } else { transcript.append("Unknown domain") }
        case "simulate": let years = parts.count > 1 ? Int(parts[1]) ?? 1 : 1; let policy = parts.count > 2 ? parts[2] : "balanced"; transcript.append(simulator.simulate(years: years, policy: policy))
        case "personality":
            let profile = simulator.state.personality
            transcript.append("\(profile.identitySignature.title) | core: \(profile.definingTrait.title) | current: \(profile.salientFlags.map(\.title).joined(separator: ",")) | D\(profile.current.drive) E\(profile.current.empathy) S\(profile.current.sociability) R\(profile.current.riskTolerance) A\(profile.current.adaptability)")
        case "partner":
            guard let partner = simulator.state.partner else { transcript.append("No partner"); return }
            let usage = partner.personalityActionUsage.map { "\($0.key)@\($0.value)" }.sorted().joined(separator: ", ")
            transcript.append("\(partner.name) | \(partner.personality.identitySignature.title) | current: \(partner.personality.salientFlags.map(\.title).joined(separator: ",")) | bond \(partner.bond) resentment \(partner.resentment) | used: \(usage.isEmpty ? "none" : usage)")
        case "npcs":
            let summary = simulator.state.npcs.all.map { "\($0.role.rawValue): \($0.name) [\($0.importance.rawValue)] rapport \($0.rapport)" }.joined(separator: " | ")
            transcript.append(summary.isEmpty ? "No contextual NPCs" : summary)
        case "npc":
            guard parts.count > 1, let role = NPCRole(rawValue: parts[1]), let npc = simulator.state.npcs[role] else { transcript.append("Unknown or inactive NPC"); return }
            let used = npc.personalityActionUsage.map { "\($0.key)@\($0.value)" }.sorted().joined(separator: ",")
            transcript.append("\(npc.name) | \(npc.role.rawValue) / \(npc.importance.rawValue) | \(npc.personality.identitySignature.title): \(npc.personality.salientFlags.map(\.title).joined(separator: ",")) | rapport \(npc.rapport) | stance \(npc.learnedStance?.rawValue ?? "none") | used: \(used.isEmpty ? "none" : used)")
        case "branches":
            let target = parts.dropFirst().first
            let actions: [DomainAction]
            if let target, let id = ActionID(rawValue: target) { actions = [DomainActionRegistry.action(for: id)] }
            else if let target, let domain = Domain(rawValue: target) { actions = DomainActionRegistry.actions(in: domain) }
            else { actions = DomainActionRegistry.all }
            let partner = simulator.state.partner
            let output = actions.compactMap { action -> String? in
                let labels = action.personalityBranches.map { branch in
                    let match = partner.map(branch.matches) ?? false
                    return "\(branch.id)\(match ? "*" : "")"
                } + action.npcPersonalityBranches.map { branch in
                    let match = simulator.state.npcs[branch.role].map(branch.matches) ?? false
                    return "\(branch.id)\(match ? "*" : "")"
                } + UnifiedReactionRegistry.rules.filter {
                    $0.matches(action: action.id, signals: SimulationSignalSnapshot(state: simulator.state))
                }.map { "\($0.id)*" }
                return labels.isEmpty ? nil : "\(action.id.rawValue): \(labels.joined(separator: ","))"
            }.joined(separator: " | ")
            transcript.append(output.isEmpty ? "No personality branches" : output)
        case "save": transcript.append(LifePersistence().saveNow(simulator.state))
        case "load": onLoad(); transcript.append("Loaded saved life.")
        case "quit": onQuit()
        case "new": let name = parts.count > 1 ? parts[1] : "Player"; let seed = parts.count > 2 ? UInt64(parts[2]) ?? 1 : UInt64.random(in: 1...UInt64.max); onNew(name, seed); transcript.append("New life: \(name), seed \(seed)")
        case "choose": if parts.count > 1, let id = EventChoiceID(rawValue: parts[1]) { simulator.execute(id); transcript.append("CHOOSE \(id.rawValue)") } else { transcript.append("Unknown choice") }
        case "do": if parts.count > 1, let id = ActionID(rawValue: parts[1]) { simulator.execute(id); transcript.append("DO \(id.rawValue)") } else { transcript.append("Unknown action") }
        default: transcript.append("Unknown command: \(head)")
        }
    }
}
