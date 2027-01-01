import Foundation

// Versioned visual values match the Asset Factory's face-front-v1 vocabulary.
// This is a fictional appearance model, not a medical genetics simulation.
protocol PortraitChoice: RawRepresentable, Codable, CaseIterable, Identifiable, Hashable where RawValue == String {}
extension PortraitChoice {
    var id: String { rawValue }
    var title: String { rawValue == "darkBrown" ? "Dark brown" : rawValue.capitalized }
}
enum PortraitHead: String, PortraitChoice { case oval, angular, round }
enum PortraitEyes: String, PortraitChoice { case almond, hooded }
enum PortraitBrows: String, PortraitChoice { case straight, arched }
enum PortraitNose: String, PortraitChoice { case narrow, rounded }
enum PortraitMouth: String, PortraitChoice { case defined, full }
enum PortraitHair: String, PortraitChoice { case cropped, swept, coils }
enum PortraitSkin: String, PortraitChoice { case porcelain, warm, bronze, umber, deep }
enum PortraitIris: String, PortraitChoice { case darkBrown, brown, hazel, green, blue }
enum PortraitHairColor: String, PortraitChoice { case charcoal, chestnut, silver }
enum PortraitGlasses: String, PortraitChoice { case none, round, angular }

struct AppearanceDNA: Codable, Equatable {
    let head: PortraitHead
    let eyes: PortraitEyes
    let brows: PortraitBrows
    let nose: PortraitNose
    let mouth: PortraitMouth
    let skin: PortraitSkin
    let irisColor: PortraitIris
    let naturalHairColor: PortraitHairColor
    let freckles: Bool
}

struct AppearanceStyle: Codable, Equatable {
    var hair: PortraitHair
    var dye: PortraitHairColor?
    var glasses: PortraitGlasses
}

/// Setup-only overrides. A variant changes the player's inheritance roll,
/// never the parents' appearance, relatives, or gameplay streams.
struct AppearanceSelection: Equatable {
    var variant = 0
    var hair: PortraitHair?
    var dye: PortraitHairColor?
    var glasses: PortraitGlasses?
}

struct CharacterAppearance: Codable, Equatable {
    let dna: AppearanceDNA
    var style: AppearanceStyle

    func composition(age: Int) -> PortraitComposition {
        let glasses = dna.head == .round && style.glasses == .angular ? PortraitGlasses.round : style.glasses
        return PortraitComposition(
            head: dna.head, eyes: dna.eyes, brows: dna.brows, nose: dna.nose, mouth: dna.mouth,
            hair: style.hair, skin: dna.skin,
            hairColor: style.dye ?? (age >= 65 ? .silver : dna.naturalHairColor),
            irisColor: dna.irisColor, freckles: dna.freckles, ageMarks: age >= 50, glasses: glasses
        )
    }
}

/// Factory-compatible composition payload. Layer order and source IDs are
/// locked to v1. Assets are authored and approved externally.
struct PortraitComposition: Codable, Equatable {
    var schemaVersion = 1
    var templateID = "face-front-v1"
    let head: PortraitHead
    let eyes: PortraitEyes
    let brows: PortraitBrows
    let nose: PortraitNose
    let mouth: PortraitMouth
    let hair: PortraitHair
    let skin: PortraitSkin
    let hairColor: PortraitHairColor
    let irisColor: PortraitIris
    let freckles: Bool
    let ageMarks: Bool
    let glasses: PortraitGlasses

    var orderedSourceIDs: [String] {
        var layers: [(String, String)] = []
        let hairVariant = "\(hair.rawValue)-\(hairColor.rawValue)"
        if hair == .swept { layers.append(("rearHair", hairVariant)) }
        layers += [
            ("ears", skin.rawValue), ("head", "\(head.rawValue)-\(skin.rawValue)"),
            ("eyes", "\(eyes.rawValue)-\(irisColor.rawValue)"),
            ("eyebrows", "\(brows.rawValue)-\(hairColor.rawValue)"),
            ("nose", "\(nose.rawValue)-\(skin.rawValue)"),
            ("mouth", "\(mouth.rawValue)-\(skin.rawValue)")
        ]
        if freckles { layers.append(("freckles", skin.rawValue)) }
        if ageMarks { layers.append(("age", skin.rawValue)) }
        layers.append(("frontHair", hairVariant))
        if glasses != .none { layers.append(("glasses", glasses.rawValue)) }
        return layers.map { "\(templateID)-\($0.0)-\($0.1)" }
    }
}

enum AppearanceSystem {
    private static func pick<T>(_ values: [T], using random: inout SeededRandom) -> T {
        values[random.next(in: 0...(values.count - 1))]
    }

    static func founder(seed: UInt64, identity: String) -> AppearanceDNA {
        var random = SimulationRandomStreams.npcStream(runSeed: seed, identity: "visual-founder-" + identity)
        return AppearanceDNA(
            head: pick(PortraitHead.allCases, using: &random),
            eyes: pick(PortraitEyes.allCases, using: &random),
            brows: pick(PortraitBrows.allCases, using: &random),
            nose: pick(PortraitNose.allCases, using: &random),
            mouth: pick(PortraitMouth.allCases, using: &random),
            skin: pick(PortraitSkin.allCases, using: &random),
            irisColor: pick(PortraitIris.allCases, using: &random),
            naturalHairColor: pick([.charcoal, .chestnut], using: &random),
            freckles: random.next(in: 1...100) <= 25
        )
    }

    /// Categorical features are drawn from either biological parent, while
    /// ordered pigmentation may blend within their palette range.
    static func inherited(seed: UInt64, identity: String, first: AppearanceDNA, second: AppearanceDNA) -> AppearanceDNA {
        var random = SimulationRandomStreams.npcStream(runSeed: seed, identity: "visual-inheritance-" + identity)
        let palette = PortraitSkin.allCases
        let a = palette.firstIndex(of: first.skin)!
        let b = palette.firstIndex(of: second.skin)!
        return AppearanceDNA(
            head: pick([first.head, second.head], using: &random),
            eyes: pick([first.eyes, second.eyes], using: &random),
            brows: pick([first.brows, second.brows], using: &random),
            nose: pick([first.nose, second.nose], using: &random),
            mouth: pick([first.mouth, second.mouth], using: &random),
            skin: palette[random.next(in: min(a, b)...max(a, b))],
            irisColor: pick([first.irisColor, second.irisColor], using: &random),
            naturalHairColor: pick([first.naturalHairColor, second.naturalHairColor], using: &random),
            freckles: pick([first.freckles, second.freckles], using: &random)
        )
    }

    static func styled(_ dna: AppearanceDNA, seed: UInt64, identity: String,
                       selection: AppearanceSelection = .init()) -> CharacterAppearance {
        var random = SimulationRandomStreams.npcStream(runSeed: seed, identity: "visual-style-" + identity)
        let generatedHair = pick(PortraitHair.allCases, using: &random)
        let generatedGlasses: PortraitGlasses = random.next(in: 1...100) <= 20 ? .round : .none
        let hair = selection.hair ?? generatedHair
        var glasses = selection.glasses ?? generatedGlasses
        if dna.head == .round && glasses == .angular { glasses = .round }
        return CharacterAppearance(dna: dna, style: AppearanceStyle(hair: hair, dye: selection.dye, glasses: glasses))
    }

    static func player(seed: UInt64, selection: AppearanceSelection = .init()) -> CharacterAppearance {
        let first = founder(seed: seed, identity: "parent-a")
        let second = founder(seed: seed, identity: "parent-b")
        let dna = inherited(seed: seed, identity: "player-\(selection.variant)", first: first, second: second)
        return styled(dna, seed: seed, identity: "player", selection: selection)
    }

    /// Origin contact keys are stable even when a biological parent lives
    /// elsewhere. A guardian's biological relationship is unspecified.
    static func populateStartingFamily(_ family: inout FamilyState, seed: UInt64) {
        let first = founder(seed: seed, identity: "parent-a")
        let second = founder(seed: seed, identity: "parent-b")
        let step = founder(seed: seed, identity: "step-parent")
        for index in family.contacts.indices {
            guard let member = family.contacts[index].startingMember else { continue }
            let dna: AppearanceDNA
            switch member.relation {
            case .mother, .father, .parent:
                dna = member.key == "origin-parent-a" ? first : second
            case .stepParent: dna = step
            case .stepSibling:
                dna = inherited(seed: seed, identity: member.key, first: step,
                                second: founder(seed: seed, identity: "step-other-parent"))
            case .halfSibling:
                dna = inherited(seed: seed, identity: member.key, first: first,
                                second: founder(seed: seed, identity: "half-other-parent"))
            case .olderSibling, .youngerSibling, .sibling, .twin:
                dna = inherited(seed: seed, identity: member.key, first: first, second: second)
            case .guardian:
                dna = founder(seed: seed, identity: member.key)
            }
            family.contacts[index].appearance = styled(dna, seed: seed, identity: member.key)
        }
    }
}
