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
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(color)
                .frame(width: 34, height: 34).background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 11))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.bold()).foregroundStyle(GamePalette.ink)
                if let detail, !detail.isEmpty { Text(detail).font(.caption).foregroundStyle(.secondary) }
                if type.isAccessibilitySize, let hint { Text(hint).font(.caption.bold()).foregroundStyle(color) }
            }.fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if !type.isAccessibilitySize, let hint { Text(hint).font(.caption.bold()).foregroundStyle(color) }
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
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                PortraitPlaceholder()
                VStack(alignment: .leading, spacing: 4) {
                    Text(partner.name).font(.title3.bold())
                    Text("\(partner.stage.rawValue.capitalized) · \(max(0, age - partner.startedAge)) years")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 20))
            layout {
                GameMeter(title: "Bond", value: partner.bond)
                GameMeter(title: "Tension", value: partner.resentment, warning: true)
            }
            if let note = partner.lastNote { Text(note).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading) }
        }.padding(14).gameWash()
    }
}

private struct GameWash: ViewModifier {
    @Environment(\.gameColor) private var color
    func body(content: Content) -> some View {
        content.background(color.opacity(0.095), in: RoundedRectangle(cornerRadius: 18))
    }
}
extension View {
    func gameWash() -> some View { modifier(GameWash()) }
    func gameSurface() -> some View {
        background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 17))
    }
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
    static let ageUp = Color(red: 160/255, green: 68/255, blue: 47/255)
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

/// Five destinations are real entry points. At large type sizes labels remain
/// scalable and the pill scrolls horizontally rather than shrinking them.
struct DossierDock: View {
    let selected: Domain?
    let enrolled: Bool
    let home: () -> Void
    let choose: (Domain) -> Void
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) { tabs }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) { tabs }
            }
        }
        .padding(5)
        .background(DossierTheme.surface, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(DossierTheme.line, lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
    @ViewBuilder private var tabs: some View {
        tab("Life", symbol: "book.closed", active: selected == nil, id: "Domain Life", action: home)
        ForEach(Domain.primaryTabs) { domain in
            tab(domain.displayTitle(attendsSchool: enrolled),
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

struct DossierActionRow: View {
    let title: String
    let detail: String
    let availability: Availability
    let preview: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(DossierTheme.heading)
                    Spacer(minLength: 8)
                    stateLabel
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(DossierTheme.heading)
                    stateLabel
                }
            }
            Text(detail).font(DossierTheme.detail).foregroundStyle(DossierTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: DossierTheme.target, alignment: .leading)
        .dossierSurface()
        .contentShape(Rectangle())
    }
    private var stateLabel: some View {
        Label(availability == .available ? (preview ? "Preview" : "Ready") : "Locked",
              systemImage: availability == .available ? (preview ? "eye" : "checkmark.circle") : "lock")
            .font(.caption.weight(.semibold))
            .foregroundStyle(availability == .available ? DossierTheme.teal : DossierTheme.rust)
            .fixedSize(horizontal: true, vertical: false)
    }
}

// Display-only curation: retain the newest ordinary beat per action and age.
// Full journal and simulation history remain unchanged.
enum DossierStorySelector {
    static func entries(_ history: [HistoryEntry], limit: Int = 8) -> [HistoryEntry] {
        var seen = Set<String>()
        return Array(history.filter { entry in
            guard !LifeTimelineResolver.isMilestone(entry), entry.yearSummary == nil,
                  let key = entry.actionKey, ActionID(rawValue: key) != nil else { return true }
            return seen.insert("\(entry.age):\(key)").inserted
        }.prefix(limit))
    }
}

// The event's instant/yearly kind is independent of its provenance.
struct DossierEventCue {
    let title: String
    let isStatic: Bool
    static func resolve(_ event: PresentedEvent, state: LifeState) -> Self? {
        if LifeEventRegistry.all.contains(where: { $0.id == event.id }) ||
            BundledLifeContentRegistry.eventIDs.contains(event.id) {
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
