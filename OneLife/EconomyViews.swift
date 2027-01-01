import SwiftUI

struct EconomyHouseholdView: View {
    @ObservedObject var simulator: LifeSimulator
    var openAssets: () -> Void
    @Environment(\.gameDismiss) private var dismiss
    private var state: LifeState { simulator.state }

    private func budgetRow(_ label: String, _ amount: Int, id: String) -> some View {
        let value = MoneyText.exact(amount)
        return LabeledContent(label, value: value)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(label))
            .accessibilityValue(Text(value))
            .accessibilityIdentifier(id)
    }

    var body: some View {
        let forecast = EconomyCalculator.forecast(state).detail
        NavigationStack {
            List {
                Section("Expected next year") {
                    HStack(spacing: 12) {
                        GameEmblem(symbol: "banknote.fill", size: 48)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Monthly surplus / shortfall").font(.subheadline.bold())
                            Text(MoneyText.exact(forecast.expectedNet / 12))
                                .font(.title2.bold().monospacedDigit())
                                .foregroundStyle(forecast.expectedNet < 0 ? Color.red : forecast.expectedNet > 0 ? Color.green : GamePalette.ink)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).gameWash().listRowInsets(EdgeInsets())
                    LabeledContent("Available cash") { CashCountingText(amount: state.cash) }
                    LabeledContent("Annual surplus / shortfall", value: MoneyText.exact(forecast.expectedNet))
                    if state.career.track == .freelance {
                        let range = EconomyCalculator.earningsRange(state)
                        LabeledContent("Expected work income range", value: "\(MoneyText.exact(range.lowerBound))–\(MoneyText.exact(range.upperBound))")
                    }
                    LabeledContent("Net worth", value: MoneyText.exact(state.netWorth))
                    Text("Age Up settles one year automatically. Income and rent are estimates; work, tenants, and world conditions can change them.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if let home = state.world.residence, let market = home.economy, state.character.age >= 18 {
                    Section("Local budget · \(home.summary)") {
                        budgetRow("Expected annual pay", forecast.earnings, id: "Regional Pay")
                        if state.assets.primaryProperty == nil {
                            let rent = EconomyCalculator.annualRent(world: WorldSystem.modifiers(for: state.world),
                                                                    temporary: state.finance.economy.temporaryHousing)
                            budgetRow("Monthly rent", rent / 12, id: "Regional Rent")
                        }
                        LabeledContent("Annual essentials", value: MoneyText.exact(forecast.essentials))
                        LabeledContent("Estimated taxes", value: MoneyText.exact(forecast.totalTaxes))
                        budgetRow("State tax included", forecast.stateIncomeTax ?? 0, id: "Regional Tax")
                        Text("Game rate of \(market.incomeTaxPercent)% above \(MoneyText.exact(EconomyPolicy.incomeAllowance)) per earner. Wages and rental income count toward the threshold.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                if let actual = state.finance.annualLedger.economy {
                    Section("Last completed settlement") {
                        LabeledContent("Work earnings", value: MoneyText.exact(actual.earnings + (actual.extraEarnings ?? 0)))
                        LabeledContent("Partner earnings", value: MoneyText.exact(actual.partnerEarnings))
                        LabeledContent("Support and pension", value: MoneyText.exact(actual.support + actual.pension))
                        LabeledContent("Rental income", value: MoneyText.exact(actual.rentalIncome))
                        LabeledContent("Taxes for the year", value: MoneyText.exact(actual.totalTaxes))
                        if let stateTax = actual.stateIncomeTax {
                            LabeledContent("State tax included", value: MoneyText.exact(stateTax))
                        }
                        LabeledContent("Tax paid / refund at settlement", value: MoneyText.exact(actual.taxReconciliation))
                        LabeledContent("Extra-work withholding already paid", value: MoneyText.exact(actual.withholdingPaid ?? 0))
                        LabeledContent("Essential costs paid", value: MoneyText.exact(actual.essentialPaid ?? actual.essentials))
                        LabeledContent("Property operating costs paid", value: MoneyText.exact(actual.operatingPaid ?? 0))
                        LabeledContent("Primary housing paid", value: MoneyText.exact(actual.primaryHousing))
                        LabeledContent("Other property payments", value: MoneyText.exact(actual.secondaryHousing))
                        if let upkeep = actual.vehicleUpkeepPaid, upkeep > 0 || (actual.vehicleUpkeepDue ?? 0) > 0 {
                            LabeledContent("Vehicle upkeep paid / due", value: "\(MoneyText.exact(upkeep)) / \(MoneyText.exact(actual.vehicleUpkeepDue ?? upkeep))")
                        }
                        LabeledContent("Debt principal paid", value: MoneyText.exact(actual.principal))
                        LabeledContent("Interest paid", value: MoneyText.exact(actual.interest))
                        Text("Principal and interest explain the payments above; they are not extra charges.").font(.caption)
                        LabeledContent("Unpaid obligations", value: MoneyText.exact(actual.unpaid))
                        LabeledContent("Retirement saved / drawn", value: "\(MoneyText.exact(actual.retirementContribution)) / \(MoneyText.exact(actual.retirementDraw))")
                        LabeledContent("Cash change", value: MoneyText.exact(actual.closingCash - actual.openingCash))
                    }
                }
                Section("Debt and future") {
                    LabeledContent("Student debt · 6%", value: MoneyText.exact(state.finance.studentDebt))
                    LabeledContent("Consumer debt · 18%", value: MoneyText.exact(state.finance.consumerDebt))
                    LabeledContent("Medical debt · 0%", value: MoneyText.exact(state.finance.medicalDebt))
                    LabeledContent("Mortgages", value: MoneyText.exact(state.assets.totalMortgageDebt))
                    LabeledContent("Retirement savings", value: MoneyText.exact(state.finance.retirementBalance))
                    LabeledContent("Contribution choice", value: "\(state.finance.retirementContributionPercent)%")
                    Text("Taxes, benefits, and debt relief use fictional game rules.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Assets") {
                    Button(action: openAssets) {
                        Label("Asset shop and ownership", systemImage: "shippingbox.fill")
                    }
                    LabeledContent("Portfolio value", value: MoneyText.exact(state.assets.totalValue))
                    LabeledContent("Items and properties owned", value: "\(state.assets.ownedCount)")
                }
                Section("Recovery choices") {
                    if state.finance.economy.temporaryHousing { Text("Temporary accommodation costs 60% of standard rent while you rebuild.") }
                    if state.finance.economy.workoutYearsRemaining > 0 {
                        Text("Debt workout: \(state.finance.economy.workoutYearsRemaining) years remaining. Included interest is frozen; purchases and retirement contributions are paused.")
                    }
                    recoveryButton(.budget)
                    if state.assets.primaryProperty != nil { recoveryButton(.sellOrDownsize) }
                    if FinanceSystem.workoutEligible(state) { recoveryButton(.negotiateDebt) }
                    Text("Money trouble does not end a life. Missed obligations remain recorded.").font(.caption)
                }
            }
            .gameTitle("Household Ledger")
            .toolbar { GameClose() }
        }
    }
    private func recoveryButton(_ id: ActionID) -> some View {
        let action = DomainActionRegistry.action(for: id)
        return Button(action.name) {
            _ = simulator.execute(id)
            if id == .negotiateDebt { dismiss() }
        }
        .accessibilityIdentifier("Economy recovery \(id.rawValue)")
        .disabled(simulator.availability(for: action) != .available)
    }
}

struct EconomyConversionView: View {
    @ObservedObject var simulator: LifeSimulator
    @Environment(\.gameDismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Your life is preserved") {
                    Text("Money now uses recognizable dollars. Your character, relationships, progress, and possessions remain. A backup of the previous save was preserved.")
                    LabeledContent("Cash", value: MoneyText.exact(simulator.state.cash))
                    LabeledContent("Debt", value: MoneyText.exact(simulator.state.totalDebt))
                    LabeledContent("Property equity", value: MoneyText.exact(simulator.state.assets.propertyEquity))
                    LabeledContent("Expected annual balance", value: MoneyText.exact(EconomyCalculator.forecast(simulator.state).detail.expectedNet))
                    Text("Mortgage payments were recalculated over 30 years. Old journal entries retain their original amounts and are labelled Before economy update.")
                }
            }
            .gameTitle("Economy Updated")
            .toolbar { Button("Continue") { simulator.acknowledgeEconomyConversion(); dismiss() } }
        }
        .interactiveDismissDisabled()
    }
}

/// Baseline prices for comparing new lives, before household costs begin at 18.
struct RegionalCostLine: View {
    let world: WorldState
    var body: some View {
        let policy = WorldSystem.modifiers(for: world)
        if let region = policy.region {
            let rent = MoneyText.exact(EconomyCalculator.annualRent(world: policy) / 12)
            Text("Rent \(rent)/mo · State tax \(region.incomeTaxPercent)% above \(MoneyText.exact(EconomyPolicy.incomeAllowance))")
                .font(.caption.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("Regional Cost Preview")
        }
    }
}

// MARK: - Relocation

struct RelocationView: View {
    @ObservedObject var simulator: LifeSimulator
    @State private var query = ""

    var body: some View {
        let state = simulator.state
        let matches = GeographyCatalog.matching(query).filter { $0 != state.world.residence }
        NavigationStack {
            List {
                Section("Current home") {
                    LabeledContent(state.world.residence?.summary ?? "Unlisted location", value: MoneyText.exact(state.cash))
                    if state.world.lastMoveAge == state.character.age {
                        Text("You’ve already moved this year. You can still compare cities.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("Choose a destination") {
                    if matches.isEmpty {
                        Text("No other cities match your search.").foregroundStyle(.secondary)
                    }
                    ForEach(matches) { city in
                        NavigationLink(value: city) {
                            destination(city, world: state.world)
                        }
                        .accessibilityIdentifier("Move destination \(city.rawValue)")
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "City or state")
            .navigationDestination(for: CityID.self) { city in
                MoveComparison(simulator: simulator, city: city)
            }
            .gameTitle("Move city")
            .toolbar { GameClose() }
        }
    }

    private func destination(_ city: CityID, world: WorldState) -> some View {
        var market = world
        market.setResidence(city)
        let rent = EconomyCalculator.annualRent(world: WorldSystem.modifiers(for: market)) / 12
        return VStack(alignment: .leading, spacing: 4) {
            Text(city.summary).font(.headline)
            Text(city.definition.detail).font(.subheadline)
            Text("Typical rent \(MoneyText.exact(rent))/mo · \(city.economy?.incomeTaxPercent ?? 0)% state tax")
                .font(.caption).foregroundStyle(.secondary)
        }.padding(.vertical, 3)
    }
}

private struct MoveComparison: View {
    @ObservedObject var simulator: LifeSimulator
    let city: CityID
    @State private var role: CareerOccupation?
    @State private var confirmation: RelocationQuote?
    @State private var stale = false

    var body: some View {
        Group {
            if let quote = simulator.moveQuote(to: city, comparing: role) {
                List {
                    Section {
                        Text(city.definition.detail).font(.subheadline.weight(.medium))
                        LabeledContent("Moving cost", value: MoneyText.exact(quote.cost))
                        LabeledContent("Cash left", value: MoneyText.exact(quote.remainingCash))
                        let difference = quote.firstYearDifference
                        LabeledContent("First year vs. staying", value: signed(difference))
                            .foregroundStyle(difference < 0 ? Color.red : GamePalette.money)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("First year versus staying")
                            .accessibilityValue(signed(difference))
                            .accessibilityIdentifier("Move first year")
                    } footer: {
                        Text("Includes the one-time move. Estimates assume the same work and economy for a year.")
                    }
                    Section("From \(quote.origin?.summary ?? "your current home") to \(city.summary)") {
                        comparison("Your pay or pension", quote.current.pay, quote.proposed.pay)
                        if quote.current.householdIncome != quote.current.pay || quote.proposed.householdIncome != quote.proposed.pay {
                            comparison("Household income", quote.current.householdIncome, quote.proposed.householdIncome)
                        }
                        comparison("Monthly rent", quote.current.monthlyRent, quote.proposed.monthlyRent)
                        if quote.current.annualPropertyCosts > 0 {
                            comparison("Owned homes per year", quote.current.annualPropertyCosts, quote.proposed.annualPropertyCosts)
                        }
                        comparison("Annual essentials", quote.current.essentials, quote.proposed.essentials)
                        comparison("Annual taxes", quote.current.taxes, quote.proposed.taxes)
                        comparison("State tax included", quote.current.stateTax ?? 0, quote.proposed.stateTax ?? 0)
                        comparison("Annual surplus or shortfall", quote.current.annualNet, quote.proposed.annualNet)
                            .fontWeight(.semibold)
                    }
                    Section("Job market") {
                        Picker("Compare role", selection: Binding(get: { quote.role }, set: { role = $0 })) {
                            ForEach(CareerOccupation.allCases) { job in
                                Text(job.title).tag(job)
                            }
                        }.accessibilityIdentifier("Move compare role")
                        LabeledContent("Hiring chance", value: "\(quote.current.hiringChance)% → \(quote.proposed.hiringChance)%")
                        if let market = city.jobMarket {
                            Text("In demand · " + ([market.lead] + market.related).map(\.title).joined(separator: ", "))
                            if let path = market.special {
                                Text("\(path.title) careers have stronger prospects here.")
                            }
                        }
                        Text("Comparing a role leaves your job unchanged. Hiring odds apply when you search for work.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Section("Moving costs") {
                        LabeledContent("Transport", value: MoneyText.exact(quote.transport))
                        if quote.additionalPeople > 0 {
                            LabeledContent("Other household members (\(quote.additionalPeople))", value: MoneyText.exact(quote.householdCost))
                        }
                        if quote.setup > 0 {
                            LabeledContent("Rental setup", value: MoneyText.exact(quote.setup))
                            Text("Setup costs half a month’s rent. Regular rent is paid at Age Up.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Section("What changes") {
                        Text(consequences(quote))
                    }
                }
                .safeAreaInset(edge: .bottom) { controls(quote) }
            }
        }
        .navigationTitle(city.summary)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Move to \(city.title)?", isPresented: Binding(
            get: { confirmation != nil },
            set: { if !$0 { confirmation = nil } }
        ), presenting: confirmation) { accepted in
            Button("Confirm move") { stale = simulator.relocate(accepted) == nil }
            Button("Cancel", role: .cancel) {}
        } message: { accepted in
            Text("Pay \(MoneyText.exact(accepted.cost)) now and keep \(MoneyText.exact(accepted.remainingCash)). \(consequences(accepted)) You can move again after Age Up.")
        }
    }

    private func controls(_ quote: RelocationQuote) -> some View {
        VStack(spacing: 6) {
            if let reason = quote.blocker {
                Text(reason).font(.footnote.weight(.medium)).accessibilityIdentifier("Move blocked")
            } else if stale {
                Text("Your situation changed. Review the updated costs.").font(.footnote)
            }
            Button { confirmation = quote } label: {
                Text("Move for \(MoneyText.exact(quote.cost))").fontWeight(.semibold).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .disabled(quote.blocker != nil)
            .accessibilityIdentifier("Review move")
        }
        .padding().background(.regularMaterial)
    }

    private func signed(_ value: Int) -> String {
        (value > 0 ? "+" : "") + MoneyText.exact(value)
    }

    private func comparison(_ title: String, _ before: Int, _ after: Int) -> some View {
        LabeledContent(title, value: "\(MoneyText.exact(before)) → \(MoneyText.exact(after))")
            .monospacedDigit()
    }

    private func consequences(_ quote: RelocationQuote) -> String {
        var notes: [String] = []
        if let old = quote.formerHome {
            notes.append("\(old) stays vacant. You still cover its loan and upkeep.")
        }
        if let home = quote.returningHome { notes.append("You move back into \(home).") }
        if simulator.state.finance.economy.temporaryHousing { notes.append("Temporary housing ends.") }
        if simulator.state.career.level.isEmployed { notes.append("You keep your job and rank.") }
        if quote.workAdjustment > 0 { notes.append("Manager and coworker relationships drop by up to \(quote.workAdjustment) points.") }
        if quote.friendsAffected > 0 {
            let friends = quote.friendsAffected == 1 ? "one friend" : "\(quote.friendsAffected) friends"
            notes.append("Distance lowers rapport with \(friends) by up to \(quote.rapportLoss) points.")
        }
        if quote.additionalPeople > 0 { notes.append("Your household moves with you.") }
        return notes.isEmpty ? "Your new city sets local prices, pay and job opportunities." : notes.joined(separator: " ")
    }
}
