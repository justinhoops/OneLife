import SwiftUI

struct VitalityBar: View {
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let state: LifeState
    let openHealth: () -> Void
    let openLedger: () -> Void
    let openJournal: () -> Void
    var feedback: CommittedActionFeedback? = nil

    private var healthColor: Color {
        if state.recovery?.kind == .health || state.mortalityPressure == .critical || state.stats.health < 30 { return .red }
        if state.mortalityPressure == .vulnerable || state.stats.health < 50 { return .orange }
        return .primary
    }

    var body: some View {
        let stacked = type.isAccessibilitySize && verticalSizeClass != .compact
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 2)) : AnyLayout(HStackLayout(spacing: 4))
        layout {
            metric("Net worth", MoneyText.compact(state.netWorth), "banknote",
                   state.netWorth < 0 ? .red : .primary, openLedger)
                .accessibilityValue(MoneyText.exact(state.netWorth))
                .accessibilityHint("Opens the household ledger")
                .accessibilityIdentifier("Net worth")
            metric("Health", "\(state.stats.health)%", "heart", healthColor, openHealth)
                .modifier(VitalityPulse(trigger: feedback?.deltas.health == 0 ? nil : feedback?.id,
                                        beneficial: (feedback?.deltas.health ?? 0) > 0))
                .accessibilityValue("\(state.stats.health) percent, \(state.recovery?.kind == .health ? "Recovery required" : state.mortalityPressure.title)")
                .accessibilityHint("Opens health actions")
                .accessibilityIdentifier("Health actions")
            metric("Age", "\(state.character.age)", "calendar", .primary, openJournal)
                .modifier(VitalityPulse(trigger: feedback?.outcome.isYearly == true ? feedback?.id : nil,
                                        beneficial: true))
                .accessibilityHint("Opens the journal")
                .accessibilityIdentifier("Age")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Vitality bar")
    }

    private func metric(_ title: String, _ value: String, _ symbol: String, _ tone: Color,
                        _ open: @escaping () -> Void) -> some View {
        Button(action: open) {
            Group {
                if type.isAccessibilitySize && verticalSizeClass != .compact {
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            Label(title, systemImage: symbol).font(.body)
                            Spacer(minLength: 4)
                            Text(value).font(.headline.monospacedDigit()).foregroundStyle(tone)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Label(title, systemImage: symbol).font(.body)
                            Text(value).font(.headline.monospacedDigit()).foregroundStyle(tone)
                        }
                    }
                } else {
                    VStack(spacing: 1) {
                        Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
                        Text(value).font(.headline.monospacedDigit()).foregroundStyle(tone)
                    }
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

private struct VitalityPulse: ViewModifier {
    let trigger: UInt64?
    let beneficial: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.uiTestReduceMotion) private var testReduceMotion
    @State private var highlighted = false

    func body(content: Content) -> some View {
        content
            .background((beneficial ? DossierTheme.teal : DossierTheme.rust)
                .opacity(highlighted ? 0.18 : 0), in: RoundedRectangle(cornerRadius: 12))
            .task(id: trigger) {
                guard trigger != nil, !reduceMotion, !testReduceMotion else {
                    highlighted = false
                    return
                }
                highlighted = true
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.4)) { highlighted = false }
            }
    }
}
