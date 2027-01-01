import Foundation

/// Runs against production systems. Fixtures establish prerequisites; they do not
/// prove that the player can reach those prerequisites from a fresh life.
private final class AuditPersistence: LifePersisting, @unchecked Sendable {
    let automaticallyPersistsCommits = false
    func save(_ state: LifeState) -> Result<Void, Error> { .success(()) }
    func clear() {}
}

@main
@MainActor
struct FeatureIntegrationAudit {
    static var passed = 0
    static var failed = 0

    static func differingPaths(_ lhs: Any, _ rhs: Any, path: String = "state") -> [String] {
        if let a = lhs as? [String: Any], let b = rhs as? [String: Any] {
            return Set(a.keys).union(b.keys).sorted().flatMap { key -> [String] in
                guard let x = a[key], let y = b[key] else { return ["\(path).\(key)"] }
                return differingPaths(x, y, path: "\(path).\(key)")
            }
        }
        if let a = lhs as? [Any], let b = rhs as? [Any], a.count == b.count {
            return a.indices.flatMap { differingPaths(a[$0], b[$0], path: "\(path)[\($0)]") }
        }
        if let a = lhs as? NSObject, a.isEqual(rhs) { return [] }
        return ["\(path)"]
    }

    static func check(_ name: String, _ body: () -> Bool) {
        let success = body()
        if success { passed += 1 } else { failed += 1 }
        print("\(success ? "PASS" : "FAIL") \(name)")
    }

    static func main() {
        for cash in [24_999, 25_000, 30_000, 39_999, 40_000, 50_000] {
            check("politics entry cash=\(cash)") {
                var state = LifeState(name: "Civic", seed: 89_001, startingAge: 36)
                state.career.track = .office
                state.career.occupation = .officeAdministrator
                state.career.level = .established
                state.career.performance = 78
                state.career.skill = 68
                state.career.credentialProgress = 40
                state.career.workplace.employer = .government
                state.stats.rep = 68
                state.cash = cash
                let simulator = LifeSimulator(state: state, store: AuditPersistence())
                let available = simulator.availability(for: .registered(.pursuePoliticalCareer))
                let outcome = simulator.execute(.pursuePoliticalCareer)
                if cash < PoliticsSystem.entryCapital {
                    return available != .available && outcome == nil && simulator.state.cash == cash
                }
                return available == .available && outcome != nil
                    && simulator.state.career.politics?.office == .cityCouncil
                    && simulator.state.cash == cash - 15_000
            }
        }

        for (id, track) in [(ActionID.chooseOffice, CareerTrack.office),
                            (.chooseTrades, .trades), (.chooseCareService, .careService),
                            (.chooseFreelance, .freelance)] {
            check("career direction \(id.rawValue)") {
                let simulator = LifeSimulator(state: LifeState(name: "Career", seed: 7_000), store: AuditPersistence())
                let outcome = simulator.execute(id)
                return outcome != nil && simulator.state.career.track == track
            }
        }

        check("school commitment updates education") {
            let state = LifeState(name: "School", seed: 7_001, startingAge: 14)
            let simulator = LifeSimulator(state: state, store: AuditPersistence())
            let outcome = simulator.execute(.focusGrades)
            return outcome != nil && simulator.state.education != state.education
        }

        check("police typed entry changes career state") {
            let simulator = LifeSimulator(state: LifeState(name: "Police", seed: 7_002, startingAge: 24), store: AuditPersistence())
            let available = simulator.availability(for: .domain(.lawEnforcement(.join)))
            let outcome = simulator.execute(.domain(.lawEnforcement(.join)))
            return available == .available && outcome != nil && simulator.state.career.lawEnforcement != nil
        }

        check("school sport choice activates athletics") {
            let simulator = LifeSimulator(state: LifeState(name: "Athlete", seed: 140, startingAge: 14), store: AuditPersistence())
            guard simulator.execute(.chooseSchoolSport) != nil,
                  simulator.state.pendingEvent != nil else { return false }
            simulator.execute(.accept)
            return simulator.state.athlete.isActive && simulator.state.athlete.sport == .football
        }

        check("sick day consumes leave") {
            var state = LifeState(name: "Leave", seed: 8_102)
            state.career.level = .entry
            state.career.workload = 45
            state.career.paidLeaveDays = 1
            let simulator = LifeSimulator(state: state, store: AuditPersistence())
            return simulator.execute(.takeSickDay) != nil && simulator.state.career.paidLeaveDays == 0
                && simulator.state.career.workload < 45
        }

        check("home purchase charges and creates equity") {
            var state = LifeState(name: "Household", seed: 7_100, startingAge: 30)
            state.cash = 90_000
            state.career.track = .trades
            state.career.level = .established
            let simulator = LifeSimulator(state: state, store: AuditPersistence())
            return simulator.execute(.buyHome) != nil && simulator.state.cash == 60_000
                && simulator.state.assets.propertyEquity == 30_000
        }

        check("childfree choice updates family intention") {
            var state = LifeState(name: "Family", seed: 7_201)
            state.cash = 100_000
            state.flags.hasPartner = true
            state.partner = PartnerState(name: "Morgan", startedAge: state.character.age,
                                         compatibility: 60, bond: 75, committed: true)
            state.family.intention = .openToChildren
            let simulator = LifeSimulator(state: state, store: AuditPersistence())
            return simulator.execute(.chooseChildfree) != nil && simulator.state.family.intention == .childfree
                && simulator.state.family.children.isEmpty
        }

        check("venture offer records enterprise income") {
            var state = LifeState(name: "Venture", seed: 994, startingAge: 30)
            var venture = VentureState(seed: 994)
            venture.companyCash = 30_000
            venture.pendingOffer = VentureOffer(id: "offer", headline: "A buyer called", amount: 70_000, expiresAtAge: 31)
            state.career.venture = venture
            let simulator = LifeSimulator(state: state, store: AuditPersistence())
            return simulator.execute(.domain(.venture(.acceptOffer))) != nil
                && simulator.state.aggregates.lifetimeIncomeBySource[.enterprise] == 100_000
        }

        check("annual tick advances and survives disk round trip") {
            let simulator = LifeSimulator(state: LifeState(name: "Year", seed: 7_003, startingAge: 24), store: AuditPersistence())
            let age = simulator.state.character.age
            simulator.ageUp()
            let snapshot = simulator.state
            guard snapshot.character.age == age + 1 else { return false }
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            do { try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true) }
            catch { return false }
            let store = LifePersistence(saveURL: directory.appendingPathComponent("audit.json"))
            guard case .success = store.save(snapshot), case .loaded(let loaded) = store.load() else { return false }
            if loaded != snapshot,
               let a = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(snapshot)),
               let b = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(loaded)) {
                print("ROUND_TRIP_DIFF \(differingPaths(a, b).prefix(20).joined(separator: ", "))")
            }
            return loaded == snapshot
        }
        check("Activities catalog is populated, chapter relevant and read-only") {
            let child = LifeState(name: "School activities", seed: 401, startingAge: 14)
            let adult = LifeState(name: "Adult activities", seed: 402, startingAge: 26)
            let childPages = ActivityCatalog.pages(in: child)
            let adultPages = ActivityCatalog.pages(in: adult)
            let adultIDs = adultPages.flatMap(\.routes).map(\.id)
            return childPages.contains { $0.category == .wellness && $0.routes.contains(.registered(.chooseSchoolSport)) }
                && !childPages.contains { $0.category == .income }
                && childPages.contains { $0.category == .creative && $0.routes.contains(.registered(.drawAndPaint)) }
                && adultPages.contains { $0.category == .income }
                && adultPages.contains { $0.category == .crime && $0.routes == [.criminalDetail] }
                && adultPages.allSatisfy { !$0.routes.isEmpty }
                && Set(adultIDs).count == adultIDs.count
                && adultPages == ActivityCatalog.pages(in: adult)
        }

        check("Activities reuses canonical actions, outcomes and cadence") {
            let state = LifeState(name: "Same route", seed: 803, startingAge: 26)
            let canonical = LifeSimulator(state: state, store: AuditPersistence())
            let hub = LifeSimulator(state: state, store: AuditPersistence())
            guard let route = ActivityCatalog.pages(in: state).first(where: { $0.category == .leisure })?
                .routes.first(where: { $0 == .registered(.pursueHobby) }),
                let request = route.request() else { return false }
            var uses = 0
            while hub.availability(for: request) == .available && uses < 5 {
                uses += 1
                guard canonical.execute(.pursueHobby) != nil,
                      hub.execute(request) != nil,
                      canonical.state == hub.state, canonical.lastOutcome == hub.lastOutcome else { return false }
            }
            let frozen = hub.state
            return (1...4).contains(uses) && hub.execute(.pursueHobby) == nil && hub.execute(request) == nil
                && hub.state == frozen
        }

        check("Athlete practice persists across school and activity routes") {
            var initial = LifeState(name: "Practice routes", seed: 140, startingAge: 15)
            AthleteSystem.apply(.chooseSport(.basketball), state: &initial)
            initial.athlete.naturalPotential = 85
            initial.athlete.skill = 40
            initial.athlete.injuryRisk = 10
            initial.health.physicalWellbeing = 80
            initial.health.mentalWellbeing = 80
            initial.syncHealthCompatibility()
            let canonical = LifeSimulator(state: initial, store: AuditPersistence())
            let hub = LifeSimulator(state: initial, store: AuditPersistence())
            guard let wellness = ActivityCatalog.pages(in: initial).first(where: { $0.category == .wellness }),
                  let learning = ActivityCatalog.pages(in: initial).first(where: { $0.category == .learning }),
                  wellness.routes.contains(.registered(.extraPractice)), learning.routes.contains(.registered(.filmStudy)) else { return false }
            let actions: [ActionID] = [.extraPractice, .filmStudy, .strengthWork, .filmStudy]
            var used = 0
            for id in actions {
                let request = ActivityRoute.registered(id).request()!
                if hub.availability(for: request) != .available { break }
                guard canonical.execute(id) != nil, hub.execute(request) != nil,
                      canonical.state == hub.state, canonical.lastOutcome == hub.lastOutcome else { return false }
                used += 1
            }
            guard let window = hub.state.athlete.practiceWindow, used == window.capacity,
                  (1...4).contains(used), window.earnedSkill > 0,
                  window.earnedSkill <= AthleteSystem.skillBudget,
                  hub.state.athlete.skill == initial.athlete.skill + window.earnedSkill,
                  hub.state.career == initial.career else { return false }
            let frozen = hub.state
            for id in AthleteSystem.practiceActions {
                guard hub.execute(id) == nil else { return false }
            }
            guard hub.state == frozen,
                  let bytes = try? JSONEncoder().encode(frozen),
                  let restored = try? JSONDecoder().decode(LifeState.self, from: bytes),
                  restored == frozen else { return false }
            return true
        }

        check("Athlete readiness, mastery and shared practice balance") {
            var sizes = Set<Int>()
            var ordinary = 0
            var repeatGain = 0
            var repeatTaps = 0
            var riskier = 0
            var safe = 0
            for seed in 1...64 {
                var start = LifeState(name: "Training", seed: UInt64(seed), startingAge: 15)
                AthleteSystem.apply(.chooseSport(.basketball), state: &start)
                start.athlete.naturalPotential = 90
                start.athlete.skill = 40
                start.athlete.practiceConsistency = 50
                start.athlete.injuryRisk = 10
                start.health.physicalWellbeing = 75
                start.health.mentalWellbeing = 75
                start.syncHealthCompatibility()
                var low = start
                low.athlete.skill = 20
                low.athlete.practiceConsistency = 15
                low.athlete.injuryRisk = 40
                low.health.physicalWellbeing = 40
                low.syncHealthCompatibility()
                var high = start
                high.athlete.skill = 80
                high.athlete.practiceConsistency = 90
                high.health.physicalWellbeing = 95
                high.syncHealthCompatibility()
                AthleteSystem.preparePractice(state: &low)
                AthleteSystem.preparePractice(state: &high)
                guard let a = low.athlete.practiceWindow?.capacity,
                      let b = high.athlete.practiceWindow?.capacity, a <= b else { return false }
                sizes.formUnion([a, b])
                var once = start
                var maxed = start
                var film = start
                var near = start
                near.athlete.skill = 88
                @MainActor func train(_ id: ActionID, state: inout LifeState) -> Bool {
                    if case .completed = InstantActionCoordinator.resolve(action: DomainActionRegistry.action(for: id), state: &state) { return true }
                    return false
                }
                guard train(.extraPractice, state: &once), train(.extraPractice, state: &near),
                      near.athlete.skill <= 90,
                      near.athlete.skill - 88 <= once.athlete.skill - 40 else { return false }
                ordinary += once.athlete.skill - 40
                for _ in 0..<4 where AthleteSystem.practiceStatus(in: maxed) != .enough {
                    guard train(.extraPractice, state: &maxed) else { return false }
                    repeatTaps += 1
                }
                for _ in 0..<4 where AthleteSystem.practiceStatus(in: film) != .enough {
                    guard train(.filmStudy, state: &film) else { return false }
                }
                guard maxed.athlete.skill - 40 <= 10, film.athlete.skill - 40 <= 10,
                      film.stats.school - start.stats.school <= 4,
                      maxed.stats.health < start.stats.health, film.stats.health == start.stats.health else { return false }
                repeatGain += maxed.athlete.skill - 40
                riskier += maxed.athlete.injuryRisk
                safe += film.athlete.injuryRisk
            }
            print("  Athlete capacity \(sizes.sorted()), one practice gain \(Double(ordinary)/64), max gain \(Double(repeatGain)/64), max taps \(Double(repeatTaps)/64), physical/film risk \(Double(riskier)/64)/\(Double(safe)/64)")
            return sizes == Set(1...4) && ordinary * 2 >= repeatGain && riskier > safe
        }

        check("Athlete cohort reaches graduation through normal school actions") {
            var totalSkill = [0, 0, 0]
            var totalTaps = [0, 0, 0]
            var injuries = [0, 0, 0]
            var graduated = [0, 0, 0]
            for seed in 1...24 {
                for strategy in 0..<3 {
                    let simulator = LifeSimulator(state: LifeState(name: "School cohort", seed: UInt64(seed), startingAge: 14), store: AuditPersistence())
                    guard simulator.execute(.chooseSchoolSport) != nil, let pick = simulator.state.pendingEvent?.choices.first else { return false }
                    simulator.execute(pick.id)
                    let initialSkill = simulator.state.athlete.skill
                    var priorAge = 0
                    for _ in 0..<60 where simulator.state.character.age < 18 && !simulator.state.isGameOver {
                        if let event = simulator.state.pendingEvent {
                            guard let choice = event.choices.first(where: { simulator.choiceAvailability($0, eventID: event.id) == .available }) else { return false }
                            simulator.execute(choice.id)
                            continue
                        }
                        if simulator.state.recovery != nil {
                            if simulator.availability(for: .registered(.rest)) == .available { _ = simulator.execute(.rest) }
                            else { simulator.ageUp() }
                            continue
                        }
                        if priorAge != simulator.state.character.age {
                            priorAge = simulator.state.character.age
                            let actions: [ActionID] = strategy == 0 ? [.extraPractice] :
                                (strategy == 1 ? [.extraPractice, .extraPractice, .strengthWork, .extraPractice] :
                                    [.filmStudy, .extraPractice, .filmStudy, .strengthWork])
                            for id in actions where simulator.availability(for: .registered(id)) == .available {
                                guard simulator.execute(id) != nil else { return false }
                                totalTaps[strategy] += 1
                            }
                            if simulator.state.athlete.injuryRisk >= 35,
                               simulator.availability(for: .registered(.protectAthleteBody)) == .available {
                                _ = simulator.execute(.protectAthleteBody)
                            }
                        }
                        simulator.ageUp()
                        if simulator.state.lastYearSummary?.bullets.contains(where: { $0.contains("strain disrupted") }) == true {
                            injuries[strategy] += 1
                        }
                    }
                    guard simulator.state.character.age == 18, simulator.state.athlete.phase == .graduated,
                          simulator.state.athlete.seasonsPlayed == 4,
                          simulator.state.athlete.practiceWindow == nil,
                          simulator.state.athlete.skill <= (simulator.state.athlete.naturalPotential ?? 100) else { return false }
                    graduated[strategy] += 1
                    totalSkill[strategy] += simulator.state.athlete.skill - initialSkill
                }
            }
            for i in 0..<3 {
                print("  Athlete cohort \(["ordinary", "physical repeats", "mixed training"][i]): graduates=\(graduated[i]), mean skill gain=\(Double(totalSkill[i])/24), mean practice taps=\(Double(totalTaps[i])/24), strain events=\(injuries[i])")
            }
            return graduated == [24, 24, 24] && totalTaps[0] <= totalTaps[1] && totalTaps[0] <= totalTaps[2]
        }

        check("Athlete seasons do not duplicate practice rewards; preserve legacy season and graduate") {
            var start = LifeState(name: "Senior", seed: 1214, startingAge: 17)
            AthleteSystem.apply(.chooseSport(.football), state: &start)
            start.athlete.naturalPotential = 90
            start.athlete.skill = 40
            start.athlete.injuryRisk = 0
            var injured = start
            injured.athlete.injuryRisk = 85
            let frozen = injured
            guard case .rejected = InstantActionCoordinator.resolve(action: DomainActionRegistry.action(for: .extraPractice), state: &injured),
                  injured == frozen, AthleteSystem.practiceLockReason(for: .filmStudy, in: injured) == nil else { return false }
            var legacy = start
            legacy.saveVersion = 62
            legacy.markActionUsed(.filmStudy)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("athlete-legacy-\(UUID().uuidString).json")
            defer { try? FileManager.default.removeItem(at: url) }
            guard let bytes = try? JSONEncoder().encode(legacy), (try? bytes.write(to: url)) != nil,
                  case .loaded(var migrated) = LifePersistence(saveURL: url).load(),
                  migrated.athlete.skill == legacy.athlete.skill, migrated.randomStreams == legacy.randomStreams,
                  AthleteSystem.practiceStatus(in: migrated) == .enough else { return false }
            migrated.character.age = 18
            migrated.education.highSchoolDiploma = true
            _ = AthleteSystem.resolveYear(state: &migrated)
            guard migrated.athlete.phase == .graduated else { return false }
            guard case .completed = InstantActionCoordinator.resolve(action: DomainActionRegistry.action(for: .filmStudy), state: &start) else { return false }
            let developed = start.athlete.skill
            start.character.age = 18
            start.education.highSchoolDiploma = true
            let year = AthleteSystem.resolveYear(state: &start)
            guard start.athlete.phase == .graduated, start.athlete.practiceWindow == nil,
                  start.athlete.skill <= developed + 4, start.athlete.skill >= developed - 3,
                  year.graduationNote != nil, start.athlete.seasonsPlayed == 1 else { return false }
            let graduated = start
            _ = AthleteSystem.resolveYear(state: &start)
            return start == graduated && AthleteSystem.practiceLockReason(for: .filmStudy, in: start) != nil
        }

        check("Adaptive activity windows vary with readiness and preserve seeded previews") {
            var capacities = Set<Int>()
            var lowTotal = 0
            var highTotal = 0
            for seed in 1...64 {
                var low = LifeState(name: "Cadence", seed: UInt64(seed), startingAge: 35)
                low.health.physicalWellbeing = 34
                low.health.mentalWellbeing = 34
                low.syncHealthCompatibility()
                low.stats.play = 30
                low.career.burnout = 40
                var high = low
                high.health.physicalWellbeing = 85
                high.health.mentalWellbeing = 85
                high.syncHealthCompatibility()
                high.career.burnout = 0
                let snapshot = high
                for _ in 0..<5 {
                    guard AdaptiveActivityCadence.status(for: .exercise, in: high) == .fresh else { return false }
                }
                guard high == snapshot else { return false }
                AdaptiveActivityCadence.prepare(.exercise, state: &low)
                AdaptiveActivityCadence.prepare(.exercise, state: &high)
                guard let a = low.activityCadence?.capacity["fitness"],
                      let b = high.activityCadence?.capacity["fitness"],
                      (1...4).contains(a), (1...4).contains(b), a <= b else { return false }
                capacities.formUnion([a, b])
                lowTotal += a; highTotal += b
                let frozen = high
                AdaptiveActivityCadence.prepare(.exercise, state: &high)
                guard high == frozen else { return false }
            }
            print("  Capacity distribution: \(capacities.sorted()); low mean \(Double(lowTotal)/64), high mean \(Double(highTotal)/64)")
            return capacities == Set(1...4) && highTotal > lowTotal
        }

        check("Adaptive activity comparison: ordinary vs repeat vs category switching") {
            // Equal fixture and seed, different voluntary play schedules. This
            // measures the four pilot actions, not unrelated events or careers.
            let plans: [[ActionID]] = [
                [.exercise, .pursueHobby],
                Array(repeating: .exercise, count: 5) + Array(repeating: .pursueHobby, count: 5),
                Array(repeating: [ActionID.exercise, .pursueHobby, .rest, .quietNight], count: 5).flatMap { $0 }
            ]
            var totals = Array(repeating: (health: 0, play: 0, looks: 0, taps: 0), count: plans.count)
            for seed in 1...64 {
                var start = LifeState(name: "Balance", seed: UInt64(seed), startingAge: 45)
                start.stats.play = 45
                start.stats.looks = 45
                start.health.physicalWellbeing = 60
                start.health.mentalWellbeing = 60
                start.syncHealthCompatibility()
                for (index, plan) in plans.enumerated() {
                    var state = start
                    for id in plan where AdaptiveActivityCadence.status(for: id, in: state) != .enough {
                        guard case .completed = InstantActionCoordinator.resolve(action: DomainActionRegistry.action(for: id), state: &state) else { return false }
                        totals[index].taps += 1
                    }
                    let health = state.health.overall - start.health.overall
                    let play = state.stats.play - start.stats.play
                    let looks = state.stats.looks - start.stats.looks
                    guard health <= 14, play <= 14, looks <= 5 else { return false }
                    totals[index].health += health; totals[index].play += play; totals[index].looks += looks
                }
            }
            for (label, total) in zip(["ordinary", "repeat", "switching"], totals) {
                print("  \(label): mean health=\(Double(total.health)/64), fun=\(Double(total.play)/64), looks=\(Double(total.looks)/64), taps=\(Double(total.taps)/64)")
            }
            // Two casual actions should deliver meaningful benefits without
            // needing to run every allowed practice session.
            return totals[0].health * 2 >= totals[2].health
                && totals[0].play * 2 >= totals[2].play
                && totals[0].taps == 128
        }

        check("Adaptive activity shared rewards, no refill, replay and migration") {
            var state = LifeState(name: "Cadence", seed: 981, startingAge: 45)
            state.stats.play = 35
            state.health.physicalWellbeing = 50
            state.health.mentalWellbeing = 50
            state.syncHealthCompatibility()
            let start = state
            let ids: [ActionID] = [.exercise, .pursueHobby, .rest, .quietNight]
            for _ in 0..<5 {
                for id in ids where AdaptiveActivityCadence.status(for: id, in: state) != .enough {
                    guard case .completed = InstantActionCoordinator.resolve(action: DomainActionRegistry.action(for: id), state: &state) else { return false }
                }
            }
            guard let ledger = state.activityCadence,
                  state.actionUseCount(for: ActionID.rest.rawValue) == 1,
                  state.actionUseCount(for: ActionID.quietNight.rawValue) == 1,
                  AdaptiveActivityCadence.Bucket.allCases.allSatisfy({ (ledger.spent[$0.rawValue] ?? 0) <= $0.ceiling }),
                  state.stats.play - start.stats.play <= 14,
                  state.health.overall - start.health.overall <= 14,
                  state.stats.looks - start.stats.looks <= 5 else { return false }
            let data = try? JSONEncoder().encode(state)
            guard let data, let restored = try? JSONDecoder().decode(LifeState.self, from: data),
                  restored == state else { return false }
            state.stats.play = 10
            state.health.physicalWellbeing = 10
            state.health.mentalWellbeing = 10
            state.syncHealthCompatibility()
            guard state.activityCadence == ledger,
                  ids.allSatisfy({ AdaptiveActivityCadence.status(for: $0, in: state) == .enough }) else { return false }
            state.character.age += 1
            state.clamp()
            guard state.activityCadence == nil,
                  AdaptiveActivityCadence.status(for: .exercise, in: state) == .fresh else { return false }
            var legacy = start
            legacy.saveVersion = 61
            legacy.markActionUsed(.exercise)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("activity-legacy-\(UUID().uuidString).json")
            defer { try? FileManager.default.removeItem(at: url) }
            guard let oldData = try? JSONEncoder().encode(legacy),
                  (try? oldData.write(to: url)) != nil,
                  case .loaded(let migrated) = LifePersistence(saveURL: url).load(),
                  migrated.randomStreams == legacy.randomStreams,
                  migrated.actionUseRecords == legacy.actionUseRecords,
                  AdaptiveActivityCadence.status(for: .pursueHobby, in: migrated) == .enough else { return false }
            var emergency = migrated
            emergency.recovery = RecoveryWindow(kind: .health, openedAge: emergency.character.age)
            guard AdaptiveActivityCadence.status(for: .rest, in: emergency) == nil,
                  case .completed = InstantActionCoordinator.resolve(action: DomainActionRegistry.action(for: .rest), state: &emergency),
                  emergency.activityCadence?.spent.isEmpty == true,
                  emergency.activityCadence?.legacyBlocked == true else { return false }
            return true
        }

        check("Activities preserves social targets and rejects missing targets") {
            var state = LifeState(name: "Social activities", seed: 804, startingAge: 26)
            state.partner = PartnerState(name: "Morgan", startedAge: 25, compatibility: 70, bond: 50)
            let canonical = LifeSimulator(state: state, store: AuditPersistence())
            let hub = LifeSimulator(state: state, store: AuditPersistence())
            guard let request = ActivityRoute.registered(.seeFriends).request(focus: .partner),
                  canonical.execute(.registered(.seeFriends, target: .partner)) != nil,
                  hub.execute(request) != nil, canonical.state == hub.state else { return false }
            guard let missing = ActivityRoute.registered(.seeFriends).request(focus: .cast("missing")) else { return false }
            let snapshot = hub.state
            return hub.availability(for: missing) != .available && hub.execute(missing) == nil && hub.state == snapshot
        }

        check("Activities prison and recovery routes respect the chapter") {
            var state = LifeState(name: "Restricted", seed: 805, startingAge: 26)
            state.prison.security = .low
            state.prison.sentenceYearsRemaining = 2
            let pages = ActivityCatalog.pages(in: state)
            guard pages == [.init(category: .prison, routes: [.prisonDetail])] else { return false }
            state.prison = PrisonState()
            state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
            let recoveryPages = ActivityCatalog.pages(in: state)
            guard recoveryPages.count == 1, recoveryPages.first?.category == .wellness,
                  recoveryPages.first?.routes.contains(.registered(.rest)) == true else { return false }
            state.recovery = RecoveryWindow(kind: .financial, openedAge: state.character.age)
            return ActivityCatalog.pages(in: state).isEmpty
        }

        check("Activities rejects attempts behind pending decisions") {
            let state = LifeState(name: "Pending activity", seed: 140, startingAge: 14)
            let hub = LifeSimulator(state: state, store: AuditPersistence())
            guard hub.execute(.chooseSchoolSport) != nil, hub.state.pendingEvent != nil,
                  let request = ActivityRoute.registered(.exercise).request() else { return false }
            let frozen = hub.state
            return hub.execute(request) == nil
                && hub.execute(.domain(.soloCrime(.mischief))) == nil && hub.state == frozen
        }

        check("Activities crime route preserves typed action restrictions") {
            var state = LifeState(name: "Crime route", seed: 807, startingAge: 26)
            state.cash = 50_000
            let hub = LifeSimulator(state: state, store: AuditPersistence())
            guard ActivityCatalog.pages(in: state).contains(where: { $0.routes.contains(.criminalDetail) }),
                  let operation = hub.availableSoloCrimeOperations().first(where: { hub.canExecuteSoloCrime($0) }),
                  hub.execute(.domain(.soloCrime(operation))) != nil,
                  hub.state.aggregates.soloCrimeAttempts == state.aggregates.soloCrimeAttempts + 1 else { return false }
            let frozen = hub.state
            return hub.execute(.domain(.soloCrime(operation))) == nil && hub.state == frozen
        }

        check("Consequential crime shared limit, failure commitment, restrictions and replay") {
            var failures = 0
            for seed in 1...64 {
                var state = LifeState(name: "Attempt", seed: UInt64(seed), startingAge: 26)
                state.cash = 50_000
                for operation in CrimeSystem.soloOperations.prefix(3) {
                    var replay = state
                    guard let result = CrimeSystem.executeSolo(operation: operation, state: &state),
                          result == CrimeSystem.executeSolo(operation: operation, state: &replay),
                          replay == state else { return false }
                    if !result.succeeded { failures += 1 }
                }
                let frozen = state
                guard CrimeSystem.soloAttemptsThisAge(state: state) == 3,
                      CrimeSystem.soloOperations.allSatisfy({ CrimeSystem.soloAvailability($0, state: state) != .available }),
                      CrimeSystem.executeSolo(operation: .mischief, state: &state) == nil,
                      state == frozen else { return false }
                state.character.age += 1
                guard CrimeSystem.soloAttemptsThisAge(state: state) == 0 else { return false }
                state.prison.security = .low
                state.prison.sentenceYearsRemaining = 1
                let prisoner = state
                guard CrimeSystem.executeSolo(operation: .mischief, state: &state) == nil, state == prisoner else { return false }
            }
            print("  Committed failures in bounded independent attempts: \(failures)/192")
            return failures > 0
        }

        check("Consequential side work shares limits, withholds tax and keeps career independent") {
            for seed in 1...32 {
                var state = LifeState(name: "Gig", seed: UInt64(seed), startingAge: 30)
                state.career.level = .unemployed
                state.flags.hasJob = false
                let hub = LifeSimulator(state: state, store: AuditPersistence())
                guard hub.execute(.sideHustle) != nil,
                      hub.state.career.level == .unemployed, !hub.state.flags.hasJob,
                      hub.state.finance.economy.sideWork?.commitments == 1 else { return false }
                let firstGross = hub.state.finance.economy.earnedExtras
                guard (1500...4000).contains(firstGross),
                      hub.state.finance.economy.extraWithholding == EconomyPolicy.rate(firstGross, 2750),
                      let bytes = try? JSONEncoder().encode(hub.state),
                      let restored = try? JSONDecoder().decode(LifeState.self, from: bytes),
                      restored == hub.state else { return false }
                let replay = LifeSimulator(state: restored, store: AuditPersistence())
                guard hub.execute(.sideHustle) != nil, replay.execute(.sideHustle) != nil,
                      hub.state == replay.state,
                      hub.state.finance.economy.earnedExtras - firstGross <= 3010,
                      hub.state.finance.economy.sideWork?.commitments == 2,
                      hub.state.finance.economy.sideWork?.yearsActive == 1 else { return false }
                let frozen = hub.state
                guard hub.execute(.workShift) == nil, hub.execute(.sideHustle) == nil, hub.state == frozen else { return false }
                var next = hub.state
                let beforeSettlement = next.finance.economy.earnedExtras
                next.character.age += 1
                guard IncomeActivitySystem.status(for: .sideHustle, in: next) == .fresh else { return false }
                _ = FinanceSystem.settleEconomy(state: &next, world: WorldSystem.modifiers(for: next.world))
                guard next.finance.economy.earnedExtras == 0,
                      next.finance.annualLedger.economy?.extraEarnings == beforeSettlement,
                      next.finance.economy.sideWork?.commitments == 2 else { return false }
            }
            return true
        }

        check("Consequential activity migration preserves already consumed commitments") {
            var old = LifeState(name: "Legacy commitments", seed: 88, startingAge: 30)
            old.saveVersion = 63
            old.markActionUsed(.workShift)
            old.markActionUsed(.acceptOvertime)
            var path = CriminalPathState()
            for operation in CrimeSystem.soloOperations.prefix(3) { path.lastSoloCrimeAge[operation.rawValue] = 30 }
            old.career.criminalPath = path
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("consequential-legacy-\(UUID().uuidString).json")
            defer { try? FileManager.default.removeItem(at: url) }
            guard let bytes = try? JSONEncoder().encode(old), (try? bytes.write(to: url)) != nil,
                  case .loaded(let migrated) = LifePersistence(saveURL: url).load(),
                  migrated.saveVersion == LifeState.currentSaveVersion,
                  migrated.randomStreams == old.randomStreams,
                  migrated.finance.economy.sideWork == nil else { return false }
            return IncomeActivitySystem.status(for: .sideHustle, in: migrated) == .enough
                && CrimeSystem.soloAttemptsThisAge(state: migrated) == 3
        }

        check("Activity opportunity discovery, no reroll, decisions and earned entry") {
            for kind in ActivityOpportunityKind.allCases {
                var start = LifeState(name: "Opportunity", seed: 98, startingAge: 30)
                start.cash = 20_000
                switch kind {
                case .music: start.career.musicHobby = .init(skill: 30, activeYears: 3, lastAge: 29)
                case .sport: start.athlete.recreationalRecord = .init(skill: 40, activeYears: 3, lastAge: 29)
                case .business: start.finance.economy.sideWork = .init(commitments: 4, yearsActive: 3, lastAge: 29, proficiency: 10)
                }
                start.career.activityOpportunities = .init(missedChecks: [kind.rawValue: 2])
                let rng = start.randomStreams
                let result = ActivityOpportunitySystem.resolveYear(state: &start)
                guard !result.bullets.isEmpty, let offer = start.career.activityOpportunities?.pending, offer.kind == kind,
                      start.randomStreams == rng else { return false }
                let frozen = start
                _ = ActivityOpportunitySystem.resolveYear(state: &start)
                guard start == frozen, let bytes = try? JSONEncoder().encode(start),
                      let decoded = try? JSONDecoder().decode(LifeState.self, from: bytes), decoded == start else { return false }
                var declined = start
                guard ActivityOpportunitySystem.decide(id: offer.id, accept: false, state: &declined) != nil,
                      declined.career.activityOpportunities?.pending == nil,
                      declined.career.activityOpportunities?.cooldownUntil[kind.rawValue] == 33 else { return false }
                var expired = start
                expired.character.age = offer.expiresAge
                _ = ActivityOpportunitySystem.resolveYear(state: &expired)
                guard expired.career.activityOpportunities?.pending == nil,
                      ActivityOpportunitySystem.decide(id: offer.id, accept: true, state: &expired) == nil else { return false }
                let sim = LifeSimulator(state: start, store: AuditPersistence())
                let careerClass = sim.state.career.careerClass
                let level = sim.state.career.level
                guard sim.execute(.domain(.activityOpportunity(offer.id, true))) != nil,
                      sim.state.career.careerClass == careerClass, sim.state.career.level == level,
                      sim.state.cash == start.cash else { return false }
                let accepted = sim.state
                guard sim.execute(.domain(.activityOpportunity(offer.id, true))) == nil, sim.state == accepted else { return false }
                if kind == .music || kind == .business {
                    let action: ActionID = kind == .music ? .pursuePerformanceCareer : .pursueSpecialCareer
                    guard sim.execute(action) != nil,
                          sim.state.career.specialCareerID == (kind == .music ? .performance : .entrepreneurship),
                          !ActivityOpportunitySystem.hasAccess(kind, in: sim.state),
                          sim.state.cash == start.cash - (kind == .business ? 10_000 : 0) else { return false }
                }
            }
            return true
        }

        check("Activity opportunities emerge from ordinary multi-year hobby and side work") {
            var discoveries = [0, 0, 0]
            for (index, kind) in ActivityOpportunityKind.allCases.enumerated() {
                for seed in 1...24 {
                    let sim = LifeSimulator(state: LifeState(name: "Activity life", seed: UInt64(seed), startingAge: 18), store: AuditPersistence())
                    var priorAge = 0
                    for _ in 0..<60 where sim.state.character.age < 25 && !sim.state.isGameOver {
                        if let event = sim.state.pendingEvent {
                            guard let choice = event.choices.first(where: { sim.choiceAvailability($0, eventID: event.id) == .available }) else { break }
                            sim.execute(choice.id); continue
                        }
                        if sim.state.career.activityOpportunities?.pending?.kind == kind {
                            discoveries[index] += 1; break
                        }
                        if sim.state.recovery != nil {
                            let action: ActionID = sim.state.recovery?.kind == .health ? .rest : .workShift
                            if sim.availability(for: .registered(action)) == .available { _ = sim.execute(action) }
                            else { sim.ageUp() }
                            continue
                        }
                        if priorAge != sim.state.character.age {
                            priorAge = sim.state.character.age
                            let request: ActionRequest = kind == .music ? .domain(.independentMusic) : (kind == .sport ? .domain(.recreationalSport) : .registered(.sideHustle))
                            if sim.availability(for: request) == .available { _ = sim.execute(request) }
                            if kind == .business, sim.availability(for: request) == .available { _ = sim.execute(request) }
                        }
                        sim.ageUp()
                    }
                }
            }
            print("  Natural activity invitations (music/sport/business): \(discoveries)/24 each")
            return discoveries.allSatisfy { $0 >= 12 }
        }

        check("Expanded activity catalog: 30 playable entries with correct costs and chapter gates") {
            let entries = ActivityContentPack.entries
            guard entries.count == 30, Set(entries.map(\.id)).count == 30 else { return false }
            var adult = LifeState(name: "Expanded activities", seed: 606, startingAge: 26)
            adult.cash = 10_000
            let pages = ActivityCatalog.pages(in: adult)
            for entry in entries {
                let action = DomainActionRegistry.action(for: entry.id)
                let request = ActionRequest.registered(entry.id)
                let sim = LifeSimulator(state: adult, store: AuditPersistence())
                guard pages.contains(where: { $0.category == entry.category && $0.routes.contains(.registered(entry.id)) }),
                      sim.availability(for: request) == .available,
                      sim.execute(request) != nil,
                      action.effects.cash.contains(sim.state.cash - adult.cash),
                      sim.state.totalDebt == adult.totalDebt,
                      sim.state.career.level == adult.career.level,
                      sim.state.career.careerClass == adult.career.careerClass,
                      sim.state.actionUseCount(for: entry.id.rawValue) == 1 else {
                    print("  Failed expanded route: \(entry.id)")
                    return false
                }
            }
            var teen = LifeState(name: "Teen", seed: 607, startingAge: 14)
            teen.cash = 10_000
            let teenRoutes = ActivityCatalog.pages(in: teen).flatMap(\.routes)
            guard entries.allSatisfy({ teenRoutes.contains(.registered($0.id)) == !$0.adultOnly }) else { return false }
            adult.cash = 0
            let sim = LifeSimulator(state: adult, store: AuditPersistence())
            let frozen = sim.state
            return sim.execute(.takeWeekendBreak) == nil && sim.state == frozen
                && sim.execute(.personalCareRoutine) != nil
        }

        check("Expanded activities share reward ceilings, repeat windows and saved commitments") {
            let entries = ActivityContentPack.entries
            var total = 0
            for seed in 1...64 {
                var state = LifeState(name: "Switching", seed: UInt64(seed), startingAge: 26)
                state.cash = 10_000
                let sim = LifeSimulator(state: state, store: AuditPersistence())
                _ = sim.execute(.exercise)
                _ = sim.execute(.pursueHobby)
                for _ in 0..<5 {
                    for entry in entries {
                        let snapshot = sim.state
                        if sim.availability(for: .registered(entry.id)) == .available {
                            guard sim.execute(entry.id) != nil, sim.state.cash <= snapshot.cash else { return false }
                            total += 1
                        } else {
                            guard sim.execute(entry.id) == nil, sim.state == snapshot else { return false }
                        }
                    }
                }
                guard let ledger = sim.state.activityCadence,
                      AdaptiveActivityCadence.Bucket.allCases.allSatisfy({ (ledger.spent[$0.rawValue] ?? 0) <= $0.ceiling }),
                      entries.allSatisfy({ entry in
                          let limit = ledger.capacity[entry.family] ?? 1
                          return (1...4).contains(limit) && AdaptiveActivityCadence.priorUses(for: entry.id, in: sim.state) <= limit
                      }),
                      let data = try? JSONEncoder().encode(sim.state),
                      let restored = try? JSONDecoder().decode(LifeState.self, from: data),
                      restored == sim.state else { return false }
                let reload = LifeSimulator(state: restored, store: AuditPersistence())
                for entry in entries {
                    guard reload.availability(for: .registered(entry.id)) == sim.availability(for: .registered(entry.id)) else { return false }
                }
            }
            print("  Expanded category-switching commits: \(total)/64 lives")
            return total > 64
        }

        check("Expanded categories remain playable during ordinary aging") {
            var observed: Set<ActivityCategory> = []
            var completed = 0
            for seed in 1...24 {
                let sim = LifeSimulator(state: LifeState(name: "Everyday", seed: UInt64(seed), startingAge: 18), store: AuditPersistence())
                var lastAge = -1
                for _ in 0..<60 where !sim.state.isGameOver && sim.state.character.age < 23 {
                    if let event = sim.state.pendingEvent {
                        guard let choice = event.choices.first(where: { sim.choiceAvailability($0, eventID: event.id) == .available }) else { break }
                        sim.execute(choice.id); continue
                    }
                    if lastAge != sim.state.character.age {
                        lastAge = sim.state.character.age
                        let categories = ActivityCategory.allCases
                        let offset = (seed + lastAge) % categories.count
                        let rotated = Array(categories[offset...]) + Array(categories[..<offset])
                        // Take a few optional activities, varying preference by life and age.
                        for category in rotated.prefix(4) {
                            let candidates = ActivityContentPack.entries.filter { $0.category == category }
                            if let entry = candidates.first(where: { sim.availability(for: .registered($0.id)) == .available }),
                               sim.execute(entry.id) != nil { observed.insert(category) }
                        }
                    }
                    sim.ageUp()
                }
                if sim.state.character.age >= 23 { completed += 1 }
            }
            print("  Expanded categories observed: \(observed.map(\.rawValue).sorted()), completed lives: \(completed)/24")
            return observed.isSuperset(of: ActivityContentPack.entries.map(\.category)) && completed >= 18
        }

        check("Activities creative-project gate starts, locks repeats and releases") {
            var state = LifeState(name: "Musician", seed: 806, startingAge: 26)
            state.career.careerClass = .special
            state.career.specialCareerID = .performance
            state.cash = 20_000
            let hub = LifeSimulator(state: state, store: AuditPersistence())
            guard ActivityCatalog.pages(in: state).contains(where: { $0.category == .creative && $0.routes.contains(.creativeDetail) }),
                  hub.availability(for: .registered(.releaseSongProject)) != .available,
                  hub.execute(.startSongProject) != nil,
                  hub.state.career.creativeProjects?.projects.count == 1,
                  hub.state.cash == 18_000,
                  hub.availability(for: .registered(.startSongProject)) != .available else { return false }
            var next = hub.state
            next.character.age += 1
            _ = CreativeProjectSystem.advanceYear(state: &next)
            let resumed = LifeSimulator(state: next, store: AuditPersistence())
            return resumed.execute(.releaseSongProject) != nil
                && resumed.state.career.creativeProjects?.totalReleases == 1
                && resumed.state.career.creativeProjects?.projects.first?.releasedAge == next.character.age
        }

        print("FEATURE_AUDIT passed=\(passed) failed=\(failed)")
        if failed > 0 { exit(1) }
    }
}
