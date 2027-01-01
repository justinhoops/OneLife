import SwiftUI

enum GamePresentation {
    case domain, detail, dialog, required, ending
    var dismissible: Bool { self != .required && self != .ending }
    var centered: Bool { self == .dialog || self == .required }
}

struct GamePanelHost<Destination: View>: View {
    let style: GamePresentation
    let close: () -> Void
    @ViewBuilder let destination: () -> Destination
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 510 || type.isAccessibilitySize
            let centered = style.centered
            let height = geometry.size.height * (compact || style == .ending ? 1 : style == .domain ? 0.82 : 0.92)
            ZStack(alignment: centered ? .center : .bottom) {
                GamePalette.scrim.ignoresSafeArea(edges: centered ? .all : [.top, .horizontal]).onTapGesture {
                    if style.dismissible { close() }
                }.accessibilityHidden(true)
                VStack(spacing: 0) {
                    if !centered && style.dismissible && !compact {
                        Capsule().fill(.secondary.opacity(0.28)).frame(width: 40, height: 4)
                            .frame(maxWidth: .infinity).frame(height: 21)
                            .contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance: 10).onEnded { value in
                                if value.translation.height > 42 { close() }
                            })
                            .accessibilityHidden(true)
                    }
                    destination()
                        .environment(\.gameDismiss, close)
                        .scrollContentBackground(.hidden)
                        .listSectionSpacing(12)
                        .listStyle(.insetGrouped)
                        .background(GamePalette.canvas)
                }
                .frame(width: centered ? min(460, geometry.size.width - (compact ? 12 : 32)) : geometry.size.width,
                       height: centered && !compact ? min(635, height) : height)
                .background(GamePalette.canvas)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: style == .ending ? 0 : 26,
                    bottomLeadingRadius: centered ? 26 : 0, bottomTrailingRadius: centered ? 26 : 0,
                    topTrailingRadius: style == .ending ? 0 : 26))
                .shadow(color: .black.opacity(0.14), radius: 18, y: -4)
                .accessibilityAction(.escape) { if style.dismissible { close() } }
                .transition(reduceMotion ? .opacity : centered ? .scale(scale: 0.96).combined(with: .opacity) : .move(edge: .bottom))
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(alignment: .bottom) {
                if !centered {
                    GamePalette.surface.frame(height: 2).background(GamePalette.surface.ignoresSafeArea(edges: .bottom))
                }
            }
        }
    }
}

private struct GameNavigationTitle: ViewModifier {
    let title: String
    @Environment(\.gameBack) private var back
    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(GamePalette.canvas, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(.headline.bold()).foregroundStyle(GamePalette.ink)
                        .lineLimit(1).minimumScaleFactor(0.8).accessibilityAddTraits(.isHeader)
                }
                if let back {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Back", systemImage: "chevron.left", action: back)
                    }
                }
            }
            .background(GamePalette.canvas)
    }
}

struct GameDialog<Content: View>: View {
    var fullScreen = false
    @ViewBuilder var content: () -> Content
    var body: some View {
        GeometryReader { bounds in
            ZStack {
                (fullScreen ? GamePalette.canvas : GamePalette.scrim)
                    .ignoresSafeArea().accessibilityHidden(true)
                ViewThatFits(in: .vertical) {
                    bodyContent.fixedSize(horizontal: false, vertical: true)
                    ScrollView { bodyContent }
                }
                .frame(maxWidth: min(414, bounds.size.width - 32))
                .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 26))
                .clipShape(RoundedRectangle(cornerRadius: 26))
                .shadow(color: .black.opacity(0.2), radius: 20, y: 9)
                .padding(.vertical, 10)
            }
            .frame(width: bounds.size.width, height: bounds.size.height)
        }
    }
    private var bodyContent: some View {
        VStack(spacing: 14) { content() }
            .multilineTextAlignment(.center)
            .padding(20)
            .frame(maxWidth: .infinity)
    }
}

struct GameChoiceStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline)
            .foregroundStyle(configuration.role == .destructive ? Color.white : configuration.role == .cancel ? GamePalette.ink : .white)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(configuration.role == .destructive ? Color.red : configuration.role == .cancel ? GamePalette.canvas : GamePalette.button,
                        in: RoundedRectangle(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension View {
    func gameObscured(_ hidden: Bool) -> some View {
        allowsHitTesting(!hidden)
            .accessibilityElement(children: hidden ? .ignore : .contain)
            .accessibilityHidden(true, isEnabled: hidden)
    }

    func gameTitle(_ title: String) -> some View { modifier(GameNavigationTitle(title: title)) }

    func gamePanel<Item: Identifiable, Destination: View>(
        item: Binding<Item?>, style: GamePresentation = .detail,
        @ViewBuilder destination: @escaping (Item) -> Destination
    ) -> some View {
        gameObscured(item.wrappedValue != nil)
            .overlay {
                if let value = item.wrappedValue {
                    GamePanelHost(style: style, close: { item.wrappedValue = nil }) {
                        destination(value).environment(\.gameBack, nil)
                    }.id(value.id)
                }
            }
    }

    func gameDecision<Actions: View, Message: View>(
        _ title: String, isPresented: Binding<Bool>,
        @ViewBuilder actions: @escaping () -> Actions, @ViewBuilder message: @escaping () -> Message
    ) -> some View {
        gameObscured(isPresented.wrappedValue)
            .overlay {
                if isPresented.wrappedValue {
                    GameDialog {
                        GameEmblem(symbol: "checkmark.seal.fill")
                        Text(title).font(.title2.bold())
                        message().font(.subheadline).foregroundStyle(.secondary)
                        VStack(spacing: 8) { actions() }.buttonStyle(GameChoiceStyle())
                    }.accessibilityAction(.escape) { isPresented.wrappedValue = false }
                }
            }
    }
}

private struct CareerDecision: ViewModifier {
    @Binding var action: DomainAction?
    @ObservedObject var simulator: LifeSimulator

    func body(content: Content) -> some View {
        content.gameObscured(action != nil)
            .overlay {
                if let action {
                    let career = simulator.state.career
                    let availability = simulator.availability(for: action)
                    GameDialog {
                        GameEmblem(symbol: action.id == .negotiateRaise ? "envelope.fill" : "briefcase.fill", size: 76)
                        Text("CAREER").font(.caption.bold()).tracking(1.2).foregroundStyle(GamePalette.ocean)
                        Text(action.id == .negotiateRaise ? "Ask for a raise?" : action.name + "?").font(.title2.bold())
                        Text(availability.reason ?? (action.id == .negotiateRaise
                            ? "Make your case for better pay. Negotiating builds leverage but adds stress. A raise isn’t guaranteed."
                            : action.shortDescription)).font(.subheadline).foregroundStyle(.secondary)
                        VStack(spacing: 10) {
                            LabeledContent("Current salary", value: MoneyText.exact(EconomyCalculator.projectedPay(simulator.state)))
                            Divider()
                            LabeledContent("Performance", value: "\(career.performance)%")
                            if action.id == .negotiateRaise {
                                LabeledContent("Leverage", value: "\(career.negotiationLeverage)")
                            }
                        }.font(.subheadline.bold()).padding().gameWash()
                        if availability == .available {
                            Button(action.name) {
                                self.action = nil
                                simulator.execute(action.id)
                            }.buttonStyle(GamePrimary()).accessibilityIdentifier("Confirm job action")
                        }
                        Button("Back") { self.action = nil }.frame(minHeight: 44)
                    }
                    .accessibilityAction(.escape) { self.action = nil }
                }
            }
    }
}
extension View {
    func careerDecision(_ action: Binding<DomainAction?>, simulator: LifeSimulator) -> some View {
        modifier(CareerDecision(action: action, simulator: simulator))
    }
}

// MARK: - Committed action feedback

/// The animated number is decorative; accessibility always reads the final
/// committed value, and Reduce Motion jumps straight to it.
struct CashCountingText: View {
    let amount: Int
    var startingAmount: Int? = nil
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.uiTestReduceMotion) private var uiTestReduceMotion
    @State private var display: Double?

    private var reduceMotion: Bool { accessibilityReduceMotion || uiTestReduceMotion }

    var body: some View {
        CurrencyFrame(value: reduceMotion ? Double(amount) : (display ?? Double(startingAmount ?? amount)), fallback: amount)
            .monospacedDigit()
            .accessibilityLabel(MoneyText.exact(amount))
            .task(id: amount) {
                guard !reduceMotion else { display = Double(amount); return }
                if display == nil { display = Double(startingAmount ?? amount) }
                // Let the starting value render before presenting the change.
                await Task.yield()
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.55)) { display = Double(amount) }
            }
            .onChange(of: reduceMotion) { _, reduced in
                if reduced { display = Double(amount) }
            }
    }

    private struct CurrencyFrame: View, Animatable {
        var value: Double
        let fallback: Int
        var animatableData: Double {
            get { value }
            set { value = newValue }
        }

        var body: some View {
            Text(MoneyText.exact(Int(exactly: value.rounded()) ?? fallback))
        }
    }
}

struct CashChangeCue: View {
    let receipt: CommittedActionFeedback
    /// A yearly sequence owns the number's timing; ordinary actions use the
    /// existing independent counter.
    var displayedAmount: Int? = nil

    private var gain: Bool { receipt.after.cash > receipt.before.cash }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { balance; Spacer(minLength: 4); swing }
            VStack(alignment: .leading, spacing: 4) { balance; swing }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Cash balance \(MoneyText.exact(receipt.after.cash)), \(gain ? "increased" : "decreased")")
        .accessibilityIdentifier("Committed cash change")
    }

    private var balance: some View {
        HStack(spacing: 5) {
            Image(systemName: "wallet.bifold.fill").foregroundStyle(.secondary)
            if let displayedAmount {
                Text(MoneyText.exact(displayedAmount)).monospacedDigit().font(.headline.bold())
            } else {
                CashCountingText(amount: receipt.after.cash, startingAmount: receipt.before.cash)
                    .font(.headline.bold())
            }
        }
    }

    private var swing: some View {
        StatChangeMark(delta: SemanticDelta(label: "Cash", value: gain ? 1 : -1, beneficial: gain))
    }
}

/// Direction and meaning remain visible without displaying a numeric change.
struct StatChangeMark: View {
    let delta: SemanticDelta
    var animate = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.uiTestReduceMotion) private var testReduceMotion
    @State private var settled = false
    @State private var highlighted = false

    private var tone: Color { delta.beneficial ? DossierTheme.teal : DossierTheme.rust }
    private var symbol: String {
        switch delta.label {
        case "Smart": "brain.head.profile"
        case "Cash": "banknote"
        case "Happy", "Bond": "heart.fill"
        case "Fun": "face.smiling"
        case "Health": "heart.text.square.fill"
        case "Looks": "person.crop.circle"
        case "Rep": "star.fill"
        case "Resentment": "bolt.heart"
        default: "sparkles"
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
            Text(delta.label).font(.caption.weight(.semibold))
            Image(systemName: delta.value > 0 ? "arrow.up" : "arrow.down")
                .font(.caption.bold())
        }
        .foregroundStyle(tone)
        .padding(.horizontal, 8).padding(.vertical, 5)
        .background(tone.opacity(highlighted ? 0.23 : 0.08), in: Capsule())
        .scaleEffect(settled || !animate || reduceMotion || testReduceMotion ? 1 : 0.82)
        .offset(y: settled || !animate || reduceMotion || testReduceMotion ? 0 : (delta.value > 0 ? 7 : -7))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(delta.directionDescription)
        .task {
            guard animate, !reduceMotion, !testReduceMotion else { settled = true; return }
            highlighted = true
            withAnimation(.spring(response: 0.32, dampingFraction: 0.68)) { settled = true }
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) { highlighted = false }
        }
    }
}

struct CommittedImpactIcons: View {
    let deltas: [SemanticDelta]
    var animate = true
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.uiTestReduceMotion) private var uiTestReduceMotion
    @State private var settled = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 9) { icons }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) { icons }
        }
        .accessibilityElement(children: .combine)
        .offset(y: settled || !animate || accessibilityReduceMotion || uiTestReduceMotion ? 0 : 8)
        .opacity(settled || !animate || accessibilityReduceMotion || uiTestReduceMotion ? 1 : 0.2)
        .task {
            guard animate, !accessibilityReduceMotion, !uiTestReduceMotion else { settled = true; return }
            withAnimation(.easeOut(duration: 0.26)) { settled = true }
        }
    }

    @ViewBuilder private var icons: some View {
            ForEach(deltas) { delta in
                StatChangeMark(delta: delta, animate: animate)
            }
    }

}

/// One brief, nonblocking result across all pages and detail panels. Exact
/// consequences stay available in the full journal and accessibility labels.
struct CommittedFeedbackCard: View {
    let receipt: CommittedActionFeedback
    var cashOnly = false

    private var cause: String? {
        guard let key = receipt.outcome.actionKey,
              let action = ActionID(rawValue: key) else { return nil }
        return DomainActionRegistry.action(for: action).name
    }

    static func icons(for receipt: CommittedActionFeedback) -> [SemanticDelta] {
        Array(receipt.deltas.semanticLines.filter { $0.label != "Cash" }
            .sorted { abs($0.value) == abs($1.value) ? $0.label < $1.label : abs($0.value) > abs($1.value) }
            .prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if !cashOnly {
                Text(receipt.outcome.headline)
                    .font(.subheadline.bold())
                    .accessibilityIdentifier("Committed feedback headline")
                if let cause, ActionFeedbackPolicy.weight(for: receipt) == .reaction,
                   cause.localizedCaseInsensitiveCompare(receipt.outcome.headline) != .orderedSame {
                    Label("After: \(cause)", systemImage: "arrow.turn.down.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DossierTheme.teal)
                }
                let detail = receipt.outcome.reactionNote ?? receipt.outcome.narrative
                if !detail.isEmpty {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                        .lineLimit(2)
                        .accessibilityIdentifier("Committed feedback narrative")
                }
                if let impact = receipt.outcome.impacts.first {
                    Text(impact.label).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                }
                let icons = Self.icons(for: receipt)
                if !icons.isEmpty { CommittedImpactIcons(deltas: icons) }
            }
            if receipt.cashChanged {
                CashChangeCue(receipt: receipt)
            }
        }
        .padding(12)
        .frame(maxWidth: 440, alignment: .leading)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(GamePalette.ink.opacity(0.12)))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Feedback Banner")
    }
}


// MARK: - Age Up presentation
/// An immutable projection of one completed year. The simulation has already
/// advanced, even while the old age or cash appears for a fraction of a second.
struct YearTurnSequence: Equatable {
    static let ageDuration = 0.22
    static let cashEnd = 0.76
    static let duration = 1.0

    let receipt: CommittedActionFeedback
    let fromAge: Int
    let toAge: Int

    init?(receipt: CommittedActionFeedback, fromAge: Int, toAge: Int) {
        guard toAge > fromAge, ActionFeedbackPolicy.weight(for: receipt) == .yearly else { return nil }
        self.receipt = receipt
        self.fromAge = fromAge
        self.toAge = toAge
    }

    // Each interval owns a different part of the presentation. Endpoints use
    // exact integers rather than round-tripping potentially large balances.
    func frame(at elapsed: TimeInterval) -> Frame {
        let age = progress(elapsed, start: 0, end: Self.ageDuration)
        let cash = progress(elapsed, start: Self.ageDuration, end: Self.cashEnd)
        let stats = progress(elapsed, start: Self.cashEnd, end: Self.duration)
        let amount: Int
        if cash <= 0 { amount = receipt.before.cash }
        else if cash >= 1 { amount = receipt.after.cash }
        else {
            let start = Double(receipt.before.cash)
            let end = Double(receipt.after.cash)
            amount = Int(exactly: (start + (end - start) * cash).rounded()) ?? receipt.after.cash
        }
        return Frame(ageProgress: age, cash: amount, statsProgress: stats)
    }

    private func progress(_ elapsed: TimeInterval, start: Double, end: Double) -> Double {
        let t = min(1, max(0, (elapsed - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }

    struct Frame: Equatable {
        let ageProgress: Double
        let cash: Int
        let statsProgress: Double
    }
}

/// A short, non-modal cue; there is no yearly recap to dismiss. Only the
/// playing card accepts a skip tap, and the final card is pass-through.
struct YearTurnCard: View {
    let sequence: YearTurnSequence
    let startedAt: Date
    let playing: Bool
    let skip: () -> Void

    var body: some View {
        Group {
            if playing {
                Button(action: skip) {
                    TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                        content(sequence.frame(at: context.date.timeIntervalSince(startedAt)))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(summary)
                .accessibilityHint("Skips the animation")
            } else {
                content(sequence.frame(at: YearTurnSequence.duration))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(summary)
            }
        }
        .padding(12)
        .frame(maxWidth: 440, alignment: .leading)
        .background(DossierTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(DossierTheme.line))
        .shadow(color: .black.opacity(0.13), radius: 7, y: 3)
        .accessibilityIdentifier("Year transition")
    }

    private var summary: String {
        var lines = ["Age \(sequence.toAge)", "Cash \(MoneyText.exact(sequence.receipt.after.cash))"]
        if sequence.receipt.cashChanged {
            lines.append(sequence.receipt.deltas.cash > 0 ? "Cash increased" : "Cash decreased")
        }
        lines += CommittedFeedbackCard.icons(for: sequence.receipt).map(\.directionDescription)
        return lines.joined(separator: ", ")
    }

    private func content(_ frame: YearTurnSequence.Frame) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label {
                    RollingYearAge(from: sequence.fromAge, to: sequence.toAge, progress: frame.ageProgress)
                } icon: {
                    Image(systemName: "book.fill").foregroundStyle(DossierTheme.teal)
                }
                .font(.headline.bold())
                Spacer(minLength: 4)
                if playing {
                    Text("Tap to skip").font(.caption).foregroundStyle(.secondary)
                }
            }
            if sequence.receipt.cashChanged {
                CashChangeCue(receipt: sequence.receipt, displayedAmount: frame.cash)
            } else {
                Label(MoneyText.exact(sequence.receipt.after.cash), systemImage: "wallet.bifold.fill")
                    .font(.headline.monospacedDigit())
                    .accessibilityLabel("Cash \(MoneyText.exact(sequence.receipt.after.cash))")
            }
            let impacts = CommittedFeedbackCard.icons(for: sequence.receipt)
            if !impacts.isEmpty {
                CommittedImpactIcons(deltas: impacts, animate: false)
                    .opacity(frame.statsProgress)
                    .offset(y: 6 * (1 - frame.statsProgress))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct RollingYearAge: View {
    let from: Int
    let to: Int
    let progress: Double

    var body: some View {
        // A fixed layout prevents a changing digit width from shifting the cash row.
        Text("Age \(to)")
            .foregroundStyle(.clear)
            .overlay {
                GeometryReader { geometry in
                    ZStack {
                        Text("Age \(from)")
                            .opacity(1 - progress)
                            .offset(y: -geometry.size.height * progress)
                        Text("Age \(to)")
                            .opacity(progress)
                            .offset(y: geometry.size.height * (1 - progress))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
                .clipped()
            }
            .monospacedDigit()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Age \(to)")
    }
}
