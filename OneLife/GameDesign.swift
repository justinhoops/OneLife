import SwiftUI

enum GamePalette {
    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }

    static let header = Color(red: 0.075, green: 0.23, blue: 0.38)
    static let button = Color(red: 0.095, green: 0.34, blue: 0.65)
    static let canvas = adaptive(0xFAF9F6, 0x141E2A)
    static let surface = adaptive(0xFFFFFF, 0x213042)
    static let ink = adaptive(0x17293F, 0xF3F6FF)
    static let ocean = adaptive(0x185AA1, 0x98C8FF)
    static let money = adaptive(0x09696E, 0x7ED6D9)
    static let people = adaptive(0x994572, 0xFFB0D2)
    static let activities = adaptive(0x8B5717, 0xFFCA83)
    static let health = adaptive(0x0A698B, 0x83D4F8)
    static let gold = Color(red: 1, green: 0.78, blue: 0.36)
    static let scrim = Color(red: 0.04, green: 0.085, blue: 0.16).opacity(0.48)
}

extension Domain {
    var gameColor: Color {
        switch self {
        case .school: GamePalette.ocean
        case .love: GamePalette.people
        case .cash: GamePalette.money
        case .health: GamePalette.health
        case .play: GamePalette.activities
        }
    }
}

extension EnvironmentValues {
    @Entry var gameColor: Color = GamePalette.ocean
    @Entry var gameDismiss: () -> Void = {}
    @Entry var gameBack: (() -> Void)? = nil
}

struct PortraitPlaceholder: View {
    var diameter: CGFloat = 56
    var body: some View {
        Image(systemName: "person.fill")
            .font(.system(size: diameter * 0.56, weight: .medium))
            .foregroundStyle(GamePalette.header)
            .frame(width: diameter, height: diameter)
            .background(Color(red: 1, green: 0.86, blue: 0.66), in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 2))
            .accessibilityHidden(true)
    }
}

struct GameEmblem: View {
    let symbol: String
    var size: CGFloat = 60
    @Environment(\.gameColor) private var color
    var body: some View {
        ZStack {
            Circle().fill(color.opacity(0.12))
            Image(systemName: symbol).font(.system(size: size * 0.51, weight: .bold))
                .symbolRenderingMode(.palette).foregroundStyle(color, GamePalette.gold, color.opacity(0.7))
            Image(systemName: "sparkle").foregroundStyle(GamePalette.gold)
                .font(.system(size: size * 0.25)).offset(x: size * 0.37, y: -size * 0.34)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct GameMeter: View {
    let title: String
    let value: Int
    var warning = false
    @Environment(\.gameColor) private var color
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Text(title)
                Spacer(minLength: 1)
                Text("\(value)%").bold().monospacedDigit()
            }.font(.caption)
            ProgressView(value: Double(min(100, max(0, value))), total: 100)
                .tint(warning && value >= 70 ? Color.red : warning ? .orange : color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(value) percent")
    }
}

struct GameRow: View {
    let icon: String
    let title: String
    var detail: String? = nil
    var hint: String? = nil
    var locked = false
    @Environment(\.gameColor) private var color
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.dossierStyle) private var dossier
    private var accent: Color { dossier ? DossierTheme.teal : color }
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(accent)
                .frame(width: 34, height: 34).background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 11))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.bold()).foregroundStyle(dossier ? DossierTheme.ink : GamePalette.ink)
                if let detail, !detail.isEmpty { Text(detail).font(.caption).foregroundStyle(dossier ? DossierTheme.muted : .secondary) }
                if type.isAccessibilitySize, let hint { Text(hint).font(.caption.bold()).foregroundStyle(accent) }
            }.fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if !type.isAccessibilitySize, let hint { Text(hint).font(.caption.bold()).foregroundStyle(accent) }
            Image(systemName: locked ? "lock.fill" : "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
        }
        .padding(.vertical, 9).padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 52)
        .contentShape(Rectangle())
    }
}

struct GamePrimary: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(enabled ? GamePalette.button : Color.secondary, in: RoundedRectangle(cornerRadius: 15))
            .shadow(color: GamePalette.header.opacity(0.32), radius: 0, y: configuration.isPressed ? 0 : 3)
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}

struct GameClose: View {
    @Environment(\.gameDismiss) private var close
    var body: some View {
        Button { close() } label: {
            Image(systemName: "xmark").font(.subheadline.bold()).frame(width: 34, height: 34)
                .background(GamePalette.surface, in: Circle())
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .accessibilityLabel("Close")
        .accessibilityIdentifier("Done")
    }
}

struct GameTabs: View {
    let selected: Domain?
    let inSchool: Bool
    let choose: (Domain) -> Void
    var body: some View {
        HStack(spacing: 5) {
            ForEach(Domain.primaryTabs) { item in
                let active = item == selected
                let label = item.displayTitle(attendsSchool: inSchool)
                Button { choose(item) } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.displaySymbol(attendsSchool: inSchool))
                            .font(.body.weight(.semibold))
                        Text(label).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? item.gameColor : GamePalette.ink.opacity(0.72))
                    .frame(maxWidth: .infinity, minHeight: 49)
                    .background(active ? item.gameColor.opacity(0.11) : .clear, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label)
                .accessibilityIdentifier("Domain \(item.title)")
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }.dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

struct CareerSummary: View {
    let state: LifeState
    var workplace = false
    @Environment(\.dynamicTypeSize) private var type
    private var career: CareerState { state.career }
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                GameEmblem(symbol: workplace ? "building.2.fill" : "briefcase.fill", size: 52)
                VStack(alignment: .leading, spacing: 4) {
                    Text(career.politics.flatMap { $0.active ? $0.office.title : nil }
                         ?? career.occupation?.title ?? career.rankTitle).font(.headline)
                    if workplace { Text(career.workplace.employer.title).font(.subheadline) }
                    Text("\(MoneyText.exact(career.annualIncome))/yr · \(career.tenure) years")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 20))
            layout {
                GameMeter(title: workplace ? "Security" : "Performance", value: workplace ? career.security : career.performance)
                GameMeter(title: "Burnout", value: career.burnout, warning: true)
            }
        }.padding(14).gameWash()
    }
}

struct PartnerSummary: View {
    let partner: PartnerState
    let age: Int
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.dossierStyle) private var dossier
    var body: some View {
        let person = DossierPersonVisual(partner: partner)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                DossierBondPortrait(person: person, diameter: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text(partner.name).font(.title3.bold())
                    Text("\(partner.stage.rawValue.capitalized) · \(max(0, age - partner.startedAge)) years")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Text("\(person.status) · Bond \(person.bond)%")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(person.tone.color)
                }
                Spacer(minLength: 0)
                if dossier { Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(DossierTheme.muted).accessibilityHidden(true) }
            }
            GameMeter(title: "Tension", value: partner.resentment, warning: true)
            if let note = partner.lastNote {
                Text(note).font(.subheadline).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(dossier && !type.isAccessibilitySize ? 2 : nil)
            }
        }.padding(14).gameWash()
    }
}

private struct GameWash: ViewModifier {
    @Environment(\.gameColor) private var color
    @Environment(\.dossierStyle) private var dossier
    func body(content: Content) -> some View {
        content
            .background(dossier ? DossierTheme.surface : color.opacity(0.095), in: RoundedRectangle(cornerRadius: dossier ? DossierTheme.radius : 18))
            .overlay(RoundedRectangle(cornerRadius: dossier ? DossierTheme.radius : 18)
                .strokeBorder(dossier ? DossierTheme.line : .clear, lineWidth: 1)
                .allowsHitTesting(false))
    }
}

private struct GameSurface: ViewModifier {
    @Environment(\.dossierStyle) private var dossier
    func body(content: Content) -> some View {
        content
            .background(dossier ? DossierTheme.surface : GamePalette.surface, in: RoundedRectangle(cornerRadius: dossier ? DossierTheme.radius : 17))
            .overlay(RoundedRectangle(cornerRadius: dossier ? DossierTheme.radius : 17)
                .strokeBorder(dossier ? DossierTheme.line : .clear, lineWidth: 1)
                .allowsHitTesting(false))
    }
}
extension View {
    func gameWash() -> some View { modifier(GameWash()) }
    func gameSurface() -> some View { modifier(GameSurface()) }
}

// MARK: - Optional Life Dossier presentation (no simulation or save dependencies)
enum DossierTheme {
    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 255) / 255,
                           green: CGFloat((hex >> 8) & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        })
    }
    static let paper = adaptive(0xF5F0E7, 0x242722)
    static let surface = adaptive(0xFFFCF6, 0x30352F)
    static let ink = adaptive(0x222824, 0xF5F0E7)
    static let muted = adaptive(0x555C54, 0xC3C9C0)
    static let line = adaptive(0xD9D1C3, 0x626B62)
    static let teal = adaptive(0x23685F, 0xA5D6C7)
    static let tealWash = adaptive(0xDCEAE3, 0x354B43)
    static let rust = adaptive(0xA0442F, 0xFFB5A1)
    static let attention = adaptive(0x80551B, 0xF0C478)
    static let ageUp = Color(red: 35/255, green: 104/255, blue: 95/255)
    static let dark = Color(red: 37/255, green: 45/255, blue: 41/255)
    static let onDark = Color(red: 249/255, green: 245/255, blue: 236/255)
    static let spacing: CGFloat = 12
    static let radius: CGFloat = 14
    static let target: CGFloat = 44
    static let chapter: Font = .system(.title2, design: .serif).weight(.bold)
    static let heading: Font = .system(.headline, design: .default).weight(.semibold)
    static let body: Font = .system(.body, design: .default)
    static let detail: Font = .system(.subheadline, design: .default)
    static let motion: Animation = .easeOut(duration: 0.18)
    static func symbol(for domain: Domain, enrolled: Bool) -> String {
        domain.displaySymbol(attendsSchool: enrolled)
    }
}
extension EnvironmentValues {
    @Entry var dossierStyle: Bool = false
}
struct DossierSurface: ViewModifier {
    var emphasized = false
    func body(content: Content) -> some View {
        content.padding(DossierTheme.spacing)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(emphasized ? DossierTheme.tealWash : DossierTheme.surface,
                        in: RoundedRectangle(cornerRadius: DossierTheme.radius))
            .overlay(RoundedRectangle(cornerRadius: DossierTheme.radius)
                .strokeBorder(DossierTheme.line, lineWidth: 1))
            .foregroundStyle(DossierTheme.ink)
    }
}
extension View {
    func dossierSurface(emphasized: Bool = false) -> some View {
        modifier(DossierSurface(emphasized: emphasized))
    }
}

/// Presentation only: the same domain owns education and employment.
enum DossierDestination {
    static func schoolTitle(in state: LifeState) -> String {
        if state.education.college.isEnrolled || state.education.recovery.isActive { return "Education" }
        if state.flags.attendsSchool { return "School" }
        return state.job.tier == .retired ? "Pursuits" : "Career"
    }
}

/// Keep the resolver's priority order while giving each domain one place
/// in the dashboard's attention summary.
enum DossierGlanceSelection {
    static func priorities(_ items: [WhatMattersItem]) -> [WhatMattersItem] {
        // General skill-building is available in the domain page. Keep the
        // dashboard for current pressures and commitments.
        let current: Set<String> = ["rec-f", "rec-h", "mort", "cash", "health", "love",
                                    "school", "school-focus", "cred", "recovery-education", "job", "play"]
        var domains = Set<Domain>()
        return Array(items.filter { current.contains($0.id) && domains.insert($0.domain).inserted }.prefix(3))
    }
}

struct DossierOverviewMetric: Identifiable, Equatable {
    let title: String
    let value: String
    var id: String { title }
}

enum DossierOverview {
    static func metrics(for domain: Domain, state: LifeState) -> [DossierOverviewMetric] {
        switch domain {
        case .cash:
            let monthly = EconomyCalculator.forecast(state).detail.expectedNet / 12
            return [
                .init(title: "Cash", value: MoneyText.compact(state.cash)),
                .init(title: "Monthly net", value: "\(monthly > 0 ? "+" : "")\(MoneyText.compact(monthly))"),
                .init(title: "Debt", value: MoneyText.compact(state.totalDebt))
            ]
        case .health:
            return [
                .init(title: "Health", value: "\(state.stats.health)%"),
                .init(title: "Physical", value: "\(state.health.physicalWellbeing)%"),
                .init(title: "Mental", value: "\(state.health.mentalWellbeing)%")
            ]
        case .school where state.education.college.isEnrolled:
            let college = state.education.college
            return [
                .init(title: "Credits", value: "\(college.credits)/\(college.creditTarget)"),
                .init(title: "Standing", value: "\(college.academicStanding)%"),
                .init(title: "Belonging", value: "\(college.campusBelonging)%")
            ]
        case .school where state.education.recovery.isActive:
            let recovery = state.education.recovery
            return [.init(title: "Progress", value: "\(recovery.progress)/\(recovery.target)")]
        case .school where state.flags.attendsSchool:
            return [
                .init(title: "Smarts", value: "\(state.stats.school)%"),
                .init(title: "Standing", value: "\(state.education.academicStanding)%"),
                .init(title: "Belonging", value: "\(state.education.schoolBelonging)%")
            ]
        case .school where state.job.tier == .retired:
            return [
                .init(title: "Retirement readiness", value: "\(state.career.retirementReadiness)%"),
                .init(title: "Savings", value: MoneyText.compact(state.finance.retirementBalance)),
                .init(title: "Fun", value: "\(state.stats.play)%")
            ]
        case .school:
            return [
                .init(title: "Performance", value: "\(state.career.performance)%"),
                .init(title: "Workload", value: "\(state.career.workload)%"),
                .init(title: "Burnout", value: "\(state.career.burnout)%")
            ]
        case .love:
            return [
                .init(title: "Connection", value: "\(state.stats.love)%"),
                .init(title: "Dependents", value: "\(state.family.dependentLoad)"),
                .init(title: "Care load", value: "\(state.family.caregivingLoad)%")
            ]
        case .play:
            return [
                .init(title: "Fun", value: "\(state.stats.play)%"),
                .init(title: "Happiness", value: "\(state.stats.happy)%")
            ]
        }
    }
}

struct DossierOverviewStrip: View {
    let metrics: [DossierOverviewMetric]
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        VStack(alignment: .leading, spacing: 8) {
            Text("At a glance").font(DossierTheme.heading).accessibilityAddTraits(.isHeader)
            layout {
                ForEach(metrics) { metric in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(metric.title).font(.caption).foregroundStyle(DossierTheme.muted)
                        Text(metric.value).font(.headline.monospacedDigit())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("Overview \(metric.title)")
                }
            }
        }
        .dossierSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Domain overview")
    }
}

/// Five destinations are real entry points. At large type sizes labels remain
/// scalable and the pill scrolls horizontally rather than shrinking them.
struct DossierDock: View {
    let selected: Domain?
    let enrolled: Bool
    let home: () -> Void
    let choose: (Domain) -> Void
    var schoolTitle: String? = nil
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) { tabs }
            ScrollView(.horizontal) {
                HStack(spacing: 2) { tabs }
            }
            .accessibilityIdentifier("Primary navigation scroll")
        }
        .padding(5)
        .background(DossierTheme.surface, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(DossierTheme.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 7, y: 3)
        .accessibilityElement(children: .contain)
    }
    @ViewBuilder private var tabs: some View {
        tab("Life", symbol: "book.closed", active: selected == nil, id: "Domain Life", action: home)
        ForEach(Domain.primaryTabs) { domain in
            tab(domain == .school ? (schoolTitle ?? domain.displayTitle(attendsSchool: enrolled)) : domain.displayTitle(attendsSchool: enrolled),
                symbol: DossierTheme.symbol(for: domain, enrolled: enrolled),
                active: selected == domain, id: "Domain \(domain.title)") { choose(domain) }
        }
    }
    private func tab(_ label: String, symbol: String, active: Bool, id: String,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol).font(.body.weight(.semibold)).accessibilityHidden(true)
                Text(label).font(.caption.weight(.semibold)).fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 4)
            .frame(minWidth: DossierTheme.target, minHeight: DossierTheme.target)
            .frame(maxWidth: .infinity)
            .foregroundStyle(active ? DossierTheme.teal : DossierTheme.ink)
            .background(active ? DossierTheme.tealWash : .clear, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .strokeBorder(active ? DossierTheme.teal : .clear, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}

/// Presentation-only relationship tone. Ring length is bond, not mood; the
/// colour never changes the underlying score.
enum DossierRelationshipTone: Equatable {
    case positive, neutral, caution, danger

    var color: Color {
        switch self {
        case .positive: DossierTheme.teal
        case .neutral: DossierTheme.muted
        case .caution: DossierTheme.attention
        case .danger: DossierTheme.rust
        }
    }
}

struct DossierPersonVisual: Identifiable, Equatable {
    let reference: PersonReference
    let name: String
    let role: String
    let bond: Int
    let status: String
    let tone: DossierRelationshipTone

    var id: PersonReference { reference }
    var key: String {
        switch reference {
        case .partner: "partner"
        case .cast(let id): "cast-\(id)"
        case .family(let id): "family-\(id)"
        case .child(let id): "child-\(id)"
        }
    }
    var accessibilitySummary: String { "\(name), \(role), \(status), bond \(bond) percent" }

    init(partner: PartnerState) {
        reference = .partner; name = partner.name; role = "Partner"
        bond = partner.bond; status = partner.mood.title
        tone = switch partner.mood {
        case .close: .positive
        case .steady: .neutral
        case .uneasy: .caution
        case .fractured: .danger
        }
    }

    init(npc: NPCState) {
        reference = .cast(npc.memberID); name = npc.name; role = npc.role.title
        bond = npc.bond; status = npc.relationshipTone.title + (npc.activity == .dormant ? " · Offstage" : "")
        tone = switch npc.relationshipTone {
        case .close, .warm: .positive
        case .neutral: .neutral
        case .strained: .caution
        case .hostile: .danger
        }
    }

    init(contact: FamilyContact) {
        reference = .family(contact.id); name = contact.name; role = contact.role.rawValue.capitalized
        bond = contact.bond; status = contact.stance.rawValue.capitalized
        tone = switch contact.stance {
        case .warm: .positive
        case .neutral: .neutral
        case .strained: .caution
        case .estranged: .danger
        }
    }

    init(child: ChildState) {
        reference = .child(child.id); name = child.name; role = "Child"
        bond = child.bond; status = "Age \(child.age)"
        tone = .neutral // Children have bond, but no canonical current mood.
    }

    static func focusOptions(in state: LifeState) -> [Self] {
        let people = state.npcs.all
        var result = state.partner.map { [Self(partner: $0)] } ?? []
        result.append(contentsOf: people.filter { $0.activity != .dormant }.map { Self(npc: $0) })
        result.append(contentsOf: state.family.contacts.map { Self(contact: $0) })
        result.append(contentsOf: state.family.children.filter { !$0.dependent }.map { Self(child: $0) })
        result.append(contentsOf: people.filter { $0.activity == .dormant }.map { Self(npc: $0) })
        return result
    }
}

/// Intentional generic face until original character artwork is introduced.
/// Colour and arc are read directly from the current presentation snapshot.
struct DossierBondPortrait: View {
    let person: DossierPersonVisual
    var diameter: CGFloat = 52
    var body: some View {
        ZStack {
            Circle().fill(DossierTheme.tealWash)
                .padding(6)
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: diameter * 0.62, weight: .regular))
                .foregroundStyle(DossierTheme.ink.opacity(0.78))
            Circle().strokeBorder(DossierTheme.line, lineWidth: 4)
            Circle().trim(from: 0, to: CGFloat(min(100, max(0, person.bond))) / 100)
                .stroke(person.tone.color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(2)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

struct DossierPersonFocusTile: View {
    let person: DossierPersonVisual
    let selected: Bool
    let select: () -> Void
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        Button(action: select) {
            VStack(spacing: 4) {
                DossierBondPortrait(person: person)
                Text(person.name).font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(person.role).font(.caption).foregroundStyle(DossierTheme.muted)
                Text(person.status).font(.caption.weight(.medium)).foregroundStyle(person.tone.color)
                Text("\(person.bond)% bond").font(.caption2.monospacedDigit()).foregroundStyle(DossierTheme.muted)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8).padding(.vertical, 8)
            .frame(width: type.isAccessibilitySize ? 180 : 112)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(selected ? DossierTheme.tealWash : DossierTheme.surface, in: RoundedRectangle(cornerRadius: DossierTheme.radius))
            .overlay(RoundedRectangle(cornerRadius: DossierTheme.radius)
                .strokeBorder(selected ? DossierTheme.teal : DossierTheme.line, lineWidth: selected ? 2 : 1))
            .foregroundStyle(DossierTheme.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(person.accessibilitySummary)
        .accessibilityHint("Selects this person for compatible actions")
        .accessibilityIdentifier("Person focus \(person.key)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

enum DossierActionVisual {
    static func symbol(for action: DomainAction, fallback: String) -> String {
        switch action.id {
        case .study, .focusGrades, .filmStudy: "book.fill"
        case .attendClass, .returnToEducation, .applyToCollege: "graduationcap.fill"
        case .joinClub, .findYourPeople, .networkContacts, .buildProfessionalNetwork, .seeFriends: "person.2.fill"
        case .chooseSchoolSport, .extraPractice, .strengthWork, .exercise, .trainHard: "figure.run"
        case .skillCourse, .developSkill, .pursueCertification: "lightbulb.fill"
        case .jobSearch, .testJobMarket: "magnifyingglass"
        case .workShift, .acceptOvertime, .takePartTimeWork: "clock.fill"
        case .budget, .payDebt, .negotiateDebt, .adjustRetirement: "banknote.fill"
        case .pursuePromotion, .negotiateRaise, .applyForBetterWork: "chart.line.uptrend.xyaxis"
        case .reachOut, .callChildWithoutAdvice, .buildWorkplaceRelationship: "bubble.left.and.bubble.right.fill"
        case .goOnDate, .deepenCommitment, .marry: "heart.fill"
        case .repairConflict, .addressJealousy, .askPartnerForHelp: "heart.text.square.fill"
        case .familyDinner: "fork.knife"
        case .pursueHobby: "paintpalette.fill"
        case .party: "music.note"
        case .quietNight, .rest, .protectSleepTonight: "moon.stars.fill"
        case .seekCare, .preventiveCare, .manageCondition: "cross.case.fill"
        case .therapySupport, .mentalHealthDay: "brain.head.profile"
        case .buyHome, .sellOrDownsize: "house.fill"
        default: fallback
        }
    }

    static func preview(for action: DomainAction) -> String {
        let lines = action.displayEffectPreviewLines.prefix(2)
        return lines.isEmpty ? action.shortDescription : "Est. " + lines.joined(separator: " · ")
    }
}

struct DossierActionRow: View {
    let title: String
    var symbol: String = "circle"
    let detail: String
    let availability: Availability
    let preview: Bool

    private var locked: Bool { availability != .available }
    private var tone: Color { locked ? DossierTheme.rust : DossierTheme.teal }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tone)
                .frame(width: 44, height: 44)
                .background(tone.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let reason = availability.reason {
                    Label("Locked", systemImage: "lock.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(DossierTheme.rust)
                    Text(reason).font(DossierTheme.detail)
                        .foregroundStyle(DossierTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(detail).font(DossierTheme.detail).foregroundStyle(DossierTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: locked ? "chevron.right" : preview ? "eye" : "arrow.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(tone)
                .padding(.top, 5)
                .accessibilityHidden(true)
        }
        .frame(minHeight: DossierTheme.target, alignment: .leading)
        .dossierSurface()
        .contentShape(Rectangle())
    }
}

// Display-only narrative compression. History IDs and the underlying ledger
// remain intact; a repeated routine is represented by one row and its count.
struct LifeFeedBeat: Identifiable, Equatable {
    let entry: HistoryEntry
    var count = 1
    var id: UInt64 { entry.id }

    var authored: Bool {
        guard let eventID = entry.eventID else { return false }
        return DossierEventCue.isAuthored(eventID)
    }

    var cause: String? {
        if let choice = entry.choiceTitle { return "Chose: " + choice }
        guard routineKey == nil, entry.reactionNote != nil, let key = entry.actionKey,
              let action = ActionID(rawValue: key) else { return nil }
        return "After: " + DomainActionRegistry.action(for: action).name
    }

    var routineKey: String? {
        guard entry.yearSummary == nil, entry.eventID == nil,
              entry.reactionNote == nil || entry.actionKey == ActionID.pursueHobby.rawValue,
              !LifeTimelineResolver.isMilestone(entry),
              entry.deltas.health > -12, entry.deltas.bond > -12,
              let key = entry.actionKey, ActionID(rawValue: key) != nil else { return nil }
        return key
    }
}

struct LifeFeedChapter: Identifiable, Equatable {
    let age: Int
    var summary: YearSummary?
    var beats: [LifeFeedBeat]
    var id: Int { age }
}

enum DossierStorySelector {
    static func chapters(_ history: [HistoryEntry], latest: YearSummary?, age: Int,
                         chapterLimit: Int = 4, rowLimit: Int = 12) -> [LifeFeedChapter] {
        // The hot recent-history window arrives newest-first.
        let byAge = Dictionary(grouping: history, by: \.age)
        var ages = Set(byAge.keys)
        ages.insert(age)
        if let latest { ages.insert(latest.age > 0 ? latest.age : age) }
        var remaining = max(0, rowLimit)
        return ages.sorted(by: >).prefix(max(0, chapterLimit)).map { chapterAge in
            let entries = byAge[chapterAge] ?? []
            let newestSummary = entries.first(where: { $0.yearSummary != nil })
            let currentSummary = latest.flatMap { ($0.age == chapterAge || ($0.age == 0 && chapterAge == age)) ? $0 : nil }
            var beats: [LifeFeedBeat] = []
            var routineIndices: [String: Int] = [:]
            for entry in entries {
                // A yearly decision is a story beat; the accumulated annual
                // summary is rendered once, independently of decision count.
                if entry.yearSummary != nil && entry.eventID == nil && entry.id == newestSummary?.id { continue }
                var beat = LifeFeedBeat(entry: entry)
                if let key = beat.routineKey, let index = routineIndices[key] {
                    beats[index].count += 1
                    continue
                }
                if let key = beat.routineKey { routineIndices[key] = beats.count }
                beat.count = 1
                beats.append(beat)
            }
            // Consequential beats get first claim on available space, then
            // recent routine groups. Keep the original chronological order.
            let selected = Set((beats.filter { $0.routineKey == nil } +
                                beats.filter { $0.routineKey != nil }).prefix(remaining).map(\.id))
            let visible = beats.filter { selected.contains($0.id) }
            remaining -= visible.count
            return LifeFeedChapter(age: chapterAge, summary: currentSummary ?? newestSummary?.yearSummary, beats: visible)
        }
    }

    static func highlights(_ summary: YearSummary) -> [String] {
        var candidates: [String] = []
        if let warning = summary.mortalityWarning { candidates.append(warning) }
        if let news = summary.worldNews {
            if news.headline != summary.headline { candidates.append(news.headline) }
            candidates.append(news.detail)
        }
        if let stage = summary.stageTransition { candidates.append(stage) }
        // Age and stage boilerplate aren't meaningful developments.
        candidates += summary.developments.map(\.text).filter {
            !$0.hasPrefix("Age ") && !$0.hasPrefix("Stage ")
        }
        if let silence = summary.silenceNote { candidates.append(silence) }
        if let focus = summary.focusNote { candidates.append(focus) }
        candidates += YearSummarySystem.rankedImpacts(summary.deltas, limit: 2).map {
            $0.label == "Cash" ? "Cash " + ($0.value > 0 ? "+" : "") + MoneyText.exact($0.value) : $0.text
        }
        var seen: Set<String> = [summary.headline.lowercased()]
        return Array(candidates.filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }.prefix(2))
    }

    // Legacy callers can still request the curated representative entries.
    static func entries(_ history: [HistoryEntry], limit: Int = 8) -> [HistoryEntry] {
        var seen = Set<String>()
        return Array(history.filter { entry in
            guard let key = LifeFeedBeat(entry: entry).routineKey else { return true }
            return seen.insert("\(entry.age):\(key)").inserted
        }.prefix(limit))
    }
}

// The event's instant/yearly kind is independent of its provenance.
struct DossierEventCue {
    let title: String
    let isStatic: Bool
    private static let authoredIDs = Set(LifeEventRegistry.all.map(\.id)).union(BundledLifeContentRegistry.allEventIDs)
    static func isAuthored(_ eventID: String) -> Bool { authoredIDs.contains(eventID) }

    static func resolve(_ event: PresentedEvent, state: LifeState) -> Self? {
        if isAuthored(event.id) {
            return Self(title: "Authored event", isStatic: true)
        }
        if event.id.hasPrefix("milestone-") || event.id.hasPrefix("education-milestone-") ||
            event.id.hasPrefix("high-school-graduation") {
            return Self(title: "Milestone", isStatic: true)
        }
        if event.isPartnerEvent, let partner = state.partner {
            return Self(title: "Relationship reaction · \(partner.name)", isStatic: false)
        }
        if let id = event.choices.compactMap(\.castMemberID).first,
           let person = state.npcs.member(id: id) {
            return Self(title: "Situation involving \(person.name)", isStatic: false)
        }
        if event.choices.contains(where: { $0.familyContactID != nil }) {
            return Self(title: "Family situation", isStatic: false)
        }
        return nil
    }
}
