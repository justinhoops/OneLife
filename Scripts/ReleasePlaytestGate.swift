import Foundation

private final class PlaytestMemoryStore: LifePersisting, @unchecked Sendable {
    let automaticallyPersistsCommits = false
    func save(_ state: LifeState) -> Result<Void, Error> { .success(()) }
    func clear() {}
}

@main
@MainActor
struct ReleasePlaytestGate {
    static var printedDifference = false

    static func differences(_ lhs: Any, _ rhs: Any, path: String = "") -> [String] {
        if let a = lhs as? [String: Any], let b = rhs as? [String: Any] {
            return Set(a.keys).union(b.keys).sorted().flatMap { key in
                guard let x = a[key], let y = b[key] else { return ["\(path).\(key) missing"] }
                return differences(x, y, path: "\(path).\(key)")
            }
        }
        if let a = lhs as? [Any], let b = rhs as? [Any], a.count == b.count {
            return a.indices.flatMap { differences(a[$0], b[$0], path: "\(path)[\($0)]") }
        }
        if let a = lhs as? NSObject, a.isEqual(rhs) { return [] }
        return ["\(path): \(lhs) -> \(rhs)"]
    }

    struct Run: Codable {
        let seed: UInt64
        let origin: String
        let policy: String
        var years = 0
        var endingAge = 0
        var ended = false
        var quietYears = 0
        var longestQuietStreak = 0
        var recentHeadlineRepeats = 0
        var openedArcs: [String] = []
        var completedArcs: [String] = []
        var saveRoundTrip = false
        var replayMatches = false
        var failures: [String] = []
    }

    struct Report: Codable {
        let seedsPerOrigin: Int
        let runs: [Run]
        let failures: Int
    }

    static func advance(_ simulator: LifeSimulator, year: Int, policy: String) {
        _ = simulator.simulate(years: 1, policy: policy, startingYear: year)
    }

    static func run(seed: UInt64, origin: OriginPreset, policy: String, url: URL) -> Run {
        var result = Run(seed: seed, origin: origin.rawValue, policy: policy)
        let store = LifePersistence(saveURL: url)
        let simulator = LifeSimulator(state: LifeState(name: "Release probe", seed: seed, origin: origin),
                                      store: PlaytestMemoryStore())
        var resumed: LifeSimulator?
        var quietStreak = 0
        var headlines: [String] = []
        for year in 0..<125 {
            if simulator.state.isGameOver { break }
            let age = simulator.state.character.age
            advance(simulator, year: year, policy: policy)
            if let resumed {
                advance(resumed, year: year, policy: policy)
                if resumed.state != simulator.state {
                    result.failures.append("Replay diverged at year \(year)")
                    break
                }
            }
            guard simulator.state.isGameOver || simulator.state.character.age == age + 1 else {
                result.failures.append("Year stalled at age \(age)")
                break
            }
            if simulator.state.pendingEvent != nil {
                result.failures.append("Unresolved event at year \(year)")
                break
            }
            if simulator.state.cash < 0 { result.failures.append("Negative cash at year \(year)") }
            result.years += 1
            if let summary = simulator.state.lastYearSummary {
                if summary.wasQuiet {
                    result.quietYears += 1
                    quietStreak += 1
                    result.longestQuietStreak = max(result.longestQuietStreak, quietStreak)
                } else {
                    quietStreak = 0
                    if headlines.contains(summary.headline) { result.recentHeadlineRepeats += 1 }
                    headlines.append(summary.headline)
                    headlines = Array(headlines.suffix(5))
                }
            }
            if year == 19 && !simulator.state.isGameOver {
                switch store.save(simulator.state) {
                case .success:
                    if case .loaded(let loaded) = store.load(), loaded == simulator.state {
                        result.saveRoundTrip = true
                        resumed = LifeSimulator(state: loaded, store: PlaytestMemoryStore())
                    } else {
                        if !printedDifference, case .loaded(let loaded) = store.load() {
                            printedDifference = true
                            let encoder = JSONEncoder()
                            if let a = try? JSONSerialization.jsonObject(with: encoder.encode(simulator.state)),
                               let b = try? JSONSerialization.jsonObject(with: encoder.encode(loaded)) {
                                print("SAVE_DIFF \(differences(a, b).prefix(20).joined(separator: " | "))")
                            }
                        }
                        result.failures.append("Save round trip changed state")
                    }
                case .failure(let error):
                    result.failures.append("Save failed: \(error)")
                }
            }
        }
        result.endingAge = simulator.state.character.age
        result.ended = simulator.state.isGameOver
        result.replayMatches = resumed.map { $0.state == simulator.state } ?? false
        let arcs = simulator.state.storyArcs
        result.openedArcs = arcs.map { $0.arc.rawValue }.sorted()
        result.completedArcs = arcs.filter(\.followUpResolved).map { $0.arc.rawValue }.sorted()
        if Set(result.openedArcs).count != arcs.count { result.failures.append("Duplicate story arc") }
        if !result.ended { result.failures.append("Life did not reach a terminal state") }
        return result
    }

    static func main() throws {
        let count = max(1, Int(ProcessInfo.processInfo.environment["ONELIFE_RELEASE_SEEDS"] ?? "") ?? 3)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        var runs: [Run] = []
        for (index, origin) in OriginPreset.allCases.enumerated() {
            for seed in 1...count {
                for policy in ["balanced", "grind", "social", "survival", "specialist"] {
                    let result = run(seed: UInt64(300_000 + index * 10_000 + seed), origin: origin,
                                     policy: policy, url: directory.appendingPathComponent("life.json"))
                    runs.append(result)
                }
            }
        }
        let failures = runs.reduce(0) { $0 + $1.failures.count }
        let report = Report(seedsPerOrigin: count, runs: runs, failures: failures)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(report)
        if let path = ProcessInfo.processInfo.environment["ONELIFE_RELEASE_REPORT"] {
            try data.write(to: URL(fileURLWithPath: path), options: .atomic)
        }
        let saved = runs.filter(\.saveRoundTrip).count
        let replayed = runs.filter(\.replayMatches).count
        print("RELEASE_GATE lives=\(runs.count) ended=\(runs.filter(\.ended).count) saves=\(saved) replays=\(replayed) failures=\(failures)")
        for arc in StoryArcID.allCases {
            print("RELEASE_GATE arc=\(arc.rawValue) opened=\(runs.filter { $0.openedArcs.contains(arc.rawValue) }.count) completed=\(runs.filter { $0.completedArcs.contains(arc.rawValue) }.count)")
        }
        for run in runs where !run.failures.isEmpty {
            print("FAIL seed=\(run.seed) origin=\(run.origin) policy=\(run.policy) \(run.failures.joined(separator: ", "))")
        }
        if failures > 0 || saved == 0 || replayed != saved { exit(1) }
    }
}
