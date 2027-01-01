import Foundation

private func performerBound(_ value: Int) -> Int { min(100, max(0, value)) }

enum PerformerStage: String, Codable, CaseIterable {
    case unknown, working, known, star, fading

    var title: String {
        switch self {
        case .unknown: "Unknown"
        case .working: "Working musician"
        case .known: "Known name"
        case .star: "Star"
        case .fading: "Fading"
        }
    }

    /// A typical year's music income. The year's result moves it up or down.
    var basePay: Int {
        switch self {
        case .unknown: 14_000
        case .working: 38_000
        case .known: 110_000
        case .star: 420_000
        case .fading: 30_000
        }
    }

    /// Audience needed to reach the stage. Fading is reached by falling, not climbing.
    var audienceFloor: Int {
        switch self {
        case .unknown, .fading: 0
        case .working: 20
        case .known: 45
        case .star: 75
        }
    }
}

/// Career-owned record of a music career. It stays on the life after the player
/// leaves, so a return picks up where the last chapter ended.
struct PerformerState: Codable, Equatable {
    var stage: PerformerStage = .unknown
    /// The highest stage reached, so a fall reads differently from a slow start.
    var peak: PerformerStage = .unknown
    var craft = 30
    var audience = 5
    var buzz = 10
    var strain = 10
    var yearsActive = 0
    var annualPay = PerformerStage.unknown.basePay

    mutating func clamp() {
        craft = performerBound(craft)
        audience = performerBound(audience)
        buzz = performerBound(buzz)
        strain = performerBound(strain)
        yearsActive = max(0, yearsActive)
        annualPay = max(0, annualPay)
    }

    /// Moves the stage to match the audience. A known name or star who drops well
    /// below that level is fading until the audience comes back.
    mutating func updateStage() {
        let climbed: PerformerStage = audience >= PerformerStage.star.audienceFloor ? .star
            : audience >= PerformerStage.known.audienceFloor ? .known
            : audience >= PerformerStage.working.audienceFloor ? .working
            : .unknown
        let hadAName = peak == .known || peak == .star
        if hadAName, audience < PerformerStage.known.audienceFloor - 10 {
            stage = .fading
        } else {
            stage = climbed
            if climbed.audienceFloor > peak.audienceFloor { peak = climbed }
        }
    }
}

enum PerformerSystem {
    /// Starts a music career, or resumes the record left from an earlier one.
    static func begin(career: inout CareerState) {
        var performer = career.performer ?? PerformerState()
        let practice = career.musicHobby?.skill ?? 0
        performer.craft = max(performer.craft, 30 + practice / 2)
        performer.updateStage()
        performer.annualPay = performer.stage.basePay
        performer.clamp()
        career.performer = performer
    }

    /// Gives a performance save from before this record a starting point. The first
    /// paycheck matches what the save already earned.
    static func seedIfNeeded(_ career: inout CareerState) {
        guard career.performer == nil, career.careerClass == .special,
              career.specialCareerID == .performance else { return }
        var performer = PerformerState()
        let releases = career.creativeProjects?.totalReleases ?? 0
        performer.audience = min(70, max(10, career.specialMomentum / 2 + releases * 8))
        performer.craft = max(30, career.skill / 2)
        performer.updateStage()
        performer.annualPay = EconomyPolicy.salary(career)
        performer.clamp()
        career.performer = performer
    }

    /// Resolves one year of an active music career. `landed` is the same result that
    /// moves Special momentum; `swing` is a 0...9 roll for the size of the year.
    static func resolveYear(_ performer: inout PerformerState, landed: Bool, swing: Int, age: Int) -> [String] {
        let before = performer.stage
        performer.yearsActive += 1
        performer.craft += performer.craft < 70 ? 4 : 1
        if landed {
            performer.audience += 3 + performer.craft / 20 + swing / 3
            performer.buzz += 8
        } else {
            performer.audience -= 3 + swing / 2
            performer.buzz -= 10
        }
        if age >= 50 { performer.audience -= 2 }
        performer.strain += performer.stage == .star ? 5 : 2
        performer.clamp()
        performer.updateStage()
        // Buzz lifts or drags the year's pay by up to a quarter.
        let multiplier = (landed ? 1.1 : 0.75) + Double(performer.buzz - 50) / 200.0
        performer.annualPay = EconomyPolicy.scaled(performer.stage.basePay, multiplier)

        var bullets: [String] = []
        if performer.stage != before {
            if performer.stage == .fading {
                bullets.append("The crowds thinned. Your name is fading.")
            } else if performer.stage.audienceFloor > before.audienceFloor, before != .fading {
                bullets.append("Music career: you are now a \(performer.stage.title.lowercased())")
            } else if before == .fading {
                bullets.append("Comeback: people are listening again")
            } else {
                bullets.append("Your following slipped")
            }
        }
        bullets.append("Music income next year: $\(performer.annualPay)")
        return bullets
    }

    /// A released song or album reaches listeners beyond the money it returns.
    static func release(_ performer: inout PerformerState, kind: CreativeProjectKind, landed: Bool) {
        guard kind == .song || kind == .album else { return }
        performer.audience += landed ? (kind == .album ? 14 : 9) : 2
        performer.buzz += landed ? 20 : 3
        performer.clamp()
        performer.updateStage()
    }
}

extension CareerState {
    /// The record when music is the career being lived now.
    var activePerformer: PerformerState? {
        careerClass == .special && specialCareerID == .performance ? performer : nil
    }
}
