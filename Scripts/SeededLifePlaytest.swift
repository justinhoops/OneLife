import Foundation

private final class PlaytestPersistence: LifePersisting, @unchecked Sendable {
    let automaticallyPersistsCommits = false
    func save(_ state: LifeState) -> Result<Void, Error> { .success(()) }
    func clear() {}
}

/// Exercises the production simulator from ordinary starts without injecting story fixtures.
@main
@MainActor
struct SeededLifePlaytest {
    struct ResultRow: Codable, Equatable {
        var seed: UInt64
        var policy: String
        var origin: String
        var ended: Bool
        var age: Int
        var blocked: String?
        var events: [String: Int]
        var eligibleYears: [String: Int]
        var conditions: [String: Int]
        var openings: [String: String]
        var followUps: [String]
        var connectedOpenings: [String: String]
        var connectedFollowUps: [String]
        var duplicateArcs: Bool
        var netWorth: Int
    }

    static let policies = ["balanced", "grind", "social", "survival", "landlord", "specialist", "family", "hybrid"]

    static func hybridAction(_ simulator: LifeSimulator, year: Int) -> ActionID? {
        let state = simulator.state
        guard state.character.age >= 18 else { return nil }
        let track: CareerTrack = state.runSeed.isMultiple(of: 2) ? .trades : .freelance
        let direction: ActionID = track == .trades ? .chooseTrades : .chooseFreelance
        let candidates: [ActionID] = [
            state.career.track != track ? direction : .developSkill,
            state.career.skill < 60 ? .developSkill : .workShift
        ]
        if state.career.track != track || state.career.skill < 60 {
            return candidates.first { simulator.availability(for: DomainActionRegistry.action(for: $0)) == .available }
        }
        if track == .freelance, let action = familyAction(simulator, year: year) { return action }
        return simulator.availability(for: DomainActionRegistry.action(for: .workShift)) == .available ? .workShift : nil
    }

    static func familyAction(_ simulator: LifeSimulator, year: Int) -> ActionID? {
        let state = simulator.state
        guard state.character.age >= 20 else { return nil }
        var candidates: [ActionID] = []
        if state.partner == nil { candidates.append(.goOnDate) }
        else if state.partner?.stage == .dating { candidates.append(.deepenCommitment) }
        else if state.family.children.isEmpty { candidates.append(.familyPlanning) }
        if state.family.dependentLoad > 0, year.isMultiple(of: 4) { candidates.append(.caregiving) }
        if state.career.level.isEmployed, state.career.performance < 70 {
            candidates.append(.developSkill)
        }
        return candidates.first { simulator.availability(for: DomainActionRegistry.action(for: $0)) == .available }
    }

    static func run(seed: UInt64, policy: String, origin: OriginPreset) -> ResultRow {
        let simulator = LifeSimulator(
            state: LifeState(name: "Playtest", seed: seed, origin: origin),
            store: PlaytestPersistence()
        )
        var events: [String: Int] = [:]
        var eligibleYears: [String: Int] = [:]
        var conditions: [String: Int] = [:]
        var blocked: String?
        var years = 0
        var operations = 0
        var actedThisYear = false

        while !simulator.state.isGameOver && years < 120 && operations < 1500 {
            operations += 1
            if let event = simulator.state.pendingEvent {
                let available = event.choices.filter {
                    simulator.choiceAvailability($0, eventID: event.id) == .available
                }
                guard !available.isEmpty else {
                    blocked = "No available choice for \(event.id)"
                    break
                }
                events[event.id, default: 0] += 1
                // Rotate authored choices across seeds. Other choices follow the
                // simulator's default first-available policy.
                let authored = available.first?.storyDecision != nil || available.first?.connectedStory != nil
                let index = authored ? Int(seed % UInt64(available.count)) : 0
                simulator.execute(available[index].id)
                if simulator.state.pendingEvent == event {
                    blocked = "Choice did not resolve \(event.id)"
                    break
                }
                continue
            }
            if let recovery = simulator.state.recovery {
                let action: ActionID = recovery.kind == .financial ? .workShift : .rest
                if simulator.availability(for: DomainActionRegistry.action(for: action)) == .available {
                    simulator.execute(action)
                }
                if simulator.state.recovery != nil {
                    let age = simulator.state.character.age
                    simulator.ageUp()
                    if simulator.state.character.age > age {
                        years += 1
                        actedThisYear = false
                    }
                    else if !simulator.state.isGameOver && simulator.state.pendingEvent == nil {
                        blocked = "Recovery could not advance"
                        break
                    }
                }
                continue
            }
            if !actedThisYear {
                let basePolicy = ["family", "hybrid"].contains(policy) ? "balanced" : policy
                let command = SimulationPolicySystem.preferredDomainCommand(
                    policy: basePolicy, completedYears: years, state: simulator.state
                )
                if policy == "hybrid", let action = hybridAction(simulator, year: years) {
                    simulator.execute(action)
                } else if policy == "family", let action = familyAction(simulator, year: years) {
                    simulator.execute(action)
                } else if let command {
                    _ = simulator.execute(.domain(command))
                } else if let action = SimulationPolicySystem.preferredAction(
                    policy: basePolicy, completedYears: years, state: simulator.state
                ), simulator.availability(for: DomainActionRegistry.action(for: action)) == .available {
                    simulator.execute(action)
                } else {
                    let domain: Domain
                    switch policy {
                    case "social": domain = .love
                    case "survival": domain = .health
                    case "grind": domain = simulator.state.flags.attendsSchool ? .school : .cash
                    default:
                        let cycle: [Domain] = simulator.state.flags.attendsSchool
                            ? [.school, .cash, .love, .play, .health]
                            : [.cash, .love, .play, .health, .cash]
                        domain = cycle[years % cycle.count]
                    }
                    if let action = simulator.availableActions(in: domain).first
                        ?? Domain.allCases.compactMap({ simulator.availableActions(in: $0).first }).first {
                        simulator.execute(action.id)
                    }
                }
            actedThisYear = true
            }
            if simulator.state.pendingEvent != nil { continue }
            let age = simulator.state.character.age
            simulator.ageUp()
            if simulator.state.character.age > age {
                years += 1
                actedThisYear = false
                let state = simulator.state
                if !state.isGameOver {
                    for arc in StoryArcID.allCases where StoryArcSystem.canOffer(arc, followUp: false, state: state) {
                        eligibleYears[arc.rawValue, default: 0] += 1
                    }
                    if state.career.level.isEmployed { conditions["employed", default: 0] += 1 }
                    if [.entry, .established].contains(state.career.level) { conditions["entryOrEstablished", default: 0] += 1 }
                    if state.career.performance >= 60 { conditions["performance60", default: 0] += 1 }
                    if state.family.caregivingLoad >= 30 { conditions["careLoad30", default: 0] += 1 }
                    if state.family.dependentLoad > 0 { conditions["dependents", default: 0] += 1 }
                    if state.partner != nil { conditions["partner", default: 0] += 1 }
                    if state.finance.totalDebt >= 10_000 { conditions["debt10000", default: 0] += 1 }
                    if state.finance.financialStress >= 35 { conditions["stress35", default: 0] += 1 }
                }
            }
            else if !simulator.state.isGameOver && simulator.state.pendingEvent == nil {
                blocked = "Year did not advance at age \(age)"
                break
            }
        }
        let state = simulator.state
        var openings: [String: String] = [:]
        for record in state.storyArcs {
            openings[record.arc.rawValue] = record.firstDecision.rawValue
        }
        return ResultRow(
            seed: seed, policy: policy, origin: origin.rawValue, ended: state.isGameOver,
            age: state.character.age, blocked: blocked, events: events, eligibleYears: eligibleYears, conditions: conditions, openings: openings,
            followUps: state.storyArcs.filter(\.followUpResolved).map { $0.arc.rawValue }.sorted(),
            connectedOpenings: Dictionary(uniqueKeysWithValues: state.connectedStories.map { ($0.arcID, $0.firstChoice.rawValue) }),
            connectedFollowUps: state.connectedStories.filter(\.followUpResolved).map(\.arcID).sorted(),
            duplicateArcs: Set(state.storyArcs.map(\.arc)).count != state.storyArcs.count || Set(state.connectedStories.map(\.arcID)).count != state.connectedStories.count,
            netWorth: state.netWorth
        )
    }

    static func main() throws {
        let count = max(1, Int(ProcessInfo.processInfo.environment["ONELIFE_PLAYTEST_SEEDS"] ?? "30") ?? 30)
        var rows: [ResultRow] = []
        for index in 0..<count {
            let seed = UInt64(710_000 + index)
            for policy in policies {
                rows.append(run(seed: seed, policy: policy, origin: OriginPreset.allCases[index % OriginPreset.allCases.count]))
            }
        }
        let replay = run(seed: rows[0].seed, policy: rows[0].policy, origin: OriginPreset.allCases[0]) == rows[0]
        let failures = rows.filter { !$0.ended || $0.blocked != nil || $0.duplicateArcs }
        var openings: [String: Int] = [:]
        var followUps: [String: Int] = [:]
        var choices: [String: Int] = [:]
        var connectedOpenings: [String: Int] = [:]
        var connectedFollowUps: [String: Int] = [:]
        var connectedChoices: [String: Int] = [:]
        var eventCounts: [String: Int] = [:]
        var repeatedWithinLife = 0
        var eligibleYears: [String: Int] = [:]
        var conditions: [String: Int] = [:]
        for row in rows {
            for (key, count) in row.eligibleYears { eligibleYears[key, default: 0] += count }
            for (key, count) in row.conditions { conditions[key, default: 0] += count }
            for (arc, choice) in row.openings {
                openings[arc, default: 0] += 1
                choices[choice, default: 0] += 1
            }
            for arc in row.followUps { followUps[arc, default: 0] += 1 }
            for (arc, choice) in row.connectedOpenings {
                connectedOpenings[arc, default: 0] += 1
                connectedChoices["\(arc):\(choice)", default: 0] += 1
            }
            for arc in row.connectedFollowUps { connectedFollowUps[arc, default: 0] += 1 }
            for (event, count) in row.events {
                eventCounts[event, default: 0] += count
                repeatedWithinLife += max(0, count - 1)
            }
        }
        let report: [String: Any] = [
            "schema": 1, "seedCount": count, "policies": policies, "lives": rows.count,
            "completed": rows.filter(\.ended).count, "replayMatched": replay,
            "failures": try JSONSerialization.jsonObject(with: JSONEncoder().encode(failures)),
            "openings": openings, "followUps": followUps, "openingChoices": choices,
            "connectedOpenings": connectedOpenings, "connectedFollowUps": connectedFollowUps, "connectedChoices": connectedChoices,
            "eligibleYears": eligibleYears, "conditions": conditions,
            "eventCounts": eventCounts, "repeatOccurrencesWithinLife": repeatedWithinLife,
            "rows": try JSONSerialization.jsonObject(with: JSONEncoder().encode(rows))
        ]
        let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
        FileHandle.standardOutput.write(data)
        FileHandle.standardOutput.write(Data("\n".utf8))
        if !failures.isEmpty || !replay { exit(1) }
    }
}
