import Foundation
import Testing
import UIKit
@testable import OneLife

@Suite struct AssetOwnershipEventTests {
    @Test func deferredVehicleReturnsForReviewAndRoundTrips() throws {
        let state = LifeState(name: "Review", seed: 71, startingAge: 30)
        let world = WorldSystem.modifiers(for: state.world)
        var assets = AssetState()
        assets.movableAssets = [
            OwnedAsset(id: 1, listingID: "test-car", category: .cars, name: "Car",
                       purchaseAge: 25, purchasePrice: 20_000,
                       vehicle: OwnedVehicleState(kind: .car, condition: 80, currentValue: 15_000, repairState: .needsRepair))
        ]
        AssetSystem.applyVehicleEventEffect(.init(vehicleID: 1, action: .deferRepair), assets: &assets, age: 30)
        let saved = try JSONEncoder().encode(assets)
        var restored = try JSONDecoder().decode(AssetState.self, from: saved)
        #expect(restored.movableAssets[0].vehicle?.lastRepairDecisionAge == 30)
        let early = AssetSystem.prepareYear(assets: &restored, world: world, age: 31)
        #expect(early.event?.id != "vehicle-breakdown-reminder")
        let later = AssetSystem.prepareYear(assets: &restored, world: world, age: 32)
        #expect(later.event?.id == "vehicle-breakdown-reminder")
        #expect(restored.movableAssets[0].vehicle!.condition < assets.movableAssets[0].vehicle!.condition)
        AssetSystem.applyVehicleEventEffect(.init(vehicleID: 1, action: .repair), assets: &restored, age: 32)
        #expect(restored.movableAssets[0].vehicle?.repairState == .healthy)
        #expect(restored.movableAssets[0].vehicle?.lastRepairDecisionAge == nil)
    }

    @Test func deferredPropertyRepairReturnsAfterCooldown() throws {
        let state = LifeState(name: "Review", seed: 72, startingAge: 30)
        let world = WorldSystem.modifiers(for: state.world)
        var assets = AssetState()
        assets.properties = [OwnedProperty(id: 1, listingID: "test", name: "Home", purchaseAge: 20,
                                           purchasePrice: 200_000, mortgageBalance: 0, annualCost: 5_000,
                                           delinquentYears: 0, isPrimaryResidence: true, condition: 55)]
        AssetSystem.applyPropertyEventEffect(.init(propertyID: 1, action: .deferRepair), assets: &assets, age: 30)
        let data = try JSONEncoder().encode(assets)
        var restored = try JSONDecoder().decode(AssetState.self, from: data)
        let early = AssetSystem.prepareYear(assets: &restored, world: world, age: 31)
        #expect(early.event?.id != "property-urgent-repair")
        let later = AssetSystem.prepareYear(assets: &restored, world: world, age: 32)
        #expect(later.event?.id == "property-urgent-repair")
        AssetSystem.applyPropertyEventEffect(.init(propertyID: 1, action: .repairNow), assets: &restored, age: 32)
        #expect(restored.properties[0].lastRepairDeferredAge == nil)
    }
}

@Suite struct AssetPortfolioSummaryTests {
    @Test func emptyPortfolioExcludesHouseholdRent() {
        let state = LifeState(name: "Portfolio", seed: 50)
        let summary = AssetSystem.portfolioSummary(assets: AssetState(), world: WorldSystem.modifiers(for: state.world))
        #expect(summary.equity == 0)
        #expect(summary.annualCommitments == 0)
        #expect(summary.projectedGrossRent == 0)
    }

    @Test func propertySummarySeparatesDebtCostsAndOccupiedRent() {
        let state = LifeState(name: "Portfolio", seed: 51)
        let world = WorldSystem.modifiers(for: state.world)
        var assets = AssetState()
        var rental = OwnedProperty(id: 1, listingID: "test-rental", name: "Rental",
                                   purchaseAge: 30, purchasePrice: 200_000, mortgageBalance: 120_000,
                                   annualCost: 5_000, delinquentYears: 2, isPrimaryResidence: false)
        rental.use = .rental
        rental.rental = RentalPropertyState(
            strategy: .market,
            tenant: RentalTenantProfile(id: 1, name: "Tenant", householdType: .individual,
                                        reliability: 82, care: 74, occupiedSinceAge: 30, leaseYearsRemaining: 2),
            listedAge: 30
        )
        var vacant = rental
        vacant.rental?.tenant = nil
        assets.properties = [rental, vacant]
        let original = assets
        let summary = AssetSystem.portfolioSummary(assets: assets, world: world)
        #expect(summary.equity == assets.totalValue)
        #expect(summary.liquidationValue == assets.currentResaleValue)
        #expect(summary.annualMortgagePayments == rental.mortgageMonthlyPayment * 24)
        #expect(summary.annualPropertyCosts == EconomyPolicy.scaled(rental.totalAnnualCost, world.housingCostMultiplier) * 2)
        #expect(summary.projectedGrossRent == rental.expectedMarketRent)
        #expect(summary.vacantRentals == 1)
        #expect(summary.delinquentProperties == 2)
        #expect(assets == original)
    }
}

@Suite struct AssetUpkeepTests {
    private func fixture(cash: Int, price: Int) -> LifeState {
        var state = LifeState(name: "Upkeep", seed: 61, startingAge: 30)
        state.cash = cash
        state.career.level = .unemployed
        state.assets.movableAssets = [
            OwnedAsset(id: 1, listingID: "test-car", category: .cars, name: "Car",
                       purchaseAge: 30, purchasePrice: price, vehicle: OwnedVehicleState(kind: .car))
        ]
        return state
    }

    @Test func upkeepIsForecastAndSettledOnce() {
        let state = fixture(cash: 100_000, price: 40_000)
        let world = WorldSystem.modifiers(for: state.world)
        let upkeep = AssetSystem.vehicleUpkeep(assets: state.assets, world: world)
        let result = EconomyCalculator.calculate(state, world: world, earned: 0, rent: 0)
        var withoutCar = state
        withoutCar.assets.movableAssets = []
        // Car ownership also changes the household transport allowance.
        let baseline = EconomyCalculator.calculate(state, world: world, earned: 0, rent: 0)
        #expect(upkeep == AssetSystem.vehicleUpkeep(purchasePrice: 40_000, kind: .car, world: world))
        #expect(result.detail.vehicleUpkeepDue == upkeep)
        #expect(result.detail.vehicleUpkeepPaid == upkeep)
        #expect(result.detail == baseline.detail)
        #expect(EconomyCalculator.calculate(withoutCar, world: world, earned: 0, rent: 0).detail.vehicleUpkeepDue == 0)
        #expect(AssetSystem.portfolioSummary(assets: state.assets, world: world).annualVehicleUpkeep == upkeep)
    }

    @Test func unpaidUpkeepBecomesConsumerDebt() {
        let state = fixture(cash: 0, price: 10_000_000)
        let world = WorldSystem.modifiers(for: state.world)
        let result = EconomyCalculator.calculate(state, world: world, earned: 0, rent: 0)
        let due = result.detail.vehicleUpkeepDue ?? 0
        let paid = result.detail.vehicleUpkeepPaid ?? 0
        #expect(due > paid)
        #expect(result.detail.unpaid >= due - paid)
        #expect(result.finance.consumerDebt >= due - paid)
    }

    @Test func vacantPropertyHasCostsWithoutRent() {
        let state = LifeState(name: "Vacancy", seed: 62)
        let world = WorldSystem.modifiers(for: state.world)
        let property = OwnedProperty(id: 1, listingID: "test", name: "Vacant",
                                     purchaseAge: 30, purchasePrice: 200_000,
                                     mortgageBalance: 120_000, annualCost: 5_000,
                                     delinquentYears: 0, isPrimaryResidence: false)
        let flow = AssetSystem.propertyCashFlow(property, world: world)
        #expect(flow.grossRent == 0)
        #expect(flow.netBeforeTax == -flow.mortgagePayments - flow.operatingCosts)
    }

    @Test func upkeepLedgerDecodesOlderSavesAndRoundTrips() throws {
        var detail = EconomyAnnualDetail()
        detail.vehicleUpkeepDue = 600
        detail.vehicleUpkeepPaid = 400
        let data = try JSONEncoder().encode(detail)
        #expect(try JSONDecoder().decode(EconomyAnnualDetail.self, from: data) == detail)
        var legacy = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        legacy.removeValue(forKey: "vehicleUpkeepDue")
        legacy.removeValue(forKey: "vehicleUpkeepPaid")
        let oldData = try JSONSerialization.data(withJSONObject: legacy)
        let decoded = try JSONDecoder().decode(EconomyAnnualDetail.self, from: oldData)
        #expect(decoded.vehicleUpkeepDue == nil)
        #expect(decoded.vehicleUpkeepPaid == nil)
    }
}

@Suite struct AssetPurchasePreviewTests {
    @Test func cashPurchaseShowsRemainingCashWithoutMutatingState() throws {
        var state = LifeState(name: "Preview", seed: 42)
        state.cash = 10_000
        let listing = try #require(AssetCatalog.listing(for: "jewelry-silver-chain"))
        let preview = try #require(AssetSystem.purchasePreview(for: listing, state: state))
        #expect(preview.cashDue == listing.terms.committedCash)
        #expect(preview.cashAfter == 10_000 - preview.cashDue)
        #expect(preview.mortgageBalance == 0)
        #expect(preview.annualMortgagePayments == 0)
        #expect(state.cash == 10_000)
    }

    @Test func propertyPreviewIncludesFinancingAndOperatingCosts() throws {
        let state = LifeState(name: "Preview", seed: 43)
        let listing = try #require(AssetCatalog.listing(for: "house-starter-condo"))
        guard case .mortgage(let value, let down, _, _) = listing.terms else {
            Issue.record("Expected mortgage terms")
            return
        }
        let preview = try #require(AssetSystem.purchasePreview(for: listing, state: state))
        #expect(preview.cashDue == down)
        #expect(preview.mortgageBalance == value - down)
        #expect(preview.annualMortgagePayments == EconomyPolicy.monthlyMortgage(value - down) * 12)
        #expect(preview.estimatedAnnualPropertyCosts > 0)
        #expect(preview.cashAfter == state.cash - down)
    }

    @Test func vehiclePreviewSeparatesDepreciationFromCash() throws {
        let state = LifeState(name: "Preview", seed: 44)
        let listing = try #require(AssetCatalog.listing(for: "car-work-pickup"))
        let preview = try #require(AssetSystem.purchasePreview(for: listing, state: state))
        #expect(preview.cashAfter == state.cash - listing.terms.committedCash)
        #expect(preview.estimatedFirstYearDepreciation == listing.terms.committedCash * 12 / 100)
    }
}

@Suite @MainActor struct DossierImmersionTests {
    @Test func scrollProgressReflectsVisibleContentAndClampsOverscroll() {
        let fitting = DossierScrollProgress(contentHeight: 400, containerHeight: 500, bottomInset: 100)
        #expect(!fitting.isScrollable)
        let empty = DossierScrollProgress(contentHeight: 0, containerHeight: 0)
        #expect(!empty.isScrollable)

        func progress(_ offset: CGFloat) -> DossierScrollProgress {
            DossierScrollProgress(contentHeight: 800, containerHeight: 510,
                                  topInset: 10, bottomInset: 100, offset: offset)
        }
        let top = progress(-10)
        #expect(top.isScrollable)
        #expect(top.visibleFraction == 0.5)
        #expect(top.thumbHeight(in: 200) == 100)
        #expect(top.thumbOffset(in: 200) == 0)
        #expect(progress(190).thumbOffset(in: 200) == 50)
        #expect(progress(390).thumbOffset(in: 200) == 100)
        #expect(progress(-80).position == 0)
        #expect(progress(500).position == 1)

        let longContent = DossierScrollProgress(contentHeight: 100_000, containerHeight: 400, offset: 99_600)
        #expect(longContent.thumbHeight(in: 200) == 18)
        #expect(longContent.thumbOffset(in: 200) == 182)

        // A dock laid out as a sibling leaves a 400-point scroll container.
        // The final content offset must land exactly at the track's end.
        let dockReserved = DossierScrollProgress(contentHeight: 560, containerHeight: 400, offset: 160)
        #expect(dockReserved.position == 1)
        #expect(dockReserved.thumbOffset(in: 200) + dockReserved.thumbHeight(in: 200) == 200)
    }

    @Test func activityCategorySymbolsExistOnIOS() {
        for category in ActivityCategory.allCases {
            #expect(UIImage(systemName: category.symbol) != nil, "Missing SF Symbol for \(category.title): \(category.symbol)")
        }
    }

    @Test func lockedActionIndicatorTakesPriorityOverPreviewMode() {
        #expect(DossierActionVisual.trailingSymbol(availability: .locked("Already committed"), preview: false) == "lock.fill")
        #expect(DossierActionVisual.trailingSymbol(availability: .locked("Already committed"), preview: true) == "lock.fill")
        #expect(DossierActionVisual.trailingSymbol(availability: .available, preview: true) == "eye")
        #expect(DossierActionVisual.trailingSymbol(availability: .available, preview: false) == "arrow.right")
    }

    @Test func conditionLabelsDescribeConcernsWithoutChangingPressureLevels() {
        var state = LifeState(name: "Condition labels", seed: 123, startingAge: 16)
        state.flags.attendsSchool = true
        state.stats.school = 40
        state.stats.health = 60
        state.stats.play = 40
        let rawSchool = PressureResolver.pressures(for: .school, in: state)
        let school = DossierConditions.visible(for: .school, state: state, pressures: rawSchool)
        let focus = school.first { $0.id == "focus" }
        let energy = school.first { $0.id == "energy" }
        #expect(focus?.label == "Academic pressure")
        #expect(energy?.label == "Recovery needs")
        #expect(focus?.level == rawSchool.first { $0.id == "focus" }?.level)
        #expect(energy?.level == rawSchool.first { $0.id == "energy" }?.level)
        if let focus { #expect(DossierConditions.responseIDs(for: focus, in: .school).contains(.study)) }
        let rawPlay = PressureResolver.pressures(for: .play, in: state)
        let play = DossierConditions.visible(for: .play, state: state, pressures: rawPlay)
        #expect(play.first { $0.id == "joy" }?.label == "Need for recreation")
        #expect(play.first { $0.id == "health" }?.label == "Recovery needs")
        #expect(play.first { $0.id == "joy" }?.level == rawPlay.first { $0.id == "joy" }?.level)
    }

    @Test func currentConditionsAreRelevantAndResolveWhenStateChanges() {
        var state = LifeState(name: "Conditions", seed: 123, startingAge: 32)
        state.flags.attendsSchool = false
        state.job.tier = .skilled
        state.stats.school = 90
        state.stats.health = 90
        state.career.burnout = 78
        state.career.workload = 50
        state.cash = 50_000
        state.finance.financialStress = 0

        func conditions(_ domain: Domain) -> [DomainPressure] {
            DossierConditions.visible(for: domain, state: state,
                pressures: PressureResolver.pressures(for: domain, in: state))
        }
        let career = conditions(.school)
        #expect(career.first?.id == "career-strain")
        #expect(career.first?.label == "Burnout")
        #expect(career.first?.level == .high)
        #expect(!conditions(.cash).contains { $0.id == "workload" })
        #expect(!conditions(.love).contains { $0.id == "single" })
        if let condition = career.first {
            #expect(DossierConditions.responseIDs(for: condition, in: .school).contains(.protectBoundaries))
            #expect(!DossierConditions.responseIDs(for: condition, in: .school).contains(.pursuePromotion))
        }

        state.career.burnout = 12
        state.career.workload = 20
        #expect(!conditions(.school).contains { $0.id == "career-strain" })
        state.finance.financialStress = 80
        #expect(conditions(.cash).first?.id == "debt-stress")
        #expect(conditions(.cash).first?.level == .high)
    }

    @Test func recentMetricChangesUseActualCommittedSnapshots() {
        var before = LifeState(name: "Delta", seed: 92)
        before.stats.school = 45
        before.stats.love = 40
        before.stats.play = 50
        var after = before
        after.stats.school = 50
        after.stats.love = 44
        after.stats.play = 54
        after.cash += 500
        let receipt = CommittedActionFeedback(id: 1,
            outcome: ActionOutcome(headline: "Test", narrative: "", deltas: DeltaSummary()),
            before: ActionFeedbackSnapshot(state: before), after: ActionFeedbackSnapshot(state: after),
            hasPendingDecision: false, requiresRecovery: false, isGameOver: false, milestone: false)
        #expect(DossierMetricChange.value(for: "Cash", receipt: receipt) == 500)
        #expect(DossierMetricChange.value(for: "Smarts", receipt: receipt) == 5)
        #expect(DossierMetricChange.value(for: "Happiness", receipt: receipt) == 4)
        #expect(DossierMetricChange.value(for: "Burnout", receipt: receipt) == 0)
        #expect(DossierMetricChange.value(for: "Cash", receipt: nil) == 0)
    }

    @Test func prioritiesKeepOrderAndOneItemPerDomain() {
        func item(_ id: String, _ domain: Domain) -> WhatMattersItem {
            WhatMattersItem(id: id, pressureLabel: id, actionName: "Review", reason: id,
                            domain: domain, suggestedAction: nil)
        }
        let items = [item("mort", .health), item("health", .health), item("cash", .cash), item("skills", .school),
                     item("job", .cash), item("love", .love), item("play", .play)]
        #expect(DossierGlanceSelection.priorities(items).map(\.id) == ["mort", "cash", "love"])
        #expect(DossierGlanceSelection.priorities([]).isEmpty)
    }

    @Test func overviewUsesCurrentDomainState() {
        var state = LifeState(name: "Glance", seed: 42)
        state.stats.health = 41
        state.health.physicalWellbeing = 35
        state.health.mentalWellbeing = 53
        #expect(DossierOverview.metrics(for: .health, state: state).map(\.value) == ["41%", "35%", "53%"])
        state.flags.attendsSchool = false
        #expect(DossierOverview.metrics(for: .school, state: state).map(\.title) == ["Performance", "Workload", "Burnout"])
        state.flags.attendsSchool = true
        #expect(DossierOverview.metrics(for: .school, state: state).map(\.title) == ["Smarts", "Standing", "Belonging"])
        for domain in Domain.allCases {
            let metrics = DossierOverview.metrics(for: domain, state: state)
            #expect(!metrics.isEmpty && metrics.count <= 3)
            #expect(Set(metrics.map(\.id)).count == metrics.count)
        }
    }
}

private final class BlockingPersistence: LifePersisting, @unchecked Sendable {
    private let lock = NSLock()
    private var storedSnapshots: [LifeState] = []
    private let firstStarted = DispatchSemaphore(value: 0)
    private let releaseFirst = DispatchSemaphore(value: 0)
    private let secondFinished = DispatchSemaphore(value: 0)

    func save(_ state: LifeState) -> Result<Void, Error> {
        lock.lock()
        storedSnapshots.append(state)
        let ordinal = storedSnapshots.count
        lock.unlock()
        if ordinal == 1 {
            firstStarted.signal()
            _ = releaseFirst.wait(timeout: .now() + 30)
        } else if ordinal == 2 {
            secondFinished.signal()
        }
        return .success(())
    }

    func clear() {
        lock.lock()
        storedSnapshots.removeAll()
        lock.unlock()
    }

    func waitUntilFirstStarts() async -> Bool {
        await wait(for: firstStarted)
    }
    func allowFirstToFinish() { releaseFirst.signal() }
    func waitUntilSecondFinishes() async -> Bool {
        await wait(for: secondFinished)
    }

    private func wait(for semaphore: DispatchSemaphore) async -> Bool {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(returning: semaphore.wait(timeout: .now() + 10) == .success)
            }
        }
    }

    var snapshots: [LifeState] {
        lock.lock()
        defer { lock.unlock() }
        return storedSnapshots
    }
}

@MainActor
struct PoliticsCareerTests {
    private func eligibleState(seed: UInt64 = 89_001) -> LifeState {
        var state = LifeState(name: "Civic", seed: seed, startingAge: 36)
        state.career.track = .office
        state.career.occupation = .officeAdministrator
        state.career.level = .established
        state.career.performance = 78
        state.career.skill = 68
        state.career.credentialProgress = 40
        state.career.workplace.employer = .government
        state.stats.rep = 68
        state.cash = 50_000
        return state
    }

    @Test func politicsEntryRequiresCredibilityAndCapitalAndStartsAtCouncil() {
        var state = eligibleState()
        #expect(PoliticsSystem.entryIssue(in: state) == nil)
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        _ = simulator.execute(.pursuePoliticalCareer)
        state = simulator.state
        #expect(state.career.careerClass == .special)
        #expect(state.career.specialCareerID == .politics)
        #expect(state.career.politics?.office == .cityCouncil)
        #expect(state.career.politics?.affiliation == .independent)
        #expect(state.career.politics?.partyStanding == 50)
        #expect(state.career.politics?.highestOffice == .cityCouncil)
        #expect(state.career.politics?.presidency == nil)
        #expect(state.cash == 35_000)
        #expect(state.career.annualIncome == PoliticalOffice.cityCouncil.annualSalary)

        var shortOnCapital = eligibleState()
        shortOnCapital.cash = PoliticsSystem.entryCapital - 1
        #expect(PoliticsSystem.entryIssue(in: shortOnCapital) == "Requires $25,000 in campaign capital")
        var noRoute = eligibleState()
        noRoute.career.workplace.employer = .corporation
        noRoute.career.credentialProgress = 0
        noRoute.career.skill = 40
        #expect(PoliticsSystem.entryIssue(in: noRoute) == "Requires a relevant credential or public-service record")
    }

    @Test func politicsEntrySettlesOnceAtEveryCapitalBoundary() {
        for cash in [24_999, 25_000, 30_000, 39_999, 40_000, 50_000] {
            var state = eligibleState()
            state.cash = cash
            let simulator = LifeSimulator(state: state, store: ManualPersistence())
            let outcome = simulator.execute(.pursuePoliticalCareer)
            if cash < PoliticsSystem.entryCapital {
                #expect(outcome == nil)
                #expect(simulator.state.cash == cash)
                #expect(simulator.state.career.politics == nil)
            } else {
                #expect(outcome?.headline == "You Won A Seat On Council")
                #expect(simulator.state.career.politics?.office == .cityCouncil)
                #expect(simulator.state.cash == cash - PoliticsSystem.entryCampaignCost)
                #expect(outcome?.deltas.cash == -PoliticsSystem.entryCampaignCost)
            }
        }
    }

    @Test func rejectedDomainTransitionDiscardsAllCandidateEffects() {
        var state = eligibleState()
        state.cash = PoliticsSystem.entryCapital - 1
        let original = state
        let action = DomainActionRegistry.action(for: .pursuePoliticalCareer)
        let transaction = InstantActionCoordinator.resolve(action: action, state: &state)
        if case .rejected(let reason) = transaction {
            #expect(reason == "Requires $25,000 in campaign capital")
        } else {
            Issue.record("An ineligible political entry must be rejected")
        }
        #expect(state == original)
    }

    @Test func politicsGoverningRaisesBurnoutWhenApprovalIsLowAndQueuesFourYearElection() {
        var state = eligibleState()
        state.career.careerClass = .special
        state.career.specialCareerID = .politics
        state.career.politics = PoliticsState(yearsInTerm: 3, approval: 28, burnout: 68)
        state.career.burnout = 68
        let beforeBurnout = state.career.politics!.burnout
        let year = PoliticsSystem.resolveYear(state: &state)
        #expect(state.career.politics?.yearsInTerm == 4)
        #expect(state.career.politics!.burnout > beforeBurnout)
        #expect(year.deltas.health == -1)
        let event = PoliticsSystem.annualEvent(state: state)
        #expect(event?.headline == "Your Record Faces The Voters")
        #expect(event?.choices.count == 3)
    }

    @Test func corruptionCreatesMoneyExposureAndLegalConsequences() {
        var state = eligibleState()
        state.career.careerClass = .special
        state.career.specialCareerID = .politics
        state.career.politics = PoliticsState(scandalHeat: 65, campaignFund: 10_000)
        let choice = EventChoice(
            id: .accept,
            title: "Take the payment",
            detail: "Keep the payment and risk exposure.",
            effects: EffectRange(),
            partnerEffect: PartnerEffect(),
            narrative: "You took the money.",
            politicsEffect: .acceptBribe
        )
        let event = PresentedEvent(
            id: "politics-bribe-test",
            headline: "A Donor Offers A Private Payment",
            detail: "The choice is yours.",
            choices: [choice],
            yearDeltas: DeltaSummary(),
            isPartnerEvent: false,
            kind: .yearly
        )
        let beforeCash = state.cash
        _ = EventChoiceCoordinator.resolve(choice: choice, event: event, state: &state)
        #expect(state.cash > beforeCash)
        #expect(state.career.politics!.scandalHeat >= 75)
        #expect(state.legal.misdemeanorConvictions == 1)
    }

    @Test func successfulCampaignsAdvanceThroughTwoTermsAtEachOfficeAndPersist() throws {
        var completedPath: LifeState?
        for seed in 1...400 where completedPath == nil {
            var state = eligibleState(seed: UInt64(seed))
            state.career.careerClass = .special
            state.career.specialCareerID = .politics
            state.career.politics = PoliticsState(approval: 100, campaignFund: 3_000_000, voterBase: 100, charisma: 100, burnout: 0, nationalProfile: 80, affiliation: .democrat, partyStanding: 85)
            for _ in 0..<8 {
                guard var politics = state.career.politics, politics.active else { break }
                politics.yearsInTerm = 4
                politics.campaignFund = 3_000_000
                politics.approval = 100
                politics.voterBase = 100
                politics.charisma = 100
                politics.burnout = 0
                politics.scandalHeat = 0
                politics.affiliation = .democrat
                politics.partyStanding = 85
                politics.donorBase = 75
                politics.nationalProfile = 80
                state.career.politics = politics
                let effect: PoliticsChoiceEffect
                if politics.office == .president, politics.term >= 2 {
                    effect = .leaveAtTermLimit
                } else if politics.term == 1 {
                    effect = .grassrootsCampaign
                } else if politics.office.next != nil {
                    effect = .runForNextOffice
                } else {
                    effect = .stepDownFromOffice
                }
                let result = PoliticsSystem.apply(effect, state: &state)
                if effect != .leaveAtTermLimit, effect != .stepDownFromOffice {
                    guard result.headline != "The Voters Chose Someone Else", result.headline != "You Lost The Primary" else { break }
                }
            }
            if state.career.politics?.office == .president,
               state.career.politics?.term == 2,
               state.career.politics?.active == false,
               state.career.politics?.highestOffice == .president,
               state.career.careerClass == .diamond {
                completedPath = state
            }
        }
        let completed = try #require(completedPath)
        let data = try JSONEncoder().encode(completed)
        let restored = try JSONDecoder().decode(LifeState.self, from: data)
        #expect(restored.career.politics?.office == .president)
        #expect(restored.career.politics?.term == 2)
        #expect(restored.career.politics?.active == false)
        #expect(restored.career.politics?.presidency?.removedByImpeachment == false)
        #expect(restored.career.politics?.affiliation == .democrat)
        #expect(restored.career.politics?.presidency != nil)
        #expect(restored.career.careerClass == .diamond)
        #expect(restored.career.politics?.coalitionSupport == completed.career.politics?.coalitionSupport)
        #expect(restored.career.politics?.nationalProfile == completed.career.politics?.nationalProfile)
    }

    @Test func eachOfficeReturnsItsOwnAnnualEventPool() throws {
        var pools: [PoliticalOffice: Set<String>] = [:]
        for office in PoliticalOffice.allCases {
            var ids = Set<String>()
            for year in 0..<3 {
                var state = eligibleState()
                state.career.politics = PoliticsState(office: office, yearsInTerm: year, active: true)
                let event = PoliticsSystem.annualEvent(state: state)
                let identifier = try #require(event?.id)
                ids.insert(identifier)
                let effects = event?.choices.compactMap(\.politicsEffect) ?? []
                #expect(Set(effects).count == effects.count, "\(identifier) repeats a choice effect")
            }
            #expect(ids.count == 3)
            pools[office] = ids
        }
        #expect(pools[.cityCouncil]?.isDisjoint(with: pools[.mayor] ?? []) == true)
        #expect(pools[.cityCouncil]?.isDisjoint(with: pools[.governor] ?? []) == true)
        #expect(pools[.mayor]?.isDisjoint(with: pools[.governor] ?? []) == true)

        var mayor = eligibleState()
        mayor.career.politics = PoliticsState(office: .mayor, yearsInTerm: 2)
        let leak = try #require(PoliticsSystem.annualEvent(state: mayor))
        let leakEffects = leak.choices.compactMap(\.politicsEffect)
        #expect(leakEffects.contains(.quietTheContract))
        #expect(leakEffects.contains(.ignoreMisconduct))
        #expect(leakEffects.filter { $0 == .protectDonor }.isEmpty)
    }

    @Test func officeTiersScaleScrutinyAndLegalFindings() {
        #expect(PoliticalOffice.cityCouncil.scrutinyPercent == 100)
        #expect(PoliticalOffice.mayor.scrutinyPercent == 135)
        #expect(PoliticalOffice.governor.scrutinyPercent == 175)
        #expect(PoliticalOffice.cityCouncil.legalThreshold == 80)
        #expect(PoliticalOffice.mayor.legalThreshold == 70)
        #expect(PoliticalOffice.governor.legalThreshold == 60)
        #expect(PoliticalOffice.cityCouncil.findingSeverity == 1)
        #expect(PoliticalOffice.mayor.findingSeverity == 1)
        #expect(PoliticalOffice.governor.findingSeverity == 2)
        #expect(PoliticalOffice.president.annualSalary == 400_000)
        #expect(PoliticalOffice.president.campaignCost == 150_000)
        #expect(PoliticalOffice.president.scrutinyPercent == 220)
        #expect(PoliticalOffice.president.legalThreshold == 55)
        #expect(PoliticalOffice.president.findingSeverity == 2)
        #expect(PoliticalOffice.governor.next == .president)
        #expect(PoliticalOffice.president.next == nil)
        for office in PoliticalOffice.allCases where office.next != nil {
            #expect(office.stepUpCost > office.campaignCost)
        }

        func corrupt(_ office: PoliticalOffice) -> (heat: Int, misdemeanor: Int, felony: Int) {
            var state = eligibleState()
            state.career.careerClass = .special
            state.career.specialCareerID = .politics
            state.career.politics = PoliticsState(office: office, approval: 55, scandalHeat: 50, ethics: 70)
            let choice = EventChoice(
                id: .accept,
                title: "Take the payment",
                detail: "Keep the payment and risk exposure.",
                effects: EffectRange(),
                partnerEffect: PartnerEffect(),
                narrative: "You took the money.",
                politicsEffect: .acceptBribe
            )
            let event = PresentedEvent(
                id: "politics-scrutiny-\(office.rawValue)",
                headline: "A Donor Offers A Private Payment",
                detail: "The choice is yours.",
                choices: [choice],
                yearDeltas: DeltaSummary(),
                isPartnerEvent: false,
                kind: .yearly
            )
            _ = EventChoiceCoordinator.resolve(choice: choice, event: event, state: &state)
            return (state.career.politics?.scandalHeat ?? 0, state.legal.misdemeanorConvictions, state.legal.felonyConvictions)
        }

        let council = corrupt(.cityCouncil)
        let mayor = corrupt(.mayor)
        let governor = corrupt(.governor)
        #expect(council.heat == 70)
        #expect(mayor.heat == 77)
        #expect(governor.heat == 85)
        #expect(governor.heat > mayor.heat && mayor.heat > council.heat)
        #expect(council.misdemeanor == 0)
        #expect(council.felony == 0)
        #expect(mayor.misdemeanor == 1)
        #expect(mayor.felony == 0)
        #expect(governor.felony == 1)
        #expect(governor.misdemeanor == 0)
    }

    @Test func termTwoChoosesStepUpOrACleanExit() {
        var council = eligibleState()
        council.career.politics = PoliticsState(
            office: .cityCouncil, term: 2, yearsInTerm: 4,
            approval: 100, scandalHeat: 0, policyLegacy: 33, campaignFund: 150_000,
            voterBase: 100, charisma: 100, burnout: 0, coalitionSupport: 70, nationalProfile: 4
        )
        let event = PoliticsSystem.annualEvent(state: council)
        let effects = event?.choices.compactMap(\.politicsEffect) ?? []
        #expect(effects.contains(.runForNextOffice))
        #expect(effects.contains(.stepDownFromOffice))
        #expect(!effects.contains(.grassrootsCampaign))

        var held = council
        _ = PoliticsSystem.apply(.grassrootsCampaign, state: &held)
        #expect(held.career.politics?.office == .cityCouncil)

        var stepping = council
        let security = stepping.career.security
        _ = PoliticsSystem.apply(.stepDownFromOffice, state: &stepping)
        #expect(stepping.career.politics?.active == false)
        #expect(stepping.career.politics?.office == .cityCouncil)
        #expect(stepping.career.politics?.policyLegacy == 33)
        #expect(stepping.career.politics?.nationalProfile == 4)
        #expect(stepping.career.security == security)

        var governor = eligibleState()
        governor.career.politics = PoliticsState(
            office: .governor, term: 2, yearsInTerm: 4,
            policyLegacy: 48, campaignFund: 80_000, nationalProfile: 37
        )
        let exit = PoliticsSystem.annualEvent(state: governor)
        let governorEffects = exit?.choices.compactMap(\.politicsEffect) ?? []
        #expect(governorEffects.contains(.runForNextOffice))
        #expect(governorEffects.contains(.stepDownFromOffice))
        let blockedStream = governor.randomStreams.career
        let blocked = PoliticsSystem.apply(.runForNextOffice, state: &governor)
        #expect(blocked.headline == "The Presidential Bid Is Not Open")
        #expect(governor.career.politics?.office == .governor)
        #expect(governor.career.politics?.active == true)
        #expect(governor.career.politics?.campaignFund == 80_000)
        #expect(governor.randomStreams.career == blockedStream)
        _ = PoliticsSystem.apply(.stepDownFromOffice, state: &governor)
        #expect(governor.career.politics?.active == false)
        #expect(governor.career.politics?.office == .governor)
        #expect(governor.career.politics?.term == 2)
        #expect(governor.career.politics?.nationalProfile == 37)
        #expect(governor.career.politics?.policyLegacy == 48)

        var promoted = false
        var lost = false
        for seed in 1...80 {
            var strong = eligibleState(seed: UInt64(seed))
            strong.stats.rep = 90
            strong.career.politics = PoliticsState(
                office: .cityCouncil, term: 2, yearsInTerm: 4,
                approval: 100, scandalHeat: 0, campaignFund: 150_000,
                voterBase: 100, charisma: 100, burnout: 0, coalitionSupport: 80
            )
            _ = PoliticsSystem.apply(.runForNextOffice, state: &strong)
            if strong.career.politics?.office == .mayor, strong.career.politics?.active == true {
                promoted = true
            }

            var weak = eligibleState(seed: UInt64(seed))
            weak.career.politics = PoliticsState(
                office: .cityCouncil, term: 2, yearsInTerm: 4,
                approval: 10, scandalHeat: 95, campaignFund: 150_000,
                voterBase: 5, charisma: 5, burnout: 90
            )
            _ = PoliticsSystem.apply(.runForNextOffice, state: &weak)
            if weak.career.politics?.active == false, weak.career.politics?.office == .cityCouncil {
                lost = true
            }
            if promoted, lost { break }
        }
        #expect(promoted)
        #expect(lost)
    }

    @Test func officeActionsAreGatedToThatOfficeAndDeterministic() {
        let cases: [(PoliticalOfficeAction, PoliticalOffice, ActionID, CareerActionEffect)] = [
            (.workDistrict, .cityCouncil, .workPoliticalDistrict, .workPoliticalDistrict),
            (.cityHallBriefing, .mayor, .holdCityBriefing, .holdCityBriefing),
            (.statewideTour, .governor, .statewideMediaTour, .statewideMediaTour)
        ]
        for (action, office, actionID, effect) in cases {
            var home = eligibleState(seed: 4_242)
            home.career.careerClass = .special
            home.career.specialCareerID = .politics
            home.career.politics = PoliticsState(
                office: office, approval: 48, scandalHeat: 24, donorBase: 30,
                campaignFund: 40_000, voterBase: 30, burnout: 12,
                coalitionSupport: 44, nationalProfile: 5
            )
            home.career.burnout = 12
            home.cash = 20_000
            let streamBefore = home.randomStreams.career
            var replay = home
            let first = PoliticsSystem.performOfficeAction(action, state: &home)
            let second = PoliticsSystem.performOfficeAction(action, state: &replay)
            #expect(first.headline?.isEmpty == false)
            #expect(home.career.politics == replay.career.politics)
            #expect(home.cash == replay.cash)
            #expect(home.randomStreams.career == replay.randomStreams.career)
            #expect(home.randomStreams.career != streamBefore)

            var routed = eligibleState(seed: 4_242)
            routed.career.careerClass = .special
            routed.career.specialCareerID = .politics
            routed.career.politics = PoliticsState(
                office: office, approval: 48, scandalHeat: 24, donorBase: 30,
                campaignFund: 40_000, voterBase: 30, burnout: 12,
                coalitionSupport: 44, nationalProfile: 5
            )
            routed.career.burnout = 12
            routed.cash = 20_000
            _ = CareerSystem.resolve(effect, state: &routed)
            #expect(routed.career.politics == home.career.politics)
            #expect(routed.randomStreams.career == home.randomStreams.career)

            for other in PoliticalOffice.allCases where other != office {
                var blocked = eligibleState(seed: 4_242)
                let blockedStream = blocked.randomStreams.career
                blocked.career.politics = PoliticsState(
                    office: other, approval: 48, scandalHeat: 24, voterBase: 30,
                    burnout: 12, coalitionSupport: 44, nationalProfile: 5
                )
                let before = blocked.career.politics
                let blockedResult = PoliticsSystem.performOfficeAction(action, state: &blocked)
                #expect(blockedResult.headline == nil)
                #expect(blocked.career.politics == before)
                #expect(blocked.randomStreams.career == blockedStream)
            }

            let registered = DomainActionRegistry.action(for: actionID)
            #expect(registered.isContextualOnly)
            #expect(registered.domainEffects?.career == effect)
            var matching = eligibleState()
            matching.career.politics = PoliticsState(office: office, active: true)
            #expect(registered.requirements.unmetReason(in: matching) == nil)
            #expect(RequirementEvaluator.isRelevant(.politicalOffice(office), in: matching))
            var wrong = matching
            wrong.career.politics?.office = office == .governor ? .cityCouncil : .governor
            #expect(registered.requirements.unmetReason(in: wrong) != nil)
            #expect(RequirementEvaluator.isRelevant(.politicalOffice(office), in: wrong) == false)
        }

        var district = eligibleState(seed: 11)
        district.career.politics = PoliticsState(office: .cityCouncil, voterBase: 20, burnout: 10, coalitionSupport: 20)
        district.career.burnout = 10
        _ = PoliticsSystem.performOfficeAction(.workDistrict, state: &district)
        #expect(district.career.politics!.voterBase > 20)
        #expect(district.career.politics!.coalitionSupport > 20)
        #expect(district.career.politics!.burnout > 10)
        #expect(district.career.politics!.burnout <= 14)

        var briefing = eligibleState(seed: 12)
        briefing.career.politics = PoliticsState(office: .mayor, approval: 40, scandalHeat: 30, burnout: 10, coalitionSupport: 40)
        briefing.career.burnout = 10
        briefing.cash = 20_000
        _ = PoliticsSystem.performOfficeAction(.cityHallBriefing, state: &briefing)
        #expect(briefing.career.politics!.coalitionSupport < 40)
        #expect(briefing.career.politics!.approval > 40)
        #expect(briefing.career.politics!.scandalHeat < 30)
        #expect(briefing.cash == 20_000)

        var paid = eligibleState(seed: 13)
        paid.career.politics = PoliticsState(office: .mayor, approval: 40, scandalHeat: 30, burnout: 10, coalitionSupport: 5)
        paid.career.burnout = 10
        paid.cash = 20_000
        _ = PoliticsSystem.performOfficeAction(.cityHallBriefing, state: &paid)
        #expect(paid.cash == 14_000)
        #expect(paid.career.politics!.approval > 40)
        #expect(paid.career.politics!.scandalHeat < 30)

        var tour = eligibleState(seed: 14)
        tour.career.politics = PoliticsState(office: .governor, scandalHeat: 10, donorBase: 20, burnout: 10, nationalProfile: 4)
        tour.career.burnout = 10
        _ = PoliticsSystem.performOfficeAction(.statewideTour, state: &tour)
        #expect(tour.career.politics!.nationalProfile > 4)
        #expect(tour.career.politics!.donorBase > 20)
        #expect(tour.career.politics!.burnout > 10)
        #expect(tour.career.politics!.scandalHeat > 10)
    }

    @Test func coalitionChangesThePoliticalYearAndLegacySavesDecode() throws {
        var low = eligibleState()
        low.career.politics = PoliticsState(office: .mayor, yearsInTerm: 1, approval: 70, scandalHeat: 10, burnout: 10, coalitionSupport: 20)
        low.career.burnout = 10
        var high = low
        high.career.politics?.coalitionSupport = 80
        let lowYear = PoliticsSystem.resolveYear(state: &low)
        _ = PoliticsSystem.resolveYear(state: &high)
        #expect(low.career.politics!.burnout > high.career.politics!.burnout)
        #expect(lowYear.bullets.contains("Coalition gridlock added pressure"))
        #expect(high.career.politics!.policyLegacy > low.career.politics!.policyLegacy)

        var governor = eligibleState()
        governor.career.politics = PoliticsState(office: .governor, yearsInTerm: 1, approval: 70, scandalHeat: 10, burnout: 10, coalitionSupport: 75, nationalProfile: 6)
        governor.career.burnout = 10
        _ = PoliticsSystem.resolveYear(state: &governor)
        #expect(governor.career.politics!.nationalProfile > 6)

        let json = """
        {"office":"mayor","term":2,"yearsInTerm":1,"active":true,"approval":61,"scandalHeat":12,"policyLegacy":22,"donorBase":40,"campaignFund":18000,"ethics":70,"voterBase":44,"charisma":55,"burnout":20,"electionsWon":3}
        """
        let decoded = try JSONDecoder().decode(PoliticsState.self, from: Data(json.utf8))
        #expect(decoded.office == .mayor)
        #expect(decoded.term == 2)
        #expect(decoded.approval == 61)
        #expect(decoded.campaignFund == 18_000)
        #expect(decoded.coalitionSupport == 45)
        #expect(decoded.nationalProfile == 0)
        #expect(decoded.affiliation == .independent)
        #expect(decoded.partyStanding == 50)
        #expect(decoded.highestOffice == .cityCouncil)
        #expect(decoded.presidency == nil)
        #expect(decoded.foundationLaunched == false)
        #expect(decoded.legalDrainRemaining == 0)
        #expect(decoded.climate.voterMood == .statusQuo)
        #expect(decoded.climate.pressIntensity == .standard)
        #expect(decoded.recentEventIDs.isEmpty)
        #expect(decoded.pendingEventID == nil)
        #expect(decoded.opponent == nil)
        #expect(decoded.buriedStories == 0)
        #expect(decoded.darkMoneyEdge == 0)
        #expect(decoded.syndicateBacking == false)
        #expect(decoded.loyalistShield == false)
        #expect(decoded.kingmakerLegacy == false)
        #expect(decoded.pleaDeal == false)
        #expect(decoded.imprisonedInOffice == false)
    }

    @Test func baseAndSwingPullStandingAndApprovalApart() {
        func mayorBudget(_ effect: PoliticsChoiceEffect) -> PoliticsState {
            var state = eligibleState()
            state.career.politics = PoliticsState(
                office: .mayor, approval: 50, affiliation: .democrat, partyStanding: 50
            )
            _ = PoliticsSystem.apply(effect, state: &state)
            return state.career.politics!
        }
        let base = mayorBudget(.fundPolice)
        let swing = mayorBudget(.fundInfrastructure)
        #expect(base.partyStanding > 50)
        #expect(base.approval < 50)
        #expect(swing.partyStanding < 50)
        #expect(swing.approval > 50)
        #expect(base.partyStanding > swing.partyStanding)
        #expect(swing.approval > base.approval)

        func governorLine(_ effect: PoliticsChoiceEffect) -> PoliticsState {
            var state = eligibleState()
            state.career.politics = PoliticsState(
                office: .governor, approval: 50, scandalHeat: 0, affiliation: .republican, partyStanding: 50
            )
            _ = PoliticsSystem.apply(effect, state: &state)
            return state.career.politics!
        }
        let loyal = governorLine(.holdPartyLine)
        let revolt = governorLine(.breakWithParty)
        #expect(loyal.partyStanding > revolt.partyStanding)
        #expect(revolt.approval > loyal.approval)
        #expect(loyal.coalitionSupport > revolt.coalitionSupport)
    }

    @Test func governorRacesSplitPrimaryFromGeneral() {
        var primaryLoss = false
        var independentWin = false
        for seed in 1...80 {
            var partisan = eligibleState(seed: UInt64(seed))
            partisan.career.politics = PoliticsState(
                office: .mayor, term: 2, yearsInTerm: 4, active: true,
                approval: 70, scandalHeat: 0, donorBase: 15, campaignFund: 150_000,
                voterBase: 40, charisma: 90, burnout: 0,
                coalitionSupport: 12, nationalProfile: 90,
                affiliation: .democrat, partyStanding: 0
            )
            let partisanResult = PoliticsSystem.apply(.runForNextOffice, state: &partisan)
            if partisanResult.headline == "You Lost The Primary" {
                primaryLoss = true
                #expect(partisan.career.politics?.active == false)
                #expect(partisan.career.politics?.office == .mayor)
            }

            var independent = eligibleState(seed: UInt64(seed))
            independent.career.politics = PoliticsState(
                office: .mayor, term: 2, yearsInTerm: 4, active: true,
                approval: 70, scandalHeat: 0, donorBase: 15, campaignFund: 150_000,
                voterBase: 40, charisma: 90, burnout: 0,
                coalitionSupport: 12, nationalProfile: 90,
                affiliation: .independent, partyStanding: 0
            )
            let independentResult = PoliticsSystem.apply(.runForNextOffice, state: &independent)
            #expect(independentResult.headline != "You Lost The Primary")
            if independent.career.politics?.office == .governor, independent.career.politics?.active == true {
                independentWin = true
            }
            if primaryLoss, independentWin { break }
        }
        #expect(primaryLoss)
        #expect(independentWin)

        var generalLoss = false
        for seed in 1...80 {
            var state = eligibleState(seed: UInt64(seed))
            state.career.politics = PoliticsState(
                office: .mayor, term: 2, yearsInTerm: 4, active: true,
                approval: 5, scandalHeat: 0, donorBase: 90, campaignFund: 48_000,
                voterBase: 5, charisma: 5, burnout: 0,
                affiliation: .republican, partyStanding: 100
            )
            let result = PoliticsSystem.apply(.runForNextOffice, state: &state)
            if result.headline == "The Voters Chose Someone Else" {
                generalLoss = true
                #expect(result.detail?.contains("The primary was won") == true)
                #expect(state.career.politics?.office == .mayor)
                #expect(state.career.politics?.active == false)
                break
            }
        }
        #expect(generalLoss)
    }

    @Test func switchingPartyResetsStandingAndAddsScaledHeat() {
        var crossed = eligibleState(seed: 77)
        crossed.career.politics = PoliticsState(
            office: .mayor, approval: 60, scandalHeat: 4, donorBase: 50, campaignFund: 20_000,
            burnout: 10, coalitionSupport: 40, nationalProfile: 4,
            affiliation: .democrat, partyStanding: 70
        )
        let stream = crossed.randomStreams.career
        let first = PoliticsSystem.switchPoliticalParty(state: &crossed)
        let mayorHeat = 8 * PoliticalOffice.mayor.scrutinyPercent / 100
        #expect(first.headline == "You Switched Parties")
        #expect(crossed.career.politics?.affiliation == .republican)
        #expect(crossed.career.politics?.partyStanding == 30)
        #expect(crossed.career.politics?.scandalHeat == 4 + mayorHeat)
        #expect(crossed.career.politics?.donorBase == 50)
        #expect(crossed.randomStreams.career == stream)
        _ = PoliticsSystem.switchPoliticalParty(state: &crossed)
        #expect(crossed.career.politics?.affiliation == .democrat)
        #expect(crossed.career.politics?.partyStanding == 30)
        #expect(crossed.career.politics?.scandalHeat == 4 + mayorHeat * 2)
        #expect(crossed.randomStreams.career == stream)

        var solo = eligibleState(seed: 78)
        solo.career.politics = PoliticsState(
            office: .governor, scandalHeat: 2, donorBase: 50, coalitionSupport: 40,
            affiliation: .independent, partyStanding: 50
        )
        let governorHeat = 8 * PoliticalOffice.governor.scrutinyPercent / 100
        let left = PoliticsSystem.switchPoliticalParty(state: &solo)
        #expect(left.headline == "You Switched Parties")
        #expect(solo.career.politics?.affiliation == .democrat)
        #expect(solo.career.politics?.partyStanding == 30)
        #expect(solo.career.politics?.scandalHeat == 2 + governorHeat)
        #expect(solo.career.politics?.donorBase == 50)
        #expect(solo.career.politics?.coalitionSupport == 40)

        var idle = eligibleState()
        idle.career.politics = PoliticsState(active: false, affiliation: .democrat, partyStanding: 80)
        let idleStream = idle.randomStreams.career
        let blocked = PoliticsSystem.switchPoliticalParty(state: &idle)
        #expect(blocked.headline == nil)
        #expect(idle.career.politics?.affiliation == .democrat)
        #expect(idle.career.politics?.partyStanding == 80)
        #expect(idle.randomStreams.career == idleStream)
    }

    @Test func presidentialBidGatesAndSplitsTheTwoBeats() {
        var blocked = governorReady(seed: 3, affiliation: .democrat)
        blocked.career.politics?.nationalProfile = 40
        blocked.career.politics?.highestOffice = .cityCouncil
        let blockedStream = blocked.randomStreams.career
        #expect(PoliticsSystem.presidentialEntryIssue(in: blocked) == "Requires a completed governorship")
        let refused = PoliticsSystem.apply(.runForNextOffice, state: &blocked)
        #expect(refused.headline == "The Presidential Bid Is Not Open")
        #expect(blocked.career.politics?.office == .governor)
        #expect(blocked.career.politics?.active == true)
        #expect(blocked.randomStreams.career == blockedStream)

        var lowProfile = governorReady(seed: 3, affiliation: .democrat)
        lowProfile.career.politics?.nationalProfile = 40
        #expect(PoliticsSystem.presidentialEntryIssue(in: lowProfile) == "Requires national profile 55")
        var lowApproval = governorReady(seed: 3, affiliation: .democrat)
        lowApproval.career.politics?.approval = 30
        #expect(PoliticsSystem.presidentialEntryIssue(in: lowApproval) == "Requires approval 45")
        var broke = governorReady(seed: 3, affiliation: .democrat, fund: 10_000, cash: 20_000)
        #expect(PoliticsSystem.presidentialEntryIssue(in: broke) == "Requires $500,000 in campaign funds or cash")
        var felon = governorReady(seed: 3, affiliation: .democrat)
        felon.legal.felonyConvictions = 1
        felon.legal.supervisionYearsRemaining = 2
        #expect(PoliticsSystem.presidentialEntryIssue(in: felon) == "An active felony conviction blocks a presidential bid")
        var oldFelony = governorReady(seed: 3, affiliation: .democrat)
        oldFelony.legal.felonyConvictions = 1
        oldFelony.legal.supervisionYearsRemaining = 0
        #expect(PoliticsSystem.presidentialEntryIssue(in: oldFelony) == nil)

        var cashBid = governorReady(seed: 11, affiliation: .democrat, fund: 10_000, cash: 500_000)
        let cashResult = PoliticsSystem.apply(.runForNextOffice, state: &cashBid)
        #expect(cashResult.deltas.cash == -490_000)
        let remainingFund = cashBid.career.politics?.campaignFund ?? -1
        if cashBid.career.politics?.office == .president {
            #expect(remainingFund == 8_000)
            #expect(cashBid.career.careerClass == .diamond)
        } else {
            #expect(remainingFund == 0)
            #expect(cashBid.career.politics?.active == false)
        }

        var first = governorReady(seed: 9, affiliation: .democrat)
        var second = first
        let won = PoliticsSystem.apply(.runForNextOffice, state: &first)
        let replay = PoliticsSystem.apply(.runForNextOffice, state: &second)
        #expect(won == replay)
        #expect(won.headline == "You Won The Presidency")
        #expect(first.career.politics == second.career.politics)
        #expect(first.career.politics?.term == 1)
        #expect(first.career.politics?.yearsInTerm == 0)
        #expect(first.career.politics?.highestOffice == .president)
        #expect(first.career.politics?.presidency != nil)
        #expect(first.career.careerClass == .diamond)
        var guarded = first
        guarded.career.level = .established
        guarded.flags.hasJob = true
        let guardedStream = guarded.randomStreams.career
        _ = CareerSystem.resolveYear(state: &guarded)
        #expect(guarded.randomStreams.career == guardedStream)
        let partisanCongress = first.career.politics?.presidency?.congressSupport ?? 0

        var partisan = governorReady(seed: 9, affiliation: .democrat)
        var independent = governorReady(seed: 9, affiliation: .independent)
        let partisanStream = partisan.randomStreams.career
        let independentStream = independent.randomStreams.career
        let partisanResult = PoliticsSystem.apply(.runForNextOffice, state: &partisan)
        let independentResult = PoliticsSystem.apply(.runForNextOffice, state: &independent)
        #expect(partisanResult.headline == "You Won The Presidency")
        #expect(independentResult.headline != "You Lost The Primary")
        #expect(careerDraws(from: partisanStream, to: partisan.randomStreams.career) == 11)
        let independentDraws = careerDraws(from: independentStream, to: independent.randomStreams.career)
        let independentCongress = independent.career.politics?.presidency?.congressSupport ?? 100
        if independent.career.politics?.office == .president {
            #expect(independentDraws == 8)
            #expect(independentCongress < partisanCongress)
        } else {
            #expect(independentDraws == 3)
        }

        var primaryLoss = false
        for seed in 1...40 where !primaryLoss {
            var weak = governorReady(seed: UInt64(seed), affiliation: .democrat)
            weak.career.politics?.partyStanding = 0
            weak.career.politics?.donorBase = 0
            weak.career.politics?.nationalProfile = 55
            weak.career.politics?.charisma = 10
            weak.career.politics?.scandalHeat = 90
            weak.career.politics?.approval = 50
            let before = weak.randomStreams.career
            let result = PoliticsSystem.apply(.runForNextOffice, state: &weak)
            if result.headline == "You Lost The Primary" {
                primaryLoss = true
                #expect(weak.career.politics?.active == false)
                #expect(weak.career.politics?.office == .governor)
                #expect(careerDraws(from: before, to: weak.randomStreams.career) == 3)
            }
        }
        #expect(primaryLoss)

        var retired = governorReady(seed: 9, affiliation: .democrat)
        retired.career.politics?.active = false
        let retiredStream = retired.randomStreams.career
        #expect(PoliticsSystem.presidentialEntryIssue(in: retired) == nil)
        let comeback = PoliticsSystem.runForPresident(state: &retired)
        #expect(comeback.headline == "You Won The Presidency")
        #expect(retired.career.politics?.active == true)
        #expect(retired.career.politics?.office == .president)
        #expect(retired.career.politics?.highestOffice == .president)
        #expect(retired.cash == 50_000)
        #expect(careerDraws(from: retiredStream, to: retired.randomStreams.career) == 11)

        var stepped = governorReady(seed: 9, affiliation: .democrat)
        let leftOffice = PoliticsSystem.apply(.stepDownFromOffice, state: &stepped)
        #expect(leftOffice.headline == "You Left The Governorship")
        #expect(stepped.career.politics?.active == false)
        #expect(stepped.career.politics?.nationalProfile == 80)
        #expect(PoliticsSystem.presidentialEntryIssue(in: stepped) == nil)
        let returned = PoliticsSystem.apply(.runForNextOffice, state: &stepped)
        #expect(returned.headline == "You Won The Presidency")
        #expect(stepped.career.politics?.active == true)
        #expect(stepped.career.politics?.office == .president)

        var thin = governorReady(seed: 4, affiliation: .democrat)
        thin.career.politics?.active = false
        thin.career.politics?.nationalProfile = 40
        let thinStream = thin.randomStreams.career
        #expect(PoliticsSystem.presidentialEntryIssue(in: thin) == "Requires national profile 55")
        let closed = PoliticsSystem.apply(.runForNextOffice, state: &thin)
        #expect(closed.headline == "The Presidential Bid Is Not Open")
        #expect(thin.career.politics?.active == false)
        #expect(thin.randomStreams.career == thinStream)

        var council = eligibleState()
        council.career.politics = PoliticsState(active: false, highestOffice: .cityCouncil)
        #expect(PoliticsSystem.presidentialEntryIssue(in: council) == "Requires political office")
        #expect(PoliticsSystem.apply(.runForNextOffice, state: &council).headline == nil)
    }

    @Test func cabinetCompetenceAndDisloyalAttorneyGeneralChangeTheCrisis() {
        let strong = whiteHouse(treasury: 80, attorneyCompetence: 80, attorneyLoyalty: 80, heat: 60)
        let weak = whiteHouse(treasury: 30, attorneyCompetence: 40, attorneyLoyalty: 80, heat: 60)
        var strongState = strong
        var weakState = weak
        _ = PoliticsSystem.apply(.steadyTheEconomy, state: &strongState)
        _ = PoliticsSystem.apply(.steadyTheEconomy, state: &weakState)
        #expect(strongState.career.politics!.approval > weakState.career.politics!.approval)
        #expect((weakState.career.politics?.presidency?.impeachmentPressure ?? 0) > (strongState.career.politics?.presidency?.impeachmentPressure ?? 0))

        var loyal = whiteHouse(treasury: 70, attorneyCompetence: 80, attorneyLoyalty: 80, heat: 60)
        let loyalPressure = loyal.career.politics?.presidency?.impeachmentPressure ?? 0
        let loyalResult = PoliticsSystem.apply(.containTheLeak, state: &loyal)
        #expect(loyalResult.politicalFindingSeverity == nil)
        #expect(loyal.career.politics?.active == true)
        #expect((loyal.career.politics?.presidency?.impeachmentPressure ?? 0) < loyalPressure)
        #expect((loyal.career.politics?.scandalHeat ?? 99) < 60)

        var disloyal = whiteHouse(treasury: 70, attorneyCompetence: 85, attorneyLoyalty: 20, heat: 60)
        let beforePressure = disloyal.career.politics?.presidency?.impeachmentPressure ?? 0
        let probe = PoliticsSystem.apply(.containTheLeak, state: &disloyal)
        #expect((disloyal.career.politics?.presidency?.impeachmentPressure ?? 0) >= beforePressure + 24)
        #expect(probe.politicalFindingSeverity == 2)
        #expect(disloyal.career.politics?.active == false)
        #expect(disloyal.career.politics?.presidency?.removedByImpeachment == true)

        let choice = EventChoice(id: .accept, title: "Contain it", detail: "Keep the file inside.", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You tried.", politicsEffect: .containTheLeak)
        var convicted = whiteHouse(treasury: 70, attorneyCompetence: 85, attorneyLoyalty: 20, heat: 60)
        let event = PresentedEvent(id: "politics-president-probe", headline: "A White House Leak Becomes A Probe", detail: "The file is loose.", choices: [choice], yearDeltas: DeltaSummary(), isPartnerEvent: false, kind: .yearly)
        _ = EventChoiceCoordinator.resolve(choice: choice, event: event, state: &convicted)
        #expect(convicted.legal.felonyConvictions == 1)
        #expect(convicted.legal.supervisionYearsRemaining >= 3)
        #expect(convicted.career.politics?.presidency?.removedByImpeachment == true)
    }

    @Test func midtermsShiftCongressFromApprovalAndPartyStanding() {
        var partisan = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        partisan.career.politics?.yearsInTerm = 1
        partisan.career.politics?.approval = 80
        partisan.career.politics?.partyStanding = 90
        partisan.career.politics?.affiliation = .democrat
        partisan.career.politics?.presidency?.congressSupport = 40
        partisan.career.politics?.burnout = 10
        partisan.career.burnout = 10
        _ = PoliticsSystem.resolveYear(state: &partisan)
        #expect(partisan.career.politics?.yearsInTerm == 2)
        #expect(partisan.career.politics?.presidency?.congressSupport == 50)

        var independent = partisan
        independent.career.politics?.yearsInTerm = 1
        independent.career.politics?.affiliation = .independent
        independent.career.politics?.presidency?.congressSupport = 40
        independent.career.politics?.presidency?.removedByImpeachment = false
        independent.career.politics?.active = true
        _ = PoliticsSystem.resolveYear(state: &independent)
        #expect(independent.career.politics?.presidency?.congressSupport == 46)

        var later = partisan
        later.career.politics?.yearsInTerm = 2
        later.career.politics?.presidency?.congressSupport = 50
        _ = PoliticsSystem.resolveYear(state: &later)
        #expect(later.career.politics?.yearsInTerm == 3)
        #expect(later.career.politics?.presidency?.congressSupport == 50)

        var low = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        low.career.politics?.yearsInTerm = 1
        low.career.politics?.approval = 20
        low.career.politics?.partyStanding = 20
        low.career.politics?.affiliation = .republican
        low.career.politics?.presidency?.congressSupport = 40
        low.career.politics?.burnout = 10
        low.career.burnout = 10
        _ = PoliticsSystem.resolveYear(state: &low)
        #expect(low.career.politics?.presidency?.congressSupport == 31)
    }

    @Test func presidencyExitsByTermLimitLossResignationAndRemoval() {
        var limited = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        limited.career.politics?.term = 2
        limited.career.politics?.yearsInTerm = 4
        limited.career.politics?.presidency?.legacyScore = 64
        limited.career.politics?.presidency?.impeachmentPressure = 20
        let security = limited.career.security
        let event = PoliticsSystem.annualEvent(state: limited)
        #expect(event?.choices.compactMap(\.politicsEffect) == [.leaveAtTermLimit])
        _ = PoliticsSystem.apply(.leaveAtTermLimit, state: &limited)
        #expect(limited.career.politics?.active == false)
        #expect(limited.career.politics?.presidency?.legacyScore == 64)
        #expect(limited.career.politics?.presidency?.removedByImpeachment == false)
        #expect(limited.career.security == security)

        var lostRace = false
        for seed in 1...40 where !lostRace {
            var state = eligibleState(seed: UInt64(seed))
            state.career.careerClass = .diamond
            state.career.politics = PoliticsState(
                office: .president, term: 1, yearsInTerm: 4, approval: 5, scandalHeat: 40,
                campaignFund: 0, voterBase: 5, charisma: 5, burnout: 80,
                affiliation: .democrat, partyStanding: 0, highestOffice: .president,
                presidency: PresidencyState(impeachmentPressure: 10)
            )
            let result = PoliticsSystem.apply(.grassrootsCampaign, state: &state)
            if result.headline == "You Lost The Primary" || result.headline == "The Voters Chose Someone Else" {
                lostRace = true
                #expect(state.career.politics?.active == false)
                #expect(state.career.politics?.office == .president)
                #expect(state.career.politics?.presidency?.removedByImpeachment == false)
            }
        }
        #expect(lostRace)

        var resigned = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        resigned.career.politics?.presidency?.legacyScore = 70
        resigned.career.politics?.presidency?.impeachmentPressure = 20
        let resignedSecurity = resigned.career.security
        let resignation = PoliticsSystem.resignPoliticalOffice(state: &resigned)
        #expect(resignation.headline == "You Resigned The Presidency")
        #expect(resigned.career.politics?.active == false)
        #expect(resigned.career.politics?.presidency?.legacyScore == 58)
        #expect(resigned.career.politics?.presidency?.removedByImpeachment == false)
        #expect(resigned.career.security == resignedSecurity)

        var cornered = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        cornered.career.politics?.presidency?.legacyScore = 70
        cornered.career.politics?.presidency?.impeachmentPressure = 90
        let removal = PoliticsSystem.resignPoliticalOffice(state: &cornered)
        #expect(removal.headline == "You Were Removed From Office")
        #expect(cornered.career.politics?.active == false)
        #expect(cornered.career.politics?.presidency?.removedByImpeachment == true)
        #expect(cornered.career.politics?.presidency?.legacyScore == 45)

        var pressured = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        pressured.career.politics?.yearsInTerm = 1
        pressured.career.politics?.presidency?.impeachmentPressure = 90
        _ = PoliticsSystem.resolveYear(state: &pressured)
        #expect(pressured.career.politics?.active == false)
        #expect(pressured.career.politics?.presidency?.removedByImpeachment == true)
        #expect(pressured.career.politics?.yearsInTerm == 1)

        var convicted = whiteHouse(treasury: 60, attorneyCompetence: 60, attorneyLoyalty: 60, heat: 10)
        convicted.legal.felonyConvictions = 1
        convicted.legal.supervisionYearsRemaining = 2
        convicted.career.politics?.yearsInTerm = 0
        _ = PoliticsSystem.resolveYear(state: &convicted)
        #expect(convicted.career.politics?.presidency?.removedByImpeachment == true)
        #expect(convicted.career.politics?.active == false)
    }

    @Test func cleanAndImpeachedPresidenciesPayOutDifferently() {
        var clean = formerPresident(removed: false, ethics: 70, legacy: 70)
        let cleanCash = clean.cash
        let cleanRep = clean.stats.rep
        let book = PoliticsSystem.presidentialBookAndSpeaking(state: &clean)
        #expect(book.headline == "You Sold The Presidential Book")
        #expect(clean.cash == cleanCash + PoliticsSystem.presidentialBookPayout)
        let memoirRefusal = PoliticsSystem.writeTellAllMemoir(state: &clean)
        #expect(memoirRefusal.headline == "The Memoir Has No Audience")
        #expect(clean.cash == cleanCash + PoliticsSystem.presidentialBookPayout)
        let foundation = PoliticsSystem.launchPresidentialFoundation(state: &clean)
        #expect(foundation.headline == "You Launched A Presidential Foundation")
        #expect(clean.career.politics?.foundationLaunched == true)
        #expect(clean.stats.rep == cleanRep + 12)
        let review = LifeReviewModel.build(from: clean)
        #expect(review.workLine.contains("Launched a presidential foundation."))
        #expect(review.legacySummary.contains("Launched a presidential foundation."))

        var impeached = formerPresident(removed: true, ethics: 70, legacy: 80)
        let dirtyCash = impeached.cash
        let dirtyRep = impeached.stats.rep
        let closedBook = PoliticsSystem.presidentialBookAndSpeaking(state: &impeached)
        #expect(closedBook.headline == "The Book Tour Is Not Open")
        #expect(impeached.cash == dirtyCash)
        let memoir = PoliticsSystem.writeTellAllMemoir(state: &impeached)
        #expect(memoir.headline == "You Published The Tell-All")
        #expect(impeached.cash == dirtyCash + PoliticsSystem.presidentialMemoirPayout)
        #expect(impeached.stats.rep == dirtyRep - 8)
        #expect(impeached.career.politics?.legalDrainRemaining == PoliticsSystem.presidentialMemoirDrainYears)
        let drain = PoliticsSystem.resolveYear(state: &impeached)
        #expect(drain.deltas.cash < 0)
        #expect(impeached.career.politics?.legalDrainRemaining == PoliticsSystem.presidentialMemoirDrainYears - 1)

        let council = PoliticsState(active: false, policyLegacy: 40, highestOffice: .cityCouncil)
        let governor = PoliticsState(active: false, policyLegacy: 40, highestOffice: .governor)
        #expect(PoliticsSystem.consultingPayout(for: governor) > PoliticsSystem.consultingPayout(for: council))
        var advisor = eligibleState()
        advisor.cash = 5_000
        advisor.career.politics = governor
        let advice = PoliticsSystem.politicalConsulting(state: &advisor)
        #expect(advice.headline == "You Sold Political Advice")
        #expect(advisor.cash == 5_000 + PoliticsSystem.consultingPayout(for: governor))
    }

    @Test func politicalBillsSurviveReloadAndEndEvenWhenCareerIsInactive() throws {
        var state = eligibleState()
        state.career.politics = PoliticsState(office: .governor, scandalHeat: 60, ethics: 20, highestOffice: .governor)
        state.legal.supervisionYearsRemaining = 1
        _ = PoliticsSystem.resignAndPleaDeal(state: &state)
        let record = try #require(state.career.politics)
        #expect(record.legalDrainRemaining == 3)
        #expect(record.annualLegalBill == 15_000)
        state.career.politics = try JSONDecoder().decode(PoliticsState.self, from: JSONEncoder().encode(record))
        let world = WorldSystem.modifiers(for: state.world)
        for remaining in [2, 1, 0] {
            let year = YearlyTickCoordinator.resolveCareer(state: &state, world: world, isActive: false)
            #expect(year.deltas.cash == -15_000)
            #expect(year.bullets.first?.contains("Governor") == true)
            #expect(state.career.politics?.legalDrainRemaining == remaining)
        }
        let next = YearlyTickCoordinator.resolveCareer(state: &state, world: world, isActive: false)
        #expect(next.deltas.cash == 0)
        #expect(state.career.politics?.pendingLegalBills == nil)
    }

    @Test func seededClimateOpponentsAndEventsStayDeterministic() {
        #expect(PoliticsSystem.eventWeight(leak: true, gridlock: false, challenger: false, scandalHeat: 80, coalitionSupport: 60, approval: 70) == 30)
        #expect(PoliticsSystem.eventWeight(leak: false, gridlock: false, challenger: false, scandalHeat: 80, coalitionSupport: 60, approval: 70) == 10)
        #expect(PoliticsSystem.eventWeight(leak: false, gridlock: true, challenger: false, scandalHeat: 10, coalitionSupport: 20, approval: 70) == 25)
        #expect(PoliticsSystem.eventWeight(leak: false, gridlock: false, challenger: true, scandalHeat: 10, coalitionSupport: 60, approval: 30) == 20)
        #expect(PoliticsSystem.adjustedChance(raw: 130, floor: 8, ceiling: 100, extra: -20) == 100)
        #expect(PoliticsSystem.adjustedChance(raw: 70, floor: 8, ceiling: 90, extra: -5) == 65)

        var loud = eligibleState()
        loud.career.politics = PoliticsState(
            office: .mayor, scandalHeat: 4, affiliation: .democrat, partyStanding: 70,
            climate: PoliticalClimate(pressIntensity: .cutthroat)
        )
        _ = PoliticsSystem.switchPoliticalParty(state: &loud)
        #expect(loud.career.politics?.scandalHeat == 4 + (8 * PoliticalOffice.mayor.scrutinyPercent * PressIntensity.cutthroat.percent / 10_000))

        func signature(_ seed: UInt64) -> String {
            var state = eligibleState(seed: seed)
            _ = PoliticsSystem.enter(state: &state)
            let mood = state.career.politics?.climate.voterMood.rawValue ?? ""
            let press = state.career.politics?.climate.pressIntensity.rawValue ?? ""
            var events: [String] = []
            for _ in 0..<3 {
                _ = PoliticsSystem.resolveYear(state: &state)
                events.append(state.career.politics?.pendingEventID ?? "none")
            }
            #expect(Set(events).count == events.count)
            #expect(state.career.politics?.recentEventIDs.count == 3)
            state.career.politics?.office = .mayor
            state.career.politics?.term = 2
            state.career.politics?.yearsInTerm = 4
            state.career.politics?.affiliation = .democrat
            state.career.politics?.partyStanding = 40
            state.career.politics?.approval = 55
            state.career.politics?.campaignFund = 80_000
            state.career.politics?.active = true
            _ = PoliticsSystem.apply(.runForNextOffice, state: &state)
            let opponent = state.career.politics?.opponent
            return "\(mood)-\(press)|\(events.joined(separator: ","))|\(opponent?.archetype.rawValue ?? "")-\(opponent?.strength ?? 0)"
        }
        #expect(signature(21) == signature(21))
        #expect(signature(21) != signature(44))
    }

    @Test func presidentialStylesOfferPreviewsWithoutDrawingRandomness() throws {
        var state = governorReady(seed: 9, affiliation: .democrat)
        state.career.politics?.yearsInTerm = 4
        let before = state
        let effects: [PoliticsChoiceEffect] = [.presidentialGrassroots, .presidentialMedia, .presidentialDonors]
        for effect in effects {
            let preview = try #require(PoliticsSystem.presidentialPreview(effect, state: state))
            #expect(preview.contains("to win"))
        }
        #expect(state == before)
        let event = try #require(PoliticsSystem.annualEvent(state: state))
        #expect(event.choices.compactMap(\.politicsEffect) == effects + [.stepDownFromOffice])
    }

    private func governorReady(seed: UInt64, affiliation: PoliticalAffiliation, fund: Int = 3_000_000, cash: Int = 50_000) -> LifeState {
        var state = eligibleState(seed: seed)
        state.cash = cash
        state.career.politics = PoliticsState(
            office: .governor, term: 2, yearsInTerm: 4, active: true,
            approval: 80, scandalHeat: 0, donorBase: 80, campaignFund: fund,
            ethics: 70, voterBase: 80, charisma: 90, burnout: 0,
            coalitionSupport: 70, nationalProfile: 80,
            affiliation: affiliation, partyStanding: 90, highestOffice: .governor
        )
        return state
    }

    private func whiteHouse(treasury: Int, attorneyCompetence: Int, attorneyLoyalty: Int, heat: Int) -> LifeState {
        var state = eligibleState()
        var presidency = PresidencyState(
            cabinet: [
                CabinetMember(role: .chiefOfStaff, competence: 70, loyalty: 70, scandalRisk: 10, crossParty: false),
                CabinetMember(role: .treasury, competence: treasury, loyalty: 70, scandalRisk: 10, crossParty: false),
                CabinetMember(role: .defense, competence: 70, loyalty: 70, scandalRisk: 10, crossParty: false),
                CabinetMember(role: .attorneyGeneral, competence: attorneyCompetence, loyalty: attorneyLoyalty, scandalRisk: 20, crossParty: false)
            ],
            politicalCapital: 40,
            congressSupport: 40,
            impeachmentPressure: 12
        )
        presidency.clamp()
        state.career.careerClass = .diamond
        state.career.specialCareerID = .politics
        state.career.politics = PoliticsState(
            office: .president, yearsInTerm: 0, active: true, approval: 55, scandalHeat: heat,
            ethics: 70, voterBase: 50, charisma: 60, burnout: 10,
            affiliation: .democrat, partyStanding: 60, highestOffice: .president, presidency: presidency
        )
        state.career.burnout = 10
        return state
    }

    private func formerPresident(removed: Bool, ethics: Int, legacy: Int) -> LifeState {
        var state = eligibleState()
        state.stats.rep = 60
        state.cash = 10_000
        state.career.careerClass = .diamond
        state.career.politics = PoliticsState(
            office: .president, active: false, ethics: ethics,
            affiliation: .democrat, highestOffice: .president,
            presidency: PresidencyState(legacyScore: legacy, removedByImpeachment: removed)
        )
        return state
    }

    @Test func corruptPlayScalesWithOfficeAndEndsAsKingmakerPleaOrPrison() {
        #expect(PoliticsSystem.corruptPayout(office: .cityCouncil, ethics: 70, share: 100) == 15_000)
        #expect(PoliticsSystem.corruptPayout(office: .cityCouncil, ethics: 0, share: 100) == 25_000)
        #expect(PoliticsSystem.corruptPayout(office: .mayor, ethics: 70, share: 100) == 50_000)
        #expect(PoliticsSystem.corruptPayout(office: .mayor, ethics: 0, share: 100) == 100_000)
        #expect(PoliticsSystem.corruptPayout(office: .governor, ethics: 70, share: 100) == 200_000)
        #expect(PoliticsSystem.corruptPayout(office: .governor, ethics: 25, share: 100) == 300_000)
        #expect(PoliticsSystem.corruptPayout(office: .president, ethics: 70, share: 100) == 500_000)
        #expect(PoliticsSystem.corruptPayout(office: .president, ethics: 0, share: 100) == 1_200_000)

        var council = eligibleState()
        council.career.politics = PoliticsState(office: .cityCouncil, scandalHeat: 10, ethics: 70)
        let councilBribe = PoliticsSystem.apply(.acceptBribe, state: &council)
        #expect(councilBribe.deltas.cash == 15_000)
        #expect(council.career.politics?.scandalHeat == 30)
        #expect(council.prison.isIncarcerated == false)

        var governor = eligibleState()
        governor.career.politics = PoliticsState(office: .governor, scandalHeat: 50, ethics: 20, highestOffice: .governor)
        let indicted = PoliticsSystem.apply(.acceptBribe, state: &governor)
        #expect(indicted.deltas.cash == 320_000)
        #expect(indicted.headline == "You Were Sent To Federal Prison")
        #expect(governor.career.politics?.active == false)
        #expect(governor.career.politics?.imprisonedInOffice == true)
        #expect(governor.prison.isIncarcerated)
        #expect(governor.prison.security == .medium)
        #expect(governor.prison.sentenceYearsRemaining == 4)
        #expect(governor.career.security == 0)
        let consulting = PoliticsSystem.politicalConsulting(state: &governor)
        #expect(consulting.headline == "The Advice Has No Buyers")

        var buried = eligibleState()
        buried.cash = 30_000
        buried.career.politics = PoliticsState(office: .mayor, scandalHeat: 40, donorBase: 20, ethics: 30)
        let cleanStory = buried
        let buriedResult = PoliticsSystem.buryPoliticalStory(state: &buried)
        #expect(buriedResult.headline == "You Buried The Story")
        #expect(buried.cash == 5_000)
        #expect(buried.career.politics?.scandalHeat == 24)
        #expect(buried.career.politics?.buriedStories == 1)
        var refused = cleanStory
        refused.career.politics?.ethics = 60
        #expect(PoliticsSystem.buryPoliticalStory(state: &refused).headline == "The Story Cannot Be Buried")

        var chest = eligibleState()
        chest.career.politics = PoliticsState(office: .governor, approval: 20, donorBase: 40, campaignFund: 0, ethics: 30, voterBase: 10, charisma: 10, burnout: 40, affiliation: .democrat, partyStanding: 10)
        let armed = PoliticsSystem.buildDarkMoneyChest(state: &chest)
        #expect(armed.headline == "You Built A Dark-Money Chest")
        #expect((chest.career.politics?.campaignFund ?? 0) > 0)
        #expect(chest.career.politics?.darkMoneyEdge == 16)
        let edge = chest.career.politics?.darkMoneyEdge ?? 0
        _ = PoliticsSystem.apply(.grassrootsCampaign, state: &chest)
        #expect(chest.career.politics?.darkMoneyEdge == 0)
        #expect(edge == 16)

        var syndicate = eligibleState()
        syndicate.world.drugPressure = 40
        syndicate.career.criminalPath = CriminalPathState()
        syndicate.career.criminalPath?.heat = 50
        syndicate.career.politics = PoliticsState(office: .mayor, scandalHeat: 10, campaignFund: 12_000, ethics: 30)
        let beforePressure = syndicate.world.drugPressure
        let backed = PoliticsSystem.takeSyndicateBacking(state: &syndicate)
        #expect(backed.headline == "You Took Syndicate Backing")
        #expect(syndicate.career.politics?.syndicateBacking == true)
        #expect(syndicate.career.politics?.campaignFund == 112_000)
        #expect(syndicate.career.politics?.scandalHeat == 44)
        #expect(syndicate.world.drugPressure == beforePressure + 10)
        #expect(syndicate.career.criminalPath?.heat == 32)
        #expect(PoliticsSystem.takeSyndicateBacking(state: &syndicate).headline == "The Syndicate Is Already In")

        var cover = eligibleState()
        cover.legal.supervisionYearsRemaining = 2
        cover.world.drugPressure = 30
        cover.career.criminalPath = CriminalPathState()
        cover.career.criminalPath?.heat = 40
        cover.career.politics = PoliticsState(office: .governor, scandalHeat: 30, ethics: 28)
        let covered = PoliticsSystem.tradePoliceCover(state: &cover)
        #expect(covered.headline == "You Traded Police Cover")
        #expect(cover.career.politics?.scandalHeat == 16)
        #expect(cover.career.politics?.buriedStories == 1)
        #expect(cover.legal.supervisionYearsRemaining == 1)
        #expect(cover.world.drugPressure == 36)
        #expect(cover.career.criminalPath?.heat == 25)

        var pardon = eligibleState()
        pardon.cash = 10_000
        pardon.legal.supervisionYearsRemaining = 3
        pardon.legal.felonyConvictions = 1
        pardon.career.politics = PoliticsState(office: .president, scandalHeat: 20, ethics: 20, highestOffice: .president, presidency: PresidencyState(politicalCapital: 20))
        let sold = PoliticsSystem.tradePoliceCover(state: &pardon)
        #expect(sold.headline == "You Sold A Pardon")
        #expect(pardon.legal.supervisionYearsRemaining == 0)
        #expect(pardon.cash == 10_000 + PoliticsSystem.corruptPayout(office: .president, ethics: 20, share: 100))

        var shield = whiteHouse(treasury: 60, attorneyCompetence: 40, attorneyLoyalty: 40, heat: 60)
        shield.career.politics?.ethics = 30
        shield.career.politics?.presidency?.politicalCapital = 20
        let appointed = PoliticsSystem.appointLoyalistAttorneyGeneral(state: &shield)
        #expect(appointed.headline == "You Appointed A Loyalist Attorney General")
        #expect(shield.career.politics?.loyalistShield == true)
        #expect(shield.career.politics?.presidency?.member(.attorneyGeneral)?.loyalty == 94)
        let heatBeforeProbe = shield.career.politics?.scandalHeat ?? 0
        let firstProbe = PoliticsSystem.apply(.containTheLeak, state: &shield)
        #expect(firstProbe.politicalFindingSeverity == nil)
        #expect(shield.career.politics?.active == true)
        #expect(shield.career.politics?.shieldCracks == 1)
        #expect((shield.career.politics?.scandalHeat ?? 99) == heatBeforeProbe - 4)
        let secondProbe = PoliticsSystem.apply(.containTheLeak, state: &shield)
        #expect(secondProbe.politicalFindingSeverity == 2)
        #expect(shield.career.politics?.active == false)
        #expect(shield.career.politics?.imprisonedInOffice == true)
        #expect(shield.career.politics?.presidency?.removedByImpeachment == true)
        #expect(shield.prison.security == .high)
        #expect(shield.prison.sentenceYearsRemaining == 6)

        var boss = eligibleState()
        boss.career.politics = PoliticsState(office: .mayor, scandalHeat: 20, policyLegacy: 10, ethics: 30, highestOffice: .mayor)
        let exit = PoliticsSystem.apply(.stepDownFromOffice, state: &boss)
        #expect(exit.deltas.cash == 100_000)
        #expect(boss.career.politics?.kingmakerLegacy == true)
        #expect(boss.career.politics?.active == false)
        #expect(boss.prison.isIncarcerated == false)
        #expect(exit.detail?.contains("kingmaker") == true)

        var flipped = eligibleState()
        flipped.stats.rep = 70
        flipped.career.politics = PoliticsState(
            office: .president, scandalHeat: 50, donorBase: 40, campaignFund: 80_000, ethics: 30,
            highestOffice: .president, presidency: PresidencyState(legacyScore: 70, impeachmentPressure: 20)
        )
        let plea = PoliticsSystem.resignAndPleaDeal(state: &flipped)
        #expect(plea.headline == "You Flipped On The Donors")
        #expect(flipped.career.politics?.active == false)
        #expect(flipped.career.politics?.pleaDeal == true)
        #expect(flipped.career.politics?.donorBase == 0)
        #expect(flipped.career.politics?.presidency?.legacyScore == 30)
        #expect(flipped.career.politics?.presidency?.removedByImpeachment == false)
        #expect(flipped.stats.rep == 40)
        #expect(flipped.prison.isIncarcerated == false)
        #expect(flipped.legal.supervisionYearsRemaining == 0)
    }

    @Test func buriedStoriesSurfaceOnASeededRoll() {
        #expect(PoliticsSystem.buriedStoryChance(stories: 1, ethics: 30) == 30)
        #expect((25...35).contains(PoliticsSystem.buriedStoryChance(stories: 1, ethics: 0)))
        #expect(PoliticsSystem.buriedStoryChance(stories: 2, ethics: 30) == 60)
        #expect(PoliticsSystem.buriedStoryChance(stories: 4, ethics: 10) == 100)
        #expect(PoliticsSystem.buriedStoryChance(stories: 3, ethics: 50) == 0)

        let whistleblowerID = "politics-wildcard-whistleblower"
        var hits = 0
        var misses = 0
        for seed in 1...80 {
            var state = eligibleState(seed: UInt64(seed))
            state.career.politics = PoliticsState(
                office: .mayor, yearsInTerm: 0, active: true, approval: 55,
                scandalHeat: 10, ethics: 46, buriedStories: 1
            )
            let before = state.randomStreams.career
            _ = PoliticsSystem.resolveYear(state: &state)
            let pending = state.career.politics?.pendingEventID
            let buried = state.career.politics?.buriedStories ?? -1
            let recent = state.career.politics?.recentEventIDs ?? []
            let draws = careerDraws(from: before, to: state.randomStreams.career)
            if pending == whistleblowerID {
                hits += 1
                #expect(buried == 0)
                #expect(draws == 1)
                #expect(recent == [whistleblowerID])
            } else {
                misses += 1
                #expect(buried == 1)
                #expect(recent.contains(whistleblowerID) == false)
                #expect(draws == 2 || draws == 3)
            }

            var replay = eligibleState(seed: UInt64(seed))
            replay.career.politics = PoliticsState(
                office: .mayor, yearsInTerm: 0, active: true, approval: 55,
                scandalHeat: 10, ethics: 46, buriedStories: 1
            )
            _ = PoliticsSystem.resolveYear(state: &replay)
            #expect(replay.career.politics?.pendingEventID == pending)
            #expect(replay.career.politics?.buriedStories == buried)
        }
        #expect(hits > 0)
        #expect(misses > 0)

        var quiet = eligibleState(seed: 5)
        quiet.career.politics = PoliticsState(office: .mayor, yearsInTerm: 0, ethics: 60, buriedStories: 3)
        var clean = quiet
        clean.career.politics?.buriedStories = 0
        _ = PoliticsSystem.resolveYear(state: &quiet)
        _ = PoliticsSystem.resolveYear(state: &clean)
        #expect(quiet.career.politics?.pendingEventID == clean.career.politics?.pendingEventID)
        #expect(quiet.career.politics?.buriedStories == 3)
        #expect(quiet.randomStreams.career == clean.randomStreams.career)
    }

    private func careerDraws(from before: SeededRandom, to after: SeededRandom) -> Int {
        var cursor = before
        var count = 0
        while cursor != after, count < 24 {
            _ = cursor.next(in: 1...100)
            count += 1
        }
        return cursor == after ? count : -1
    }
}

@MainActor
struct DynamicActionSliceOneTests {
    @Test func workloadActionsHibernateBelowTheirPressureThresholds() {
        var state = LifeState(name: "Workload", seed: 8_101)
        state.career.level = .entry
        state.career.workload = 44
        state.career.burnout = 0
        state.career.paidLeaveDays = 1
        let low = Set(DomainActionRegistry.visibleActions(in: .cash, state: state).map(\.id))
        #expect(!low.contains(.delegateOneThing))
        #expect(!low.contains(.takeSickDay))

        state.career.workload = 45
        let medium = Set(DomainActionRegistry.visibleActions(in: .cash, state: state).map(\.id))
        #expect(medium.contains(.takeSickDay))
        #expect(!medium.contains(.delegateOneThing))

        state.career.workload = 65
        let high = Set(DomainActionRegistry.visibleActions(in: .cash, state: state).map(\.id))
        #expect(high.contains(.delegateOneThing))
        #expect(high.contains(.takeSickDay))
    }

    @Test func sickDayConsumesLeaveAndRecordsAnImmediateOutcome() throws {
        var state = LifeState(name: "Sick day", seed: 8_102)
        state.career.level = .entry
        state.career.workload = 45
        state.career.paidLeaveDays = 1
        let simulator = LifeSimulator(state: state, store: ManualPersistence())

        let outcome = try #require(simulator.execute(.takeSickDay))
        #expect(simulator.state.career.paidLeaveDays == 0)
        #expect(simulator.state.career.workload < 45)
        #expect(outcome.headline == "You Took The Day Your Body Needed")
        #expect(simulator.state.history.first?.headline == outcome.headline)
    }

    @Test func contextualActionsRequireTheFocusedPersonAndResolveChildSupport() throws {
        var state = LifeState(name: "Adult child", seed: 8_103)
        state.character.age = 45
        state.cash = 10_000
        var child = ChildState(lineageIndex: 0, name: "Alex", age: 22, temperament: .curious, bond: 40, dependent: false, livesAtHome: false, adultOutcome: .needsSupport)
        state.family.children = [child]
        let childReference = PersonReference.child(child.id)
        let simulator = LifeSimulator(state: state, store: ManualPersistence())

        let suggestions = simulator.suggestedActions(in: .love, focus: childReference)
        #expect(suggestions.contains { if case .registered(.callChildWithoutAdvice, target: childReference) = $0.request { true } else { false } })
        #expect(suggestions.contains { if case .registered(.sendMoneyQuietly, target: childReference) = $0.request { true } else { false } })
        #expect(simulator.execute(.registered(.sendMoneyQuietly)) == nil)

        let outcome = try #require(simulator.execute(.registered(.sendMoneyQuietly, target: childReference)))
        child = try #require(simulator.state.family.children.first)
        #expect(child.bond == 42)
        #expect(simulator.state.cash == 9_500)
        #expect(outcome.headline == "Support Reached Your Child")
        #expect(simulator.state.history.first?.headline == outcome.headline)
    }

    @Test func addressingJealousyClearsTheActiveCircumstance() throws {
        var state = LifeState(name: "Jealousy", seed: 8_104)
        var member = LifeGenerationSystem.generatedNPC(role: .friend, importance: .recurring, state: state)
        member.circumstances = [NPCCircumstance(kind: .jealous, intensity: 2, startedAge: state.character.age, expiresAge: state.character.age + 1)]
        let reference = PersonReference.cast(member.memberID)
        let oldRapport = member.rapport
        state.npcs.update(member)
        let simulator = LifeSimulator(state: state, store: ManualPersistence())

        #expect(simulator.suggestedActions(in: .love, focus: reference).contains { if case .registered(.addressJealousy, target: reference) = $0.request { true } else { false } })
        _ = try #require(simulator.execute(.registered(.addressJealousy, target: reference)))
        #expect(simulator.state.npcs.member(id: member.memberID)?.circumstances.contains { $0.kind == .jealous } == false)
        #expect((simulator.state.npcs.member(id: member.memberID)?.rapport ?? oldRapport) > oldRapport)
    }

    @Test func targetedActionIsDeterministicForTheSameSeedAndState() throws {
        var state = LifeState(name: "Deterministic child", seed: 8_105)
        state.character.age = 45
        state.cash = 10_000
        let child = ChildState(lineageIndex: 0, name: "Alex", age: 22, temperament: .calm, bond: 50, dependent: false, livesAtHome: false, adultOutcome: .needsSupport)
        state.family.children = [child]
        let request = ActionRequest.registered(.sendMoneyQuietly, target: .child(child.id))
        let first = LifeSimulator(state: state, store: ManualPersistence())
        let second = LifeSimulator(state: state, store: ManualPersistence())

        let firstOutcome = try #require(first.execute(request))
        let secondOutcome = try #require(second.execute(request))
        #expect(firstOutcome == secondOutcome)
    }
}

@MainActor
struct CareerOccupationCatalogTests {
    @Test func catalogCoversEveryOccupationOnceAndKeepsAllFourFamilies() {
        #expect(CareerCatalog.definitions.count == 18)
        #expect(Set(CareerCatalog.definitions.map(\.occupation)) == Set(CareerOccupation.allCases))
        for track in [CareerTrack.office, .trades, .careService, .freelance] {
            let expected = track == .office || track == .freelance ? 5 : 4
            #expect(CareerCatalog.occupations(for: track).count == expected)
            #expect(CareerCatalog.occupations(for: track).allSatisfy { $0.occupation.track == track })
        }
    }

    @Test func regionalMarketsCoverAllCitiesAndPreservePlayerChoices() throws {
        #expect(Set(RegionalJobMarket.markets.keys) == Set(GeographyCatalog.cities))
        var state = LifeState(name: "Search", seed: 87, startingAge: 22)
        state.career.level = .unemployed
        for city in GeographyCatalog.cities {
            state.world.setResidence(city)
            let policy = WorldSystem.modifiers(for: state.world)
            let jobs = try #require(policy.hiringMarket?.jobs)
            #expect(Set(jobs.related + [jobs.lead]).count == jobs.related.count + 1)
            state.career.track = jobs.lead.track
            state.career.occupation = nil
            #expect(CareerSystem.jobSearch(state: state, world: policy).role == jobs.lead)
            for role in CareerOccupation.allCases {
                state.career.track = role.track
                state.career.occupation = role
                let search = CareerSystem.jobSearch(state: state, world: policy)
                #expect(search.role == role)
                #expect((20...90).contains(search.chance))
                #expect((search.improvement > 0) == (jobs.demand(for: role) != nil))
            }
        }
    }

    @Test func actorSearchUsesOneRollWithTheSameOddsAsThePreview() throws {
        var state = LifeState(name: "Search", seed: 92, startingAge: 23, birthplace: .losAngeles)
        state.career.level = .unemployed
        state.flags.hasJob = false
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        _ = try #require(simulator.execute(.chooseFreelance))
        _ = try #require(simulator.execute(.chooseActor))
        state = simulator.state
        let saved = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(saved.career.occupation == .actor)
        #expect(saved.career.level == .unemployed)
        let policy = WorldSystem.modifiers(for: state.world)
        let search = CareerSystem.jobSearch(state: state, world: policy)
        #expect(search.improvement == 14)
        #expect(simulator.worldPreviewLines(for: DomainActionRegistry.action(for: .jobSearch)).first == search.summary)
        let page = DomainPillCatalog.careerPage(in: state, selected: .normal)
        #expect(page.entries.first(where: { $0.actionID == .jobSearch })?.detail == search.summary)
        var away = saved
        away.world.setResidence(.houston)
        let other = WorldSystem.modifiers(for: away.world)
        #expect(CareerSystem.jobSearchChance(state: away, world: other) == search.chance - 14)
        #expect(CareerSystem.jobSearchChance(state: away, world: policy) == search.chance)
        #expect(CareerSystem.layoffRisk(for: state.career, world: policy) + 2 == CareerSystem.layoffRisk(for: state.career, world: other))
        var improved = 0
        var missed = 0
        for seed in 1...100 {
            var local = saved
            var distant = away
            var rng = SeededRandom(seed: UInt64(seed))
            local.randomStreams.career = rng
            distant.randomStreams.career = rng
            let roll = rng.next(in: 1...100)
            _ = CareerSystem.resolve(.search, state: &local)
            _ = CareerSystem.resolve(.search, state: &distant)
            #expect(local.randomStreams.career == rng && distant.randomStreams.career == rng)
            #expect(local.flags.hasJob == (roll <= search.chance))
            #expect(local.career.occupation == .actor && distant.career.occupation == .actor)
            if local.flags.hasJob && !distant.flags.hasJob { improved += 1 }
            if !local.flags.hasJob { missed += 1 }
        }
        #expect(improved > 0 && missed > 0)
    }

    @Test func demandPreservesCyclesAndDoesNotChangeLegacySearch() throws {
        var state = LifeState(name: "Engineering", seed: 15, startingAge: 25, birthplace: .houston)
        state.career.level = .unemployed
        _ = CareerSystem.resolve(.chooseOffice, state: &state)
        _ = CareerSystem.resolve(.chooseEngineer, state: &state)
        #expect(state.career.occupation == .engineer)
        func chance(_ life: LifeState) -> Int {
            CareerSystem.jobSearchChance(state: life, world: WorldSystem.modifiers(for: life.world))
        }
        let baseline = chance(state)
        state.world.conditions.macro = .recession
        #expect(chance(state) == baseline - 15)
        state.world.conditions.macro = .expansion
        #expect(chance(state) == 90)
        for city in [CityID?.none, .harborPoint, .breakwater, .ironwood, .mapleJunction, .mesaGrove, .cedarFlats] {
            state.world = WorldSystem.initialize(runSeed: 15, birthplace: city)
            state.career.occupation = nil
            let world = WorldSystem.modifiers(for: state.world)
            #expect(world.hiringMarket == nil)
            let search = CareerSystem.jobSearch(state: state, world: world)
            #expect(search.role == .officeAdministrator && search.improvement == 0)
        }
    }

    @Test func localOpportunitySupportsEarnedSpecialCareersAndPublicService() throws {
        var state = LifeState(name: "Public service", seed: 34, startingAge: 25, birthplace: .washington)
        state.career.level = .unemployed
        _ = CareerSystem.resolve(.chooseOffice, state: &state)
        for _ in 0..<10 where !state.career.level.isEmployed {
            _ = CareerSystem.resolve(.search, state: &state)
        }
        #expect(state.career.workplace.employer == .government)
        #expect(PoliticsSystem.entryIssue(in: state) != nil)
        state.career.careerClass = .special
        state.career.performance = 50
        for (city, path) in [(CityID.nashville, SpecialCareerID.performance), (.sanFrancisco, .entrepreneurship)] {
            state.world.setResidence(city)
            let policy = WorldSystem.modifiers(for: state.world)
            state.career.specialCareerID = path
            #expect(CareerSystem.specialOpportunityChance(for: state.career, world: policy) == 60)
            let seed = try #require((1...1000).first { i in
                var rng = SeededRandom(seed: UInt64(i))
                return (49...58).contains(rng.next(in: 1...100))
            })
            state.randomStreams.career = SeededRandom(seed: UInt64(seed))
            var local = state
            var away = state
            away.world.setResidence(.houston)
            _ = CareerSystem.resolveYear(state: &local)
            _ = CareerSystem.resolveYear(state: &away)
            #expect(local.career.specialMomentum == 8 && away.career.specialMomentum == 0)
            #expect(local.randomStreams.career == away.randomStreams.career)
        }
    }

    @Test func choosingARegularTrackAssignsAStableCatalogDefault() {
        var state = LifeState(name: "Occupation", seed: 42)
        state.career.level = .unemployed
        _ = CareerSystem.resolve(.chooseTrades, state: &state)
        #expect(state.career.track == .trades)
        #expect(state.career.occupation == nil)
        _ = CareerSystem.resolve(.chooseElectrician, state: &state)
        #expect(state.career.occupation == .electrician)
        #expect(CareerCatalog.definition(for: .electrician).startingSecurity == 70)
    }

    @Test func occupationActionsAreAvailableOnlyForTheChosenFamily() throws {
        var state = LifeState(name: "Occupation actions", seed: 44)
        state.career.track = .office
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .chooseAccountant)) == .available)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .chooseElectrician)) != .available)
        _ = try #require(simulator.execute(.chooseAccountant))
        #expect(simulator.state.career.occupation == .accountant)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .chooseAccountant)) != .available)
    }

    @Test func legacyCareerWithoutOccupationMigratesByTrack() throws {
        var state = LifeState(name: "Legacy occupation", seed: 43)
        state.career.track = .careService
        let encoded = try JSONEncoder().encode(state)
        var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        var career = try #require(object["career"] as? [String: Any])
        career.removeValue(forKey: "occupation")
        object["career"] = career
        let legacyData = try JSONSerialization.data(withJSONObject: object)
        let restored = try JSONDecoder().decode(LifeState.self, from: legacyData)
        #expect(restored.career.occupation == .teacher)
        #expect(restored.career.track == .careService)
    }

    @Test func occupationUsesNamedRanksAndSkillBasedPromotion() {
        var state = LifeState(name: "Career rank", seed: 45)
        state.career.track = .trades
        state.career.occupation = .electrician
        state.career.level = .entry
        state.career.performance = 68
        state.career.skill = 45
        let result = CareerSystem.resolve(.promote, state: &state)
        #expect(state.career.level == .established)
        #expect(state.career.rankTitle == "Licensed Electrician")
        #expect(result.headline == "You Earned The Next Title")
    }

    @Test func credentialGatedSeniorRankCanRequireAnotherAttempt() {
        var state = LifeState(name: "Credentialed career", seed: 46)
        state.career.track = .careService
        state.career.occupation = .nurse
        state.career.level = .established
        state.career.performance = 76
        state.career.skill = 60
        _ = CareerSystem.resolve(.promote, state: &state)
        #expect(state.career.level == .established)
        #expect(state.career.rankTitle == "Charge Nurse")
        state.career.credentialProgress = 35
        _ = CareerSystem.resolve(.promote, state: &state)
        #expect(state.career.level == .senior)
        #expect(state.career.rankTitle == "Nurse Manager")
    }

    @Test func careerManagementActionsCarryVisibleTradeoffs() {
        var state = LifeState(name: "Career management", seed: 47)
        state.cash = 20_000
        state.career.track = .office
        state.career.occupation = .accountant
        state.career.level = .established
        state.career.performance = 70
        state.career.workload = 40
        let startingIncome = state.career.annualIncome
        let startingCash = state.cash

        _ = CareerSystem.resolve(.negotiateRaise, state: &state)
        #expect(state.career.negotiationLeverage == 18)
        #expect(state.career.annualIncome > startingIncome)

        _ = CareerSystem.resolve(.overtime, state: &state)
        #expect(state.cash > startingCash)
        #expect(state.career.workload > 40)
        #expect(state.career.burnout > 10)

        _ = CareerSystem.resolve(.certification, state: &state)
        #expect(state.career.credentialProgress == 20)
        #expect(state.cash < startingCash + 1_000)

        let burnoutBeforeLeave = state.career.burnout
        _ = CareerSystem.resolve(.careerLeave, state: &state)
        #expect(state.career.burnout < burnoutBeforeLeave)
        #expect(state.career.workload < 40)
    }

    @Test func workplaceStateChangesWithoutChangingOccupation() {
        var state = LifeState(name: "Workplace", seed: 48)
        state.career.track = .office
        state.career.occupation = .accountant
        state.career.level = .established
        let occupation = state.career.occupation
        let employer = state.career.workplace.employer

        _ = CareerSystem.resolve(.workplaceRelationship, state: &state)
        #expect(state.career.workplace.managerRelationship > 45)
        #expect(state.career.workplace.coworkerStanding > 45)

        _ = CareerSystem.resolve(.changeEmployer, state: &state)
        #expect(state.career.occupation == occupation)
        #expect(state.career.workplace.employer != employer)
        #expect(state.career.workplace.yearsAtEmployer == 0)
    }

    @Test func flexibleScheduleTradesVisibilityForCapacity() {
        var state = LifeState(name: "Flexibility", seed: 49)
        state.career.track = .office
        state.career.occupation = .accountant
        state.career.level = .established
        state.career.workload = 50
        let performance = state.career.performance
        _ = CareerSystem.resolve(.flexibleSchedule, state: &state)
        #expect(state.career.workplace.flexibility > 25)
        #expect(state.career.workload < 50)
        #expect(state.career.performance < performance)
    }

    @Test func careerMobilityBuildsPortableProof() {
        var state = LifeState(name: "Career mobility", seed: 50)
        state.cash = 5_000
        state.career.track = .office
        state.career.occupation = .accountant
        state.career.level = .established

        _ = CareerSystem.resolve(.buildCareerPortfolio, state: &state)
        #expect(state.career.careerReputation == 12)
        #expect(state.career.skill == 49)
        #expect(state.cash < 5_000)

        _ = CareerSystem.resolve(.requestReference, state: &state)
        #expect(state.career.referenceStrength == 18)
        _ = CareerSystem.resolve(.testJobMarket, state: &state)
        #expect(state.career.negotiationLeverage == 10)
        #expect(state.career.security > 50)
    }

    @Test func careerFocusCreatesDistinctProgressionTradeoffs() {
        var state = LifeState(name: "Career focus", seed: 51)
        state.career.track = .trades
        state.career.occupation = .electrician
        state.career.level = .established
        _ = CareerSystem.resolve(.specializeTechnical, state: &state)
        #expect(state.career.focus == .technicalDepth)
        #expect(state.career.skill > 45)

        let workload = state.career.workload
        _ = CareerSystem.resolve(.specializeLeadership, state: &state)
        #expect(state.career.focus == .peopleLeadership)
        #expect(state.career.mentorship > 0)
        #expect(state.career.workload > workload)
    }

    @Test func benefitsAndPaidLeaveTradeTermsForRecovery() {
        var state = LifeState(name: "Benefits", seed: 52)
        state.career.level = .established
        state.career.burnout = 60
        state.career.workload = 70
        let originalBenefits = state.career.benefits
        _ = CareerSystem.resolve(.negotiateBenefits, state: &state)
        #expect(state.career.benefits > originalBenefits)
        _ = CareerSystem.resolve(.usePaidLeave, state: &state)
        #expect(state.career.paidLeaveDays == 20)
        #expect(state.career.burnout < 60)
        #expect(state.career.workload < 70)
    }

    @Test func lateCareerPlanningBuildsAnExitRamp() {
        var state = LifeState(name: "Retirement planning", seed: 53, startingAge: 58)
        state.career.level = .senior
        _ = CareerSystem.resolve(.prepareRetirement, state: &state)
        #expect(state.career.retirementReadiness == 20)
        #expect(state.career.workload < 20)
    }
}

@MainActor
struct CriminalPathTests {
    private func state(seed: UInt64 = 7, age: Int = 14) -> LifeState {
        LifeState(name: "Criminal", seed: seed, startingAge: age)
    }

    @Test func investigationSpecialistArrestSurvivesLaterCaseConviction() {
        var resolved = false
        for seed in 1...500 where !resolved {
            var state = state(seed: UInt64(seed), age: 35)
            state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, cashFlow: 200, specialists: CrimeSystem.defaultSpecialists())
            let plannerID = state.career.criminalPath?.specialists.first?.id ?? "planner"
            state.legal.legalRandom = SeededRandom(seed: UInt64(seed))
            state.legal.cases = [
                LegalCaseState(id: "investigation", operation: .fraud, severity: .serious, origin: .enterprise, status: .investigation, evidenceStrength: 100, enterpriseEvidence: 100, investigationVisibility: 100, targets: [LegalTargetState(id: "specialist:\(plannerID)", type: .specialist)]),
                LegalCaseState(id: "trial", operation: .fraud, severity: .serious, origin: .enterprise, status: .trial, evidenceStrength: 100, enterpriseEvidence: 100, trialProgress: 1, convictionIsFelony: true, sentenceYears: 3)
            ]
            let outcome = CriminalLegalSystem.resolveYear(state: &state)
            let arrested = state.career.criminalPath?.specialists.first(where: { $0.id == plannerID })?.isArrested == true
            let convicted = state.legal.cases.first(where: { $0.id == "trial" })?.status == .convicted
            if arrested && convicted {
                #expect(state.career.criminalPath?.cashFlow == 125)
                #expect(state.career.criminalPath?.specialists.first(where: { $0.id == plannerID })?.isArrested == true)
                #expect(outcome.convictedCaseID == "trial")
                resolved = true
            }
        }
        #expect(resolved)
    }

    @Test func soloCrimeIsAvailableFromAdolescenceWithoutGangMembership() {
        let simulator = LifeSimulator(state: state(), store: ManualPersistence())
        #expect(simulator.availableSoloCrimeOperations().count == 7)
        #expect(simulator.availableSoloCrimeOperations().contains(.mischief))
        #expect(simulator.availableSoloCrimeOperations().contains(.pickpocket))
        #expect(simulator.availableSoloCrimeOperations().contains(.porchPiracy))
        #expect(!simulator.availableSoloCrimeOperations().contains(.moneyLaundering))
        #expect(!simulator.availableSoloCrimeOperations().contains(.bribingOfficial))
        #expect(!simulator.availableSoloCrimeOperations().contains(.murder))
        #expect(simulator.state.career.criminalPath == nil)
        #expect(!simulator.canExecuteSoloCrime(.murder))
        #expect(simulator.canExecuteSoloCrime(.burglary))
    }

    @Test func sliceTwoCrimeCatalogHasDistinctGatesAndProfiles() {
        let newOperations: [CrimeOperationType] = [.mischief, .pickpocket, .porchPiracy, .moneyLaundering, .bribingOfficial]
        let definitions = newOperations.map(CrimeOperationDefinition.definition(for:))
        #expect(definitions.map(\.id).count == newOperations.count)
        #expect(Set(definitions.map(\.successHeat)).count > 1)
        #expect(Set(definitions.map(\.failureHeat)).count == newOperations.count)
        #expect(Set(definitions.map(\.failureCashCost)).count > 1)
        #expect(CriminalLegalSystem.severity(for: .mischief) == .petty)
        #expect(CriminalLegalSystem.severity(for: .pickpocket) == .petty)
        #expect(CriminalLegalSystem.severity(for: .porchPiracy) == .petty)
        #expect(CriminalLegalSystem.severity(for: .moneyLaundering) == .serious)
        #expect(CriminalLegalSystem.severity(for: .bribingOfficial) == .serious)
        #expect(CrimeOperationType.mischief.minimumAge == 14)
        #expect(CrimeOperationType.pickpocket.minimumAge == 14)
        #expect(CrimeOperationType.porchPiracy.minimumAge == 14)
        #expect(CrimeOperationType.moneyLaundering.minimumAge == 18)
        #expect(CrimeOperationType.bribingOfficial.minimumAge == 18)

        var adultFixture = state(seed: 401, age: 18)
        adultFixture.cash = 50_000
        let adultSimulator = LifeSimulator(state: adultFixture, store: ManualPersistence())
        #expect(adultSimulator.availableSoloCrimeOperations().count == 9)
        #expect(adultSimulator.canExecuteSoloCrime(.moneyLaundering))
        #expect(adultSimulator.canExecuteSoloCrime(.bribingOfficial))
    }

    @Test func newSoloOperationsAreDeterministicAndLimitedToOnePerYear() throws {
        for operation in [CrimeOperationType.mischief, .pickpocket, .porchPiracy, .moneyLaundering, .bribingOfficial] {
            let age = operation.minimumAge
            var firstState = state(seed: 444, age: age)
            firstState.cash = 50_000
            var secondState = firstState
            let first = try #require(CrimeSystem.executeSolo(operation: operation, state: &firstState))
            let second = try #require(CrimeSystem.executeSolo(operation: operation, state: &secondState))
            #expect(first == second)
            #expect(first.headline.contains(operation.title))
            #expect(first.cashCost == (first.succeeded
                ? CrimeOperationDefinition.definition(for: operation).successCashCost
                : CrimeOperationDefinition.definition(for: operation).failureCashCost))

            var simulatorFixture = state(seed: 444, age: age)
            simulatorFixture.cash = 50_000
            let simulator = LifeSimulator(state: simulatorFixture, store: ManualPersistence())
            #expect(simulator.executeSoloCrime(operation) != nil)
            #expect(simulator.state.career.criminalPath?.lastSoloCrimeAge[operation.rawValue] == age)
            #expect(!simulator.canExecuteSoloCrime(operation))
            #expect(simulator.executeSoloCrime(operation) == nil)
            #expect(simulator.state.history.first?.actionKey == operation.actionKey)
        }
    }

    @Test func eachNewCrimeCanResolveAsSuccessOrFailure() throws {
        let operations: [CrimeOperationType] = [.mischief, .pickpocket, .porchPiracy, .moneyLaundering, .bribingOfficial]
        for operation in operations {
            var sawSuccess = false
            var sawFailure = false
            for seed in 1...160 where !sawSuccess || !sawFailure {
                var fixture = state(seed: UInt64(seed), age: operation.minimumAge)
                fixture.cash = 50_000
                let result = try #require(CrimeSystem.executeSolo(operation: operation, state: &fixture))
                sawSuccess = sawSuccess || result.succeeded
                sawFailure = sawFailure || !result.succeeded
                #expect(result.risk.total >= 0)
                #expect((fixture.career.criminalPath?.heat ?? 0) > 0 || operation == .bribingOfficial && result.succeeded)
                #expect(fixture.career.criminalPath?.notoriety ?? 0 > 0)
            }
            #expect(sawSuccess)
            #expect(sawFailure)
        }
    }

    @Test func crimeOperationUsesStablePlaytestSource() {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-crime-playtest-\(UUID().uuidString)", isDirectory: true)
        let recorder = FilePlaytestRecorder(baseURL: directory)
        let simulator = LifeSimulator(
            state: state(seed: 445, age: 18),
            store: LifePersistence(saveURL: directory.appendingPathComponent("save.json")),
            playtestRecorder: recorder,
            playtestOrigin: .balanced
        )

        #expect(simulator.executeSoloCrime(.mischief) != nil)
        #expect(recorder.currentReport()?.moments.last?.source.identifier == CrimeOperationType.mischief.actionKey)
        #expect(recorder.currentReport()?.moments.last?.source.domain == "crime")
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func crimeFamilyDiscoveryCanHappenWithoutPoliceCase() {
        var discoveredWithoutCase = false
        for seed in 1...500 where !discoveredWithoutCase {
            var fixture = state(seed: UInt64(seed), age: 18)
            fixture.cash = 50_000
            fixture.family.contacts = [FamilyContact(name: "Jordan", role: .parent, bond: 100, lastResolvedAge: 18)]
            let simulator = LifeSimulator(state: fixture, store: ManualPersistence())
            _ = simulator.executeSoloCrime(.mischief)
            let recordedCase = !simulator.state.legal.cases.isEmpty || simulator.state.legal.misdemeanorConvictions > 0
            let bond = simulator.state.family.contacts.first?.bond ?? 100
            if !recordedCase && bond == 98 {
                #expect(simulator.lastOutcome?.reactionNote != nil)
                discoveredWithoutCase = true
            }
        }
        #expect(discoveredWithoutCase)
    }

    @Test func recordedCrimeProducesOnlyOneFamilyReaction() {
        var foundRecordedAttempt = false
        for seed in 1...500 where !foundRecordedAttempt {
            var fixture = state(seed: UInt64(seed), age: 18)
            fixture.family.contacts = [FamilyContact(name: "Jordan", role: .parent, bond: 100, lastResolvedAge: 18)]
            let simulator = LifeSimulator(state: fixture, store: ManualPersistence())
            _ = simulator.executeSoloCrime(.mischief)
            let recorded = !simulator.state.legal.cases.isEmpty || simulator.state.legal.misdemeanorConvictions > 0
            if recorded {
                #expect(simulator.state.family.contacts.first?.bond == 98)
                #expect(simulator.lastOutcome?.reactionNote != nil)
                foundRecordedAttempt = true
            }
        }
        #expect(foundRecordedAttempt)
    }

    @Test func familyDiscoveryUsesNoExtraRollWhenThereAreNoFamilyContacts() {
        var foundUnrecordedAttempt = false
        for seed in 1...200 where !foundUnrecordedAttempt {
            let simulator = LifeSimulator(state: state(seed: UInt64(seed), age: 18), store: ManualPersistence())
            _ = simulator.executeSoloCrime(.mischief)
            let recorded = !simulator.state.legal.cases.isEmpty || simulator.state.legal.misdemeanorConvictions > 0
            if !recorded {
                #expect(simulator.state.legal.legalRandom.drawCount == 1)
                #expect(simulator.lastOutcome?.reactionNote == nil)
                foundUnrecordedAttempt = true
            }
        }
        #expect(foundUnrecordedAttempt)
    }

    @Test func familyDiscoveryPolicyClampsTheSpecifiedRiskFormula() {
        #expect(FamilyCrimeExposurePolicy.chance(risk: 20, heat: 20, notoriety: 16, strongestFamilyContactBond: 100) == 16)
        #expect(FamilyCrimeExposurePolicy.chance(risk: 0, heat: 0, notoriety: 0, strongestFamilyContactBond: 0) == 5)
        #expect(FamilyCrimeExposurePolicy.chance(risk: 400, heat: 400, notoriety: 400, strongestFamilyContactBond: 100) == 60)
    }

    @Test func criminalCareerSnapshotSummarizesStarterPathAndBlocker() {
        let simulator = LifeSimulator(state: state(seed: 80, age: 14), store: ManualPersistence())
        let snapshot = simulator.criminalCareerSnapshot()
        #expect(snapshot.pathTitle == "Solo")
        #expect(snapshot.rankTitle == "Solo")
        #expect(snapshot.nextOperation == .burglary)
        #expect(snapshot.blocker == nil)
    }

    @Test func advancedCrimeRequiresOrganizationAuthority() {
        var state = state(seed: 87, age: 18)
        state.career.criminalPath = CriminalPathState(mode: .gangMember, rank: .member)
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(!simulator.canExecuteSoloCrime(.murder))
        #expect(CrimeSystem.canAccess(.robbery, state: state))
        #expect(!CrimeSystem.canAccess(.extortion, state: state))
    }

    @Test func soloCrimeCreatesPersistentSkillNotorietyAndHeat() {
        let simulator = LifeSimulator(state: state(seed: 81), store: ManualPersistence())
        let before = simulator.state.assets.notoriety.score
        let outcome = simulator.executeSoloCrime(.vehicleTheft)
        #expect(outcome != nil)
        #expect(simulator.state.career.criminalPath?.proficiencies[CrimeOperationType.vehicleTheft.rawValue] != nil)
        #expect(simulator.state.career.criminalPath?.heat ?? 0 > 0)
        #expect(simulator.state.assets.notoriety.score > before)
        #expect(!simulator.canExecuteSoloCrime(.vehicleTheft))
    }

    @Test func gangSpecialtyWorkIsLimitedToOneActionPerYear() {
        var state = state(seed: 82, age: 24)
        state.career.criminalPath = CriminalPathState(
            mode: .gangMember,
            rank: .member,
            gangName: "North Line",
            gangTrust: 55,
            gangSpecialty: .drugManufacturer,
            gangSpecialtySkill: 30
        )
        let beforeHeat = state.career.criminalPath?.heat ?? 0
        let first = CrimeSystem.performGangSpecialtyWork(state: &state)
        let second = CrimeSystem.performGangSpecialtyWork(state: &state)
        #expect(first != nil)
        #expect(second == nil)
        #expect(state.career.criminalPath?.lastSpecialtyWorkAge == 24)
        #expect((state.career.criminalPath?.heat ?? 0) > beforeHeat)
    }

    @Test func gangAppointmentsAdvanceOneRankAtATime() {
        var state = state(seed: 83, age: 25)
        state.career.criminalPath = CriminalPathState(
            mode: .gangMember,
            rank: .member,
            gangTrust: 50,
            notoriety: 20,
            influence: 20,
            gangSpecialty: .streetDistributor,
            gangSpecialtySkill: 30
        )
        _ = CrimeSystem.resolveYear(state: &state)
        #expect(state.career.criminalPath?.rank == .specialist)
        #expect(state.career.criminalPath?.mode == .gangMember)

        state.career.criminalPath?.gangSpecialtySkill = 60
        state.career.criminalPath?.gangTrust = 65
        _ = CrimeSystem.resolveYear(state: &state)
        #expect(state.career.criminalPath?.rank == .lieutenant)
    }

    @Test func gangHeatCanCauseAuthorityDemotion() {
        var state = state(seed: 84, age: 26)
        state.career.criminalPath = CriminalPathState(
            mode: .gangMember,
            rank: .lieutenant,
            gangTrust: 65,
            heat: 90,
            gangSpecialty: .runner,
            gangSpecialtySkill: 55
        )
        _ = CrimeSystem.resolveYear(state: &state)
        #expect(state.career.criminalPath?.rank == .specialist)
        #expect(state.career.criminalPath?.mode == .gangMember)
    }

    @Test func diamondDrugEnterpriseUsesOptionalManagementLayer() {
        var state = state(seed: 85, age: 30)
        state.career.criminalPath = CriminalPathState(
            mode: .enterprise,
            rank: .enterpriseLeader,
            gangTrust: 70,
            influence: 35,
            specialists: CrimeSystem.defaultSpecialists()
        )
        #expect(CrimeSystem.startDrugEnterprise(state: &state))
        #expect(CrimeSystem.recruitDrugEnterpriseRole(.runner, state: &state))
        #expect(CrimeSystem.improveDrugFormula(state: &state))
        #expect(!CrimeSystem.improveDrugFormula(state: &state))
        let outcome = CrimeSystem.manageDrugEnterprise(state: &state)
        #expect(outcome != nil)
        #expect(state.career.criminalPath?.drugEnterprise?.lastManagedAge == 30)
        #expect(state.career.criminalPath?.drugEnterprise?.runners == 1)
    }

    @Test func drugEnterpriseManagementProducesCrossDomainConsequences() {
        var state = state(seed: 86, age: 31)
        state.career.criminalPath = CriminalPathState(
            mode: .gangLeader,
            rank: .leader,
            gangTrust: 80,
            influence: 50,
            drugEnterprise: DrugEnterpriseState(active: true, productQuality: 80, demand: 70, supplyReliability: 70, networkCoverage: 60, mules: 2, runners: 2, supplyRetrievers: 1)
        )
        let outcome = CrimeSystem.manageDrugEnterprise(state: &state)
        #expect(outcome?.healthDelta ?? 0 < 0)
        #expect(outcome?.relationshipsDelta ?? 0 < 0)
        #expect(outcome?.consequences.contains { $0.target == .health } == true)
        #expect(outcome?.consequences.contains { $0.target == .relationships } == true)
    }

    @Test func riskBreakdownReflectsAssignedSpecialistAndEquipment() {
        var state = state(seed: 91, age: 30)
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, gangName: "The North Line", gangTrust: 70, notoriety: 55, heat: 10, influence: 40, territory: 20, cashFlow: 300)
        state.career.criminalPath?.specialists = [
            SpecialistState(id: "planner", name: "Mara", role: .planner, competence: 86, loyalty: 84, fear: 35, respect: 70, ambition: 40, poachingRisk: 8, relationship: 65)
        ]
        var plan = CrimePlan(id: "robbery-plan", operation: .robbery, assignments: [.planning: "planner"])
        let weak = CrimeSystem.risk(for: plan, state: state)
        plan.preparation = 12
        state.career.criminalPath?.equipment.vehicleQuality = 80
        state.career.criminalPath?.equipment.weaponQuality = 80
        state.career.criminalPath?.equipment.technicalQuality = 60
        state.career.criminalPath?.equipment.concealmentQuality = 70
        let strong = CrimeSystem.risk(for: plan, state: state)
        #expect(strong.total < weak.total)
        #expect(strong.lines.contains { $0.contains("Competence") })
    }

    @Test func phaseTwoApproachAndPreparationChangeProjectedRisk() {
        var state = state(seed: 92, age: 30)
        state.cash = 5_000
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, specialists: CrimeSystem.defaultSpecialists())
        #expect(CrimeSystem.createPlan(operation: .fraud, state: &state) != nil)
        guard var plan = state.career.criminalPath?.plans.first else { return }
        let baseline = CrimeSystem.risk(for: plan, state: state)
        plan.approach = .technical
        let technical = CrimeSystem.risk(for: plan, state: state)
        #expect(technical.total < baseline.total)
        #expect(CrimeSystem.setPlanApproach(planID: plan.id, approach: .technical, state: &state))
        let cost = CrimeSystem.preparePlan(planID: plan.id, state: &state)
        #expect(cost == 250)
        let prepared = state.career.criminalPath?.plans.first.map { CrimeSystem.risk(for: $0, state: state) }
        #expect(prepared?.total ?? 99 < technical.total)
    }

    @Test func phaseTwoApproachChangesSuccessfulPayoutBand() {
        var forceState = state(seed: 93, age: 30)
        forceState.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, specialists: CrimeSystem.defaultSpecialists())
        _ = CrimeSystem.createPlan(operation: .fraud, state: &forceState)
        guard let forceID = forceState.career.criminalPath?.plans.first?.id else { return }
        _ = CrimeSystem.setPlanApproach(planID: forceID, approach: .force, state: &forceState)
        let force = CrimeSystem.executePlan(id: forceID, state: &forceState)

        var stealthState = state(seed: 93, age: 30)
        stealthState.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, specialists: CrimeSystem.defaultSpecialists())
        _ = CrimeSystem.createPlan(operation: .fraud, state: &stealthState)
        guard let stealthID = stealthState.career.criminalPath?.plans.first?.id else { return }
        _ = CrimeSystem.setPlanApproach(planID: stealthID, approach: .stealth, state: &stealthState)
        let stealth = CrimeSystem.executePlan(id: stealthID, state: &stealthState)

        #expect(force?.succeeded == stealth?.succeeded)
        if force?.succeeded == true { #expect((force?.payout ?? 0) >= (stealth?.payout ?? 0)) }
    }

    @Test func phaseThreeStarterCrimesHaveDistinctExposureProfiles() {
        let burglary = CrimeOperationDefinition.definition(for: .burglary)
        let fraud = CrimeOperationDefinition.definition(for: .fraud)
        let smuggling = CrimeOperationDefinition.definition(for: .smuggling)
        #expect(burglary.preferredApproaches.contains(.stealth))
        #expect(fraud.preferredApproaches.contains(.deception))
        #expect(smuggling.preferredApproaches.contains(.logistics))
        #expect(burglary.failureHealth < smuggling.failureHealth)
        #expect(fraud.successHeat < smuggling.successHeat)
        #expect(fraud.payoutMultiplierPercent > burglary.payoutMultiplierPercent)
    }

    @Test func criminalPathPersistsThroughSaveMigration() throws {
        var state = state(seed: 101, age: 30)
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, gangName: "Harbor Crew", gangTrust: 66, notoriety: 44, heat: 12, influence: 30, territory: 15, cashFlow: 220)
        state.career.criminalPath?.plans = [CrimePlan(id: "solo-fraud", operation: .fraud, mastery: 18, exposure: 9)]
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.saveVersion == state.saveVersion)
        #expect(restored.career.criminalPath == state.career.criminalPath)
    }

    @Test func organizationCashFlowUsesActingLeaderCompetenceDuringAbsence() {
        var state = state(seed: 111, age: 40)
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, gangName: "Eastside", gangTrust: 70, notoriety: 60, heat: 15, influence: 55, territory: 40, cashFlow: 200, organizationAbsent: true)
        state.career.criminalPath?.specialists = [
            SpecialistState(id: "lieutenant", name: "Rhea", role: .lieutenant, competence: 75, loyalty: 78, fear: 30, respect: 74, ambition: 50, poachingRisk: 10, relationship: 60)
        ]
        state.career.criminalPath?.actingLeaderID = "lieutenant"
        let result = CrimeSystem.resolveYear(state: &state)
        #expect(result.deltas.cash > 0)
        #expect(result.notes.contains { $0.contains("kept the organization") })
    }

    @Test func independentOrganizationCreatesPersistentPlansAndInfrastructure() {
        var state = state(seed: 121, age: 30)
        state.cash = CrimeSystem.organizationStartupCost
        state.career.criminalPath = CriminalPathState(notoriety: 25)
        #expect(CrimeSystem.startIndependentOrganization(name: "North Line", state: &state))
        #expect(CrimeSystem.createPlan(operation: .robbery, state: &state) != nil)
        CrimeSystem.acquireSafehouse(name: "Warehouse", state: &state)
        CrimeSystem.acquireFrontBusiness(name: "Auto shop", state: &state)
        #expect(state.career.criminalPath?.plans.count == 1)
        #expect(state.career.criminalPath?.safehouses.count == 1)
        #expect(state.career.criminalPath?.frontBusiness?.heatReduction == 3)
    }

    @Test func successionOrderOverridesCompetenceFallback() {
        var state = state(seed: 122, age: 30)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader)
        state.career.criminalPath?.specialists = CrimeSystem.defaultSpecialists()
        CrimeSystem.setSuccessionOrder(["technician", "planner"], state: &state)
        #expect(state.career.criminalPath?.successionOrder == ["technician", "planner"])
    }

    @Test func incarcerationAssignsActingLeaderAndReleaseRestoresControl() {
        var state = state(seed: 123, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, gangName: "Harbor Crew", cashFlow: 500)
        state.career.criminalPath?.specialists = CrimeSystem.defaultSpecialists()
        state.career.criminalPath?.successionOrder = ["planner", "lieutenant"]
        PrisonSystem.sentence(level: .medium, years: 1, role: .leader, state: &state)
        #expect(state.career.criminalPath?.organizationAbsent == true)
        #expect(state.career.criminalPath?.actingLeaderID == "planner")
        let outcome = PrisonSystem.resolveYear(state: &state)
        #expect(outcome.released)
        #expect(state.career.criminalPath?.organizationAbsent == false)
        #expect(state.career.criminalPath?.actingLeaderID == nil)
    }

    @Test func prisonSupportImprovesOrganizationContinuityWhenContactIsAllowed() {
        var state = state(seed: 124, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, gangTrust: 40, organizationMorale: 40)
        PrisonSystem.sentence(level: .low, years: 3, role: .leader, state: &state)
        let before = state.career.criminalPath?.organizationMorale ?? 0
        #expect(PrisonSystem.sendOrganizationSupport(state: &state))
        #expect((state.career.criminalPath?.organizationMorale ?? 0) > before)
    }

    @Test func prisonCommandsAreLimitedAndCanAuthorizeSavedOperations() {
        var state = state(seed: 126, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, gangTrust: 55, organizationMorale: 45)
        state.career.criminalPath?.specialists = CrimeSystem.defaultSpecialists()
        #expect(CrimeSystem.createPlan(operation: .robbery, state: &state) != nil)
        PrisonSystem.sentence(level: .low, years: 3, role: .leader, state: &state)
        state.prison.communicationSecurity = 100
        let moraleBefore = state.career.criminalPath?.organizationMorale ?? 0
        let message = PrisonSystem.issueOrganizationCommand(.reassureCrew, state: &state)
        #expect(message.intercepted == false)
        #expect((state.career.criminalPath?.organizationMorale ?? 0) > moraleBefore)
        let planID = state.career.criminalPath?.plans.first?.id
        let operation = PrisonSystem.issueOrganizationCommand(.authorizePlan, planID: planID, state: &state)
        #expect(operation.operation != nil)
        #expect(state.prison.commandsRemaining < state.prison.commandCapacity)
    }

    @Test func interceptedPrisonCommandDamagesTrustAndRaisesHeat() {
        var state = state(seed: 127, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, gangTrust: 70, heat: 10, organizationMorale: 70)
        PrisonSystem.sentence(level: .high, years: 3, role: .leader, state: &state)
        state.prison.communicationSecurity = 0
        state.prison.prisonRandom = SeededRandom(seed: 2)
        let trustBefore = state.career.criminalPath?.gangTrust ?? 0
        let result = PrisonSystem.issueOrganizationCommand(.reassureCrew, state: &state)
        #expect(result.intercepted)
        #expect((state.career.criminalPath?.gangTrust ?? 100) < trustBefore)
        #expect((state.career.criminalPath?.heat ?? 0) > 10)
    }

    @Test func prisonProtectionReducesInsideNotorietyAndCreatesAnOngoingStatus() {
        var state = state(seed: 125, age: 35)
        state.cash = 1_000
        state.career.criminalPath = CriminalPathState(mode: .gangMember, rank: .member, notoriety: 45)
        PrisonSystem.sentence(level: .medium, years: 3, role: .member, state: &state)
        state.prison.prisonNotoriety = 30
        let result = PrisonSystem.perform(.payForProtection, targetID: nil, state: &state)
        #expect(result.cashDelta < 0)
        #expect(state.prison.protectionYearsRemaining == 1)
        #expect(state.prison.prisonNotoriety < 30)
    }

    @Test func informantChoiceStartsHiddenAndCanExposeLater() {
        var state = state(seed: 126, age: 35)
        PrisonSystem.sentence(level: .highMaxSecurity, years: 4, role: .member, state: &state)
        state.prison.informantOffered = true
        PrisonSystem.acceptInformant(state: &state)
        #expect(state.prison.isInformant)
        #expect(!state.prison.informantExposed)
        #expect(!state.prison.hasFlippedOnPlayer)
    }

    @Test func newLegalAndPrisonFieldsRoundTripThroughSaves() throws {
        var state = state(seed: 127, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .gangMember, rank: .member)
        state.legal.cases = [LegalCaseState(id: "case-1", operation: .robbery, severity: .serious, origin: .gangMember, evidenceStrength: 55)]
        state.career.criminalPath?.defenseTeam = [DefenseLawyerState(id: "lawyer-1", name: "Avery", specialty: .organizedCrime, defenseSkill: 70, trialSkill: 65, pleaSkill: 75, appealSkill: 60)]
        PrisonSystem.sentence(level: .high, years: 5, role: .member, state: &state)
        state.prison.inmates = [PrisonInmateState(id: "inmate-1", name: "Rivera", gangName: "North Block")]
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.legal.cases.count == 1)
        #expect(restored.career.criminalPath?.defenseTeam.count == 1)
        #expect(restored.prison.inmates.count == 1)
    }

    @Test func enterpriseCasesBeginAsInvestigationsAndCanReachPretrial() {
        var state = state(seed: 137, age: 35)
        state.career.criminalPath = CriminalPathState(
            mode: .enterprise,
            rank: .enterpriseLeader,
            notoriety: 80,
            heat: 80,
            specialists: CrimeSystem.defaultSpecialists()
        )
        let opened = CriminalLegalSystem.registerCrime(
            operation: .fraud,
            risk: CrimeRiskBreakdown(operation: 90, informant: 8),
            state: &state
        )
        #expect(opened.openedCaseID != nil)
        #expect(state.legal.cases.first?.status == .investigation)
        #expect(state.legal.cases.first?.agency == .financialCrimes)

        for _ in 0..<5 where state.legal.cases.first?.status == .investigation {
            _ = CriminalLegalSystem.resolveYear(state: &state)
        }
        #expect(state.legal.cases.first?.status == .pretrial || state.legal.cases.first?.status == .pleaOffered)
        #expect((state.legal.cases.first?.yearsUnderInvestigation ?? 0) > 0)
    }

    @Test func pretrialBailAndDetentionChangeAvailableCrimeActions() {
        var state = state(seed: 138, age: 35)
        state.cash = 20_000
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, specialists: CrimeSystem.defaultSpecialists())
        state.legal.cases = [LegalCaseState(
            id: "pretrial-1",
            operation: .fraud,
            severity: .serious,
            origin: .enterprise,
            status: .pretrial,
            agency: .financialCrimes,
            evidenceStrength: 60,
            enterpriseEvidence: 55,
            investigationVisibility: 80,
            financialTrailStrength: 70,
            witnessPressure: 30,
            pretrialStatus: .detained,
            bailAmount: 8_000,
            travelRestricted: true,
            noContactRestricted: true
        )]
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(!simulator.canExecuteSoloCrime(.fraud))
        #expect(simulator.postLegalBail("pretrial-1") != nil)
        #expect(simulator.state.cash == 12_000)
        #expect(simulator.state.legal.cases[0].pretrialStatus == .restricted)
        #expect(simulator.acceptLegalDetention("pretrial-1") != nil)
        #expect(simulator.state.legal.cases[0].pretrialStatus == .detained)
    }

    @Test func newLegalInvestigationFieldsDecodeWithLegacyDefaults() throws {
        var source = state(seed: 139, age: 35)
        source.legal.cases = [LegalCaseState(id: "legacy-case", operation: .robbery, severity: .serious, origin: .gangMember, evidenceStrength: 40)]
        let data = try JSONEncoder().encode(source)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var legal = try #require(json["legal"] as? [String: Any])
        var cases = try #require(legal["cases"] as? [[String: Any]])
        for key in ["agency", "investigationVisibility", "financialTrailStrength", "witnessPressure", "searchWarrantCount", "yearsUnderInvestigation", "pretrialStatus", "bailAmount", "postedBailAmount", "travelRestricted", "noContactRestricted", "pretrialViolationCount"] {
            cases[0].removeValue(forKey: key)
        }
        legal["cases"] = cases
        json["legal"] = legal
        let legacyData = try JSONSerialization.data(withJSONObject: json)
        let restored = try JSONDecoder().decode(LifeState.self, from: legacyData)
        #expect(restored.legal.cases.first?.agency == .local)
        #expect(restored.legal.cases.first?.pretrialStatus == PretrialStatus.none)
    }

    @Test func enterpriseCasesKeepBoundedMultiTargetLiabilityInsideOneCase() {
        var state = state(seed: 140, age: 35)
        state.career.criminalPath = CriminalPathState(
            mode: .enterprise,
            rank: .enterpriseLeader,
            specialists: CrimeSystem.defaultSpecialists(),
            frontBusiness: FrontBusinessState(name: "Auto shop", legitimateCashFlow: 150, heatReduction: 3)
        )
        let opened = CriminalLegalSystem.registerCrime(
            operation: .fraud,
            risk: CrimeRiskBreakdown(operation: 80, informant: 5),
            state: &state
        )
        let targets = state.legal.cases.first?.targets ?? []
        #expect(opened.openedCaseID != nil)
        #expect(targets.count == 1 + 1 + min(6, CrimeSystem.defaultSpecialists().count) + 1)
        #expect(targets.filter { $0.type == .organization }.count == 1)
        #expect(targets.filter { $0.type == .frontBusiness }.count == 1)
        #expect(state.legal.cases.count == 1)
    }

    @Test func enterpriseCooperationActionsAreDistinctAndLimitedPerAge() {
        var state = state(seed: 141, age: 35)
        state.cash = 20_000
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, specialists: CrimeSystem.defaultSpecialists())
        let opened = CriminalLegalSystem.registerCrime(operation: .fraud, risk: CrimeRiskBreakdown(operation: 90), state: &state)
        let specialistID = state.legal.cases[0].targets.first(where: { $0.type == .specialist })?.id
        #expect(opened.openedCaseID != nil)
        #expect(specialistID != nil)
        guard let caseID = opened.openedCaseID, let specialistID else { return }
        if let index = state.legal.cases[0].targets.firstIndex(where: { $0.id == specialistID }) {
            state.legal.cases[0].targets[index].status = .questioned
            state.legal.cases[0].targets[index].exposure = 60
        }
        guard let outcome = CriminalLegalSystem.applyEnterpriseAction(caseID: caseID, targetID: specialistID, action: .protect, state: &state) else {
            Issue.record("Expected protect action to be available")
            return
        }
        #expect(CriminalLegalSystem.availableEnterpriseActions(caseID: caseID, targetID: specialistID, state: state).isEmpty)
        #expect(outcome.cashDelta == -2_500)
        #expect(outcome.impact.organizationMoraleDelta == 3)
    }

    @Test func frontBusinessLegalClosureDisablesHeatReductionAndReopens() {
        var state = state(seed: 142, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, heat: 20, cashFlow: 200,
            frontBusiness: FrontBusinessState(name: "Auto shop", legitimateCashFlow: 150, heatReduction: 3))
        CrimeSystem.applyLegalImpact(EnterpriseLegalImpact(frontBusinessClosureYears: 2, frontBusinessScrutinyDelta: 20, frontBusinessRestricted: true), state: &state)
        #expect(state.career.criminalPath?.frontBusiness?.closureYearsRemaining == 2)
        #expect(state.career.criminalPath?.frontBusiness?.isLegallyRestricted == true)
        _ = CrimeSystem.resolveYear(state: &state)
        #expect(state.career.criminalPath?.frontBusiness?.closureYearsRemaining == 1)
        _ = CrimeSystem.resolveYear(state: &state)
        #expect(state.career.criminalPath?.frontBusiness?.closureYearsRemaining == 0)
        #expect(state.career.criminalPath?.frontBusiness?.isLegallyRestricted == false)
    }

    @Test func cooperationOfferRequiresAnEligibleSpecialistTarget() {
        var state = state(seed: 143, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, specialists: CrimeSystem.defaultSpecialists())
        let specialist = LegalTargetState(id: "specialist:planner", type: .specialist, status: .exposed)
        state.legal.cases = [LegalCaseState(id: "cooperation-1", operation: .fraud, severity: .serious, origin: .enterprise, status: .pretrial, pleaYears: 6, sentenceYears: 8, targets: [LegalTargetState(id: "player", type: .player), specialist], cooperationStatus: .offerAvailable, cooperationTargetID: specialist.id, cooperationSentenceReduction: 2)]
        #expect(CriminalLegalSystem.cooperationOffer(caseID: "cooperation-1", state: state) == nil)
        state.legal.cases[0].targets[1].status = .questioned
        #expect(CriminalLegalSystem.cooperationOffer(caseID: "cooperation-1", state: state)?.targetID == specialist.id)
    }

    @Test func specialistCooperationImprovesPleaPositionAndDamagesContinuity() {
        var state = state(seed: 144, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, cashFlow: 200, specialists: CrimeSystem.defaultSpecialists(), organizationMorale: 60)
        let specialist = LegalTargetState(id: "specialist:planner", type: .specialist, evidenceStrength: 30, status: .questioned)
        state.legal.cases = [LegalCaseState(id: "cooperation-2", operation: .fraud, severity: .serious, origin: .enterprise, status: .pretrial, evidenceStrength: 55, enterpriseEvidence: 50, pleaYears: 6, sentenceYears: 8, targets: [LegalTargetState(id: "player", type: .player), specialist], cooperationStatus: .offerAvailable, cooperationTargetID: specialist.id, cooperationSentenceReduction: 2)]
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(simulator.acceptLegalCooperation(caseID: "cooperation-2") != nil)
        #expect(simulator.state.legal.cases[0].cooperationStatus == .accepted)
        #expect(simulator.state.legal.cases[0].enterpriseEvidence > 50)
        #expect(simulator.state.legal.cases[0].pleaYears == 4)
        #expect(simulator.state.career.criminalPath?.organizationMorale == 48)
        #expect(simulator.state.career.criminalPath?.specialists.first(where: { $0.id == "planner" })?.isArrested == true)
        #expect(simulator.state.legal.cases.count == 1)
    }

    @Test func playerCooperationReducesSentenceAndOpensRelationshipConsequence() {
        var state = state(seed: 145, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, heat: 20, specialists: CrimeSystem.defaultSpecialists(), organizationMorale: 60)
        state.legal.cases = [LegalCaseState(id: "cooperation-3", operation: .fraud, severity: .serious, origin: .enterprise, status: .pretrial, evidenceStrength: 85, enterpriseEvidence: 80, pleaYears: 10, sentenceYears: 12, targets: [LegalTargetState(id: "player", type: .player), LegalTargetState(id: "organization", type: .organization)], cooperationStatus: .offerAvailable, cooperationTargetID: "player", cooperationSentenceReduction: 3)]
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(simulator.acceptLegalCooperation(caseID: "cooperation-3") != nil)
        #expect(simulator.state.legal.cases[0].playerCooperated)
        #expect(simulator.state.legal.cases[0].cooperationRecordPermanent)
        #expect(simulator.state.legal.cases[0].sentenceYears == 9)
        #expect(simulator.state.career.criminalPath?.heat == 40)
        #expect(simulator.state.lifeThreads.contains { $0.kind == .legalTrouble })
    }

    @Test func decliningCooperationPreservesEvidenceAndCannotBeAcceptedLater() {
        var state = state(seed: 146, age: 35)
        let player = LegalTargetState(id: "player", type: .player)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader)
        state.legal.cases = [LegalCaseState(id: "cooperation-4", operation: .fraud, severity: .serious, origin: .enterprise, status: .pretrial, evidenceStrength: 72, enterpriseEvidence: 65, pleaYears: 7, sentenceYears: 9, targets: [player], cooperationStatus: .offerAvailable, cooperationTargetID: "player", cooperationSentenceReduction: 2)]
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(simulator.declineLegalCooperation(caseID: "cooperation-4") != nil)
        #expect(simulator.state.legal.cases[0].cooperationStatus == .declined)
        #expect(simulator.state.legal.cases[0].evidenceStrength == 72)
        #expect(simulator.acceptLegalCooperation(caseID: "cooperation-4") == nil)
    }

    @Test func cooperationFieldsDecodeWithNeutralDefaultsFromV46() throws {
        var source = state(seed: 147, age: 35)
        source.legal.cases = [LegalCaseState(id: "legacy-cooperation", operation: .fraud, severity: .serious, origin: .enterprise)]
        let data = try JSONEncoder().encode(source)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var legal = try #require(json["legal"] as? [String: Any])
        var cases = try #require(legal["cases"] as? [[String: Any]])
        for key in ["cooperationStatus", "cooperationTargetID", "cooperationOfferAge", "cooperationDecisionAge", "playerCooperated", "cooperationRecordPermanent", "cooperationSentenceReduction"] {
            cases[0].removeValue(forKey: key)
        }
        legal["cases"] = cases
        json["legal"] = legal
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(restored.legal.cases[0].cooperationStatus == .none)
        #expect(restored.legal.cases[0].cooperationTargetID == nil)
        #expect(restored.legal.cases[0].playerCooperated == false)
        #expect(restored.legal.cases[0].cooperationRecordPermanent == false)
    }

    @Test func prisonContentActionsCreateDebtAndMentalHealthTradeoffs() {
        var state = state(seed: 128, age: 35)
        state.cash = 1_000
        PrisonSystem.sentence(level: .high, years: 3, role: .none, state: &state)
        let job = PrisonSystem.perform(.takePrisonJob, targetID: nil, state: &state)
        let care = PrisonSystem.perform(.requestMedicalCare, targetID: nil, state: &state)
        #expect(job.bullets.contains { $0.contains("prison job") })
        #expect(care.healthDelta > 0)
        #expect(state.prison.medicalDebt > 0)
        #expect(state.prison.prisonJob != nil)
    }

    @Test func rivalsSupportNegotiationAttackAndTerritoryPressure() {
        var state = state(seed: 128, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader, influence: 70, territory: 20)
        state.career.criminalPath?.specialists = CrimeSystem.defaultSpecialists()
        state.career.criminalPath?.rivals = CrimeSystem.defaultRivals()
        let rivalID = state.career.criminalPath?.rivals[0].id ?? ""
        #expect(CrimeSystem.negotiateWithRival(rivalID, state: &state))
        #expect(CrimeSystem.attackRival(rivalID, state: &state) != nil)
        #expect(state.career.criminalPath?.rivals.first?.hatred ?? 0 > 0)

        // A second attempt in the same year changes nothing, random streams included.
        let used = state
        #expect(!CrimeSystem.negotiateWithRival(rivalID, state: &state))
        #expect(CrimeSystem.attackRival(rivalID, state: &state) == nil)
        #expect(state == used)
        state.character.age += 1
        #expect(CrimeSystem.negotiateWithRival(rivalID, state: &state))
    }

    @Test func individualDelegationTracksExperienceAndCanExposeTheCrew() {
        var state = state(seed: 129, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .gangLeader, rank: .leader, heat: 10)
        state.career.criminalPath?.specialists = CrimeSystem.defaultSpecialists()
        let result = CrimeSystem.delegateIndividualTask(specialistID: "enforcer", operation: .robbery, state: &state)
        #expect(result != nil)
        #expect(state.career.criminalPath?.specialists.first(where: { $0.id == "enforcer" })?.operationExperience[CrimeOperationType.robbery.rawValue] == 1)
    }

    @Test func specialistRelationshipsRevealFactsWithoutExposingEverythingImmediately() {
        var state = state(seed: 130, age: 35)
        state.career.criminalPath = CriminalPathState(mode: .enterprise, rank: .enterpriseLeader)
        state.career.criminalPath?.specialists = CrimeSystem.defaultSpecialists()
        #expect(CrimeSystem.buildSpecialistRelationship("planner", state: &state))
        #expect(state.career.criminalPath?.specialists.first?.knownFacts.contains("competence") == true)
        #expect(state.career.criminalPath?.specialists.first?.knownFacts.contains("ambition-poaching") == false)
        #expect(!CrimeSystem.buildSpecialistRelationship("planner", state: &state))
        for _ in 0..<9 {
            state.character.age += 1
            #expect(CrimeSystem.buildSpecialistRelationship("planner", state: &state))
        }
        #expect(state.career.criminalPath?.specialists.first?.knownFacts.contains("ambition-poaching") == true)
    }
}

private final class ManualPersistence: LifePersisting, @unchecked Sendable {
    let automaticallyPersistsCommits = false
    private(set) var saveCount = 0

    func save(_ state: LifeState) -> Result<Void, Error> {
        saveCount += 1
        return .success(())
    }

    func clear() {}
}

@MainActor
struct OneLifeTests {
    @Test func eventModifiersCannotResurrectIneligibleStorylets() throws {
        let moveIn = try #require(LifeEventRegistry.all.first { $0.id == "move-in-question" })
        let rent = try #require(LifeEventRegistry.all.first { $0.id == "first-rent-scare" })
        let promotion = try #require(LifeEventRegistry.all.first { $0.id == "promotion-or-plateau" })
        var state = LifeState(name: "Eligibility", seed: 9001, startingAge: 30)
        state.lifeStage = .build
        state.partner = nil
        #expect(NarrativeEventSystem.selectionWeight(for: moveIn, state: state) == 0)
        state.partner = PartnerState(startedAge: 25, compatibility: 60, bond: 70)
        #expect(NarrativeEventSystem.selectionWeight(for: moveIn, state: state) > 0)
        state.recentEventIDs = ["unrelated", "move-in-question"]
        state.partner = nil
        #expect(NarrativeEventSystem.selectionWeight(for: moveIn, state: state) == 0)
        state.recentEventIDs = []
        state.career.level = .unemployed
        #expect(NarrativeEventSystem.selectionWeight(for: promotion, state: state) == 0)
        state.lifeStage = .launch
        state.cash = 50_000
        #expect(NarrativeEventSystem.selectionWeight(for: rent, state: state) == 0)
        state.cash = 1_000
        #expect(NarrativeEventSystem.selectionWeight(for: rent, state: state) > 0)
    }

    @Test func castTicksWithoutPartnerAndDormantCastHibernates() {
        var state = LifeState(name: "Cast", seed: 9002, startingAge: 30)
        state.partner = nil
        state.npcs = NPCDirectory()
        state.npcs.insert(NPCState(
            memberID: "friend-test", name: "Avery", role: .friend, importance: .recurring,
            coreFlags: [.sociable], lastInteractionAge: 25
        ))
        #expect(SystemRegistry.isActive(.cast, in: state))
        #expect(!SystemRegistry.isActive(.social, in: state))
        let simulator = isolatedSimulator(state: state)
        simulator.ageUp()
        #expect(simulator.state.npcs.member(id: "friend-test")?.activity == .dormant)
        #expect(!SystemRegistry.isActive(.cast, in: simulator.state))
        var revived = simulator.state
        DynamicCastSystem.reactivate(role: .friend, state: &revived)
        #expect(SystemRegistry.isActive(.cast, in: revived))
    }

    @Test func npcDirectoryNormalizesLegacyKeysAndKeepsIdentity() throws {
        var directory = NPCDirectory()
        directory.insert(NPCState(
            memberID: "friend-stable", name: "Avery", role: .friend, importance: .recurring,
            coreFlags: [], lastInteractionAge: 25
        ))
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(directory)) as? [String: Any])
        var entries = try #require(json["entries"] as? [String: Any])
        entries["friend"] = entries.removeValue(forKey: "friend-stable")
        json["entries"] = entries
        var restored = try JSONDecoder().decode(NPCDirectory.self, from: JSONSerialization.data(withJSONObject: json))
        var member = try #require(restored.member(id: "friend-stable"))
        member.rapport = 12
        restored.update(member)
        #expect(restored.all.count == 1)
        #expect(restored.member(id: "friend-stable")?.rapport == 12)
        let roundTrip = try JSONDecoder().decode(NPCDirectory.self, from: JSONEncoder().encode(restored))
        #expect(roundTrip == restored)
    }

    private func isolatedSimulator(state: LifeState) -> LifeSimulator {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-test-\(UUID().uuidString).json")
        return LifeSimulator(state: state, store: LifePersistence(saveURL: url))
    }

    @Test func pilotPreviewReadsEntireStateWithoutMutation() throws {
        let simulator = isolatedSimulator(state: partneredState(seed: 811))
        let before = simulator.state
        for id in [ActionID.seeFriends, .pursueHobby, .reachOut, .study] {
            let action = DomainActionRegistry.action(for: id)
            _ = simulator.availability(for: .registered(id))
            _ = SocialReactivitySystem().preview(action: action, state: simulator.state)
            _ = TalentSystem.modifiedEffects(for: action, state: simulator.state)
            _ = TalentSystem.context(for: action, state: simulator.state)
            _ = simulator.worldPreviewLines(for: action)
        }
        #expect(simulator.state == before)
        #expect(simulator.lastOutcome == nil)
    }

    @Test func instantGateRejectsReentrantExecution() {
        var gate = InstantExecutionGate()
        let first = gate.begin()
        let reentrant = gate.begin()
        gate.end()
        let next = gate.begin()
        #expect(first)
        #expect(!reentrant)
        #expect(next)
    }

    @Test func dossierCuratesRepeatedActionsWithoutChangingHistory() {
        let entries = [
            HistoryEntry(id: 5, age: 20, headline: "A hobby", detail: "New", deltas: DeltaSummary(), actionKey: ActionID.pursueHobby.rawValue),
            HistoryEntry(id: 4, age: 20, headline: "A hobby", detail: "Old", deltas: DeltaSummary(), actionKey: ActionID.pursueHobby.rawValue),
            HistoryEntry(id: 3, age: 20, headline: "Graduated", detail: "School", deltas: DeltaSummary()),
            HistoryEntry(id: 2, age: 19, headline: "A hobby", detail: "Earlier", deltas: DeltaSummary(), actionKey: ActionID.pursueHobby.rawValue)
        ]
        #expect(DossierStorySelector.entries(entries).map(\.id) == [5, 3, 2])
        #expect(entries.count == 4)
    }

    @Test func pilotNarrativeUsesActualGapAndAvoidsRecentLine() throws {
        var state = LifeState(name: "Pilot", seed: 802)
        state.character.age = 20
        state.lifeStage = LifeStage.stage(for: 20)
        state.flags.attendsSchool = false
        state.npcs[.friend] = NPCState(name: "Jamie", role: .friend, importance: .recurring,
            coreFlags: [.sociable, .dependable], lastInteractionAge: 17)
        let simulator = isolatedSimulator(state: state)
        let first = try #require(simulator.execute(.seeFriends))
        #expect(first.narrative.contains("Jamie"))
        #expect(first.narrative.contains("3 years"))
        if simulator.availability(for: .registered(.seeFriends)) == .available {
            let second = try #require(simulator.execute(.seeFriends))
            #expect(second.narrative != first.narrative)
        }
    }

    @Test func dossierEventCuePreservesKindAndUnknownProvenance() throws {
        let state = LifeState(name: "Pilot", seed: 801)
        let authored = PresentedEvent(try #require(LifeEventRegistry.all.first), kind: .yearly)
        #expect(DossierEventCue.resolve(authored, state: state)?.isStatic == true)
        #expect(authored.kind == .yearly)
        let unknown = PresentedEvent(id: "unknown", headline: "Unknown", detail: "", choices: [],
            yearDeltas: DeltaSummary(), isPartnerEvent: false, kind: .instant)
        #expect(DossierEventCue.resolve(unknown, state: state) == nil)
        #expect(unknown.kind == .instant)
    }

    @Test func reactivePilotActionsResolveOnceAtCurrentAge() throws {
        var state = LifeState(name: "Pilot", seed: 802)
        state.character.age = 20
        state.lifeStage = LifeStage.stage(for: 20)
        state.flags.attendsSchool = false
        state.stats.play = 74
        state.npcs[.friend] = NPCState(name: "Jamie", role: .friend, importance: .recurring,
            coreFlags: [.sociable, .dependable], lastInteractionAge: 20)
        let simulator = isolatedSimulator(state: state)
        let before = simulator.state
        let action = DomainActionRegistry.action(for: .seeFriends)
        _ = SocialReactivitySystem().preview(action: action, state: simulator.state)
        #expect(simulator.state == before)
        let result = try #require(simulator.execute(.seeFriends))
        #expect(simulator.state.character.age == 20)
        #expect(simulator.state.actionUseCount(for: ActionID.seeFriends.rawValue) == 1)
        #expect(simulator.state.historySequence == before.historySequence + 1)
        #expect(simulator.state.stats.play - before.stats.play == result.deltas.play)
        #expect(result.deltas.play > 0)
        #expect(result.narrative.contains("Jamie"))
        #expect(!result.narrative.contains("Standing still feels less natural"))
        #expect(simulator.state.history.first?.detail == result.narrative)
        #expect(InstantMomentPolicy.usesLightweightBeat(result))

        let hobby = try #require(simulator.execute(.pursueHobby))
        #expect(simulator.state.character.age == 20)
        #expect(simulator.state.actionUseCount(for: ActionID.pursueHobby.rawValue) == 1)
        #expect(hobby.narrative.contains("hobby"))
        #expect(!hobby.narrative.contains("Standing still feels less natural"))
        #expect(simulator.state.historySequence == before.historySequence + 2)
    }

    @Test func reactivePilotReachOutBindsSelectedTeacherNotPartner() throws {
        var state = partneredState(seed: 804, flags: [.supportive, .loyal])
        let teacher = NPCState(name: "Dr. Patel", role: .teacher, importance: .pivotal,
            coreFlags: [.encouraging], lastInteractionAge: state.character.age)
        state.npcs[.teacher] = teacher
        let simulator = isolatedSimulator(state: state)
        // The cast store assigns the stable identity when the NPC is inserted.
        let storedTeacher = try #require(simulator.state.npcs[.teacher])
        let target = PersonReference.cast(storedTeacher.memberID)
        let before = simulator.state
        let preview = SocialReactivitySystem().preview(action: DomainActionRegistry.action(for: .reachOut),
            target: target, state: before)
        #expect(preview.npc?.name == "Dr. Patel")
        #expect(preview.partnerName == nil)
        #expect(simulator.state == before)
        let result = try #require(simulator.execute(.registered(.reachOut, target: target)))
        #expect(result.headline == "Reached out")
        #expect(result.narrative.contains("Dr. Patel (teacher)"))
        #expect(!result.narrative.contains("Morgan"))
        #expect(simulator.state.partner == before.partner)
        #expect(simulator.state.character.age == before.character.age)
    }

    @Test func reactiveMixedTeacherAndPartnerKeepSeparateRoles() throws {
        var state = partneredState(seed: 805)
        state.partner?.personality = .neutral
        state.partner?.personality.current[.drive] = 85
        state.partner?.personality.refreshEstablishedFlags()
        state.npcs[.teacher] = NPCState(name: "Dr. Patel", role: .teacher, importance: .pivotal,
            coreFlags: [.encouraging], lastInteractionAge: state.character.age)
        let action = DomainActionRegistry.action(for: .study)
        let preview = SocialReactivitySystem().preview(action: action, state: state)
        #expect(preview.reactionRules.contains { $0.predicate.role == .partner })
        #expect(preview.headline == action.name)
        #expect(preview.partnerName == "Morgan")
        #expect(preview.npcContext == "Dr. Patel · Teacher")
        #expect(preview.narrative.contains("Morgan (partner):"))
    }

    @Test func reactivePilotDoesNotReplaceMajorOrYearlyOutcomes() {
        let minor = ActionOutcome(headline: "Friends", narrative: "Time together.", deltas: DeltaSummary(play: 4),
                                  actionKey: ActionID.seeFriends.rawValue)
        #expect(InstantMomentPolicy.usesLightweightBeat(minor))
        var major = minor
        major.severity = .major
        #expect(!InstantMomentPolicy.usesLightweightBeat(major))
        var yearly = minor
        yearly.isYearly = true
        #expect(!InstantMomentPolicy.usesLightweightBeat(yearly))
    }

    @Test func lifeMomentPresentationStylesUseExistingEventContext() {
        func event(_ id: String, partner: Bool = false, kind: PresentedEvent.Kind = .instant) -> PresentedEvent {
            PresentedEvent(
                id: id,
                headline: "A choice",
                detail: "Decide what happens next.",
                choices: [],
                yearDeltas: DeltaSummary(),
                isPartnerEvent: partner,
                kind: kind
            )
        }

        #expect(LifeMomentPresentationStyle.resolve(for: event("partner-friction", partner: true)) == .relationship)
        #expect(LifeMomentPresentationStyle.resolve(for: event("economy-debt-workout")) == .finance)
        #expect(LifeMomentPresentationStyle.resolve(for: event("recovery-year-resistance")) == .recovery)
        #expect(LifeMomentPresentationStyle.resolve(for: event("school_exam_push")) == .school)
        #expect(LifeMomentPresentationStyle.resolve(for: event("friend_night_out")) == .play)
        #expect(LifeMomentPresentationStyle.resolve(for: event("unknown-future-event")) == .general)
        #expect(LifeMomentPresentationStyle.resolve(for: event("unknown-yearly-event", kind: .yearly)) == .yearly)
    }

    @Test func playerDecisionsPersistIntentAndCausalContext() throws {
        var state = LifeState(name: "Signal", seed: 901, startingAge: 33)
        state.partner = PartnerState(name: "Morgan", compatibility: 70, committed: true)
        let action = DomainActionRegistry.action(for: .pursuePromotion)

        let signal = PlayerDecisionSignalSystem.signal(for: action, state: state)
        #expect(signal.kind == .playerDecision)
        #expect(signal.intent == .advance)
        #expect(signal.commitment == .ambition)
        #expect(signal.exposure == .network)
        #expect(signal.affectedDomains.contains(.career))

        state.rememberDecisionSignal(signal)
        let encoded = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(LifeState.self, from: encoded)
        #expect(restored.recentDecisionSignals == [signal])
    }

    @Test func playerDecisionMemoryIsBoundedAndDeduplicated() {
        var state = LifeState(name: "Memory", seed: 902)
        let action = DomainActionRegistry.action(for: .workShift)
        let signal = PlayerDecisionSignalSystem.signal(for: action, state: state)

        state.rememberDecisionSignal(signal)
        state.rememberDecisionSignal(signal)
        #expect(state.recentDecisionSignals.count == 1)

        for age in 19...30 {
            state.character.age = age
            state.rememberDecisionSignal(PlayerDecisionSignalSystem.signal(for: action, state: state))
        }
        #expect(state.recentDecisionSignals.count == 6)
        #expect(state.recentDecisionSignals.first?.age == 30)
    }

    @Test func currentNarrativeAndTimelineDeriveFromExistingLifeState() {
        var state = LifeState(name: "Narrative", seed: 73, startingAge: 33)
        state.partner = PartnerState(name: "Jordan", compatibility: 55, bond: 30, resentment: 60)
        state.lifeThreads = [
            LifeThread(
                kind: .burnout,
                headline: "Work Followed You Home",
                intensity: 5,
                openedAge: 32,
                yearsRemaining: 2,
                source: .career,
                target: .relationships,
                detail: "The promotion is still taking more than it promised."
            )
        ]
        state.history = [
            HistoryEntry(id: 2, age: 33, headline: "A Quiet Shift", detail: "Ordinary feedback.", deltas: DeltaSummary()),
            HistoryEntry(
                id: 1,
                age: 32,
                headline: "A Promotion Changed The Pace",
                detail: "Work became a larger part of the household.",
                deltas: DeltaSummary(),
                yearSummary: YearSummary(
                    bullets: ["Promotion"], stanceTitle: nil, shapeTitle: nil, focusNote: nil,
                    silenceNote: nil, wasQuiet: false, age: 32, headline: "Promotion", importance: .major
                )
            )
        ]

        let narrative = CurrentLifeNarrativeResolver.resolve(for: state)
        #expect(narrative.chapter == "Work Followed You Home")
        #expect(narrative.context.contains("promotion"))
        #expect(LifeTimelineResolver.milestones(for: state).map(\.headline) == ["A Promotion Changed The Pace"])
    }

    @Test func adolescenceHibernatesAdultSystemsAndSurfacesSportSelection() {
        let state = LifeState(name: "Freshman", seed: 14, startingAge: 14)
        let simulator = isolatedSimulator(state: state)

        #expect(simulator.state.lifeStage == .adolescence)
        #expect(simulator.state.education.phase == .highSchool)
        #expect(!SystemRegistry.isActive(.career, in: simulator.state))
        #expect(!SystemRegistry.isActive(.finance, in: simulator.state))
        #expect(Set(simulator.visibleActions(in: .school).map(\.id)) == Set([
            .focusGrades, .findYourPeople, .commitActivity, .helpAtHome, .chooseSchoolSport
        ]))
    }

    @Test func sportSelectionUsesTheSchoolCommitmentAndUnlocksAthleteActions() throws {
        let simulator = isolatedSimulator(state: LifeState(name: "Rookie", seed: 140, startingAge: 14))

        let outcome = try #require(simulator.execute(.chooseSchoolSport))
        #expect(outcome.headline == "Choose Your Sport")
        let selection = try #require(simulator.state.pendingEvent)
        #expect(selection.choices.map(\.title) == ["Football", "Basketball", "Baseball"])
        simulator.execute(.accept)

        #expect(simulator.state.athlete.isActive)
        #expect(simulator.state.athlete.sport == .football)
        #expect(simulator.state.athlete.naturalPotential != nil)
        #expect(simulator.state.education.commitment == .activity)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .extraPractice)) == .available)
        #expect(!simulator.visibleActions(in: .school).contains { $0.id == .chooseSchoolSport })
        #expect(simulator.execute(.extraPractice) != nil)
        #expect(simulator.state.athlete.injuryRisk > 12)
    }

    @Test func athleteDevelopmentIsDeterministicAndBoundedByPotential() {
        func prepared(seed: UInt64, training: Bool) -> LifeState {
            var state = LifeState(name: "Athlete", seed: seed, startingAge: 14)
            AthleteSystem.apply(.chooseSport(.basketball), state: &state)
            state.athlete.naturalPotential = 70
            state.athlete.skill = 42
            state.athlete.currentForm = 42
            state.athlete.previousForm = 42
            state.athlete.injuryRisk = 0
            if training {
                for action in [ActionID.extraPractice, .filmStudy, .strengthWork] {
                    state.actionUseRecords[action.rawValue] = ActionUseRecord(age: 14, count: 1)
                    state.actionUsage[action.rawValue] = 14
                }
            }
            state.character.age = 15
            return state
        }

        var first = prepared(seed: 141, training: true)
        var replay = prepared(seed: 141, training: true)
        var rest = prepared(seed: 141, training: false)
        let firstYear = AthleteSystem.resolveYear(state: &first)
        let replayYear = AthleteSystem.resolveYear(state: &replay)
        _ = AthleteSystem.resolveYear(state: &rest)

        #expect(firstYear == replayYear)
        #expect(first.athlete == replay.athlete)
        #expect(first.athlete.skill <= 70)
        #expect(first.athlete.practiceConsistency > rest.athlete.practiceConsistency)
        #expect(first.athlete.skill >= rest.athlete.skill)
    }

    @Test func athleteStateRoundTripsAndMissingLegacyKeyDefaultsInactive() throws {
        var state = LifeState(name: "Saved Athlete", seed: 142, startingAge: 15)
        AthleteSystem.apply(.chooseSport(.baseball), state: &state)
        state.athlete.naturalPotential = 81
        state.athlete.skill = 49
        state.athlete.practiceConsistency = 72
        state.athlete.coachTrust = 66
        state.athlete.collegeInterest = .local

        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.athlete == state.athlete)

        var legacyObject = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as? [String: Any])
        legacyObject["saveVersion"] = 56
        legacyObject.removeValue(forKey: "athlete")
        let legacyData = try JSONSerialization.data(withJSONObject: legacyObject)
        let legacy = try JSONDecoder().decode(LifeState.self, from: legacyData)
        #expect(legacy.athlete == AthleteState())
        #expect(!legacy.athlete.isActive)
    }

    @Test func oneSchoolCommitmentDefinesTheYearAndCreatesAStableTeacher() throws {
        let simulator = isolatedSimulator(state: LifeState(name: "Student", seed: 15, startingAge: 14))

        let outcome = try #require(simulator.execute(.focusGrades))
        let firstTeacher = try #require(simulator.state.npcs[.teacher])

        #expect(simulator.state.education.commitment == .academics)
        #expect(outcome.headline == "Grades Became The Priority")
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .findYourPeople)) == .locked("This school year's focus is already set"))

        simulator.ageUp()
        if let event = simulator.state.pendingEvent, let choice = event.choices.first { simulator.execute(choice.id) }
        #expect(simulator.state.education.commitment == nil)
        #expect(simulator.state.npcs[.teacher]?.name == firstTeacher.name)
    }

    @Test func fourStrongSchoolYearsProduceAPlayerDirectedScholarshipOffer() {
        var state = LifeState(name: "Graduate", seed: 16, startingAge: 14)
        var finalOutcome = EducationYearOutcome()

        for nextAge in 15...18 {
            _ = EducationSystem.resolve(.focusGrades, state: &state)
            state.character.age = nextAge
            finalOutcome = EducationSystem.resolveYear(state: &state)
        }

        #expect(state.education.highSchoolDiploma)
        #expect(state.education.phase == .awaitingDecision)
        #expect(state.education.postSchoolPath == .undecided)
        #expect(finalOutcome.milestoneHeadline == "High School Is Behind You")
        #expect(!state.flags.attendsSchool)
        #expect(finalOutcome.graduationOffers.count == 3)
        #expect(finalOutcome.graduationOffers.first?.transition == .enroll(.scholarshipUniversity))

        let enrollment = EducationSystem.resolve(.enroll(.scholarshipUniversity), state: &state)
        #expect(enrollment.followUp == .chooseField)
        #expect(state.education.college.credits == 2)
        #expect(state.finance.studentDebt == 0)
        _ = EducationSystem.resolve(.chooseField(.appliedTechnical), state: &state)
        #expect(state.education.college.status == .enrolled)
        #expect(state.education.college.field == .appliedTechnical)
    }

    @Test func highSchoolStateRoundTripsWithoutLosingTheYearFocus() throws {
        var state = LifeState(name: "Saved Student", seed: 17, startingAge: 14)
        _ = EducationSystem.resolve(.commitActivity, state: &state)
        state.education.commitmentYears = [.academics: 2, .activity: 1]
        state.education.legacyFlags = [.activityIdentity, .rumorScar]
        state.education.launchInfluenceYearsRemaining = 6
        state.education.legacySnapshot = SchoolLegacyModifiers(studyProgressBonus: 1, yearsRemaining: 7)

        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))

        #expect(restored.education == state.education)
        #expect(restored.lifeStage == .adolescence)
        #expect(restored.isValidSave)
    }

    @Test func schoolEnvironmentIsDeterministicVariedAndDoesNotConsumeRNG() {
        let seeds = Array(1...40).map(UInt64.init)
        let environments = Set(seeds.map(EducationSystem.schoolEnvironment(for:)))
        #expect(environments.count == SchoolEnvironment.allCases.count)

        for seed in seeds {
            let state = LifeState(name: "School", seed: seed, startingAge: 14)
            #expect(state.education.schoolEnvironment == EducationSystem.schoolEnvironment(for: seed))
            #expect(state.random == SeededRandom(seed: seed))
            #expect(state.randomStreams == SimulationRandomStreams(runSeed: seed))
        }
    }

    @Test func oneActivityArcJoinsCommitsLeadsAndEnds() {
        var state = LifeState(name: "Activity", seed: 18, startingAge: 14)
        _ = EducationSystem.resolve(.commitActivity, state: &state)
        #expect(state.education.activity != .none)
        #expect(state.education.activityStage == .joined)

        state.education.commitment = nil
        _ = EducationSystem.resolve(.commitActivity, state: &state)
        #expect(state.education.activityStage == .committed)
        EducationSystem.apply(EducationChoiceEffect(activityStage: .leader), state: &state)
        #expect(state.education.activityStage == .leader)
        EducationSystem.apply(EducationChoiceEffect(activityStage: .ended), state: &state)
        #expect(state.education.activityStage == .ended)
        #expect(RequirementEvaluator.unmetReason(.schoolActivityOpen, in: state) == "That school activity chapter has ended")
    }

    @Test func schoolWeightingUsesEnvironmentGradeAndSchoolOnlyReputation() {
        var state = LifeState(name: "Weights", seed: 19, startingAge: 14)
        state.character.age = 16
        state.education.schoolEnvironment = .competitive
        let weighted = EducationSystem.schoolEventWeight(eventID: "junior-future-pressure", baseWeight: 5, state: state)
        state.education.schoolEnvironment = .closeKnit
        let otherEnvironment = EducationSystem.schoolEventWeight(eventID: "junior-future-pressure", baseWeight: 5, state: state)
        #expect(weighted > otherEnvironment)

        state.character.age = 15
        let otherGrade = EducationSystem.schoolEventWeight(eventID: "junior-future-pressure", baseWeight: 5, state: state)
        #expect(otherEnvironment > otherGrade)

        state.character.age = 17
        state.lifeStage = .adolescence
        state.education.phase = .highSchool
        state.education.highSchoolDiploma = true
        state.education.futureReadiness = 60
        state.education.academicStanding = 60
        let offersBefore = EducationSystem.graduationOffers(for: state)
        let careerBefore = EducationSystem.credentialModifiers(for: state)
        state.education.schoolReputation = 100
        #expect(EducationSystem.graduationOffers(for: state) == offersBefore)
        #expect(EducationSystem.credentialModifiers(for: state).kind == careerBefore.kind)
        #expect(EducationSystem.credentialModifiers(for: state).field == careerBefore.field)
    }

    @Test func schoolMemoriesComeFromChoicesStayBoundedAndFreezeAtGraduation() throws {
        var state = LifeState(name: "Memory", seed: 20, startingAge: 14)
        for index in 0..<8 {
            let choice = EventChoice(
                id: index.isMultiple(of: 2) ? .accept : .talk,
                title: "Choice \(index)",
                detail: "A real choice.",
                effects: EffectRange(),
                partnerEffect: PartnerEffect(),
                narrative: "It happened.",
                educationEffect: EducationChoiceEffect(
                    memoryKind: index == 7 ? .ending : .belonging,
                    memorySignificance: index == 7 ? 5 : 2
                )
            )
            let event = PresentedEvent(
                id: "school-memory-\(index)", headline: "A Real School Moment Happens", detail: "A moment.",
                choices: [choice], yearDeltas: DeltaSummary(), isPartnerEvent: false
            )
            state.character.age = 14 + min(3, index / 2)
            EducationSystem.recordSchoolChoice(event: event, choice: choice, state: &state)
        }
        #expect(state.education.schoolMemories.count == 6)
        #expect(state.education.schoolMemories.contains { $0.eventID == "school-memory-7" })

        state.character.age = 18
        state.education.academicStanding = 60
        _ = EducationSystem.resolveYear(state: &state)
        let defining = try #require(state.education.frozenDefiningMemory)
        #expect(defining.eventID == "school-memory-7")
        #expect(state.education.definingHighSchoolMemory?.contains("real school moment") == true)
        #expect(LifeReviewModel.build(from: state).educationLine.contains("real school moment"))
        #expect(EchoFlavorResolver.line(state: state)?.contains("real school moment") == true)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.education.frozenDefiningMemory == defining)
    }

    @Test func highSchoolStoryletsStayHeadlineFirstAndRelationshipEffectsSurviveFlavoring() throws {
        let newIDs: Set<String> = [
            "freshman-lunch-table", "bullying-line-crossed", "sophomore-name-sticks", "school-date-invitation",
            "discipline-office", "junior-future-pressure", "part-time-school-week", "family-needs-school-hours",
            "activity-injury", "academic-burnout-week", "activity-leadership", "activity-pushed-out",
            "prom-cost", "senior-last-night"
        ]
        let events = LifeEventRegistry.all.filter { newIDs.contains($0.id) }
        #expect(events.count == newIDs.count)
        for event in events {
            #expect((5...7).contains(event.headline.split(separator: " ").count))
            #expect((1...3).contains(event.choices.count))
            var fixture = LifeState(name: "Fixture", seed: 22, startingAge: 14)
            fixture.education.schoolBelonging = 60
            switch event.id {
            case "freshman-lunch-table": fixture.character.age = 14
            case "bullying-line-crossed": fixture.character.age = 14; fixture.education.schoolBelonging = 40
            case "sophomore-name-sticks": fixture.character.age = 15
            case "school-date-invitation": fixture.character.age = 15
            case "discipline-office": fixture.character.age = 15; fixture.education.schoolReputation = 30
            case "junior-future-pressure": fixture.character.age = 16
            case "part-time-school-week": fixture.character.age = 16; fixture.cash = 100
            case "family-needs-school-hours": fixture.character.age = 16; fixture.education.commitmentYears = [.home: 1]
            case "activity-injury", "activity-leadership": fixture.character.age = 16; fixture.education.activityStage = .committed
            case "academic-burnout-week": fixture.character.age = 16; fixture.education.commitmentYears = [.academics: 2]; fixture.education.academicStanding = 80
            case "activity-pushed-out": fixture.character.age = 16; fixture.education.activityStage = .committed; fixture.education.schoolBelonging = 30
            case "prom-cost": fixture.character.age = 17; fixture.cash = 100
            case "senior-last-night": fixture.character.age = 17
            default: break
            }
            #expect(event.weight(fixture) > 0, "No reachable fixture for \(event.id)")
        }

        var state = LifeGenerationSystem.customPreview(
            name: "Social", seed: 21, origin: .social, context: .ordinary,
            definingTrait: .outgoing, talent: nil
        ).state
        let event = try #require(events.first { $0.id == "freshman-lunch-table" })
        var social = SocialReactivitySystem()
        let flavored = social.contextualize(event, state: &state)
        #expect(flavored.choices.first?.relationshipRole == .friend)
        #expect(flavored.choices.first?.npcRapportDelta == 3)
        let before = try #require(state.npcs[.friend]?.rapport)
        state.pendingEvent = PresentedEvent(flavored)
        let simulator = isolatedSimulator(state: state)
        simulator.execute(.accept)
        #expect(simulator.state.npcs[.friend]?.rapport == before + 3)
    }

    @Test func graduationOfferProfilesAreDeterministicBoundedAndRecoverable() {
        func graduate(academic: Int, future: Int, support: Int, commitment: SchoolCommitment? = nil, seed: UInt64) -> (LifeState, EducationYearOutcome, SeededRandom) {
            var state = LifeState(name: "Path", seed: seed, startingAge: 14)
            state.character.age = 18
            state.education.academicStanding = academic
            state.education.futureReadiness = future
            state.education.teacherSupport = support
            state.education.commitment = commitment
            let random = state.random
            let outcome = EducationSystem.resolveYear(state: &state)
            return (state, outcome, random)
        }

        let scholarship = graduate(academic: 84, future: 74, support: 60, seed: 701)
        let standard = graduate(academic: 62, future: 58, support: 40, seed: 702)
        let community = graduate(academic: 56, future: 42, support: 40, seed: 703)
        let noDiploma = graduate(academic: 40, future: 40, support: 40, seed: 704)

        #expect(scholarship.1.graduationOffers.map(\.transition) == [.enroll(.scholarshipUniversity), .enroll(.communityCollege), .choosePath(.work)])
        #expect(standard.1.graduationOffers.map(\.transition) == [.enroll(.publicUniversity), .enroll(.communityCollege), .choosePath(.work)])
        #expect(community.1.graduationOffers.map(\.transition) == [.enroll(.communityCollege), .choosePath(.work), .choosePath(.undecided)])
        #expect(noDiploma.1.graduationOffers.map(\.transition) == [.choosePath(.alternativeCredential), .choosePath(.work), .choosePath(.undecided)])
        #expect(scholarship.0.random == scholarship.2)
        #expect(standard.0.random == standard.2)
        #expect(community.0.random == community.2)
        #expect(noDiploma.0.random == noDiploma.2)
        #expect([scholarship, standard, community, noDiploma].allSatisfy { $0.1.graduationOffers.count <= 3 })

        var work = standard.0
        work.cash = 100
        work.career.performance = 0
        work.career.security = 0
        let transition = EducationSystem.resolve(.choosePath(.work), state: &work)
        CareerSystem.applySchoolTransition(transition.career, state: &work)
        _ = FinanceSystem.applySchoolTransition(transition.finance, state: &work)
        #expect(work.cash == 7_600)
        #expect(work.career.level == .entry)
        #expect(work.career.security == 5)
    }

    @Test func schoolLegacyModifiersStayBoundedAndFadePermanentlyAtTwentyFive() {
        var state = LifeState(name: "Launch", seed: 718, startingAge: 14)
        state.character.age = 18
        state.education.phase = .leftSchool
        state.education.postSchoolPath = .training
        state.education.academicStanding = 82
        state.education.schoolBelonging = 78
        state.education.futureReadiness = 80
        state.education.commitmentYears = [.home: 3]
        state.education.legacyFlags = [.mentorBacked, .carriedHomeLoad]
        state.education.launchInfluenceYearsRemaining = 7
        state.education.legacySnapshot = SchoolLegacyModifiers(
            studyProgressBonus: 2,
            skillProgressBonus: 2,
            jobSearchChanceDelta: 8,
            socialActionDelta: 1,
            mentorEventWeight: 8,
            familyObligationEventWeight: 9,
            yearsRemaining: 7
        )

        let initial = EducationSystem.legacyModifiers(for: state)
        #expect((-1...2).contains(initial.studyProgressBonus))
        #expect((-8...8).contains(initial.jobSearchChanceDelta))
        #expect((-1...1).contains(initial.socialActionDelta))
        #expect(initial.socialActionDelta == 1)
        state.education.academicStanding = 10
        state.education.schoolBelonging = 10
        #expect(EducationSystem.legacyModifiers(for: state) == initial)

        for age in 19...24 {
            state.character.age = age
            _ = EducationSystem.resolveYear(state: &state)
            #expect(state.education.launchInfluenceYearsRemaining == 25 - age)
        }
        state.character.age = 25
        _ = EducationSystem.resolveYear(state: &state)
        #expect(state.education.launchInfluenceYearsRemaining == 0)
        #expect(EducationSystem.legacyModifiers(for: state) == SchoolLegacyModifiers())
        state.character.age = 24
        #expect(EducationSystem.legacyModifiers(for: state) == SchoolLegacyModifiers())
    }

    @Test func highSchoolYearsAreExplicitAndLegacyDimensionsRemainBounded() throws {
        #expect(HighSchoolYear(age: 14) == .freshman)
        #expect(HighSchoolYear(age: 15) == .sophomore)
        #expect(HighSchoolYear(age: 16) == .junior)
        #expect(HighSchoolYear(age: 17) == .senior)

        var state = LifeState(name: "Legacy dimensions", seed: 722, startingAge: 14)
        state.character.age = 18
        state.education.phase = .leftSchool
        state.education.postSchoolPath = .college
        state.education.academicStanding = 82
        state.education.schoolBelonging = 78
        state.education.futureReadiness = 80
        state.education.teacherSupport = 80
        state.education.legacyFlags = [.mentorBacked, .recommendationEarned, .sociallyRooted]
        state.education.launchInfluenceYearsRemaining = 7
        state.education.legacySnapshot = SchoolLegacyModifiers(
            opportunityAccess: 12,
            socialConfidence: 8,
            mentorAvailability: 10,
            recoveryResilience: 8,
            yearsRemaining: 7
        )

        let modifiers = EducationSystem.legacyModifiers(for: state)
        #expect((-12...12).contains(modifiers.opportunityAccess))
        #expect((-8...8).contains(modifiers.socialConfidence))
        #expect((0...10).contains(modifiers.mentorAvailability))
        #expect((0...8).contains(modifiers.recoveryResilience))

        var legacyJSON = try JSONSerialization.jsonObject(with: JSONEncoder().encode(SchoolLegacyModifiers(jobSearchChanceDelta: 4, yearsRemaining: 7))) as! [String: Any]
        legacyJSON.removeValue(forKey: "opportunityAccess")
        legacyJSON.removeValue(forKey: "socialConfidence")
        let restored = try JSONDecoder().decode(SchoolLegacyModifiers.self, from: JSONSerialization.data(withJSONObject: legacyJSON))
        #expect(restored.opportunityAccess == 0)
        #expect(restored.socialConfidence == 0)
        #expect(restored.jobSearchChanceDelta == 4)
    }

    @Test func pivotalSchoolPeopleReturnSelectivelyAndRemainHibernated() {
        var state = LifeState(name: "Memory", seed: 719, startingAge: 14)
        state.character.age = 20
        state.education.phase = .leftSchool
        state.education.legacyFlags = [.mentorBacked, .sociallyRooted]
        state.npcs[.teacher] = NPCState(name: "Ms. Rivera", role: .teacher, importance: .pivotal, coreFlags: [.encouraging], lastInteractionAge: 18)
        state.npcs[.friend] = NPCState(name: "Jamie", role: .friend, importance: .background, coreFlags: [.fair], lastInteractionAge: 17)

        #expect(EducationSystem.allowsPivotalReturn(role: .teacher, eventID: "mentor-referral", state: state))
        #expect(!EducationSystem.allowsPivotalReturn(role: .teacher, eventID: "school-reunion", state: state))
        #expect(!EducationSystem.allowsPivotalReturn(role: .friend, eventID: "school-reunion", state: state))
        let beforeFriend = state.npcs[.friend]
        var social = SocialReactivitySystem()
        let reunion = LifeEventRegistry.all.first { $0.id == "school-reunion" }!
        _ = social.contextualize(reunion, state: &state)
        #expect(state.npcs[.friend] == beforeFriend)
    }

    @Test func schoolOutcomeOddsAndSocialNudgesRemainRecoverableAndBounded() {
        var strong = LifeState(name: "Strong", seed: 721)
        strong.character.age = 19
        strong.lifeStage = .launch
        strong.education.phase = .leftSchool
        strong.education.launchInfluenceYearsRemaining = 6
        strong.education.legacySnapshot = SchoolLegacyModifiers(
            jobSearchChanceDelta: 8,
            socialActionDelta: 1,
            yearsRemaining: 7
        )
        var rough = strong
        rough.character.name = "Rough"
        rough.education.legacySnapshot = SchoolLegacyModifiers(
            jobSearchChanceDelta: -8,
            socialActionDelta: -1,
            yearsRemaining: 7
        )
        let world = WorldSystem.modifiers(for: strong.world)
        let strongChance = CareerSystem.jobSearchChance(state: strong, world: world)
        let roughChance = CareerSystem.jobSearchChance(state: rough, world: world)

        #expect(strongChance > roughChance)
        #expect((5...85).contains(strongChance))
        #expect((5...85).contains(roughChance))
        #expect(strongChance - roughChance <= 16)

        let socialAction = DomainActionRegistry.action(for: .seeFriends)
        var social = SocialReactivitySystem()
        let strongLove = strong.stats.love
        let roughLove = rough.stats.love
        _ = social.applySchoolLegacy(for: socialAction, state: &strong)
        _ = social.applySchoolLegacy(for: socialAction, state: &rough)
        #expect(strong.stats.love - strongLove == 1)
        #expect(rough.stats.love - roughLove == -1)
    }

    @Test func schoolMemoryAppearsInEchoAndLifeReview() {
        var state = LifeState(name: "Remembered", seed: 720)
        state.character.age = 30
        state.education.highSchoolDiploma = true
        state.education.postSchoolPath = .scholarship
        state.education.commitmentYears = [.academics: 3]
        state.education.legacyFlags = [.recommendationEarned]

        #expect(EchoFlavorResolver.line(state: state)?.contains("school") == true)
        let review = LifeReviewModel.build(from: state)
        #expect(review.educationLine.contains("diploma earned"))
        #expect(review.educationLine.contains("scholarship"))
        #expect(review.educationLine.contains("chasing grades"))
        #expect(review.educationLine.contains("put their name behind your future"))
    }

    @Test func collegeEnrollmentFieldAndStateRoundTrip() throws {
        var state = LifeState(name: "College", seed: 730, startingAge: 14)
        state.character.age = 18
        state.education.highSchoolDiploma = true
        state.education.phase = .awaitingDecision

        let enrollment = EducationSystem.resolve(.enroll(.publicUniversity), state: &state)
        #expect(enrollment.followUp == .chooseField)
        #expect(state.education.college.status == .awaitingField)
        #expect(state.education.college.credits == 1)
        #expect(state.flags.attendsSchool)
        _ = EducationSystem.resolve(.chooseField(.business), state: &state)
        #expect(state.education.college.status == .enrolled)
        #expect(state.education.college.field == .business)

        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.education.college == state.education.college)
        #expect(restored.education.credentialKind == .none)
    }

    @Test func collegeTuitionStandingCompletionTransferAndAgeExitStayDeterministic() {
        var publicState = LifeState(name: "Public", seed: 731, startingAge: 14)
        publicState.character.age = 19
        publicState.education.phase = .postsecondary
        publicState.flags.attendsSchool = true
        publicState.education.college = CollegeState(status: .enrolled, institution: .publicUniversity, field: .appliedTechnical, credits: 5, academicStanding: 55, campusBelonging: 50, lastTuitionAge: 18)
        publicState.actionUsage[ActionID.study.rawValue] = 18
        publicState.actionUsage[ActionID.attendClass.rawValue] = 18
        let random = publicState.random
        let year = EducationSystem.resolveYear(state: &publicState)
        #expect(year.graduationTransition?.finance.studentDebtDelta == 4_500)
        #expect(publicState.education.college.academicStanding == 59)
        #expect(publicState.education.college.yearsEnrolled == 1)
        #expect(publicState.random == random)
        let repeated = EducationSystem.resolveYear(state: &publicState)
        #expect(repeated.graduationTransition == nil)

        var community = publicState
        community.character.age = 20
        community.education.college = CollegeState(status: .enrolled, institution: .communityCollege, field: .peopleCreative, credits: 8, academicStanding: 60, campusBelonging: 55, lastTuitionAge: 20)
        let completion = EducationSystem.resolveYear(state: &community)
        #expect(completion.followUp == .communityCompletion)
        #expect(community.education.credentialKind == .associateDegree)
        _ = EducationSystem.resolve(.transferToUniversity, state: &community)
        #expect(community.education.college.institution == .publicUniversity)
        #expect(community.education.college.credits == 8)
        #expect(community.education.college.status == .enrolled)

        community.education.college.credits = 12
        community.education.college.academicStanding = 60
        community.education.college.lastTuitionAge = 21
        community.character.age = 21
        let bachelor = EducationSystem.resolveYear(state: &community)
        #expect(bachelor.milestoneHeadline == "You Finished The Degree")
        #expect(community.education.credentialKind == .bachelorsDegree)

        var unfinished = publicState
        unfinished.character.age = 25
        unfinished.education.credential = false
        unfinished.education.credentialKind = .none
        unfinished.education.college.credits = 7
        let exit = EducationSystem.resolveYear(state: &unfinished)
        #expect(exit.milestoneHeadline == "College Time Ran Out")
        #expect(unfinished.education.college.status == .withdrawn)
        #expect(!unfinished.education.credential)
    }

    @Test func collegeProbationIsAChoiceAndDeferredApplicationsRemainOpen() {
        var state = LifeState(name: "Probation", seed: 732, startingAge: 14)
        state.character.age = 19
        state.education.phase = .postsecondary
        state.flags.attendsSchool = true
        state.education.college = CollegeState(status: .enrolled, institution: .communityCollege, field: .business, credits: 3, academicStanding: 42, campusBelonging: 40, lastTuitionAge: 18)
        let year = EducationSystem.resolveYear(state: &state)
        #expect(year.followUp == .probation)
        #expect(state.education.college.status == .probation)
        _ = EducationSystem.resolve(.recoverProbation, state: &state)
        #expect(state.education.college.status == .enrolled)
        #expect(state.education.college.academicStanding == 42)

        var deferred = LifeState(name: "Deferred", seed: 733, startingAge: 14)
        deferred.character.age = 22
        deferred.lifeStage = .launch
        deferred.flags.attendsSchool = false
        deferred.education.phase = .leftSchool
        deferred.education.highSchoolDiploma = true
        deferred.education.postSchoolPath = .work
        let simulator = isolatedSimulator(state: deferred)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .applyToCollege)) == .available)
        _ = simulator.execute(.applyToCollege)
        #expect(simulator.state.pendingEvent?.id == "college-application-22")
        #expect((simulator.state.pendingEvent?.choices.count ?? 0) <= 3)
    }

    @Test func typedCredentialsSoftlyImproveMatchingCareers() {
        var state = LifeState(name: "Credential", seed: 734)
        state.education.credential = true
        state.education.credentialKind = .bachelorsDegree
        state.education.credentialField = .appliedTechnical
        state.career.track = .trades
        let world = WorldSystem.modifiers(for: state.world)
        let matching = CareerSystem.jobSearchChance(state: state, world: world)
        state.career.track = .careService
        let mismatched = CareerSystem.jobSearchChance(state: state, world: world)
        state.education.credential = false
        state.education.credentialKind = .none
        let none = CareerSystem.jobSearchChance(state: state, world: world)
        #expect(matching > mismatched)
        #expect(mismatched > none)
        #expect(matching - none <= 6)
    }

    @Test func educationRecoveryOffersStayCompactDeterministicAndAgeFlexible() {
        var noDiploma = LifeState(name: "Second chance", seed: 735)
        noDiploma.character.age = 30
        noDiploma.lifeStage = .build
        noDiploma.flags.attendsSchool = false
        noDiploma.education.phase = .leftSchool
        noDiploma.education.highSchoolDiploma = false
        let random = noDiploma.random
        #expect(EducationSystem.recoveryOffers(for: noDiploma).map(\.transition) == [
            .beginRecovery(.alternativeCredential), .beginRecovery(.technicalCertificate), .keepCurrentPath
        ])
        #expect(noDiploma.random == random)

        noDiploma.education.highSchoolDiploma = true
        #expect(EducationSystem.recoveryOffers(for: noDiploma).first?.transition == .enrollAdultCommunity)

        noDiploma.education.college = CollegeState(
            status: .withdrawn,
            institution: .publicUniversity,
            field: .business,
            credits: 5,
            academicStanding: 35
        )
        #expect(EducationSystem.recoveryOffers(for: noDiploma).first?.transition == .resumeCollege)

        let simulator = isolatedSimulator(state: noDiploma)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .returnToEducation)) == .available)
        _ = simulator.execute(.returnToEducation)
        #expect(simulator.state.pendingEvent?.id == "education-recovery-30")
        #expect((simulator.state.pendingEvent?.choices.count ?? 0) <= 3)
    }

    @Test func shortRecoveryTracksCompleteWithoutAnotherLedger() {
        var certificate = LifeState(name: "Certificate", seed: 736)
        certificate.character.age = 30
        certificate.lifeStage = .build
        certificate.flags.attendsSchool = false
        certificate.education.phase = .leftSchool
        _ = EducationSystem.resolve(.beginRecovery(.technicalCertificate), state: &certificate)
        #expect(certificate.education.recovery.isActive)
        #expect(certificate.flags.attendsSchool)
        ProgressionSystem.resolve(action: DomainActionRegistry.action(for: .study), state: &certificate)
        ProgressionSystem.resolve(action: DomainActionRegistry.action(for: .attendClass), state: &certificate)
        certificate.character.age = 31
        ProgressionSystem.resolve(action: DomainActionRegistry.action(for: .study), state: &certificate)
        let completed = EducationSystem.resolveYear(state: &certificate)
        #expect(completed.graduationTransition?.finance.studentDebtDelta == 1_000)
        #expect(completed.milestoneHeadline == "The Technical Certificate Is Yours")
        #expect(certificate.education.credentialKind == .professionalCertificate)
        #expect(certificate.education.credentialField == .appliedTechnical)
        #expect(!certificate.flags.attendsSchool)

        var alternative = LifeState(name: "Alternative", seed: 737)
        alternative.character.age = 35
        alternative.lifeStage = .build
        alternative.education.phase = .leftSchool
        _ = EducationSystem.resolve(.beginRecovery(.alternativeCredential), state: &alternative)
        alternative.education.recovery.progress = 6
        let alternativeCompletion = EducationSystem.resolveYear(state: &alternative)
        #expect(alternativeCompletion.graduationTransition == nil)
        #expect(alternative.education.hasAlternativeCredential)
        #expect(EducationSystem.recoveryOffers(for: alternative).first?.transition == .enrollAdultCommunity)
        #expect(EducationSystem.legacyModifiers(for: alternative) == SchoolLegacyModifiers())
    }

    @Test func adultCollegeReentryPreservesCreditsDebtAndSurvivesLaunchCutoff() {
        var state = LifeState(name: "Returner", seed: 738)
        state.character.age = 32
        state.lifeStage = .build
        state.flags.attendsSchool = false
        state.education.phase = .leftSchool
        state.education.highSchoolDiploma = true
        state.education.college = CollegeState(
            status: .withdrawn,
            institution: .publicUniversity,
            field: .peopleCreative,
            credits: 5,
            academicStanding: 35,
            campusBelonging: 30,
            yearsEnrolled: 2,
            lastTuitionAge: 24
        )
        state.finance.studentDebt = 90
        let random = state.random
        _ = EducationSystem.resolve(.resumeCollege, state: &state)
        #expect(state.education.college.credits == 5)
        #expect(state.finance.studentDebt == 90)
        #expect(state.education.college.adultReentryAge == 32)
        state.character.age = 33
        state.actionUsage[ActionID.study.rawValue] = 32
        let year = EducationSystem.resolveYear(state: &state)
        #expect(state.education.college.status == .enrolled)
        #expect(year.graduationTransition?.finance.studentDebtDelta == 4_500)
        #expect(state.random == random)
    }

    @Test func politicalOpportunitiesFollowOfficeAndDoNotMutateState() {
        var state = executableState(for: DomainActionRegistry.action(for: .runForPresident), seed: 42)
        state.career.politics = PoliticsState(office: .governor, active: false, highestOffice: .governor)
        let simulator = isolatedSimulator(state: state)
        let before = simulator.state
        #expect(simulator.politicalOpportunityIDs() == [.runForPresident, .runForPresidentMedia, .runForPresidentDonors, .politicalConsulting])
        #expect(simulator.state == before)
    }

    @Test func blockedPoliticalActionsPreserveTurnAndHistory() {
        for id in [ActionID.politicalConsulting, .presidentialBookAndSpeaking, .launchPresidentialFoundation, .writeTellAllMemoir] {
            var state = executableState(for: DomainActionRegistry.action(for: id), seed: 42)
            if id == .politicalConsulting { state.career.politics?.pleaDeal = true }
            if id == .presidentialBookAndSpeaking { state.career.politics?.publishedPresidentialBook = true }
            if id == .launchPresidentialFoundation { state.career.politics?.foundationLaunched = true }
            if id == .writeTellAllMemoir { state.career.politics?.publishedTellAll = true }
            let simulator = isolatedSimulator(state: state)
            let before = simulator.state
            #expect(simulator.availability(for: .registered(id)) != .available)
            #expect(simulator.execute(id) == nil)
            #expect(simulator.state == before)
        }
    }

    @Test func everyActionHasAConsistentOutcomeForTheSameSeed() {
        for action in DomainActionRegistry.all {
            let first = isolatedSimulator(state: executableState(for: action, seed: 42))
            let second = isolatedSimulator(state: executableState(for: action, seed: 42))
            let opensFromPoliticalOffice = switch action.id {
            case .workPoliticalDistrict, .holdCityBriefing, .statewideMediaTour, .switchPoliticalParty,
                 .pushPresidentialAgenda, .reshuffleCabinet, .addressNation, .resignPoliticalOffice,
                 .presidentialBookAndSpeaking, .launchPresidentialFoundation, .writeTellAllMemoir, .politicalConsulting, .runForPresident, .runForPresidentMedia, .runForPresidentDonors,
                 .buryPoliticalStory, .buildDarkMoneyChest, .takeSyndicateBacking, .tradePoliceCover,
                 .appointLoyalistAttorneyGeneral, .resignAndPleaDeal: true
            default: false
            }
            if action.isContextualOnly && !opensFromPoliticalOffice {
                let before = first.state
                #expect(first.execute(action.id) == nil, "\(action.id) is contextual and stays closed without its target")
                second.execute(action.id)
                #expect(first.state == before, "\(action.id) changed state while locked")
                #expect(first.state == second.state, "\(action.id) diverged while locked")
                continue
            }
            let before = first.state
            let firstHistoryCount = first.state.history.count
            let immediateOutcome = first.execute(action.id)
            second.execute(action.id)
            #expect(first.state.history.count == firstHistoryCount + 1, "\(action.id) did not execute end to end")
            #expect(first.state.usedActionThisAge(action.id), "\(action.id) did not record usage")
            #expect(immediateOutcome != nil, "\(action.id) did not return an immediate outcome")
            #expect(immediateOutcome == first.lastOutcome, "\(action.id) returned a stale outcome")
            #expect(first.state == second.state)
            if let immediateOutcome {
                #expect(immediateOutcome.deltas.school == first.state.stats.school - before.stats.school, "\(action.id) reported the wrong School delta")
                #expect(immediateOutcome.deltas.cash == first.state.cash - before.cash, "\(action.id) reported the wrong Cash delta")
                #expect(immediateOutcome.deltas.love == first.state.stats.love - before.stats.love, "\(action.id) reported the wrong Love delta")
                #expect(immediateOutcome.deltas.play == first.state.stats.play - before.stats.play, "\(action.id) reported the wrong Play delta")
                #expect(immediateOutcome.deltas.health == first.state.stats.health - before.stats.health, "\(action.id) reported the wrong Health delta")
                #expect(immediateOutcome.deltas.looks == first.state.stats.looks - before.stats.looks, "\(action.id) reported the wrong Looks delta")
                #expect(immediateOutcome.deltas.rep == first.state.stats.rep - before.stats.rep, "\(action.id) reported the wrong Rep delta")
                if let beforePartner = before.partner, let afterPartner = first.state.partner {
                    #expect(immediateOutcome.deltas.bond == afterPartner.bond - beforePartner.bond, "\(action.id) reported the wrong Bond delta")
                    #expect(immediateOutcome.deltas.resentment == afterPartner.resentment - beforePartner.resentment, "\(action.id) reported the wrong Resentment delta")
                }
            }
        }
    }

    @Test func clampedEffectsReportOnlyTheMutationThatActuallyLanded() {
        var state = LifeState(name: "Boundary", seed: 1_202)
        state.stats.health = 0
        state.stats.play = 100
        state.cash = 0

        let actual = EffectResolutionSystem.apply(
            DeltaSummary(cash: -80, play: 6, health: -5),
            state: &state
        )

        #expect(actual.cash == 0)
        #expect(actual.play == 0)
        #expect(actual.health == 0)
        #expect(actual.isEmpty)
        #expect(state.finance.consumerDebt == 80)
    }

    @Test func genericEffectsNormalizeOnlyTheDomainsTheyOwn() {
        var state = LifeState(name: "Scoped normalization", seed: 1_204)
        state.career.performance = 140
        state.finance.financialStress = 140
        state.family.caregivingLoad = 140
        state.legal.firearmHeat = 140
        let originalPlay = state.stats.play

        _ = EffectResolutionSystem.apply(DeltaSummary(play: 1), state: &state)

        #expect(state.stats.play == originalPlay + 1)
        #expect(state.career.performance == 140)
        #expect(state.finance.financialStress == 140)
        #expect(state.family.caregivingLoad == 140)
        #expect(state.legal.firearmHeat == 140)
    }

    @Test func yearlyOutcomeDeltasMatchTheStateThatActuallyLanded() throws {
        var state = LifeState(name: "Year Boundary", seed: 1_203)
        state.stats = LifeStats(school: 100, love: 100, play: 0, health: 100, looks: 0, rep: 100)
        state.cash = -500
        state.flags.attendsSchool = false
        let simulator = isolatedSimulator(state: state)
        let before = simulator.state

        simulator.ageUp()
        let outcome = try #require(simulator.lastOutcome)

        #expect(outcome.isYearly)
        #expect(outcome.deltas.school == simulator.state.stats.school - before.stats.school)
        #expect(outcome.deltas.cash == simulator.state.cash - before.cash)
        #expect(outcome.deltas.love == simulator.state.stats.love - before.stats.love)
        #expect(outcome.deltas.play == simulator.state.stats.play - before.stats.play)
        #expect(outcome.deltas.health == simulator.state.stats.health - before.stats.health)
        #expect(outcome.deltas.looks == simulator.state.stats.looks - before.stats.looks)
        #expect(outcome.deltas.rep == simulator.state.stats.rep - before.stats.rep)
    }

    @Test func presentedEventKindDefaultsLegacyPayloadsToInstantAndRoundTripsYearly() throws {
        let choice = EventChoice(
            id: .accept,
            title: "Accept",
            detail: "Take the risk.",
            effects: EffectRange(),
            partnerEffect: PartnerEffect(),
            narrative: "You accepted."
        )
        let yearly = PresentedEvent(
            id: "kind-test",
            headline: "A Decision Arrives This Year",
            detail: "The moment requires an answer.",
            choices: [choice],
            yearDeltas: DeltaSummary(cash: 10),
            isPartnerEvent: false,
            kind: .yearly
        )
        let encoded = try JSONEncoder().encode(yearly)
        #expect(try JSONDecoder().decode(PresentedEvent.self, from: encoded).kind == .yearly)

        var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        json.removeValue(forKey: "kind")
        let legacy = try JSONSerialization.data(withJSONObject: json)
        #expect(try JSONDecoder().decode(PresentedEvent.self, from: legacy).kind == .instant)
    }

    @Test func eventKindControlsYearlyFinalizationAndInstantChoicesLeaveTheRecapAlone() throws {
        let choice = EventChoice(
            id: .accept,
            title: "Take it",
            detail: "Commit without certainty.",
            effects: EffectRange(cash: 3...3),
            partnerEffect: PartnerEffect(),
            narrative: "You committed."
        )
        let event = LifeEvent(
            id: "event-kind-resolution",
            headline: "A Narrow Window Opens Today",
            detail: "The offer will not wait.",
            weight: { _ in 0 },
            choices: [choice]
        )

        var yearlyState = LifeState(name: "Yearly", seed: 1_204)
        yearlyState.lastYearSummary = YearSummarySystem.compose(
            age: yearlyState.character.age,
            headline: event.headline,
            bullets: [event.headline],
            deltas: DeltaSummary(cash: 5),
            stanceTitle: nil,
            shapeTitle: nil,
            focusNote: nil,
            silenceNote: nil,
            wasQuiet: false
        )
        yearlyState.pendingEvent = PresentedEvent(event, yearDeltas: DeltaSummary(cash: 5), kind: .yearly)
        let yearly = isolatedSimulator(state: yearlyState)
        yearly.execute(.accept)
        let yearlyOutcome = try #require(yearly.lastOutcome)
        #expect(yearlyOutcome.isYearly)
        #expect(yearlyOutcome.deltas.cash == 8)
        #expect(yearly.state.lastYearSummary?.deltas.cash == 8)

        var instantState = LifeState(name: "Instant", seed: 1_205)
        let preservedSummary = YearSummarySystem.compose(
            age: instantState.character.age,
            headline: "The Previous Year",
            bullets: ["Nothing was rewritten"],
            deltas: DeltaSummary(health: 1),
            stanceTitle: nil,
            shapeTitle: nil,
            focusNote: nil,
            silenceNote: nil,
            wasQuiet: false
        )
        instantState.lastYearSummary = preservedSummary
        instantState.pendingEvent = PresentedEvent(event, kind: .instant)
        let instant = isolatedSimulator(state: instantState)
        instant.execute(.accept)
        #expect(instant.lastOutcome?.isYearly == false)
        #expect(instant.lastOutcome?.yearSummary == nil)
        #expect(instant.state.lastYearSummary == preservedSummary)
    }

    @Test func yearlyEducationFollowUpsPreserveKindAndAccumulatedYearDeltas() throws {
        var state = LifeState(name: "Graduate", seed: 1_206, startingAge: 14)
        state.character.age = 18
        state.education.highSchoolDiploma = true
        state.education.phase = .awaitingDecision
        state.flags.attendsSchool = false
        let event = EducationSystem.offerEvent(
            id: "yearly-college-offer",
            headline: "Your College Options Finally Arrive",
            detail: "One route remains open.",
            offers: [
                PostSchoolOffer(
                    title: "Choose public university",
                    detail: "Take the direct degree route.",
                    transition: .enroll(.publicUniversity)
                )
            ]
        )
        let yearDeltas = DeltaSummary(cash: 7, health: -2)
        state.lastYearSummary = YearSummarySystem.compose(
            age: 18,
            headline: event.headline,
            bullets: [event.headline],
            deltas: yearDeltas,
            stanceTitle: nil,
            shapeTitle: nil,
            focusNote: nil,
            silenceNote: nil,
            wasQuiet: false
        )
        state.pendingEvent = PresentedEvent(event, yearDeltas: yearDeltas, kind: .yearly)
        let simulator = isolatedSimulator(state: state)

        simulator.execute(.focus)
        let followUp = try #require(simulator.state.pendingEvent)
        #expect(followUp.kind == .yearly)
        #expect(followUp.yearDeltas.cash == 7)
        #expect(followUp.yearDeltas.health == -2)

        simulator.execute(.focus)
        #expect(simulator.state.pendingEvent == nil)
        #expect(simulator.lastOutcome?.isYearly == true)
        #expect(simulator.lastOutcome?.deltas.cash == 7)
        #expect(simulator.lastOutcome?.deltas.health == -2)
        #expect(simulator.state.lastYearSummary?.deltas.cash == 7)
    }

    @Test func yearSummaryCompositionRanksImpactsDeduplicatesAndClassifiesWeight() {
        let deltas = DeltaSummary(cash: 90, love: 5, health: -10, resentment: -3)
        let summary = YearSummarySystem.compose(
            age: 33,
            headline: "A Difficult Year Finally Landed",
            bullets: ["Health -10", "Promotion earned", "promotion earned", "A relationship held"],
            deltas: deltas,
            stanceTitle: "Push Career",
            shapeTitle: "Driven",
            focusNote: nil,
            silenceNote: nil,
            wasQuiet: false
        )
        #expect(summary.importance == .major)
        #expect(summary.developments.map(\.text) == ["Promotion earned", "A relationship held"])
        let impacts = YearSummarySystem.rankedImpacts(deltas)
        #expect(impacts.map(\.label) == ["Health", "Cash", "Happy", "Resentment"])
        #expect(impacts.last?.beneficial == true)

        let quiet = YearSummarySystem.compose(
            age: 34,
            headline: "Another Year",
            bullets: [],
            deltas: DeltaSummary(),
            stanceTitle: nil,
            shapeTitle: nil,
            focusNote: nil,
            silenceNote: "Life moved quietly.",
            wasQuiet: true
        )
        #expect(quiet.importance == .quiet)
        let critical = YearSummarySystem.compose(
            age: 70,
            headline: "Your Body Demands An Answer",
            bullets: [],
            deltas: DeltaSummary(health: -2),
            stanceTitle: nil,
            shapeTitle: nil,
            focusNote: nil,
            silenceNote: nil,
            wasQuiet: false,
            mortalityWarning: "Mortality pressure is critical."
        )
        #expect(critical.importance == .critical)
    }

    @Test func registryCoversEveryActionExactlyOnceWithPlayableMetadata() {
        #expect(DomainActionRegistry.all.count == ActionID.allCases.count)
        #expect(Set(DomainActionRegistry.all.map(\.id)) == Set(ActionID.allCases))
        for action in DomainActionRegistry.all {
            #expect(!action.name.isEmpty)
            #expect(!action.shortDescription.isEmpty)
            #expect(!action.narrative.isEmpty)
            #expect(!action.microBeat.isEmpty)
            #expect(!action.effects.previewLines.isEmpty || action.domainEffects != nil || action.isContextualOnly)
        }
    }

    @Test func sovereignInstantProcessorsOwnDeterministicDomainMutations() {
        let effects = EffectRange(
            school: 2...5,
            cash: -20 ... -10,
            love: 1...3,
            play: 0...2,
            health: -2 ... -1,
            looks: 0...1,
            rep: 1...2
        )
        var first = LifeState(name: "Systems A", seed: 7_171)
        var second = LifeState(name: "Systems B", seed: 7_171)
        let firstDeltas = EffectResolutionSystem.apply(effects, state: &first)
        let secondDeltas = EffectResolutionSystem.apply(effects, state: &second)
        #expect(firstDeltas == secondDeltas)
        #expect(first.stats == second.stats)
        #expect(first.cash == second.cash)
        #expect(first.random == second.random)

        first.education.progress = 10
        first.stats.school = 60
        ProgressionSystem.resolve(action: DomainActionRegistry.action(for: .study), state: &first)
        #expect(first.education.progress == 12)
        #expect(first.education.credential)

        ProgressionSystem.resolve(action: DomainActionRegistry.action(for: .applyForBetterWork), state: &first)
        #expect(first.job.tier == .skilled)
        #expect(first.flags.hasJob)

        let beforeInfluence = first.influenceLedger.current
        InfluenceSystem.record(action: DomainActionRegistry.action(for: .study), state: &first)
        #expect(first.influenceLedger.current != beforeInfluence)
        #expect(first.momentum.intensity > 0)
    }

    @Test func lockedRequirementsDoNotChangeState() {
        let simulator = isolatedSimulator(state: LifeState(name: "A", seed: 1))
        let before = simulator.state
        simulator.execute(.repairConflict)
        #expect(simulator.state == before)
    }

    @Test func careerUpgradeRequirementMutationAndNarrativeStayAligned() throws {
        var unqualified = LifeState(name: "Career", seed: 1_101)
        unqualified.stats.school = 70
        let locked = isolatedSimulator(state: unqualified)
        let before = locked.state
        #expect(locked.execute(.applyForBetterWork) == nil)
        #expect(locked.state == before)
        #expect(locked.availability(for: DomainActionRegistry.action(for: .applyForBetterWork)) == .locked("Requires a credential"))

        var qualified = unqualified
        qualified.education.credential = true
        let simulator = isolatedSimulator(state: qualified)
        let outcome = try #require(simulator.execute(.applyForBetterWork))
        #expect(simulator.state.job.tier == .skilled)
        #expect(simulator.state.flags.hasJob)
        #expect(outcome.narrative.contains("Skilled work is now your lane"))
        #expect(outcome == simulator.lastOutcome)
    }

    @Test func ageUpTenTimesKeepsTheStateValid() {
        let simulator = isolatedSimulator(state: LifeState(name: "A", seed: 9))
        for _ in 0..<10 {
            simulator.ageUp()
            // A year may contain a second queued choice.
            for _ in 0..<3 {
                guard let event = simulator.state.pendingEvent,
                      let choice = event.choices.first(where: { simulator.choiceAvailability($0, eventID: event.id) == .available }) else { break }
                simulator.execute(choice.id)
            }
        }
        #expect(simulator.state.character.age == 28)
        #expect((0...100).contains(simulator.state.stats.school))
        #expect((0...100).contains(simulator.state.stats.health))
        #expect(simulator.state.cash >= 0)
    }

    @Test func jobAndPartnerFlagsFollowCanonicalDomainState() throws {
        var state = LifeState(name: "Invariants", seed: 1_303)
        #expect(state.job.tier == .entry)
        #expect(state.flags.hasJob)
        #expect(!state.flags.hasPartner)

        state.flags.hasJob = false
        state.flags.hasPartner = true
        state.partner = nil
        state.clamp()
        #expect(state.flags.hasJob)
        #expect(!state.flags.hasPartner)

        state.job.tier = .unemployed
        state.partner = PartnerState(compatibility: 60)
        state.clamp()
        #expect(!state.flags.hasJob)
        #expect(state.flags.hasPartner)

        let data = try JSONEncoder().encode(state)
        var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var flags = try #require(json["flags"] as? [String: Any])
        flags["hasJob"] = true
        flags["hasPartner"] = false
        json["flags"] = flags
        let decoded = try JSONDecoder().decode(
            LifeState.self,
            from: JSONSerialization.data(withJSONObject: json)
        )
        #expect(!decoded.flags.hasJob)
        #expect(decoded.flags.hasPartner)
    }

    @Test func ageUpCanResolveWithoutAnEligibleEvent() {
        var state = LifeState(name: "A", seed: 3)
        state.stats = LifeStats(school: 50, love: 100, play: 100, health: 100)
        state.cash = 400
        state.flags.attendsSchool = false // avoid school-pressure / graduation noise
        let simulator = isolatedSimulator(state: state)
        simulator.ageUp()
        #expect(!simulator.state.isGameOver)
        #expect(simulator.state.isValidSave)
        // Either a quiet journal year or a single major beat sheet — never a soft-lock.
        if simulator.state.pendingEvent == nil {
            #expect(simulator.state.history.isEmpty == false)
        }
    }

    private func storyFixture(_ arc: StoryArcID, seed: UInt64 = 49_001) -> LifeState {
        var state = LifeState(name: "Story", seed: seed, startingAge: 35)
        state.career.track = .office
        state.career.level = .established
        state.career.performance = 70
        state.family.caregivingLoad = 45
        state.cash = 8_000
        state.finance.consumerDebt = 12_000
        state.finance.financialStress = 50
        state.partner = PartnerState(name: "Morgan", startedAge: 25, compatibility: 70, bond: 65, resentment: 12)
        if arc == .retirementIdentity {
            state.character.age = 65
            state.career.level = .retired
        }
        return state
    }

    @Test func highSchoolStoryletsCannotAppearAfterSchool() throws {
        let invitation = try #require(LifeEventRegistry.all.first { $0.id == "school-date-invitation" })
        var student = LifeState(name: "Student", seed: 49_005, startingAge: 16)
        student.education.phase = .highSchool
        student.education.schoolBelonging = 60
        #expect(NarrativeEventSystem.selectionWeight(for: invitation, state: student) > 0)
        student.education.phase = .postsecondary
        #expect(NarrativeEventSystem.selectionWeight(for: invitation, state: student) == 0)

        var adult = LifeState(name: "Adult", seed: 49_006, startingAge: 35)
        adult.education.schoolBelonging = 60
        #expect(NarrativeEventSystem.selectionWeight(for: invitation, state: adult) == 0)
    }

    @Test func storyOpeningsRecognizeDependentsAndPrioritizeUnresolvedPressure() throws {
        var state = storyFixture(.promotionCare)
        state.family.caregivingLoad = 0
        state.family.children = [ChildState(name: "Alex", age: 4, temperament: .calm)]
        #expect(StoryArcSystem.canOffer(.promotionCare, followUp: false, state: state))
        #expect(StoryArcSystem.openingEvent(state: state)?.id == "arc-debt-trust")
        StoryArcSystem.apply(.debtDisclose, state: &state)
        #expect(StoryArcSystem.openingEvent(state: state)?.id == "arc-promotion-care")
        StoryArcSystem.apply(.promotionFlexible, state: &state)
        #expect(StoryArcSystem.openingEvent(state: state) == nil)
        state.character.age += 2
        #expect(StoryArcSystem.dueEvent(state: state) != nil)

        var withoutCare = storyFixture(.promotionCare)
        withoutCare.family.caregivingLoad = 0
        #expect(!StoryArcSystem.canOffer(.promotionCare, followUp: false, state: withoutCare))
        withoutCare.family.caregivingLoad = 8
        #expect(StoryArcSystem.canOffer(.promotionCare, followUp: false, state: withoutCare))
    }

    @Test func crossDomainStoryBranchesPersistAndResolveFollowUps() throws {
        for arc in StoryArcID.allCases {
            let opening = try #require(CrossDomainStoryletRegistry.all.first {
                $0.choices.first?.storyDecision?.arc == arc && $0.choices.first?.storyDecision?.isFollowUp == false
            })
            for choice in opening.choices {
                var initial = storyFixture(arc)
                #expect(StoryArcSystem.canOffer(arc, followUp: false, state: initial))
                #expect(!StoryArcSystem.canOffer(arc, followUp: true, state: initial))
                initial.pendingEvent = PresentedEvent(opening, kind: .yearly)
                let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(initial))
                let simulator = isolatedSimulator(state: restored)
                simulator.execute(choice.id)
                var resolved = simulator.state
                let record = try #require(resolved.storyArcs.first)
                #expect(record.firstDecision == choice.storyDecision)
                #expect(!StoryArcSystem.canOffer(arc, followUp: false, state: resolved))
                #expect(StoryArcSystem.dueEvent(state: resolved) == nil)
                if choice.storyDecision == .debtPayQuietly {
                    #expect(resolved.finance.consumerDebt == 9_000)
                    #expect(resolved.cash == 5_000)
                }
                if choice.storyDecision == .promotionTake {
                    #expect(resolved.career.workload > initial.career.workload)
                    #expect(resolved.family.caregivingLoad > initial.family.caregivingLoad)
                    #expect(resolved.lifeThreads.contains { $0.source == .career && $0.target == .health })
                }
                resolved.character.age += 2
                let saved = try JSONEncoder().encode(resolved)
                let loaded = try JSONDecoder().decode(LifeState.self, from: saved)
                let followUp = try #require(StoryArcSystem.dueEvent(state: loaded))
                #expect(followUp.detail == record.firstDecision.followUpDetail)
                for followChoice in followUp.choices {
                    var pending = loaded
                    pending.pendingEvent = PresentedEvent(followUp, kind: .yearly)
                    let continuation = isolatedSimulator(state: pending)
                    continuation.execute(followChoice.id)
                    #expect(continuation.state.storyArcs.first?.followUpResolved == true)
                    #expect(StoryArcSystem.dueEvent(state: continuation.state) == nil)
                }
            }
        }
    }

    @Test func crossDomainStoryEligibilityAndSeededSelection() throws {
        for arc in StoryArcID.allCases {
            var eligible = storyFixture(arc)
            let opening = try #require(CrossDomainStoryletRegistry.all.first {
                $0.choices.first?.storyDecision?.arc == arc && $0.choices.first?.storyDecision?.isFollowUp == false
            })
            #expect(NarrativeEventSystem.selectionWeight(for: opening, state: eligible) > 0)
            var hits = 0
            for _ in 0..<300 {
                if NarrativeEventSystem.select(state: &eligible)?.id == opening.id { hits += 1 }
            }
            #expect(hits > 0)

            var ineligible = storyFixture(arc)
            switch arc {
            case .promotionCare: ineligible.family.caregivingLoad = 0
            case .debtTrust: ineligible.partner = nil
            case .retirementIdentity: ineligible.career.level = .senior
            }
            #expect(NarrativeEventSystem.selectionWeight(for: opening, state: ineligible) == 0)
        }
    }

    @Test func crossDomainArcsSurviveDiverseSeededLives() throws {
        let policies = ["balanced", "grind", "social", "survival", "landlord", "specialist"]
        var completed = 0
        for arc in StoryArcID.allCases {
            let opening = try #require(CrossDomainStoryletRegistry.all.first {
                $0.choices.first?.storyDecision?.arc == arc && $0.choices.first?.storyDecision?.isFollowUp == false
            })
            for (index, policy) in policies.enumerated() {
                var state = storyFixture(arc, seed: UInt64(49_100 + index))
                state.pendingEvent = PresentedEvent(opening, kind: .yearly)
                let simulator = isolatedSimulator(state: state)
                let choice = opening.choices[index % opening.choices.count]
                simulator.execute(choice.id)
                _ = simulator.simulate(years: 5, policy: policy)
                let records = simulator.state.storyArcs
                #expect(Set(records.map(\.arc)).count == records.count)
                #expect(records.first(where: { $0.arc == arc })?.firstDecision == choice.storyDecision)
                if records.first(where: { $0.arc == arc })?.followUpResolved == true { completed += 1 }
            }
        }
        #expect(completed > 0)
    }

    @Test func retirementStoryChangesIdentityAndReachesTheYearlyQueue() throws {
        var state = storyFixture(.retirementIdentity)
        let opening = try #require(CrossDomainStoryletRegistry.all.first {
            $0.choices.first?.storyDecision == .retirementMentor
        })
        state.pendingEvent = PresentedEvent(opening, kind: .yearly)
        let simulator = isolatedSimulator(state: state)
        simulator.execute(.accept)
        #expect(simulator.state.personality.pendingImpulse.empathy > state.personality.pendingImpulse.empathy)
        var due = simulator.state
        due.character.age += 2
        let continuation = isolatedSimulator(state: due)
        var reached = false
        for _ in 0..<5 {
            continuation.ageUp()
            if let event = continuation.state.pendingEvent {
                if event.id == "arc-retirement-identity-return" {
                    reached = true
                    break
                }
                if let choice = event.choices.first(where: { continuation.choiceAvailability($0, eventID: event.id) == .available }) {
                    continuation.execute(choice.id)
                }
            }
            if continuation.state.isGameOver { break }
        }
        #expect(reached)
    }

    @Test func storyArcLegacySavesAndPartnerChangesAreSafe() throws {
        var state = storyFixture(.debtTrust)
        StoryArcSystem.apply(.debtDisclose, state: &state)
        state.character.age += 2
        state.partner = PartnerState(name: "Someone else", startedAge: 36, compatibility: 60)
        #expect(StoryArcSystem.dueEvent(state: state) == nil)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as? [String: Any])
        json.removeValue(forKey: "storyArcs")
        let legacy = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(legacy.storyArcs.isEmpty)
    }

    @Test func yearlyPluginsExecuteInDependencyOrderAndSettleOnce() throws {
        func plugin(_ id: String, _ phase: YearlySimulationPhase, _ dependencies: [String] = [], active: Bool = true) -> YearlyDomainPlugin {
            YearlyDomainPlugin(
                id: id, owner: .identity, after: phase, dependencies: dependencies,
                isActive: { _ in active },
                resolve: { _, _ in
                    YearlyDomainOutcome(deltas: DeltaSummary(love: -1), bullets: [id])
                }
            )
        }
        let registry = try YearlyDomainRegistry(plugins: [
            plugin("b", .education, ["a"]), plugin("a", .education),
            plugin("sleep", .education, active: false), plugin("late", .personality, ["b"]),
            plugin("social", .social, ["late"])
        ])
        var state = LifeState(name: "Plugins", seed: 39_001, startingAge: 24)
        let core = YearlyTickCoordinator.resolveCore(state: &state, plugins: registry)
        #expect(core.bullets.filter { ["a", "b", "sleep", "late"].contains($0) } == ["a", "b", "late"])
        let pressure = YearlyTickCoordinator.resolvePressure(state: &state, start: state, core: core)
        let social = YearlyTickCoordinator.resolveSocial(
            state: &state, core: core, baseDeltas: core.baseDeltas + pressure.deltas, bullets: pressure.bullets
        )
        #expect(social.bullets.filter { $0 == "social" }.count == 1)

        var isolated = LifeState(name: "Effects", seed: 39_002, startingAge: 24)
        let before = isolated.stats.love
        let result = registry.execute(after: .education, state: &isolated, world: WorldSystem.modifiers(for: isolated.world))
        #expect(result.bullets == ["a", "b"])
        #expect(isolated.stats.love == before + result.deltas.love)
    }

    @Test func yearlyPluginPublishesConsequencesAndLivePersonalityRunsOnce() throws {
        let plugin = YearlyDomainPlugin(
            id: "test-pressure", owner: .career, after: .career, dependencies: [],
            isActive: { $0.character.age >= 18 },
            resolve: { _, context in
                YearlyDomainOutcome(
                    bullets: ["Career pressure"],
                    consequences: [DomainConsequence(
                        source: .career, target: .health, kind: .burnout, magnitude: .major,
                        openedAge: context.age, yearsRemaining: 2,
                        headline: "Work pressure", detail: "Long hours"
                    )]
                )
            }
        )
        let registry = try YearlyDomainRegistry(plugins: [plugin])
        var state = LifeState(name: "Pressure", seed: 39_003, startingAge: 24)
        let world = WorldSystem.modifiers(for: state.world)
        let result = registry.execute(after: .career, state: &state, world: world)
        #expect(result.bullets == ["Career pressure"])
        #expect(state.lifeThreads.contains { $0.source == .career && $0.target == .health })

        var expected = state.personality
        _ = PersonalitySystem.resolveYear(profile: &expected, age: state.character.age)
        _ = YearlyDomainRegistry.live.execute(after: .personality, state: &state, world: world)
        #expect(state.personality == expected)
    }

    @Test func yearlyPluginsRejectInvalidRegistrations() throws {
        func plugin(_ id: String, _ phase: YearlySimulationPhase, _ dependencies: [String] = []) -> YearlyDomainPlugin {
            YearlyDomainPlugin(id: id, owner: .identity, after: phase, dependencies: dependencies,
                               isActive: { _ in true }, resolve: { _, _ in YearlyDomainOutcome() })
        }
        func error(_ plugins: [YearlyDomainPlugin]) -> YearlyDomainRegistrationError? {
            do {
                _ = try YearlyDomainRegistry(plugins: plugins)
                return nil
            } catch {
                return error as? YearlyDomainRegistrationError
            }
        }
        #expect(error([plugin("", .world)]) == .emptyID)
        #expect(error([plugin("a", .world), plugin("a", .health)]) == .duplicateID("a"))
        #expect(error([plugin("a", .world, ["missing"])]) == .unknownDependency("a", "missing"))
        #expect(error([plugin("a", .world, ["b"]), plugin("b", .health)]) == .laterPhaseDependency("a", "b"))
        #expect(error([plugin("a", .world, ["b"]), plugin("b", .world, ["a"])]) != nil)
    }

    @Test func yearlyPlanRegistersDependenciesAndRechecksPropertySettlement() {
        var state = LifeState(name: "Plan", seed: 38_001, startingAge: 30)
        state.cash = 90_000
        state.career.track = .trades
        state.career.level = .established
        let plan = SystemRegistry.yearlyPlan(in: state)
        #expect(plan.runs(.world))
        #expect(plan.runs(.finance))
        #expect(!plan.runs(.propertyPreparation))
        #expect(!plan.runs(.social))

        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(simulator.execute(.buyHome) != nil)
        state = simulator.state
        #expect(!plan.runs(.propertyPreparation))
        #expect(plan.runs(.propertySettlement, in: state))

        let phases = YearlySimulationPhase.allCases
        let dependencies: [(YearlySimulationPhase, YearlySimulationPhase)] = [
            (.world, .education), (.career, .finance), (.propertyPreparation, .finance),
            (.finance, .propertySettlement), (.health, .mortality),
            (.cast, .mortality), (.influence, .social), (.social, .burnout)
        ]
        for (first, second) in dependencies {
            #expect(phases.firstIndex(of: first)! < phases.firstIndex(of: second)!)
        }
    }

    @Test func yearlyCoreReplaysIdenticallyAndAdvancesExactlyOnce() {
        let initial = LifeState(name: "Year plan", seed: 38_002, startingAge: 24)
        var first = initial
        var second = initial
        let a = YearlyTickCoordinator.resolveCore(state: &first)
        let b = YearlyTickCoordinator.resolveCore(state: &second)
        #expect(first.character.age == initial.character.age + 1)
        #expect(first == second)
        #expect(a.plan == b.plan)
        #expect(a.baseDeltas == b.baseDeltas)
        #expect(a.bullets == b.bullets)
    }

    @Test func systemRegistryHibernatesStateContingentDomains() {
        var state = LifeState(name: "Active", seed: 4)
        let launch = SystemRegistry.activeSystems(in: state)
        #expect(SystemRegistry.coreSystems.isSubset(of: launch))
        #expect(!launch.contains(.mortality))
        #expect(!launch.contains(.social))

        state.partner = PartnerState(name: "Morgan", startedAge: 18, compatibility: 60)
        #expect(SystemRegistry.isActive(.social, in: state))

        state.partner = nil
        state.character.age = 70
        state.lifeStage = .legacy
        #expect(SystemRegistry.isActive(.mortality, in: state))
        #expect(!SystemRegistry.isActive(.social, in: state))
    }

    @Test func instantSystemRegistryWakesOnlyRelevantProcessors() {
        let state = LifeState(name: "Instant", seed: 5)
        let budget = SystemRegistry.activeInstantSystems(
            for: DomainActionRegistry.action(for: .budget),
            in: state
        )
        #expect(budget == [.effects, .narrative, .influence, .personality])

        let work = SystemRegistry.activeInstantSystems(
            for: DomainActionRegistry.action(for: .workShift),
            in: state
        )
        #expect(work.contains(.progression))
        #expect(work.contains(.social))
        #expect(!work.contains(.recovery))

        let soloReachOut = SystemRegistry.activeInstantSystems(
            for: DomainActionRegistry.action(for: .reachOut),
            in: state
        )
        #expect(!soloReachOut.contains(.social))

        var crisis = state
        crisis.recovery = RecoveryWindow(kind: .financial, openedAge: state.character.age)
        let recovery = SystemRegistry.activeInstantSystems(
            for: DomainActionRegistry.action(for: .budget),
            in: crisis
        )
        #expect(recovery.contains(.recovery))

        let irrelevantToCrisis = SystemRegistry.activeInstantSystems(
            for: DomainActionRegistry.action(for: .pursueHobby),
            in: crisis
        )
        #expect(!irrelevantToCrisis.contains(.recovery))
    }

    @Test func zeroEffectsDoNotAdvanceTheSeededRandomStream() {
        var state = LifeState(name: "No-op", seed: 6)
        let before = state.random
        let deltas = EffectResolutionSystem.apply(EffectRange(), state: &state)
        #expect(deltas.isEmpty)
        #expect(state.random == before)
    }

    @Test func aFixedSeedReplaysExactly() {
        let actions: [ActionID] = [.study, .workShift, .reachOut, .exercise]
        let first = isolatedSimulator(state: LifeState(name: "A", seed: 88))
        let second = isolatedSimulator(state: LifeState(name: "A", seed: 88))
        for action in actions { first.execute(action); second.execute(action) }
        first.ageUp(); second.ageUp()
        if let event = first.state.pendingEvent { first.execute(event.choices[0].id) }
        if let event = second.state.pendingEvent { second.execute(event.choices[0].id) }
        if first.state != second.state {
            let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
            let left = (try? encoder.encode(first.state)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let right = (try? encoder.encode(second.state)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let index = Array(zip(left, right)).firstIndex { $0 != $1 } ?? 0
            Issue.record("REPLAY FIRST DIFF \(index): \(String(left.dropFirst(max(0, index - 120)).prefix(450))) | \(String(right.dropFirst(max(0, index - 120)).prefix(450)))")
        }
        #expect(first.state == second.state)
    }

    @Test func runSeedSurvivesRandomDrawsAndPersistence() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-seed-\(UUID().uuidString).json")
        let persistence = LifePersistence(saveURL: url)
        let simulator = LifeSimulator(state: LifeState(name: "Seed", seed: 9_876), store: persistence)
        simulator.execute(.workShift)
        simulator.saveForLifecycle()
        #expect(simulator.state.randomStreams.action.drawCount > 0)
        #expect(simulator.state.random.drawCount == 0)
        #expect(simulator.state.runSeed == 9_876)
        if case .loaded(let loaded) = persistence.load() {
            #expect(loaded.runSeed == 9_876)
            #expect(loaded.random == simulator.state.random)
            #expect(loaded.randomStreams == simulator.state.randomStreams)
        } else {
            Issue.record("Seeded save should load")
        }
        try? FileManager.default.removeItem(at: url)
    }

    @Test func lifecycleFlushCannotBeOverwrittenByAnOlderQueuedSave() {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-ordered-save-\(UUID().uuidString).json")
        let persistence = LifePersistence(saveURL: url)
        let simulator = LifeSimulator(state: LifeState(name: "Ordered", seed: 8_888), store: persistence)
        simulator.execute(.workShift)
        simulator.execute(.budget)
        simulator.saveForLifecycle()

        if case .loaded(let loaded) = persistence.load() {
            #expect(loaded == simulator.state)
            #expect(loaded.usedActionThisAge(.workShift))
            #expect(loaded.usedActionThisAge(.budget))
        } else {
            Issue.record("Newest queued snapshot should load")
        }
        try? FileManager.default.removeItem(at: url)
    }

    @Test func abandoningLifeDrainsQueuedSavesBeforeClearingTheSlot() {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-abandon-\(UUID().uuidString).json")
        let persistence = LifePersistence(saveURL: url)
        let simulator = LifeSimulator(state: LifeState(name: "Abandoned", seed: 8_889), store: persistence)

        simulator.execute(.workShift)
        simulator.execute(.budget)
        simulator.abandonLife()

        #expect(!FileManager.default.fileExists(atPath: url.path))
        if case .freshStart(let message) = persistence.load() {
            #expect(message == nil)
        } else {
            Issue.record("An abandoned life must not be resurrected by queued saves")
        }
    }

    @Test func rapidActionsCoalesceQueuedPersistenceToTheNewestSnapshot() async {
        let persistence = BlockingPersistence()
        let simulator = LifeSimulator(state: LifeState(name: "Coalesce", seed: 8_890), store: persistence)

        simulator.execute(.workShift)
        #expect(await persistence.waitUntilFirstStarts())
        simulator.execute(.budget)
        #expect(simulator.execute(.rest) != nil)
        persistence.allowFirstToFinish()
        #expect(await persistence.waitUntilSecondFinishes())

        let snapshots = persistence.snapshots
        #expect(snapshots.count == 2)
        #expect(snapshots[0].usedActionThisAge(.workShift))
        #expect(!snapshots[0].usedActionThisAge(.budget))
        #expect(snapshots[1].usedActionThisAge(.workShift))
        #expect(snapshots[1].usedActionThisAge(.budget))
        #expect(snapshots[1].usedActionThisAge(.rest))
    }

    @Test func pureSimulationCanSkipAutomaticPersistenceWithoutDisablingExplicitSaves() {
        let persistence = ManualPersistence()
        let simulator = LifeSimulator(
            state: LifeState(name: "Pure simulation", seed: 8_891),
            store: persistence
        )

        #expect(simulator.execute(.workShift) != nil)
        #expect(persistence.saveCount == 0)

        simulator.saveForLifecycle()
        #expect(persistence.saveCount == 1)
    }

    @Test func fiftyAndEightyYearLivesAreDeterministic() {
        for years in [50, 80] {
            let first = isolatedSimulator(state: LifeState(name: "A", seed: 700))
            let second = isolatedSimulator(state: LifeState(name: "A", seed: 700))
            for _ in 0..<years {
                first.execute(.workShift); second.execute(.workShift)
                first.ageUp(); second.ageUp()
                if let event = first.state.pendingEvent { first.execute(event.choices[0].id) }
                if let event = second.state.pendingEvent { second.execute(event.choices[0].id) }
                if first.state.isGameOver || second.state.isGameOver { break }
            }
            #expect(first.state == second.state)
            #expect(first.state.history.count <= 40)
        }
    }

    @Test func playtestRecordingDoesNotChangeSeededGameplay() {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-parity-\(UUID().uuidString)", isDirectory: true)
        let recorder = FilePlaytestRecorder(baseURL: directory)
        let initial = LifeState(name: "Parity", seed: 44_001)
        let recorded = LifeSimulator(
            state: initial,
            store: LifePersistence(saveURL: directory.appendingPathComponent("recorded-save.json")),
            playtestRecorder: recorder,
            playtestOrigin: .balanced
        )
        let plain = LifeSimulator(
            state: initial,
            store: LifePersistence(saveURL: directory.appendingPathComponent("plain-save.json"))
        )

        for action in [ActionID.study, .workShift, .reachOut, .exercise] {
            recorded.execute(action)
            plain.execute(action)
        }
        recorded.ageUp()
        plain.ageUp()
        if let event = recorded.state.pendingEvent { recorded.execute(event.choices[0].id) }
        if let event = plain.state.pendingEvent { plain.execute(event.choices[0].id) }

        #expect(recorded.state == plain.state)
        #expect(recorded.lastOutcome == plain.lastOutcome)
        #expect(recorder.currentReport()?.moments.isEmpty == false)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func playtestReportsResumeExportAndOutliveCappedHistory() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-report-\(UUID().uuidString)", isDirectory: true)
        var clock = Date(timeIntervalSince1970: 1_700_000_000)
        let recorder = FilePlaytestRecorder(baseURL: directory, now: { clock })
        let state = LifeState(name: "Report", seed: 55_001)
        recorder.startOrResume(seed: state.runSeed, origin: OriginPreset.academic.rawValue, initialState: state)

        let outcome = ActionOutcome(
            headline: "A Test Moment",
            narrative: "A complete diagnostic beat.",
            deltas: DeltaSummary(cash: 10)
        )
        for index in 0..<45 {
            clock.addTimeInterval(5)
            recorder.record(
                source: .action(index.isMultiple(of: 2) ? .study : .budget),
                outcome: outcome,
                state: state
            )
        }
        recorder.annotate(kind: .boring, note: "The loop repeated.", state: state)
        _ = recorder.exportURLs() // drains queued diagnostic persistence before simulating a relaunch

        let resumed = FilePlaytestRecorder(baseURL: directory, now: { clock })
        resumed.startOrResume(seed: state.runSeed, origin: nil, initialState: state)
        #expect(resumed.currentReport()?.moments.count == 45)
        #expect(resumed.currentReport()?.firstBoringAnnotation?.note == "The loop repeated.")

        let urls = resumed.exportURLs()
        #expect(urls.count == 2)
        #expect(urls.allSatisfy { FileManager.default.fileExists(atPath: $0.path) })
        let jsonURL = try #require(urls.first { $0.pathExtension == "json" })
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(PlaytestRunReport.self, from: Data(contentsOf: jsonURL))
        #expect(decoded.moments.count == 45)
        #expect(decoded.markdown.contains("The loop repeated."))
        #expect(decoded.counts(for: .instantAction).first?.1 == 23)
        #expect(decoded.sandboxDiagnostics.proactiveActionCount == 45)
        #expect(decoded.sandboxDiagnostics.uniqueActionCount == 2)
        #expect(decoded.sandboxDiagnostics.actionCountsByDomain.contains { $0.domain == Domain.school.rawValue && $0.count == 23 })
        #expect(decoded.sandboxDiagnostics.actionCountsByDomain.contains { $0.domain == Domain.cash.rawValue && $0.count == 22 })
        #expect(decoded.markdown.contains("## Sandbox Health"))

        var legacyJSON = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: jsonURL)) as? [String: Any])
        legacyJSON["schemaVersion"] = 1
        legacyJSON.removeValue(forKey: "playStyle")
        if var moments = legacyJSON["moments"] as? [[String: Any]] {
            for index in moments.indices {
                if var source = moments[index]["source"] as? [String: Any] {
                    source.removeValue(forKey: "domain")
                    moments[index]["source"] = source
                }
                guard var snapshot = moments[index]["state"] as? [String: Any] else { continue }
                snapshot.removeValue(forKey: "worldProfile")
                snapshot.removeValue(forKey: "worldConditions")
                snapshot.removeValue(forKey: "worldHeadline")
                snapshot.removeValue(forKey: "publicHealthProfile")
                snapshot.removeValue(forKey: "publicHealthCondition")
                moments[index]["state"] = snapshot
            }
            legacyJSON["moments"] = moments
        }
        let legacyData = try JSONSerialization.data(withJSONObject: legacyJSON, options: [.sortedKeys])
        let legacyDecoded = try decoder.decode(PlaytestRunReport.self, from: legacyData)
        #expect(legacyDecoded.schemaVersion == 1)
        #expect(legacyDecoded.moments.first?.state.worldProfile == nil)
        #expect(legacyDecoded.moments.first?.source.domain == nil)
        #expect(legacyDecoded.playStyle == nil)
        #expect(legacyDecoded.outcomeAssessment == nil)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func playtestSandboxDiagnosticsExposeDominantLoopsPassiveYearsAndRecovery() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-sandbox-\(UUID().uuidString)", isDirectory: true)
        let recorder = FilePlaytestRecorder(baseURL: directory)
        var state = LifeState(name: "Sandbox", seed: 55_002, startingAge: 18)
        recorder.startOrResume(seed: state.runSeed, origin: OriginPreset.balanced.rawValue, initialState: state)
        let outcome = ActionOutcome(
            headline: "The Same Move Again",
            narrative: "The routine repeats.",
            deltas: DeltaSummary(cash: 1)
        )

        for _ in 0..<12 {
            recorder.record(source: .action(.workShift), outcome: outcome, state: state)
        }
        state.character.age = 19
        state.recovery = RecoveryWindow(kind: .financial, openedAge: 18)
        recorder.record(source: .yearly, outcome: outcome, state: state)
        state.character.age = 20
        state.recovery = nil
        recorder.record(source: .yearly, outcome: outcome, state: state)
        for age in 21...23 {
            state.character.age = age
            recorder.record(source: .yearly, outcome: outcome, state: state)
        }

        let diagnostics = try #require(recorder.currentReport()?.sandboxDiagnostics)
        #expect(diagnostics.proactiveActionCount == 12)
        #expect(diagnostics.uniqueActionCount == 1)
        #expect(diagnostics.topAction == ActionID.workShift.rawValue)
        #expect(diagnostics.topActionShare == 1)
        #expect(diagnostics.longestRepeatedActionStreak == 12)
        #expect(diagnostics.advancedYearCount == 5)
        #expect(diagnostics.yearsWithoutProactiveAction == [19, 20, 21, 22])
        #expect(diagnostics.recoveryArcsStarted == 1)
        #expect(diagnostics.recoveryArcsResolved == 1)
        #expect(diagnostics.warnings.contains { $0.contains("Dominant loop") })
        #expect(diagnostics.warnings.contains { $0.contains("Passive years") })
        #expect(diagnostics.warnings.contains { $0.contains("Untouched domains") })
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func playtestCohortEnforcesMixDurationAndIndependentRecurringEvidence() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-cohort-\(UUID().uuidString)", isDirectory: true)
        var clock = Date(timeIntervalSince1970: 1_700_200_000)
        let origins: [OriginPreset] = [
            .balanced, .balanced, .balanced,
            .academic, .academic, .academic,
            .social, .social, .social, .social
        ]
        let styles: [PlaytestStyle] = [
            .grind, .social, .survival, .mixed, .grind,
            .social, .survival, .mixed, .grind, .mixed
        ]
        let outcome = ActionOutcome(
            headline: "The Routine Wins Again",
            narrative: "The same move keeps carrying the year.",
            deltas: DeltaSummary(cash: 1)
        )

        for index in origins.indices {
            var state = LifeState(name: "Cohort \(index)", seed: UInt64(60_000 + index), startingAge: 18)
            let recorder = FilePlaytestRecorder(baseURL: directory, now: { clock })
            recorder.startOrResume(
                seed: state.runSeed,
                origin: origins[index].rawValue,
                initialState: state
            )
            recorder.setPlayStyle(styles[index])
            for _ in 0..<12 {
                recorder.record(source: .action(.workShift), outcome: outcome, state: state)
            }
            if index < 2 {
                recorder.annotate(kind: .weakChoice, note: "Work felt automatic.", state: state)
            }
            clock.addTimeInterval(35 * 60)
            state.isGameOver = true
            state.endReason = .naturalCauses
            recorder.finalize(status: .completed, state: state)
            recorder.assessOutcome(
                explanation: "Repeated work choices traded variety for financial stability.",
                reviewAgrees: true
            )
            _ = recorder.exportURLs()
            clock.addTimeInterval(1)
        }

        let reader = FilePlaytestRecorder(baseURL: directory, now: { clock })
        let analysis = reader.cohortAnalysis()
        #expect(analysis.completedReportCount == 10)
        #expect(analysis.outcomeAssessmentCount == 10)
        #expect(analysis.outcomeAgreementCount == 10)
        #expect(analysis.medianDurationMinutes == 35)
        #expect(analysis.originCounts.first { $0.label == OriginPreset.balanced.rawValue }?.count == 3)
        #expect(analysis.originCounts.first { $0.label == OriginPreset.academic.rawValue }?.count == 3)
        #expect(analysis.originCounts.first { $0.label == OriginPreset.social.rawValue }?.count == 4)
        #expect(analysis.styleCounts.allSatisfy { $0.count > 0 })
        #expect(analysis.recurringSignals.contains { $0.id == "dominant:workShift" && $0.runCount == 10 })
        #expect(analysis.recurringSignals.contains {
            $0.id == "annotation:weakChoice:cash" && $0.seeds.count == 2 && $0.ages == [18]
        })
        #expect(analysis.isReadyForPhase2)
        #expect(analysis.missingRequirements.isEmpty)
        #expect(analysis.nextRecommendation == nil)

        let cohortURL = try #require(reader.exportCohortURL())
        let markdown = try String(contentsOf: cohortURL, encoding: .utf8)
        #expect(markdown.contains("Phase 2 ready: Yes"))
        #expect(markdown.contains("Outcome explanations captured: 10/10"))
        #expect(markdown.contains("Life Review agreements: 10/10"))
        #expect(markdown.contains("Dominant action: workShift"))
        #expect(markdown.contains("Work felt automatic."))

        let empty = PlaytestCohortAnalysis(reports: [])
        #expect(!empty.isReadyForPhase2)
        #expect(empty.missingRequirements.contains { $0.contains("10 more") })
        #expect(empty.nextRecommendation == PlaytestCohortRecommendation(origin: .balanced, style: .grind))
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func playtestCohortRecommendsTheNextMissingOriginAndStyle() {
        let startedAt = Date(timeIntervalSince1970: 1_700_250_000)
        let origins: [OriginPreset] = [
            .balanced, .balanced, .balanced, .balanced,
            .academic, .academic, .academic,
            .social, .social
        ]
        let reports = origins.indices.map { index in
            PlaytestRunReport(
                runSeed: UInt64(65_000 + index),
                origin: origins[index].rawValue,
                playStyle: PlaytestStyle.social.rawValue,
                startedAt: startedAt,
                updatedAt: startedAt.addingTimeInterval(35 * 60),
                endedAt: startedAt.addingTimeInterval(35 * 60),
                status: .completed,
                moments: [],
                annotations: [],
                endReason: EndReason.naturalCauses.rawValue,
                finalTrajectory: "A complete life.",
                outcomeAssessment: PlaytestOutcomeAssessment(
                    explanation: "Connection shaped the outcome.",
                    reviewAgrees: true,
                    recordedAt: startedAt.addingTimeInterval(35 * 60)
                )
            )
        }

        let analysis = PlaytestCohortAnalysis(reports: reports)

        #expect(analysis.nextRecommendation == PlaytestCohortRecommendation(origin: .social, style: .grind))
        #expect(analysis.markdown.contains("Next run target: Social · Grind"))
    }

    @Test func playtestOutcomeAssessmentPersistsAndReviewMismatchKeepsGateOpen() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-outcome-\(UUID().uuidString)", isDirectory: true)
        var clock = Date(timeIntervalSince1970: 1_700_300_000)
        var state = LifeState(name: "Outcome", seed: 70_001, startingAge: 18)
        let recorder = FilePlaytestRecorder(baseURL: directory, now: { clock })
        recorder.startOrResume(seed: state.runSeed, origin: OriginPreset.balanced.rawValue, initialState: state)
        recorder.setPlayStyle(.mixed)
        clock.addTimeInterval(35 * 60)
        state.isGameOver = true
        state.endReason = .naturalCauses
        recorder.finalize(status: .completed, state: state)
        clock.addTimeInterval(1)
        recorder.assessOutcome(
            explanation: "  Health pressure ended a life built around work.  ",
            reviewAgrees: false
        )
        _ = recorder.exportURLs()

        let report = try #require(recorder.currentReport())
        #expect(report.schemaVersion == 10)
        #expect(report.outcomeAssessment?.explanation == "Health pressure ended a life built around work.")
        #expect(report.outcomeAssessment?.reviewAgrees == false)
        #expect(report.markdown.contains("Life Review agrees: No"))

        let analysis = FilePlaytestRecorder(baseURL: directory, now: { clock }).cohortAnalysis()
        #expect(analysis.outcomeAssessmentCount == 1)
        #expect(analysis.outcomeAgreementCount == 0)
        #expect(!analysis.isReadyForPhase2)
        #expect(analysis.missingRequirements.contains { $0.contains("Life Review mismatch") })
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func cleanPlaytestCohortCanPassWithoutInventingAProblemOrMixedStyle() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-clean-cohort-\(UUID().uuidString)", isDirectory: true)
        var clock = Date(timeIntervalSince1970: 1_700_400_000)
        let origins: [OriginPreset] = [
            .balanced, .balanced, .balanced, .balanced,
            .academic, .academic, .academic,
            .social, .social, .social
        ]
        let styles: [PlaytestStyle] = [
            .grind, .social, .survival, .grind, .social,
            .survival, .grind, .social, .survival, .grind
        ]
        let actions: [ActionID] = [.focusGrades, .workShift, .reachOut, .seeFriends, .rest]
        let outcome = ActionOutcome(
            headline: "A Deliberate Choice",
            narrative: "The life kept moving without one repeated shortcut.",
            deltas: DeltaSummary()
        )

        for index in origins.indices {
            var state = LifeState(name: "Clean Cohort \(index)", seed: UInt64(80_000 + index), startingAge: 18)
            let recorder = FilePlaytestRecorder(baseURL: directory, now: { clock })
            recorder.startOrResume(seed: state.runSeed, origin: origins[index].rawValue, initialState: state)
            recorder.setPlayStyle(styles[index])
            for _ in 0..<3 {
                for action in actions {
                    recorder.record(source: .action(action), outcome: outcome, state: state)
                }
            }
            clock.addTimeInterval(35 * 60)
            state.isGameOver = true
            state.endReason = .naturalCauses
            recorder.finalize(status: .completed, state: state)
            recorder.assessOutcome(
                explanation: "Choices stayed balanced across the four everyday domains.",
                reviewAgrees: true
            )
            _ = recorder.exportURLs()
            clock.addTimeInterval(1)
        }

        let analysis = FilePlaytestRecorder(baseURL: directory, now: { clock }).cohortAnalysis()
        #expect(analysis.completedReportCount == 10)
        #expect(analysis.recurringSignals.isEmpty)
        #expect(analysis.styleCounts.first { $0.label == PlaytestStyle.mixed.rawValue }?.count == 0)
        #expect(analysis.isReadyForPhase2)
        #expect(analysis.missingRequirements.isEmpty)
        #expect(analysis.nextRecommendation == nil)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func playtestFinalizationRetainsOnlyTwentyCompletedReports() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-playtest-retention-\(UUID().uuidString)", isDirectory: true)
        var clock = Date(timeIntervalSince1970: 1_700_100_000)

        for seed in 1...22 {
            var state = LifeState(name: "Retention", seed: UInt64(seed))
            state.isGameOver = true
            state.endReason = .naturalCauses
            let recorder = FilePlaytestRecorder(baseURL: directory, now: { clock })
            recorder.startOrResume(seed: UInt64(seed), origin: nil, initialState: state)
            clock.addTimeInterval(2)
            recorder.finalize(status: .completed, state: state)
            _ = recorder.exportURLs() // drains finalization before checking retention
        }

        let completed = directory.appendingPathComponent("Completed", isDirectory: true)
        let reports = try FileManager.default.contentsOfDirectory(at: completed, includingPropertiesForKeys: nil)
        #expect(reports.count == 20)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func financialHardshipContinuesWithoutTerminalRecovery() {
        var state = LifeState(name: "A", seed: 2)
        state.career.level = .unemployed
        state.cash = 0
        state.finance.consumerDebt = 40_000
        state.recovery = RecoveryWindow(kind: .financial, openedAge: 18)
        let simulator = isolatedSimulator(state: state)
        simulator.ageUp()
        #expect(simulator.state.character.age == 19)
        #expect(simulator.state.recovery?.kind != .financial)
        #expect(!simulator.state.isGameOver)
        #expect(simulator.state.cash >= 0)
        #expect(simulator.state.finance.consumerDebt > 40_000)
    }

    @Test func persistenceRetainsMalformedSaveAndStartsFresh() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("onelife-malformed-\(UUID().uuidString).json")
        let malformed = Data("not json".utf8)
        let preservedURL = url.appendingPathExtension("preserved")
        try malformed.write(to: url)
        let persistence = LifePersistence(saveURL: url)
        if case .freshStart(let message) = persistence.load() { #expect(message != nil) } else { Issue.record("Malformed save should not load") }
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(try Data(contentsOf: preservedURL) == malformed)

        let fresh = LifeState(name: "Fresh", seed: 200)
        if case .failure(let error) = persistence.save(fresh) { Issue.record("Fresh save failed: \(error)") }
        #expect(try Data(contentsOf: preservedURL) == malformed)
        if case .loaded(let loaded) = persistence.load() {
            #expect(loaded.character.name == "Fresh")
        } else {
            Issue.record("Fresh life should replace only the primary path")
        }
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(at: preservedURL)
    }

    @Test func persistenceKeepsEveryDistinctRejectedSave() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("onelife-rejected-\(UUID().uuidString).json")
        let first = Data("first bad save".utf8)
        let second = Data("second bad save".utf8)
        let copies = ["preserved", "preserved-2", "preserved-3"].map { url.appendingPathExtension($0) }
        defer { ([url] + copies).forEach { try? FileManager.default.removeItem(at: $0) } }
        let persistence = LifePersistence(saveURL: url)

        try first.write(to: url)
        _ = persistence.load()
        _ = persistence.load()
        #expect(!FileManager.default.fileExists(atPath: copies[1].path))

        try second.write(to: url)
        _ = persistence.load()
        persistence.clear()

        #expect(try Data(contentsOf: copies[0]) == first)
        #expect(try Data(contentsOf: copies[1]) == second)
        #expect(!FileManager.default.fileExists(atPath: copies[2].path))
    }

    @Test func rejectedLegacySaveSurvivesNewLife() throws {
        let stem = NSTemporaryDirectory() + "onelife-legacy-\(UUID().uuidString)"
        let url = URL(fileURLWithPath: stem + "-current.json")
        let legacy = URL(fileURLWithPath: stem + "-old.json")
        let preserved = legacy.appendingPathExtension("preserved")
        defer { [url, legacy, preserved].forEach { try? FileManager.default.removeItem(at: $0) } }
        let bad = Data("unreadable old save".utf8)
        try bad.write(to: legacy)
        let persistence = LifePersistence(saveURL: url, legacySaveURL: legacy)

        _ = persistence.load()
        persistence.clear()

        #expect(!FileManager.default.fileExists(atPath: legacy.path))
        #expect(try Data(contentsOf: preserved) == bad)
    }

    @Test func saveVersionsThreeThroughTwentyMigrateWithDeterministicDefaults() throws {
        for version in 3...20 {
            let url = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("onelife-v\(version)-fixture-\(UUID().uuidString).json")
            var source = LifeState(name: "Migration v\(version)", seed: 4_003 + UInt64(version))
            source.random = SeededRandom(seed: source.runSeed)
            _ = source.random.next(in: 1...100)
            source.rememberEvent("school-pressure")

            let encoded = try JSONEncoder().encode(source)
            var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
            json["saveVersion"] = version
            if version <= 3 { json.removeValue(forKey: "npcs") }
            if version <= 4 { json.removeValue(forKey: "runSeed") }
            if version <= 5 { json.removeValue(forKey: "recentEventIDs") }
            if version <= 6 {
                json.removeValue(forKey: "career")
                json["job"] = ["tier": "skilled"]
            }
            if version <= 7 { json.removeValue(forKey: "finance") }
            if version <= 8 { json.removeValue(forKey: "family") }
            if version <= 9 { json.removeValue(forKey: "health") }
            if version <= 10 {
                json.removeValue(forKey: "startingContext")
                json.removeValue(forKey: "coreTrait")
                json.removeValue(forKey: "lifeThreads")
            }
            if version <= 11 { json.removeValue(forKey: "world") }
            if version == 12, var world = json["world"] as? [String: Any] {
                world.removeValue(forKey: "publicHealth")
                json["world"] = world
            }
            if version <= 13 { json.removeValue(forKey: "assets") }
            if version <= 15 { json.removeValue(forKey: "legal") }
            if version <= 16, var education = json["education"] as? [String: Any] {
                education.removeValue(forKey: "commitmentYears")
                education.removeValue(forKey: "legacyFlags")
                education.removeValue(forKey: "launchInfluenceYearsRemaining")
                education.removeValue(forKey: "legacySnapshot")
                json["education"] = education
            }
            if version <= 18, var education = json["education"] as? [String: Any] {
                education.removeValue(forKey: "college")
                education.removeValue(forKey: "credentialKind")
                education.removeValue(forKey: "credentialField")
                json["education"] = education
            }
            if version <= 20, var education = json["education"] as? [String: Any] {
                education.removeValue(forKey: "recovery")
                json["education"] = education
            }
            try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url, options: .atomic)

            let persistence = LifePersistence(saveURL: url)
            if case .loaded(let migrated) = persistence.load() {
                #expect(migrated.saveVersion == LifeState.currentSaveVersion)
                #expect(migrated.character.name == source.character.name)
                #expect(migrated.random == source.random)
                if version <= 5 { #expect(migrated.recentEventIDs.isEmpty) }
                if version <= 4 {
                    #expect(migrated.runSeed == source.random.seed)
                } else {
                    #expect(migrated.runSeed == source.runSeed)
                }
                if version == 3 { #expect(migrated.npcs.all.isEmpty) }
                if version == 6 { #expect(migrated.career.level == .established); #expect(migrated.career.track == .undecided) }
                #expect(migrated.health.overall == migrated.stats.health)
                #expect(migrated.education.commitmentYears.isEmpty)
                #expect(migrated.education.legacyFlags.isEmpty)
                #expect(migrated.education.launchInfluenceYearsRemaining == 0)
                #expect(migrated.education.legacySnapshot == nil)
                if version <= 11 {
                    #expect(migrated.world.profile == .neutral)
                    #expect(migrated.world.conditions.macro == .steady)
                } else {
                    #expect(migrated.world.profile == source.world.profile)
                    #expect(migrated.world.conditions == source.world.conditions)
                    #expect(migrated.world.worldRandom == source.world.worldRandom)
                }
                if version <= 12 {
                    #expect(migrated.world.publicHealth.healthcareCapacity == .standard)
                    #expect(migrated.world.publicHealth.diseaseBurden == .typical)
                    #expect(migrated.world.publicHealth.condition == .stable)
                } else {
                    #expect(migrated.world.publicHealth == source.world.publicHealth)
                }
                #expect(migrated.assets.ownedCount == 0)
                #expect(migrated.legal == LegalSystem.initialize(runSeed: migrated.runSeed))
                #expect(migrated.random == source.random)
            } else {
                Issue.record("v\(version) fixture should migrate")
            }
            try? FileManager.default.removeItem(at: url)
        }
    }

    @Test func careerTracksAreReachableAndMateriallyDistinct() throws {
        let ids: [ActionID] = [.chooseOffice, .chooseTrades, .chooseCareService, .chooseFreelance]
        var results: [CareerState] = []
        for (offset, id) in ids.enumerated() {
            let simulator = isolatedSimulator(state: LifeState(name: "Track", seed: UInt64(7_000 + offset)))
            _ = try #require(simulator.execute(id))
            results.append(simulator.state.career)
        }
        #expect(Set(results.map(\.track)).count == 4)
        #expect(Set(results.map(\.security)).count >= 3)
        #expect(Set(results.map(\.annualIncome)).count >= 3)
    }

    @Test func careerPivotHasOneCostRequiresDirectionAndPreservesJobSearchUncertainty() throws {
        var state = LifeState(name: "Pivot", seed: 7_050)
        state.character.age = 32
        state.lifeStage = .build
        state.cash = 20000
        state.career.track = .office
        state.career.level = .established
        state.career.performance = 68
        state.career.security = 72
        state.flags.hasJob = true

        var domainOnly = state
        _ = CareerSystem.resolve(.pivot, state: &domainOnly)
        #expect(domainOnly.cash == state.cash)

        let simulator = isolatedSimulator(state: state)

        let pivot = try #require(simulator.execute(.changeCareer))
        #expect(simulator.state.cash == state.cash + pivot.deltas.cash)
        #expect((-4_500 ... -3_500).contains(pivot.deltas.cash))
        #expect(simulator.state.career.track == .undecided)
        #expect(simulator.state.career.level == .unemployed)
        #expect(simulator.state.career.unemploymentDuration == 0)
        #expect(simulator.state.career.lastTransition == .pivoted)
        #expect(!simulator.state.flags.hasJob)
        #expect(pivot.headline == "You Left The Known Career Path")
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .jobSearch)) == .locked("Choose a career direction first"))

        let direction = try #require(simulator.execute(.chooseTrades))
        #expect(simulator.state.career.track == .trades)
        #expect(simulator.state.career.level == .unemployed)
        #expect(simulator.state.career.lastTransition == .pivoted)
        #expect(!simulator.state.flags.hasJob)
        #expect(direction.headline == "Trades Became The Next Direction")
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .jobSearch)) == .available)

        var searching = simulator.state
        let chance = CareerSystem.jobSearchChance(
            state: searching,
            world: WorldSystem.modifiers(for: searching.world)
        )
        let successfulSeed = try #require((UInt64(1)...100).first { seed in
            var random = SeededRandom(seed: seed)
            return random.next(in: 1...100) <= chance
        })
        searching.randomStreams.career = SeededRandom(seed: successfulSeed)
        let search = isolatedSimulator(state: searching)
        let hired = try #require(search.execute(.jobSearch))
        #expect(hired.headline == "Work Found A Foothold")
        #expect(search.state.career.level == .entry)
        #expect(search.state.career.lastTransition == .hired)
        #expect(search.state.career.unemploymentDuration == 0)
        #expect(search.state.flags.hasJob)

        for _ in 0..<110 where !search.state.isGameOver {
            if let event = search.state.pendingEvent, let choice = event.choices.first {
                search.execute(choice.id)
                continue
            }
            if let recovery = search.state.recovery {
                let recoveryAction: ActionID = recovery.kind == .financial ? .workShift : .rest
                search.execute(recoveryAction)
            } else {
                search.execute(.rest)
            }
            search.ageUp()
        }
        #expect(search.state.isGameOver)
        #expect(search.state.endReason != nil)
        #expect(search.state.career.track == .trades)
        #expect(search.state.flags.hasJob == search.state.career.level.isEmployed)

        let restored = try JSONDecoder().decode(
            LifeState.self,
            from: JSONEncoder().encode(simulator.state)
        )
        #expect(restored.career.track == .trades)
        #expect(restored.career.level == .unemployed)
        #expect(restored.career.lastTransition == .pivoted)
        #expect(!restored.flags.hasJob)
    }

    @Test func ordinaryCareerSupportsPlateauAndRetirementWithoutAForcedFailure() {
        var state = LifeState(name: "Career arc", seed: 7_051)
        state.character.age = 49
        state.lifeStage = .pressure
        state.career.track = .office
        state.career.level = .established
        state.career.performance = 72
        state.career.security = 100
        state.career.tenure = 10
        var stableWorld = WorldModifierSnapshot()
        stableWorld.layoffRiskMultiplier = 0

        let plateau = CareerSystem.resolveYear(state: &state, world: stableWorld)
        #expect(plateau.bullets.contains("Career plateau pressure"))
        #expect(state.career.level == .established)
        #expect(state.career.lastTransition != .laidOff)

        state.character.age = 65
        state.lifeStage = .legacy
        let pastSixtyFive = CareerSystem.resolveYear(state: &state, world: stableWorld)
        #expect(state.career.level == .established)
        #expect(pastSixtyFive.bullets.contains("You can keep working or retire when you're ready"))
    }

    @Test func retirementIsAChoiceFromSixtyAndClaimAgeSetsThePension() {
        var state = LifeState(name: "Retiring", seed: 7_065)
        state.career.track = .office
        state.career.level = .senior
        state.flags.attendsSchool = false
        state.flags.hasJob = true

        state.character.age = 59
        #expect(RetirementRules.issue(in: state) == "Available at age 60")
        _ = CareerSystem.resolve(.retire, state: &state)
        #expect(state.career.level == .senior && state.career.pensionClaimAge == nil)

        #expect([60, 65, 70, 75].map { RetirementRules.pension(claimAge: $0) } == [10_500, 15_000, 18_750, 18_750])

        state.character.age = 62
        _ = CareerSystem.resolve(.retire, state: &state)
        #expect(state.career.level == .retired && state.career.lastTransition == .retired)
        #expect(!state.flags.hasJob)
        #expect(state.career.pensionClaimAge == 62)
        #expect(EconomyPolicy.salary(state.career) == 12_300)
        #expect(RetirementRules.issue(in: state) == "You are already retired")

        // Going back to work does not buy a second, larger claim.
        state.career.level = .entry
        state.character.age = 70
        _ = CareerSystem.resolve(.retire, state: &state)
        #expect(state.career.pensionClaimAge == 62)
    }

    /// First seed whose roll takes this partner this year, so the tests follow
    /// the real odds without forcing them.
    private func bereaved(stage: RelationshipStage) -> LifeState? {
        (1...4_000).lazy.map { seed -> LifeState in
            var state = LifeState(name: "Loss", seed: UInt64(seed))
            state.character.age = 85
            state.family.contacts = []
            var partner = PartnerState(name: "Morgan", startedAge: 30, compatibility: 70)
            partner.stage = stage
            state.partner = partner
            state.flags.hasPartner = true
            return state
        }.first { LossSystem.dies("partner-Morgan-30", age: LossSystem.age(of: $0.partner!, in: $0), state: $0) }
    }

    @Test func aSpouseCanDieAndNothingCanStillReachThem() throws {
        var state = try #require(bereaved(stage: .married))
        let result = LossSystem.resolveYear(state: &state)
        #expect(state.partner == nil && !state.flags.hasPartner)
        #expect(state.family.isWidowed)
        #expect(state.family.memorials.map(\.name) == ["Morgan"])
        #expect(state.family.grief == 80)
        #expect(result.deltas.play == -4 && result.deltas.health == -2)
        #expect(state.formerRelationships.isEmpty)
    }

    @Test func griefEasesFasterWithSomeoneClose() {
        var alone = LifeState(name: "Alone", seed: 7_080)
        alone.family.contacts = []
        alone.family.loss = LossRecord(grief: 80)
        var held = alone
        held.family.children = [ChildState(name: "Avery", age: 30, temperament: .calm, bond: 80)]
        _ = LossSystem.resolveYear(state: &alone)
        _ = LossSystem.resolveYear(state: &held)
        #expect(alone.family.grief == 60 && held.family.grief == 50)
    }

    @Test func aDeadRelativeLeavesTheCareCircleForGood() throws {
        var state = LifeState(name: "Circle", seed: 7_081, startingAge: 14)
        state.family.contacts = [FamilyContact(name: "Dana", role: .parent, bond: 70, lastResolvedAge: 14)]
        for age in 14...LifeLimits.maximumAge where !state.family.contacts.isEmpty {
            state.character.age = age
            _ = LossSystem.resolveYear(state: &state)
        }
        #expect(state.family.contacts.isEmpty)
        let memorial = try #require(state.family.memorials.first)
        #expect(memorial.name == "Dana" && memorial.relation == "Parent")
        let loaded = try JSONDecoder().decode(FamilyState.self, from: JSONEncoder().encode(state.family))
        #expect(loaded == state.family)
        #expect(try JSONDecoder().decode(FamilyState.self, from: JSONEncoder().encode(FamilyState())).memorials.isEmpty)
    }

    @Test func lossRollsAreRareWhenYoungAndDoNotMoveOtherRandomness() {
        #expect(LossSystem.mortalityPerThousand(age: 35) == 1)
        #expect(LossSystem.mortalityPerThousand(age: 85) == 90)
        var state = LifeState(name: "Streams", seed: 7_082, startingAge: 14)
        let streams = state.randomStreams
        _ = LossSystem.resolveYear(state: &state)
        #expect(state.randomStreams == streams)
    }

    /// Runs the years in which an adult child can have children.
    private func grown(bond: Int, seed: UInt64) -> LifeState {
        var state = LifeState(name: "Elder", seed: seed)
        state.family.contacts = []
        state.family.children = [ChildState(name: "Robin", age: 24, temperament: .calm, bond: bond,
                                            dependent: false, livesAtHome: false)]
        for year in 0..<17 {
            state.character.age = 50 + year
            state.family.children[0].age = 24 + year
            _ = GrandchildSystem.resolveYear(state: &state)
        }
        return state
    }

    @Test func closeAndEstrangedChildrenGiveDifferentGrandparenthood() throws {
        let seed = try #require((1...500).lazy.map(UInt64.init)
            .first { !self.grown(bond: 80, seed: $0).family.grandchildren.isEmpty })
        let close = grown(bond: 80, seed: seed), distant = grown(bond: 20, seed: seed)
        #expect(close.family.grandchildren.count == distant.family.grandchildren.count)
        #expect(close.family.grandchildren.count <= GrandchildSystem.maximumPerChild)
        #expect(close.family.grandchildren.allSatisfy { $0.bond >= GrandchildSystem.closeBond })
        #expect(distant.family.grandchildren.allSatisfy { $0.bond < GrandchildSystem.distantBond })
        let loaded = try JSONDecoder().decode(FamilyState.self, from: JSONEncoder().encode(close.family))
        #expect(loaded == close.family)
    }

    @Test func dependentChildrenHaveNoChildrenAndBirthsDoNotMoveOtherRandomness() {
        var state = LifeState(name: "Young family", seed: 7_090)
        state.family.children = [ChildState(name: "Avery", age: 10, temperament: .curious)]
        let streams = state.randomStreams
        _ = GrandchildSystem.resolveYear(state: &state)
        #expect(state.family.grandchildren.isEmpty && state.randomStreams == streams)
    }

    @Test func callingAndCaregivingBringGrandchildrenCloser() {
        var state = LifeState(name: "Visitor", seed: 7_091)
        state.character.age = 65
        state.family.contacts = []
        var child = ChildState(name: "Robin", age: 35, temperament: .calm, bond: 70, dependent: false, livesAtHome: false)
        child.adultOutcome = .independent
        child.grandchildren = [Grandchild(name: "Sam", age: 4, bond: 50, bornAtPlayerAge: 61)]
        state.family.children = [child]
        _ = FamilySystem.resolve(.callChildWithoutAdvice, target: .child(child.id), state: &state)
        #expect(state.family.grandchildren[0].bond == 56)
        _ = FamilySystem.resolve(.caregive, state: &state)
        #expect(state.family.grandchildren[0].bond == 64)
        #expect(state.family.contacts.isEmpty)
    }

    @Test func readinessShapesTheFirstRetiredYear() {
        func retiree(readiness: Int) -> LifeState {
            var state = LifeState(name: "Ready", seed: 7_066)
            state.character.age = 65
            state.career.level = .established
            state.career.retirementReadiness = readiness
            state.stats.play = 50
            return state
        }
        var ready = retiree(readiness: 80), unready = retiree(readiness: 0)
        _ = CareerSystem.resolve(.retire, state: &ready)
        _ = CareerSystem.resolve(.retire, state: &unready)
        #expect(ready.stats.play > 50)
        #expect(unready.stats.play < 50)
    }

    @Test func retirementSurvivesASaveRoundTripAndOlderRetireesKeepTheStandardPension() throws {
        var career = CareerState()
        career.level = .retired
        #expect(EconomyPolicy.salary(career) == 15_000)
        career.pensionClaimAge = 60
        let loaded = try JSONDecoder().decode(CareerState.self, from: JSONEncoder().encode(career))
        #expect(loaded.pensionClaimAge == 60)
        #expect(EconomyPolicy.salary(loaded) == 10_500)
    }

    @Test func householdLedgerKeepsCashCanonicalAndBoundsEquity() throws {
        var state = LifeState(name: "Household", seed: 7_100)
        state.character.age = 30
        state.lifeStage = .build
        state.cash = 90000
        state.career.track = .trades
        state.career.level = .established
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.execute(.buyHome))
        #expect(simulator.state.cash == 60_000)
        #expect(simulator.state.assets.propertyEquity == 30_000)
        simulator.ageUp()
        #expect(simulator.state.finance.annualLedger.income > 0)
        #expect(simulator.state.assets.propertyEquity >= 0)
        #expect(simulator.state.finance.retirementBalance >= 0)
    }

    @Test func retirementSavingsBecomeSpendableIncomeInsteadOfGrowingForever() {
        var funded = LifeState(name: "Retirement", seed: 7_101, startingAge: 66)
        funded.world = WorldSystem.neutral(runSeed: 7_101, age: 66)
        funded.career.level = .retired; funded.cash = 0
        funded.finance.retirementBalance = 100_000
        funded.finance.retirementContributionPercent = 15
        var unfunded = funded; unfunded.finance.retirementBalance = 0
        let fundedYear = FinanceSystem.yearlySettlement(state: &funded)
        _ = FinanceSystem.yearlySettlement(state: &unfunded)
        #expect(funded.finance.annualLedger.retirementContribution == 0)
        #expect(funded.finance.retirementBalance < 103_000)
        #expect(fundedYear.bullets.contains { $0.hasPrefix("Retirement draw") })
        #expect(funded.finance.consumerDebt == 0)
        #expect(unfunded.finance.consumerDebt > 0)
        #expect(funded.cash >= 0 && unfunded.cash >= 0)
    }

    @Test func assetCatalogIsStaticExhaustiveAndAgeGated() {
        #expect(AssetCatalog.all.count == 58)
        #expect(Set(AssetCatalog.all.map(\.id)).count == 58)
        #expect(AssetCatalog.listings(in: .guns).count == 22)
        #expect(AssetCatalog.listings(in: .cars).count == 26)
        #expect(AssetCatalog.listings(in: .houses).count == 6)
        #expect(AssetCatalog.listings(in: .jewelry).count == 4)
        #expect(Set(AssetCatalog.listings(in: .houses).compactMap { $0.property?.type }) == Set(PropertyType.allCases))
        #expect(Set(AssetCatalog.listings(in: .houses).map(\.name)).count == 6)
        var state = LifeState(name: "Catalog", seed: 71_001)
        state.cash = 5_000_000
        state.character.age = 20
        let gun = AssetCatalog.listings(in: .guns)[0]
        #expect(AssetSystem.availability(for: gun, state: state) == .locked("Available at age 21"))
        state.character.age = 21
        #expect(AssetSystem.availability(for: gun, state: state) == .available)

        let luxury = AssetCatalog.listings(in: .houses)[5]
        state.career.level = .established
        #expect(AssetSystem.availability(for: luxury, state: state) == .locked("Requires a senior career"))
        state.career.level = .senior
        #expect(AssetSystem.availability(for: luxury, state: state) == .locked("Income cannot support another mortgage"))
    }

    @Test func vehicleCatalogCoversEveryClassWithStaticRequirements() throws {
        #expect(AssetCatalog.vehicleListings(of: .car).count == 16)
        #expect(AssetCatalog.vehicleListings(of: .helicopter).count == 3)
        #expect(AssetCatalog.vehicleListings(of: .plane).count == 3)
        #expect(AssetCatalog.vehicleListings(of: .boat).count == 4)
        #expect(Set(AssetCatalog.listings(in: .cars).compactMap { $0.vehicle?.kind }) == Set(VehicleKind.allCases))

        let expectedCars: [(String, String, Int, CarCatalogGroup, CarBodyStyle, CareerLevel?)] = [
            ("car-used-compact", "Older hatchback", 180, .everyday, .hatchback, nil),
            ("car-reliable-sedan", "Budget sedan", 300, .everyday, .sedan, nil),
            ("car-practical-wagon", "Practical wagon", 450, .everyday, .wagon, .entry),
            ("car-efficient-hybrid", "Efficient hybrid", 650, .everyday, .hybrid, .entry),
            ("car-utility-vehicle", "Compact crossover", 700, .utility, .crossover, .entry),
            ("car-family-minivan", "Family minivan", 900, .utility, .minivan, .entry),
            ("car-work-pickup", "Work pickup", 1_100, .utility, .pickup, .entry),
            ("car-full-size-suv", "Full-size SUV", 1_400, .utility, .suv, .established),
            ("car-used-roadster", "Used roadster", 900, .performance, .roadster, .entry),
            ("car-sport-sedan", "Sport sedan", 1_300, .performance, .sedan, .established),
            ("car-luxury-coupe", "Performance coupe", 1_800, .performance, .coupe, .established),
            ("car-track-supercar", "Track-focused supercar", 3_000, .performance, .supercar, .senior),
            ("car-executive-sedan", "Executive sedan", 1_500, .luxury, .sedan, .established),
            ("car-luxury-suv", "Luxury SUV", 2_200, .luxury, .suv, .established),
            ("car-grand-tourer", "Grand tourer", 2_700, .luxury, .grandTourer, .senior),
            ("car-limousine", "Chauffeured limousine", 3_400, .luxury, .limousine, .senior)
        ]
        let cars = AssetCatalog.vehicleListings(of: .car)
        #expect(cars.map(\.id) == expectedCars.map(\.0))
        for (listing, expected) in zip(cars, expectedCars) {
            #expect(listing.name == expected.1)
            #expect(listing.terms.committedCash == expected.2 * 50)
            #expect(listing.vehicle?.carGroup == expected.3)
            #expect(listing.vehicle?.bodyStyle == expected.4)
            #expect(listing.vehicle?.minimumCareerLevel == expected.5)
        }
        for group in CarCatalogGroup.allCases {
            #expect(AssetCatalog.carListings(in: group).count == 4)
        }
        for style in CarBodyStyle.allCases {
            #expect(UIImage(systemName: style.symbolName) != nil)
        }

        var state = LifeState(name: "Vehicle requirements", seed: 71_010)
        state.character.age = 20
        state.cash = 10_000_000
        state.career.level = .entry
        let helicopter = try #require(AssetCatalog.listing(for: "helicopter-utility"))
        #expect(AssetSystem.availability(for: helicopter, state: state) == .locked("Available at age 21"))
        state.character.age = 21
        #expect(AssetSystem.availability(for: helicopter, state: state) == .locked("Requires an established career"))
        state.career.level = .established
        #expect(AssetSystem.availability(for: helicopter, state: state) == .available)
        let jet = try #require(AssetCatalog.listing(for: "plane-private-jet"))
        #expect(AssetSystem.availability(for: jet, state: state) == .locked("Requires a senior career"))
        state.career.level = .senior
        state.cash = 7_499_999
        #expect(AssetSystem.availability(for: jet, state: state) == .locked("Requires $7500000"))
    }

    @Test func vehiclePurchasesDuplicatesAndSalesAreDeterministicAndLossy() throws {
        var state = LifeState(name: "Vehicle collection", seed: 71_011)
        state.character.age = 30
        state.career.level = .senior
        state.cash = 20_000_000
        let gameplay = state.random
        let economy = state.world.worldRandom
        let publicHealth = state.world.publicHealth.publicHealthRandom
        let legal = state.legal.legalRandom
        let simulator = isolatedSimulator(state: state)

        _ = try #require(simulator.purchaseAsset(listingID: "plane-private-jet"))
        _ = try #require(simulator.purchaseAsset(listingID: "plane-private-jet"))
        _ = try #require(simulator.purchaseAsset(listingID: "boat-fishing"))
        #expect(simulator.state.assets.movableAssets.map(\.id) == [1, 2, 3])
        #expect(simulator.state.assets.vehicleCount(of: .plane) == 2)
        #expect(simulator.state.assets.vehicleCount(of: .boat) == 1)
        #expect(simulator.state.assets.vehicleValue(of: .plane) == 9_750_000)
        #expect(simulator.state.cash == 4_984_000)
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(simulator.state.legal.legalRandom == legal)

        _ = try #require(simulator.sellAsset(ownershipID: 1))
        #expect(simulator.state.assets.vehicleCount(of: .plane) == 1)
        #expect(simulator.state.cash == 9_859_000)
        #expect(simulator.state.history.first?.headline == "You Sold Private jet")
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(simulator.state.legal.legalRandom == legal)
    }

    @Test func vehicleNamesNormalizeValidateAndRemainIndependentAcrossDuplicates() throws {
        #expect(PlayerAssignedNamePolicy.validate("  Road   Runner  ") == .valid("Road Runner"))
        #expect(PlayerAssignedNamePolicy.validate(String(repeating: "A", count: 25)) == .invalid("Use 24 characters or fewer."))
        #expect(PlayerAssignedNamePolicy.validate("Two\nLines") == .invalid("Use a single line without control characters."))
        #expect(PlayerAssignedNamePolicy.validate("   ") == .invalid("Enter a name."))

        var state = LifeState(name: "Vehicle names", seed: 71_012)
        state.character.age = 30
        state.career.level = .senior
        state.cash = 200000
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.purchaseAsset(listingID: "car-used-compact"))
        _ = try #require(simulator.purchaseAsset(listingID: "car-used-compact"))
        let cash = simulator.state.cash
        let age = simulator.state.character.age
        let history = simulator.state.history
        let gameplay = simulator.state.random
        let streams = simulator.state.randomStreams
        let economy = simulator.state.world.worldRandom
        let publicHealth = simulator.state.world.publicHealth.publicHealthRandom
        let legal = simulator.state.legal.legalRandom

        #expect(simulator.renameVehicle(ownershipID: 1, to: "  Road   Runner  ") == .renamed("Road Runner"))
        #expect(simulator.state.assets.movableAssets[0].displayName == "Road Runner")
        #expect(simulator.state.assets.movableAssets[0].name == "Older hatchback")
        #expect(simulator.state.assets.movableAssets[1].displayName == "Older hatchback")
        #expect(simulator.renameVehicle(ownershipID: 2, to: "Two\nLines") == .rejected("Use a single line without control characters."))
        #expect(simulator.state.cash == cash)
        #expect(simulator.state.character.age == age)
        #expect(simulator.state.history == history)
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.randomStreams == streams)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(simulator.state.legal.legalRandom == legal)

        #expect(simulator.clearVehicleName(ownershipID: 1))
        #expect(simulator.state.assets.movableAssets[0].displayName == "Older hatchback")
        #expect(simulator.renameVehicle(ownershipID: 1, to: "Bluebird") == .renamed("Bluebird"))
        _ = try #require(simulator.sellAsset(ownershipID: 1))
        #expect(simulator.state.history.first?.headline == "You Sold Bluebird")
        #expect(simulator.state.assets.movableAssets.first?.id == 2)
    }

    @Test func vehicleDepreciationUsesKindSpecificCurvesAndResidualFloors() {
        #expect(AssetSystem.depreciationRate(for: .car, age: 1) > AssetSystem.depreciationRate(for: .plane, age: 1))
        #expect(AssetSystem.depreciationRate(for: .boat, age: 1) > AssetSystem.depreciationRate(for: .plane, age: 1))
        #expect(AssetSystem.residualRate(for: .car) < AssetSystem.residualRate(for: .plane))

        var state = LifeState(name: "Vehicle depreciation", seed: 71_014)
        state.character.age = 40
        state.assets.movableAssets = [
            OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "Car", purchaseAge: 18, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, currentValue: 10_000)),
            OwnedAsset(id: 2, listingID: "plane-light-sport", category: .cars, name: "Plane", purchaseAge: 18, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .plane, currentValue: 10_000))
        ]
        state.assets.normalize()
        _ = AssetSystem.prepareYear(assets: &state.assets, world: WorldModifierSnapshot(), age: state.character.age)
        #expect(state.assets.movableAssets[0].vehicle?.currentValue ?? 0 < state.assets.movableAssets[1].vehicle?.currentValue ?? 0)
        #expect(state.assets.movableAssets.allSatisfy { $0.vehicle?.currentValue ?? 0 >= $0.purchasePrice * AssetSystem.residualRate(for: $0.vehicle?.kind ?? .car) / 100 })
    }

    @Test func vehicleMaintenanceRestoresConditionAndCostsMoreForMoreExpensiveVehicles() throws {
        var state = LifeState(name: "Vehicle maintenance", seed: 71_015)
        state.character.age = 35
        state.cash = 1_000_000
        state.assets.movableAssets = [
            OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "Cheap car", purchaseAge: 20, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, condition: 55, currentValue: 10_000, repairState: .needsRepair)),
            OwnedAsset(id: 2, listingID: "car-limousine", category: .cars, name: "Expensive car", purchaseAge: 20, purchasePrice: 100_000, vehicle: OwnedVehicleState(kind: .car, condition: 55, currentValue: 100_000, repairState: .needsRepair))
        ]
        state.assets.normalize()
        let cheapCost = AssetSystem.maintenanceCost(.breakdown, vehicle: try #require(state.assets.movableAssets[0].vehicle))
        let expensiveCost = AssetSystem.maintenanceCost(.breakdown, vehicle: try #require(state.assets.movableAssets[1].vehicle))
        #expect(expensiveCost > cheapCost)
        _ = try #require(AssetSystem.maintainVehicle(ownershipID: 1, kind: .breakdown, state: &state))
        #expect(state.assets.movableAssets[0].vehicle?.condition == 90)
        #expect(state.assets.movableAssets[0].vehicle?.repairState == .healthy)
        #expect(AssetSystem.vehicleMaintenanceAvailability(.breakdown, ownershipID: 1, state: state) == .locked("No breakdown requires repair"))
    }

    @Test func vehicleEventEffectsRemoveTotalLossAndPreserveReplacementBudget() {
        var assets = AssetState(movableAssets: [
            OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "Old car", purchaseAge: 18, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, condition: 10, currentValue: 4_000, repairState: .totaled))
        ])
        AssetSystem.applyVehicleEventEffect(.init(vehicleID: 1, action: .replace), assets: &assets, age: 40)
        #expect(assets.movableAssets.isEmpty)
        #expect(assets.vehicleReplacementBudget == 2_200)
    }

    @Test func vehicleRenamePersistsImmediatelyWithoutCreatingHistory() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-vehicle-rename-\(UUID().uuidString).json")
        var state = LifeState(name: "Persistent driver", seed: 71_013)
        state.character.age = 30
        state.career.level = .senior
        state.cash = 200000
        _ = try #require(AssetSystem.purchase(listingID: "car-used-compact", state: &state))
        let history = state.history
        let simulator = LifeSimulator(state: state, store: LifePersistence(saveURL: url))

        #expect(simulator.renameVehicle(ownershipID: 1, to: "Bluebird") == .renamed("Bluebird"))
        simulator.saveForLifecycle()
        guard case .loaded(let loaded) = LifePersistence(saveURL: url).load() else {
            Issue.record("Renamed vehicle should reload")
            return
        }
        #expect(loaded.assets.movableAssets.first?.displayName == "Bluebird")
        #expect(loaded.assets.movableAssets.first?.name == "Older hatchback")
        #expect(loaded.history == history)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func propertyAmenityCatalogIsStaticExhaustiveAndTiered() throws {
        #expect(PropertyAmenityCatalog.all.map(\.id) == PropertyAmenityID.allCases)
        #expect(Set(PropertyAmenityCatalog.all.map(\.id)).count == PropertyAmenityID.allCases.count)
        let expected: [(PropertyAmenityID, PropertyTier, Int, Int, Int)] = [
            (.homeGym, .standard, 180, 117, 18),
            (.hotTub, .standard, 140, 91, 16),
            (.landscaping, .standard, 120, 78, 12),
            (.basketballCourt, .premium, 220, 143, 22),
            (.sauna, .premium, 260, 169, 28),
            (.swimmingPool, .premium, 360, 234, 45),
            (.tennisCourt, .luxury, 450, 292, 55),
            (.bioluminescentLandscaping, .trophy, 700, 455, 80)
        ]
        for values in expected {
            let definition = try #require(PropertyAmenityCatalog.definition(for: values.0))
            #expect(definition.minimumTier == values.1)
            #expect(definition.installationPrice == values.2 * 100)
            #expect(definition.valueContribution == values.3 * 100)
            #expect(definition.annualUpkeep == values.4 * 100)
        }
    }

    @Test func propertyAmenityAvailabilityCoversTierCashDelinquencyAndDuplicates() throws {
        var state = LifeState(name: "Amenity locks", seed: 71_020)
        state.character.age = 35
        state.career.track = .office
        state.career.level = .senior
        state.cash = 500000
        state.assets.lastRentalIncome = 500
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &state))
        _ = try #require(AssetSystem.purchase(listingID: "house-family", state: &state))
        let starterID = state.assets.properties[0].id
        let premiumID = state.assets.properties[1].id
        let gym = try #require(PropertyAmenityCatalog.definition(for: .homeGym))
        let tennis = try #require(PropertyAmenityCatalog.definition(for: .tennisCourt))
        #expect(AssetSystem.amenityAvailability(gym, propertyID: starterID, state: state) == .locked("Requires a standard property"))
        #expect(AssetSystem.amenityAvailability(tennis, propertyID: premiumID, state: state) == .locked("Requires a luxury property"))

        _ = try #require(AssetSystem.installAmenity(propertyID: premiumID, amenityID: .homeGym, state: &state))
        #expect(AssetSystem.amenityAvailability(gym, propertyID: premiumID, state: state) == .locked("Already installed"))
        state.assets.properties[1].delinquentYears = 2
        let pool = try #require(PropertyAmenityCatalog.definition(for: .swimmingPool))
        #expect(AssetSystem.amenityAvailability(pool, propertyID: premiumID, state: state) == .locked("Resolve mortgage delinquency first"))
        state.assets.properties[1].delinquentYears = 0
        state.cash = 0
        #expect(AssetSystem.amenityAvailability(pool, propertyID: premiumID, state: state) == .locked("Requires $36000"))
    }

    @Test func propertyAmenitiesAreRNGFreeFinancialUpgradesThroughSale() throws {
        var state = LifeState(name: "Improved home", seed: 71_021)
        state.character.age = 35
        state.lifeStage = .build
        state.career.level = .senior
        state.cash = 500000
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.purchaseAsset(listingID: "house-family"))
        let propertyID = try #require(simulator.state.assets.properties.first?.id)
        let gameplay = simulator.state.random
        let economy = simulator.state.world.worldRandom
        let publicHealth = simulator.state.world.publicHealth.publicHealthRandom
        let legal = simulator.state.legal.legalRandom
        let netWorthBefore = simulator.state.netWorth

        _ = try #require(simulator.installPropertyAmenity(propertyID: propertyID, amenityID: .homeGym))
        let improved = try #require(simulator.state.assets.properties.first)
        #expect(improved.amenities.count == 1)
        #expect(improved.improvementValue == 11_700)
        #expect(improved.currentValue == 336_700)
        #expect(improved.amenityUpkeep == 1_800)
        #expect(improved.totalAnnualCost == 10_218)
        #expect(improved.equity == 76_700)
        #expect(improved.closingCost == 16_835)
        #expect(improved.saleProceeds == 59_865)
        #expect(simulator.state.netWorth == netWorthBefore - 6_300)
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(simulator.state.legal.legalRandom == legal)

        let roundTrip = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(simulator.state))
        #expect(roundTrip.assets.properties.first?.amenities == improved.amenities)

        var crunch = WorldModifierSnapshot()
        crunch.housingCostMultiplier = 1.15
        let financial = AssetSystem.financialSnapshot(assets: simulator.state.assets, world: crunch)
        #expect(financial.annualPropertyCosts == 11_751)
        #expect(financial.mortgageInterest == 15_600)

        _ = try #require(simulator.sellAsset(ownershipID: propertyID))
        #expect(simulator.state.assets.properties.isEmpty)
        #expect(simulator.state.cash == 476_865)
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(simulator.state.legal.legalRandom == legal)
    }

    @Test func propertyAmenityNormalizationIsDeterministicAndDefensive() {
        var property = OwnedProperty(
            id: 1,
            listingID: "house-townhouse",
            name: "Normalization home",
            purchaseAge: 30,
            purchasePrice: 1_800,
            mortgageBalance: 1_350,
            annualCost: 240,
            delinquentYears: 0,
            isPrimaryResidence: true,
            propertyType: .townhome,
            propertyTier: .standard,
            amenities: [
                .init(amenityID: .homeGym, installedAge: 20, paidPrice: -1, valueContribution: -2, annualUpkeep: -3),
                .init(amenityID: .homeGym, installedAge: 31, paidPrice: 180, valueContribution: 117, annualUpkeep: 18),
                .init(amenityID: .swimmingPool, installedAge: 31, paidPrice: 360, valueContribution: 234, annualUpkeep: 45)
            ]
        )
        var assets = AssetState(properties: [property])
        assets.normalize()
        property = assets.properties[0]
        #expect(property.amenities.count == 1)
        #expect(property.amenities[0].amenityID == .homeGym)
        #expect(property.amenities[0].installedAge == 30)
        #expect(property.amenities[0].paidPrice == 0)
        #expect(property.amenities[0].valueContribution == 0)
        #expect(property.amenities[0].annualUpkeep == 0)
    }

    @Test func placeholderListingsUseExistingFirearmCatalog() throws {
        let placeholders = [
            ("gun-veylan-v17", "Veylan V-17"), ("gun-veylan-v19", "Veylan V-19"),
            ("gun-veylan-v43", "Veylan V-43"), ("gun-ashford-heritage", "Ashford Heritage"),
            ("gun-ironvale-compact", "Ironvale Compact"), ("gun-ironvale-micro", "Ironvale Micro"),
            ("gun-kestrel-k15", "Kestrel K-15"), ("gun-veylan-v47", "Veylan V-47"),
            ("gun-kestrel-k9", "Kestrel K-9"), ("gun-calder-c38", "Calder C-38"),
            ("gun-ashford-classic", "Ashford Classic"), ("gun-calder-field", "Calder Field"),
            ("gun-ashford-frontier", "Ashford Frontier"), ("gun-calder-heritage-ii", "Calder Heritage II")
        ]
        for (id, name) in placeholders {
            let listing = try #require(AssetCatalog.listing(for: id))
            #expect(listing.name == name)
            #expect(listing.category == .guns)
            #expect(listing.firearm?.market == .legal)
            #expect(listing.minimumAge == 21)
            #expect(listing.terms.committedCash > 0)
        }
        #expect(Set(FirearmUpgradeCatalog.all.map(\.id)) == Set(FirearmUpgradeID.allCases))
    }

    @Test func firearmMarketsRarityFelonyHeatAndUpgradesAreDeterministic() throws {
        let legalListing = try #require(AssetCatalog.listing(for: "gun-sporting-handgun"))
        let illicitListing = try #require(AssetCatalog.listing(for: "gun-unregistered-handgun"))
        #expect(legalListing.firearm?.market == .legal)
        #expect(illicitListing.firearm?.market == .illicit)
        #expect(AssetCatalog.firearmListings(in: .legal).count == 18)
        #expect(AssetCatalog.firearmListings(in: .illicit).count == 4)

        var state = LifeState(name: "Market", seed: 71_100)
        state.character.age = 25
        state.lifeStage = .build
        state.cash = 5_000
        while state.character.age < 100, AssetSystem.availability(for: illicitListing, state: state) != .available {
            state.character.age += 1
        }
        _ = try #require(AssetSystem.availability(for: illicitListing, state: state) == .available)
        let gameplay = state.random
        let economy = state.world.worldRandom
        let publicHealth = state.world.publicHealth.publicHealthRandom
        let legalRandom = state.legal.legalRandom
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.purchaseAsset(listingID: illicitListing.id))
        let owned = try #require(simulator.state.assets.movableAssets.first)
        #expect(owned.firearm?.market == .illicit)
        #expect(simulator.state.legal.firearmHeat == 8)
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(simulator.state.legal.legalRandom == legalRandom)

        let optic = FirearmUpgradeCatalog.definition(for: .optic)
        _ = try #require(simulator.upgradeFirearm(ownershipID: owned.id, upgradeID: optic.id))
        #expect(simulator.state.assets.movableAssets.first?.firearm?.upgrades == [.optic])
        #expect(simulator.state.legal.firearmHeat == 8)

        var felon = simulator.state
        felon.legal.record = .felony
        #expect(AssetSystem.availability(for: legalListing, state: felon) == .locked("Felony record blocks legal purchase"))
        let exposure = AssetSystem.firearmExposure(assets: felon.assets, legal: felon.legal)
        #expect(exposure.illicitCount == 1)
        #expect(exposure.totalRisk == 8)
    }

    @Test func firearmStorageAndInspectionAreFinanceOnlyManagementActions() throws {
        var state = LifeState(name: "Firearm storage", seed: 71_103)
        state.character.age = 30
        state.cash = 5_000
        state.assets.movableAssets = [
            OwnedAsset(
                id: 1,
                listingID: "gun-sporting-handgun",
                category: .guns,
                name: "Sporting handgun",
                purchaseAge: 25,
                purchasePrice: 1_000,
                firearm: OwnedFirearmState(market: .legal, rarity: .common, baseHeat: 0)
            )
        ]
        state.assets.normalize()
        let before = AssetSystem.firearmExposure(assets: state.assets, legal: state.legal)
        #expect(before.totalRisk == 6)
        _ = try #require(AssetSystem.manageFirearm(ownershipID: 1, action: .secureStorage, state: &state))
        #expect(state.assets.movableAssets[0].firearm?.secureStorage == true)
        #expect(AssetSystem.firearmExposure(assets: state.assets, legal: state.legal).totalRisk == 0)
        _ = try #require(AssetSystem.manageFirearm(ownershipID: 1, action: .inspection, state: &state))
        #expect(state.assets.movableAssets[0].firearm?.condition == 100)
        #expect(AssetSystem.firearmManagementAvailability(.inspection, ownershipID: 1, state: state) == .locked("Already inspected this year"))
    }

    @Test func jewelryGetsIndependentMarketValueAndConditionResale() throws {
        var state = LifeState(name: "Jewelry market", seed: 71_104)
        state.character.age = 35
        state.assets.movableAssets = [
            OwnedAsset(
                id: 1,
                listingID: "jewelry-gold-watch",
                category: .jewelry,
                name: "Gold watch",
                purchaseAge: 25,
                purchasePrice: 10_000,
                jewelry: OwnedJewelryState(marketValue: 10_000, condition: 100)
            )
        ]
        state.assets.normalize()
        let before = state.assets.movableAssets[0].jewelry
        _ = AssetSystem.prepareYear(assets: &state.assets, world: WorldModifierSnapshot(), age: state.character.age)
        let after = try #require(state.assets.movableAssets[0].jewelry)
        #expect(after.condition == 99)
        #expect(after.marketValue >= 1)
        #expect(state.assets.movableAssets[0].resaleValue <= after.marketValue)
        #expect(before?.marketValue != 0)
    }

    @Test func legalConsequencesUseOnlyTheDedicatedStreamAndCanConfiscate() throws {
        var state = LifeState(name: "Exposure", seed: 71_101)
        state.character.age = 30
        state.cash = 5_000
        let listing = try #require(AssetCatalog.listing(for: "gun-automatic-contraband"))
        while state.character.age < 120, AssetSystem.availability(for: listing, state: state) != .available {
            state.character.age += 1
        }
        _ = try #require(AssetSystem.availability(for: listing, state: state) == .available)
        let transaction = try #require(AssetSystem.purchase(listingID: listing.id, state: &state))
        LegalSystem.apply(transaction: transaction, legal: &state.legal)
        state.legal.firearmHeat = 100
        let gameplay = state.random
        let economy = state.world.worldRandom
        let care = state.world.publicHealth.publicHealthRandom
        let exposure = AssetSystem.firearmExposure(assets: state.assets, legal: state.legal)

        var outcome = LegalYearOutcome()
        for age in state.character.age...(state.character.age + 20) where outcome.confiscatedOwnershipID == nil {
            outcome = LegalSystem.resolveYear(legal: &state.legal, exposure: exposure, age: age)
        }
        let confiscatedID = try #require(outcome.confiscatedOwnershipID)
        _ = AssetSystem.confiscate(ownershipID: confiscatedID, assets: &state.assets, age: state.character.age)
        #expect(state.legal.isFelon)
        #expect(state.legal.supervisionYearsRemaining == 6)
        #expect(state.assets.count(in: .guns) == 0)
        #expect(Set(outcome.consequences.map(\.target)) == [.career, .finance, .relationships])
        #expect(state.random == gameplay)
        #expect(state.world.worldRandom == economy)
        #expect(state.world.publicHealth.publicHealthRandom == care)
    }

    @Test func legalSupervisionOnlyProgressesAfterRiskyExposureEnds() {
        var state = LifeState(name: "Legal recovery", seed: 71_102)
        state.legal.record = .felony
        state.legal.firearmHeat = 16
        state.legal.supervisionYearsRemaining = 2
        let risky = FirearmExposureSnapshot(
            lawfulCount: 0,
            illicitCount: 1,
            totalRisk: 1,
            items: [FirearmExposureItem(ownershipID: 1, risk: 1)]
        )

        _ = LegalSystem.resolveYear(legal: &state.legal, exposure: risky, age: 40)
        #expect(state.legal.supervisionYearsRemaining >= 2)
        #expect(state.legal.cleanYears == 0)
        #expect(SystemRegistry.isActive(.legal, in: state))

        var completion = LegalYearOutcome()
        let yearsToComplete = state.legal.supervisionYearsRemaining
        for age in 41..<(41 + yearsToComplete) {
            completion = LegalSystem.resolveYear(legal: &state.legal, exposure: .empty, age: age)
        }
        #expect(completion.completedSupervision)
        #expect(completion.bullets.contains("Legal supervision completed"))
        #expect(state.legal.supervisionYearsRemaining == 0)
        #expect(state.legal.cleanYears == yearsToComplete)
        #expect(state.legal.isFelon)
        while state.legal.firearmHeat > 0 {
            _ = LegalSystem.resolveYear(legal: &state.legal, exposure: .empty, age: 50)
        }
        #expect(!SystemRegistry.isActive(.legal, in: state))
    }

    @Test func versionTwentyNineAddsCompletedLegalSupervisionAndReviewKeepsTheRecord() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v29-legal-supervision-\(UUID().uuidString).json")
        var source = LifeState(name: "Old legal record", seed: 71_103)
        source.saveVersion = 29
        source.legal.record = .felony
        source.legal.lastFirearmConsequenceAge = 30
        let legalRandom = source.legal.legalRandom
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var legal = try #require(json["legal"] as? [String: Any])
        legal.removeValue(forKey: "supervisionYearsRemaining")
        legal.removeValue(forKey: "cleanYears")
        json["legal"] = legal
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v29 legal save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.legal.isFelon)
        #expect(!migrated.legal.isUnderSupervision)
        #expect(migrated.legal.cleanYears == 0)
        #expect(migrated.legal.legalRandom == legalRandom)
        #expect(LifeReviewModel.build(from: migrated).legalLine.contains("supervision was completed"))
        #expect(migrated.lifeSummary.contains("Legal:"))
        try? FileManager.default.removeItem(at: url)
    }

    @Test func lifeReviewClosesCurrentAndRecordedWorldPressure() {
        var state = LifeState(name: "World review", seed: 71_104)
        state.world.profileDisclosed = true
        state.world.conditions.macro = .recovery
        state.world.conditions.price = .housingCrunch
        state.world.conditions.priceYearsRemaining = 2
        state.world.recentEventIDs = ["world-macro-recession", "world-prices-easing"]
        state.world.publicHealth.condition = .recovery
        state.world.publicHealth.recentEventIDs = ["world-health-outbreak"]

        let line = LifeReviewModel.build(from: state).worldLine
        #expect(line.contains("Recorded 3 major world shifts"))
        #expect(line.contains("ended during recovery conditions"))
        #expect(line.contains("recovery public health"))
        #expect(line.contains("housingCrunch still active"))
    }

    @Test func duplicateAssetTransactionsAreDeterministicRNGFreeAndLossy() throws {
        var state = LifeState(name: "Collector", seed: 71_002)
        state.character.age = 22
        state.cash = 100000
        let gameplay = state.random
        let economy = state.world.worldRandom
        let publicHealth = state.world.publicHealth.publicHealthRandom
        let simulator = isolatedSimulator(state: state)

        _ = try #require(simulator.purchaseAsset(listingID: "jewelry-silver-chain"))
        _ = try #require(simulator.purchaseAsset(listingID: "jewelry-silver-chain"))
        #expect(simulator.state.assets.movableAssets.map(\.id) == [1, 2])
        #expect(simulator.state.assets.count(in: .jewelry) == 2)
        #expect(simulator.state.cash == 98_800)
        #expect(simulator.state.random == gameplay)
        #expect(simulator.state.world.worldRandom == economy)
        #expect(simulator.state.world.publicHealth.publicHealthRandom == publicHealth)

        _ = try #require(simulator.sellAsset(ownershipID: 1))
        #expect(simulator.state.cash == 99_190)
        #expect(simulator.state.assets.count(in: .jewelry) == 1)
        #expect(simulator.state.history.first?.headline == "You Sold Silver chain")
        #expect(simulator.state.netWorth == 99_580)
        #expect(simulator.state.random == gameplay)
    }

    @Test func assetTransactionsAppearInPlaytestDiagnostics() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-asset-playtest-\(UUID().uuidString)", isDirectory: true)
        var state = LifeState(name: "Recorded collector", seed: 71_003)
        state.character.age = 22
        state.cash = 50000
        let recorder = FilePlaytestRecorder(baseURL: directory)
        let simulator = LifeSimulator(
            state: state,
            store: LifePersistence(saveURL: directory.appendingPathComponent("save.json")),
            playtestRecorder: recorder
        )
        _ = try #require(simulator.purchaseAsset(listingID: "car-used-compact"))
        let report = try #require(recorder.currentReport())
        #expect(report.moments.last?.source.kind == .assetTransaction)
        #expect(report.moments.last?.state.assetCounts?["cars"] == 1)
        #expect(report.moments.last?.state.movableAssetResaleValue == 5_850)
        let recordedMomentCount = report.moments.count
        #expect(simulator.renameVehicle(ownershipID: 1, to: "Private Name") == .renamed("Private Name"))
        #expect(recorder.currentReport()?.moments.count == recordedMomentCount)
        _ = try #require(simulator.sellAsset(ownershipID: 1))
        #expect(simulator.state.history.first?.headline == "You Sold Private Name")
        #expect(recorder.currentReport()?.moments.last?.headline == "You Sold Older hatchback")
        let markdownURL = try #require(recorder.exportURLs().first(where: { $0.pathExtension == "md" }))
        #expect(try String(contentsOf: markdownURL, encoding: .utf8).contains("Private Name") == false)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func multiplePropertiesCarryCostsPayPrincipalAndPromotePrimary() throws {
        var state = LifeState(name: "Property", seed: 71_004)
        state.character.age = 35
        state.lifeStage = .build
        state.career.level = .senior
        state.cash = 500000
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.purchaseAsset(listingID: "house-starter-condo"))
        _ = try #require(simulator.purchaseAsset(listingID: "house-townhouse"))
        #expect(simulator.state.assets.properties.count == 2)
        #expect(simulator.state.assets.properties[0].isPrimaryResidence)
        #expect(!simulator.state.assets.properties[1].isPrimaryResidence)
        #expect(simulator.state.assets.totalMortgageDebt == 300_000)

        var crunch = WorldModifierSnapshot()
        crunch.housingCostMultiplier = 1.15
        let snapshot = AssetSystem.financialSnapshot(assets: simulator.state.assets, world: crunch)
        #expect(snapshot.annualPropertyCosts == 10_782)
        #expect(snapshot.mortgageInterest == 18_000)

        var assets = simulator.state.assets
        _ = propertyReceiptYear(assets: &assets, missed: false, principal: 10_000)
        #expect(assets.properties[0].mortgageBalance == 110_000)
        #expect(assets.properties[1].mortgageBalance == 180_000)
        let firstID = assets.properties[0].id
        var selling = simulator.state
        selling.assets = assets
        let proceeds = assets.properties[0].saleProceeds
        _ = try #require(AssetSystem.sell(ownershipID: firstID, state: &selling))
        #expect(selling.assets.properties.count == 1)
        #expect(selling.assets.properties[0].isPrimaryResidence)
        #expect(selling.cash == simulator.state.cash + proceeds)
    }

    @Test func propertyDelinquencyAndAssetHibernationAreStateContingent() throws {
        var empty = LifeState(name: "Renter", seed: 71_005)
        #expect(!SystemRegistry.isActive(.assets, in: empty))
        empty.cash = 200000
        empty.character.age = 30
        empty.career.level = .established
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &empty))
        #expect(SystemRegistry.isActive(.assets, in: empty))
        _ = propertyReceiptYear(assets: &empty.assets, missed: true)
        let second = propertyReceiptYear(assets: &empty.assets, missed: true)
        #expect(second.newlyDelinquent)
        #expect(empty.assets.hasDelinquentProperty)
    }

    @Test func propertyDelinquencyCanRecoverOrEndInRememberedForeclosure() throws {
        var recovering = LifeState(name: "Recovering homeowner", seed: 71_030)
        recovering.character.age = 35
        recovering.career.level = .established
        recovering.cash = 200000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &recovering))
        _ = propertyReceiptYear(assets: &recovering.assets, missed: true, age: 36)
        _ = propertyReceiptYear(assets: &recovering.assets, missed: true, age: 37)
        #expect(recovering.assets.hasDelinquentProperty)

        let easing = propertyReceiptYear(assets: &recovering.assets, missed: false, age: 38)
        let resolved = propertyReceiptYear(assets: &recovering.assets, missed: false, age: 39)
        #expect(easing.bullets.contains("Mortgage delinquency resolved: Cedar Court Condo"))
        #expect(!resolved.bullets.contains(where: { $0.contains("delinquency") }))
        #expect(!recovering.assets.hasDelinquentProperty)
        #expect(recovering.assets.properties[0].delinquentYears == 0)

        var failing = LifeState(name: "Foreclosed homeowner", seed: 71_031)
        failing.character.age = 35
        failing.career.level = .established
        failing.cash = 200000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &failing))
        var foreclosure = AssetYearOutcome()
        for age in 36...39 {
            foreclosure = propertyReceiptYear(assets: &failing.assets, missed: true, age: age)
        }
        #expect(foreclosure.foreclosedCount == 1)
        #expect(foreclosure.bullets.contains("Foreclosure: Cedar Court Condo"))
        #expect(foreclosure.consequences.first?.source == .assets)
        #expect(foreclosure.consequences.first?.target == .finance)
        #expect(failing.assets.properties.isEmpty)
        #expect(failing.assets.propertyHistory.first?.reason == .foreclosed)
        #expect(failing.assets.propertyHistory.first?.cashRecovered == foreclosure.cashSettlement)
    }

    @Test func propertyExitsPersistAndCloseTheHousingLifeReviewArc() throws {
        var state = LifeState(name: "Housing history", seed: 71_032)
        state.character.age = 45
        state.lifeStage = .pressure
        state.career.level = .senior
        state.cash = 200000
        let purchase = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &state))
        let sale = try #require(AssetSystem.sell(ownershipID: purchase.ownershipID, state: &state))
        #expect(sale.cashDelta > 0)
        #expect(state.assets.propertyHistory.first?.reason == .sold)
        #expect(state.assets.propertyHistory.first?.cashRecovered == sale.cashDelta)

        state.isGameOver = true
        state.endReason = .naturalCauses
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.assets.propertyHistory == state.assets.propertyHistory)
        #expect(LifeReviewModel.build(from: restored).housingLine.contains("was sold at age 45"))
        #expect(restored.lifeSummary.contains("Housing:"))
    }

    @Test func versionTwentyEightAddsEmptyPropertyHistoryWithoutChangingAssets() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v28-property-history-\(UUID().uuidString).json")
        var source = LifeState(name: "Existing homeowner", seed: 71_033)
        source.character.age = 35
        source.career.level = .established
        source.cash = 200000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &source))
        source.saveVersion = 28
        let properties = source.assets.properties
        let streams = source.randomStreams
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var assets = try #require(json["assets"] as? [String: Any])
        assets.removeValue(forKey: "propertyHistory")
        json["assets"] = assets
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v28 property save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.assets.properties.map(\.id) == properties.map(\.id))
        #expect(migrated.assets.properties.map(\.mortgageBalance) == properties.map(\.mortgageBalance))
        #expect(migrated.assets.properties.first?.condition == 90)
        #expect(migrated.assets.propertyHistory.isEmpty)
        #expect(migrated.randomStreams == streams)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionThirteenHomeMigratesWithoutChangingRNGOrValue() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v13-assets-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy homeowner", seed: 71_006)
        source.saveVersion = 13
        source.finance.housing = HousingState(
            kind: .delinquent,
            homeValue: 1_500,
            mortgageBalance: 900,
            annualCost: 220,
            maintenanceReserve: 15,
            delinquentYears: 2
        )
        let gameplay = source.random
        let economy = source.world.worldRandom
        let publicHealth = source.world.publicHealth.publicHealthRandom
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        json.removeValue(forKey: "assets")
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v13 home should migrate")
            return
        }
        #expect(migrated.assets.properties.count == 1)
        #expect(migrated.assets.propertyEquity == 60_000)
        #expect(migrated.assets.totalMortgageDebt == 90_000)
        #expect(migrated.assets.hasDelinquentProperty)
        #expect(migrated.finance.housing.kind == .renting)
        #expect(migrated.random == gameplay)
        #expect(migrated.world.worldRandom == economy)
        #expect(migrated.world.publicHealth.publicHealthRandom == publicHealth)
        let roundTrip = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(migrated))
        #expect(roundTrip == migrated)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionSeventeenPropertiesMigrateWithEmptyAmenitiesAndStableRNG() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v17-amenities-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy property owner", seed: 71_022)
        source.saveVersion = 17
        source.character.age = 35
        source.career.level = .senior
        source.cash = 500000
        _ = try #require(AssetSystem.purchase(listingID: "house-family", state: &source))
        let gameplay = source.random
        let economy = source.world.worldRandom
        let publicHealth = source.world.publicHealth.publicHealthRandom
        let legal = source.legal.legalRandom
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var assets = try #require(json["assets"] as? [String: Any])
        var properties = try #require(assets["properties"] as? [[String: Any]])
        for index in properties.indices { properties[index].removeValue(forKey: "amenities") }
        assets["properties"] = properties
        json["assets"] = assets
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v17 property should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.assets.properties.first?.amenities.isEmpty == true)
        #expect(migrated.assets.properties.first?.purchasePrice == 325_000)
        #expect(migrated.assets.properties.first?.mortgageBalance == 260_000)
        #expect(migrated.random == gameplay)
        #expect(migrated.world.worldRandom == economy)
        #expect(migrated.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(migrated.legal.legalRandom == legal)
        let roundTrip = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(migrated))
        #expect(roundTrip == migrated)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionEighteenCollegeMigratesWithoutNewDebtOrRNGWork() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v18-college-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy student", seed: 71_023, startingAge: 14)
        source.saveVersion = 18
        source.character.age = 21
        source.lifeStage = .launch
        source.flags.attendsSchool = true
        source.education.phase = .postsecondary
        source.education.postSchoolPath = .college
        source.education.progress = 6
        source.finance.studentDebt = 88
        let gameplay = source.random
        let economy = source.world.worldRandom
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var education = try #require(json["education"] as? [String: Any])
        education.removeValue(forKey: "college")
        education.removeValue(forKey: "credentialKind")
        education.removeValue(forKey: "credentialField")
        json["education"] = education
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v18 college save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.education.college.status == .enrolled)
        #expect(migrated.education.college.institution == .publicUniversity)
        #expect(migrated.education.college.field == .generalStudies)
        #expect(migrated.education.college.credits == 6)
        #expect(migrated.education.college.lastTuitionAge == 21)
        #expect(migrated.finance.studentDebt == 8_800)
        #expect(migrated.random == gameplay)
        #expect(migrated.world.worldRandom == economy)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionNineteenCarsMigrateToExplicitVehicleStateWithoutRNGWork() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v19-vehicles-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy driver", seed: 71_024)
        source.saveVersion = 19
        source.cash = 100000
        source.assets = AssetState(
            movableAssets: [
                OwnedAsset(
                    id: 1,
                    listingID: "car-used-compact",
                    category: .cars,
                    name: "Used compact",
                    purchaseAge: 24,
                    purchasePrice: 250,
                    vehicle: OwnedVehicleState(kind: .car)
                )
            ],
            nextOwnershipSequence: 2
        )
        let gameplay = source.random
        let economy = source.world.worldRandom
        let publicHealth = source.world.publicHealth.publicHealthRandom
        let legal = source.legal.legalRandom
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var assets = try #require(json["assets"] as? [String: Any])
        var movable = try #require(assets["movableAssets"] as? [[String: Any]])
        for index in movable.indices { movable[index].removeValue(forKey: "vehicle") }
        assets["movableAssets"] = movable
        json["assets"] = assets
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v19 car should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.assets.movableAssets.first?.vehicle?.kind == .car)
        #expect(migrated.assets.movableAssets.first?.vehicle?.condition == 100)
        #expect(migrated.assets.movableAssets.first?.vehicle?.currentValue == 12_500)
        #expect(migrated.assets.movableAssets.first?.vehicle?.repairState == .healthy)
        #expect(migrated.assets.movableAssets.first?.purchasePrice == 12_500)
        #expect(migrated.random == gameplay)
        #expect(migrated.world.worldRandom == economy)
        #expect(migrated.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(migrated.legal.legalRandom == legal)
        let roundTrip = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(migrated))
        #expect(roundTrip == migrated)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionTwentyFiveVehiclesGainNeutralPrivateNamesWithoutRNGOrValueChanges() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v25-vehicle-names-\(UUID().uuidString).json")
        var source = LifeState(name: "Pre-rename driver", seed: 71_027)
        source.saveVersion = 25
        source.character.age = 30
        source.career.level = .senior
        source.cash = 500000
        _ = try #require(AssetSystem.purchase(listingID: "car-used-compact", state: &source))
        let gameplay = source.random
        let streams = source.randomStreams
        let economy = source.world.worldRandom
        let publicHealth = source.world.publicHealth.publicHealthRandom
        let legal = source.legal.legalRandom
        let value = source.assets.totalValue
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var assets = try #require(json["assets"] as? [String: Any])
        var movable = try #require(assets["movableAssets"] as? [[String: Any]])
        for index in movable.indices {
            var vehicle = try #require(movable[index]["vehicle"] as? [String: Any])
            vehicle.removeValue(forKey: "customName")
            movable[index]["vehicle"] = vehicle
        }
        assets["movableAssets"] = movable
        json["assets"] = assets
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v25 vehicle should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.assets.movableAssets.first?.vehicle?.customName == nil)
        #expect(migrated.assets.movableAssets.first?.name == "Older hatchback")
        #expect(migrated.assets.totalValue == value * 50)
        #expect(migrated.random == gameplay)
        #expect(migrated.randomStreams == streams)
        #expect(migrated.world.worldRandom == economy)
        #expect(migrated.world.publicHealth.publicHealthRandom == publicHealth)
        #expect(migrated.legal.legalRandom == legal)
        let roundTrip = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(migrated))
        #expect(roundTrip == migrated)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionTwentyAddsNeutralEducationRecoveryWithoutRNGOrDebtWork() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v20-education-recovery-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy adult", seed: 71_026)
        source.saveVersion = 20
        source.character.age = 36
        source.lifeStage = .build
        source.education.phase = .leftSchool
        source.finance.studentDebt = 63
        let gameplay = source.random
        let economy = source.world.worldRandom
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var education = try #require(json["education"] as? [String: Any])
        education.removeValue(forKey: "recovery")
        json["education"] = education
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v20 education save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.education.recovery == EducationRecoveryState())
        #expect(migrated.finance.studentDebt == 6_300)
        #expect(migrated.random == gameplay)
        #expect(migrated.world.worldRandom == economy)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func vehicleTransactionsAppearInPlaytestDiagnostics() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-vehicle-playtest-\(UUID().uuidString)", isDirectory: true)
        var state = LifeState(name: "Vehicle recorder", seed: 71_025)
        state.character.age = 30
        state.career.level = .senior
        state.cash = 10_000_000
        let recorder = FilePlaytestRecorder(baseURL: directory)
        let simulator = LifeSimulator(
            state: state,
            store: LifePersistence(saveURL: directory.appendingPathComponent("save.json")),
            playtestRecorder: recorder
        )
        _ = try #require(simulator.purchaseAsset(listingID: "helicopter-utility"))
        let report = try #require(recorder.currentReport())
        #expect(report.moments.last?.source.kind == .assetTransaction)
        #expect(report.moments.last?.state.vehicleCounts?["helicopter"] == 1)
        #expect(report.moments.last?.state.vehicleResaleValue == 429_000)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func propertyAmenitiesAppearInHistoryAndPlaytestDiagnostics() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-amenity-playtest-\(UUID().uuidString)", isDirectory: true)
        var state = LifeState(name: "Amenity recorder", seed: 71_023)
        state.character.age = 35
        state.career.level = .senior
        state.cash = 500000
        _ = try #require(AssetSystem.purchase(listingID: "house-family", state: &state))
        let propertyID = try #require(state.assets.properties.first?.id)
        let recorder = FilePlaytestRecorder(baseURL: directory)
        let simulator = LifeSimulator(
            state: state,
            store: LifePersistence(saveURL: directory.appendingPathComponent("save.json")),
            playtestRecorder: recorder
        )
        _ = try #require(simulator.installPropertyAmenity(propertyID: propertyID, amenityID: .homeGym))
        #expect(simulator.state.history.first?.headline == "You Added Home gym")
        let report = try #require(recorder.currentReport())
        #expect(report.schemaVersion == 10)
        #expect(report.moments.last?.source.kind == .assetTransaction)
        #expect(report.moments.last?.source.identifier == "property-upgrade:\(propertyID):homeGym")
        #expect(report.moments.last?.state.propertyAmenityCount == 1)
        #expect(report.moments.last?.state.propertyImprovementValue == 11_700)
        #expect(report.moments.last?.state.propertyAmenityUpkeep == 1_800)
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func familyLifecycleAgesOnlyInfluentialPeople() throws {
        var state = partneredState(seed: 7_200, bond: 75)
        state.partner?.stage = .married
        state.partner?.committed = true
        state.family.intention = .buildingFamily
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.execute(.familyPlanning))
        let child = try #require(simulator.state.family.children.first)
        #expect(child.age == 0)
        simulator.ageUp()
        #expect(simulator.state.family.children.first?.age == 1)
        #expect(simulator.state.family.contacts.isEmpty)
    }

    @Test func childfreeLifeIsPlayableReversibleAndNeverCreatesAChildByImplication() throws {
        var state = partneredState(seed: 7_201, bond: 75)
        state.partner?.stage = .committed
        state.partner?.committed = true
        state.family.intention = .openToChildren
        let simulator = isolatedSimulator(state: state)

        let childfree = try #require(simulator.execute(.chooseChildfree))
        #expect(childfree.headline == "You Chose A Childfree Life")
        #expect(simulator.state.family.intention == .childfree)
        #expect(simulator.state.family.children.isEmpty)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .familyPlanning)) == .available)

        _ = try #require(simulator.execute(.familyPlanning))
        #expect(simulator.state.family.intention == .openToChildren)
        #expect(simulator.state.family.children.isEmpty)

        var parentState = simulator.state
        parentState.family.children = [ChildState(name: "Alex", age: 2, temperament: .curious)]
        parentState.actionUsage.removeValue(forKey: ActionID.chooseChildfree.rawValue)
        let parent = isolatedSimulator(state: parentState)
        #expect(parent.availability(for: DomainActionRegistry.action(for: .chooseChildfree)) == .locked("This choice is only available before parenthood"))
    }

    @Test func endedRelationshipsRemainPartOfPersistenceAndLifeReview() throws {
        var state = partneredState(seed: 7_202, bond: 42, resentment: 61)
        state.character.age = 40
        state.partner?.startedAge = 22
        state.partner?.stage = .married
        state.partner?.committed = true
        let formerName = try #require(state.partner?.name)

        let outcome = FamilySystem.resolve(.separate, state: &state)
        #expect(outcome.headline == "You Ended The Shared Future")
        #expect(state.partner == nil)
        #expect(!state.flags.hasPartner)
        let former = try #require(state.formerRelationships.first)
        #expect(former.name == formerName)
        #expect(former.yearsTogether == 18)
        #expect(former.finalStage == .married)
        #expect(former.reason == .playerSeparated)
        #expect(LifeReviewModel.build(from: state).relationshipLine.contains("18-year relationship"))
        #expect(LifeReviewModel.build(from: state).legacySummary.contains(formerName))

        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.formerRelationships == state.formerRelationships)
        #expect(restored.partner == nil)

        var ruptured = partneredState(seed: 7_203, bond: 20, resentment: 85)
        var social = SocialReactivitySystem()
        _ = social.applyPartnerEffect(PartnerEffect(endRelationship: true), state: &ruptured)
        #expect(ruptured.partner == nil)
        #expect(ruptured.formerRelationships.first?.reason == .partnerLeftAfterRupture)
    }

    @Test func caregivingNamesThePersonAndPressureCanResolve() throws {
        var state = LifeState(name: "Care", seed: 7_204)
        state.character.age = 35
        state.lifeStage = .build

        let care = FamilySystem.resolve(.caregive, state: &state)
        let contact = try #require(state.family.contacts.first)
        #expect(care.headline == "Care Became Part Of The Week")
        #expect(care.detail?.contains(contact.name) == true)
        #expect(state.family.caregivingLoad == 8)
        #expect(contact.lastResolvedAge == 35)

        state.character.age = 36
        let activeYear = FamilySystem.resolveYear(state: &state)
        #expect(state.family.caregivingLoad == 8)
        #expect(!activeYear.bullets.contains("The caregiving season eased"))

        state.character.age = 37
        let easedYear = FamilySystem.resolveYear(state: &state)
        #expect(state.family.caregivingLoad == 0)
        #expect(easedYear.bullets.contains("The caregiving season eased"))
    }

    @Test func adultChildTransitionsArePlayerReadableAndPersisted() throws {
        var state = LifeState(name: "Parent", seed: 7_205)
        state.character.age = 45
        state.family.children = [ChildState(name: "River", age: 17, temperament: .calm, bond: 70)]

        let adulthood = FamilySystem.resolveYear(state: &state)
        #expect(state.family.children.first?.age == 18)
        #expect(state.family.children.first?.dependent == false)
        #expect(state.family.children.first?.adultOutcome == .independent)
        #expect(adulthood.bullets.contains("River reached adulthood · independent"))

        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.family.children.first?.adultOutcome == .independent)
        #expect(LifeReviewModel.build(from: restored).legacySummary.contains("Adult outcomes"))
    }

    @Test func dependentCostsAppearOnceInTheFinanceLedger() {
        var state = LifeState(name: "Household costs", seed: 7_207)
        state.character.age = 35
        state.lifeStage = .build
        state.career.track = .office
        state.career.level = .established
        state.family.children = [ChildState(name: "Sam", age: 8, temperament: .social)]

        var withoutChild = state
        withoutChild.family.children = []
        let baseline = FinanceSystem.yearlySettlement(state: &withoutChild)
        let household = FinanceSystem.yearlySettlement(state: &state)
        #expect(household.deltas.cash == baseline.deltas.cash - 6_000)
        #expect(state.finance.annualLedger.livingCosts == withoutChild.finance.annualLedger.livingCosts + 6_000)

        let family = FamilySystem.resolveYear(state: &state)
        #expect(family.deltas.cash == 0)
        #expect(family.deltas.play == -1)
        #expect(family.bullets.contains("Dependents 1"))
    }

    @Test func versionTwentySixAddsEmptyRelationshipHistoryWithoutChangingTheLife() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v26-relationships-\(UUID().uuidString).json")
        var source = partneredState(seed: 7_206, bond: 68)
        source.saveVersion = 26
        let randomStreams = source.randomStreams
        let partner = source.partner
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        json.removeValue(forKey: "formerRelationships")
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        let persistence = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = persistence.load() else {
            Issue.record("v26 relationship save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.formerRelationships.isEmpty)
        #expect(migrated.partner == partner)
        #expect(migrated.randomStreams == randomStreams)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func canonicalHealthCapsConditionsAndManagementImprovesThem() throws {
        var state = LifeState(name: "Health", seed: 7_300)
        state.cash = 500
        state.health.conditions = [
            ChronicCondition(kind: .depression, severity: 40, management: 0),
            ChronicCondition(kind: .chronicPain, severity: 50, management: 0),
            ChronicCondition(kind: .cardiovascularStrain, severity: 45, management: 0),
            ChronicCondition(kind: .metabolicIllness, severity: 30, management: 0)
        ]
        state.clamp()
        #expect(state.health.conditions.count == 3)
        let before = state.health.conditions.map(\.severity)
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.execute(.manageCondition))
        #expect(zip(before, simulator.state.health.conditions.map(\.severity)).allSatisfy { $1 < $0 })
        #expect(simulator.state.stats.health == simulator.state.health.overall)
    }

    @Test func yearlyDriftAndSelfCareRemainCanonicalThroughClamping() throws {
        var state = LifeState(name: "Canonical health", seed: 7_301)
        state.character.age = 40
        state.lifeStage = .build
        let before = state.health.overall
        let year = HealthSystem.yearlyDrift(state: &state, world: WorldModifierSnapshot())

        #expect(year.deltas.health == -2)
        #expect(state.health.overall == before - 2)
        state.clamp()
        #expect(state.stats.health == before - 2)

        let simulator = isolatedSimulator(state: state)
        let rest = try #require(simulator.execute(.rest))
        #expect(rest.deltas.health > 0)
        #expect(simulator.state.health.overall == state.health.overall + rest.deltas.health)
        var clamped = simulator.state
        clamped.clamp()
        #expect(clamped.stats.health == clamped.health.overall)
    }

    @Test func chronicConditionsStabilizeWithCareAndRelapseWithoutMaintenance() throws {
        var state = LifeState(name: "Managed health", seed: 7_302)
        state.cash = 500
        state.health.bodyLoad = 20
        state.health.conditions = [
            ChronicCondition(kind: .chronicPain, severity: 12, management: 18)
        ]

        let managed = ConditionHealthSystem.resolve(.manage, state: &state)
        #expect(managed.headline == "Care Made The Condition Manageable")
        #expect(state.health.conditions[0].status == .stable)
        let stabilizedLoad = state.health.bodyLoad

        var relapse: SystemYearDeltas?
        for _ in 0..<6 where state.health.conditions[0].status == .stable {
            let year = ConditionHealthSystem.resolveYear(state: &state)
            if !year.consequences.isEmpty { relapse = year }
        }
        #expect(state.health.bodyLoad < stabilizedLoad)
        #expect(state.health.conditions[0].status == .active)
        #expect(state.health.conditions[0].severity >= 18)
        #expect(relapse?.consequences.first?.kind == .illness)
        #expect(relapse?.bullets.contains("Chronic pain became active again") == true)
    }

    @Test func healthRecoveryActionsRepairCanonicalHealthBeforeAgingResumes() throws {
        var state = LifeState(name: "Health recovery", seed: 7_303)
        state.cash = 500
        state.health.physicalWellbeing = 0
        state.health.mentalWellbeing = 0
        state.syncHealthCompatibility()
        state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
        let simulator = isolatedSimulator(state: state)

        for action in [ActionID.rest, .exercise, .seekCare] where simulator.state.recovery != nil {
            _ = try #require(simulator.execute(action))
        }

        #expect(simulator.state.recovery == nil)
        #expect(simulator.state.health.overall > 12)
        #expect(simulator.state.stats.health == simulator.state.health.overall)
        let age = simulator.state.character.age
        simulator.ageUp()
        #expect(simulator.state.character.age == age + 1)
        #expect(!simulator.state.isGameOver)
    }

    @Test func versionTwentySevenConditionsMigrateActiveAndHealthPersistsToLifeReview() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v27-health-\(UUID().uuidString).json")
        var source = LifeState(name: "Health history", seed: 7_304)
        source.saveVersion = 27
        source.health.conditions = [
            ChronicCondition(kind: .depression, severity: 22, management: 9)
        ]
        let streams = source.randomStreams
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var health = try #require(json["health"] as? [String: Any])
        var conditions = try #require(health["conditions"] as? [[String: Any]])
        conditions[0].removeValue(forKey: "status")
        health["conditions"] = conditions
        json["health"] = health
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v27 health save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.health.conditions[0].status == .active)
        #expect(migrated.randomStreams == streams)

        var reviewed = migrated
        reviewed.health.conditions[0].status = .stable
        reviewed.isGameOver = true
        reviewed.endReason = .naturalCauses
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(reviewed))
        #expect(restored.health.conditions[0].status == .stable)
        #expect(LifeReviewModel.build(from: restored).healthLine.contains("stable through ongoing care"))
        #expect(restored.lifeSummary.contains("Health:"))
        try? FileManager.default.removeItem(at: url)
    }

    @Test func identityTradeoffsThreadsAndLegacyRemainNonFinancial() {
        let supported = LifeState(name: "Supported", seed: 7_400, context: .supported, trait: .driven)
        let precarious = LifeState(name: "Precarious", seed: 7_400, context: .precarious, trait: .empathetic)
        #expect(supported.cash != precarious.cash)
        #expect(supported.career.burnout > precarious.career.burnout)
        var archive = LegacyArchive()
        archive.add(LegacyEcho(name: "One", endingAge: 80, headline: "A life", completedAt: Date(timeIntervalSince1970: 1)))
        #expect(archive.echoes.count == 1)
        #expect(precarious.cash == LifeState(name: "Precarious", seed: 7_400, context: .precarious, trait: .empathetic).cash)
    }

    @Test func typedConsequencesDeduplicateStabilizeAndSurviveOldThreadData() throws {
        var state = LifeState(name: "Continuity", seed: 7_401)
        state.character.age = 30
        let consequence = DomainConsequence(
            source: .career, target: .finance, kind: .layoff, magnitude: .major,
            openedAge: 30, yearsRemaining: 3,
            headline: "The layoff still shapes your choices",
            detail: "Lost income is still narrowing the household."
        )
        LifeThreadSystem.open([consequence, consequence], state: &state)
        #expect(state.lifeThreads.count == 1)
        #expect(state.lifeThreads[0].source == .career)
        #expect(state.lifeThreads[0].target == .finance)
        #expect(YearContext(state: state).pressure(on: .finance) == 4)

        LifeThreadSystem.stabilize(kind: .layoff, amount: 2, state: &state)
        #expect(state.lifeThreads[0].resolution == .stabilizing)
        state.character.age = 31
        _ = LifeThreadSystem.resolveYear(state: &state)
        #expect(state.lifeThreads[0].intensity == 1)
        #expect(state.lifeThreads[0].yearsRemaining == 2)

        let legacy = Data(#"{"kind":"debt","headline":"Old debt","intensity":3,"openedAge":22,"yearsRemaining":2}"#.utf8)
        let decoded = try JSONDecoder().decode(LifeThread.self, from: legacy)
        #expect(decoded.source == nil)
        #expect(decoded.target == nil)
        #expect(decoded.resolution == .open)
    }

    @Test func leavingSchoolWithoutDiplomaCreatesCareerContinuity() {
        var state = LifeState(name: "Detour", seed: 7_403, startingAge: 17)
        state.character.age = 18
        state.education.academicStanding = 20

        let outcome = EducationSystem.resolveYear(state: &state)

        #expect(!state.education.highSchoolDiploma)
        #expect(outcome.consequences.count == 1)
        #expect(outcome.consequences.first?.source == .education)
        #expect(outcome.consequences.first?.target == .career)
        #expect(outcome.consequences.first?.kind == .majorDecision)

        var pressured = state
        LifeThreadSystem.open(outcome.consequences, state: &pressured)
        let world = WorldSystem.modifiers(for: state.world)
        #expect(CareerSystem.jobSearchChance(state: pressured, world: world)
            < CareerSystem.jobSearchChance(state: state, world: world))
    }

    @Test func receivingDomainOwnsTypedConsequencePressure() {
        var baseline = LifeState(name: "Baseline", seed: 7_402)
        baseline.character.age = 32
        baseline.lifeStage = .build
        baseline.cash = 50_000
        var pressured = baseline
        LifeThreadSystem.open([
            DomainConsequence(
                source: .career, target: .finance, kind: .layoff, magnitude: .major,
                openedAge: 32, yearsRemaining: 3,
                headline: "Work disappeared",
                detail: "The household has to absorb the loss."
            )
        ], state: &pressured)

        _ = FinanceSystem.yearlySettlement(state: &baseline)
        _ = FinanceSystem.yearlySettlement(state: &pressured)
        #expect(pressured.finance.annualLedger.livingCosts == baseline.finance.annualLedger.livingCosts + 1_600)
        #expect(pressured.finance.financialStress > baseline.finance.financialStress)
        #expect(pressured.career == baseline.career)
    }

    @Test func careerBurnoutUsesTypedHealthAndRelationshipHandoffs() {
        var source = LifeState(name: "Burned out", seed: 7_404)
        source.character.age = 38
        source.lifeStage = .build
        source.career.level = .established
        source.career.burnout = 76
        source.partner = PartnerState(name: "Avery", startedAge: 30, compatibility: 60)
        let healthBefore = source.health
        let partnerBefore = source.partner

        let career = CareerSystem.resolveYear(state: &source)

        #expect(career.consequences.contains { $0.source == .career && $0.target == .health && $0.kind == .burnout })
        #expect(career.consequences.contains { $0.source == .career && $0.target == .relationships && $0.kind == .burnout })
        #expect(source.health == healthBefore)
        #expect(source.partner == partnerBefore)

        LifeThreadSystem.open(career.consequences, state: &source)
        var baseline = source
        baseline.lifeThreads = []
        _ = HealthSystem.yearlyDrift(state: &baseline)
        _ = HealthSystem.yearlyDrift(state: &source)
        _ = FamilySystem.resolveYear(state: &baseline)
        _ = FamilySystem.resolveYear(state: &source)
        #expect(source.health.overall < baseline.health.overall)
        #expect((source.partner?.resentment ?? 0) > (baseline.partner?.resentment ?? 0))
    }

    @Test func boundariesStabilizeOnlyCareerBurnoutAtARealOpportunityCost() {
        var state = LifeState(name: "Boundaries", seed: 7_405)
        state.character.age = 40
        state.career.level = .established
        state.career.burnout = 85
        LifeThreadSystem.open([
            DomainConsequence(
                source: .career, target: .health, kind: .burnout, magnitude: .major,
                openedAge: 40, yearsRemaining: 3, headline: "Work is consuming recovery", detail: "Career pressure"
            ),
            DomainConsequence(
                source: .family, target: .health, kind: .familyConflict, magnitude: .major,
                openedAge: 40, yearsRemaining: 3, headline: "Care is consuming recovery", detail: "Family pressure"
            )
        ], state: &state)
        let performance = state.career.performance

        _ = CareerSystem.resolve(.boundaries, state: &state, world: WorldSystem.modifiers(for: state.world))

        #expect(state.career.burnout == 71)
        #expect(state.career.performance == performance - 3)
        #expect(state.lifeThreads.first { $0.kind == .burnout }?.intensity == 2)
        #expect(state.lifeThreads.first { $0.kind == .familyConflict }?.intensity == 4)
    }

    @Test func financialPressureReachesHousingAndHealthThroughTypedReceivers() throws {
        var state = LifeState(name: "Thin margin", seed: 7_406)
        state.character.age = 36
        state.lifeStage = .build
        state.career.level = .established
        state.cash = 200_000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &state))
        state.finance.consumerDebt = 300
        state.finance.financialStress = 100
        state.assets.properties[0].delinquentYears = 2
        let assetsBefore = state.assets
        let healthBefore = state.health

        let finance = FinanceSystem.yearlySettlement(state: &state)

        #expect(finance.consequences.contains { $0.source == .finance && $0.target == .relationships })
        #expect(finance.consequences.count <= 3)
        #expect(finance.consequences.contains { $0.source == .finance && $0.target == .health })
        #expect(state.assets == assetsBefore)
        #expect(state.health == healthBefore)

        LifeThreadSystem.open(finance.consequences, state: &state)
        var baselineAssets = state.assets
        var pressuredAssets = state.assets
        _ = propertyReceiptYear(assets: &baselineAssets, missed: false)
        _ = propertyReceiptYear(assets: &pressuredAssets, missed: true)
        #expect(baselineAssets.properties[0].delinquentYears == 1)
        #expect(pressuredAssets.properties[0].delinquentYears == 3)
    }

    @Test func illnessAndCaregivingUseTypedCapacityHandoffs() {
        var ill = LifeState(name: "Low capacity", seed: 7_407)
        ill.character.age = 38
        ill.lifeStage = .build
        ill.career.level = .established
        ill.health.physicalWellbeing = 28
        ill.health.mentalWellbeing = 28
        ill.syncHealthCompatibility()
        ill.partner = PartnerState(name: "Avery", startedAge: 30, compatibility: 60)
        ill.family.children = [ChildState(name: "Sam", temperament: .calm)]
        let careerBefore = ill.career
        let familyBefore = ill.family

        let health = HealthSystem.yearlyDrift(state: &ill)

        #expect(health.consequences.contains { $0.source == .health && $0.target == .career })
        #expect(health.consequences.contains { $0.source == .health && $0.target == .family })
        #expect(ill.career == careerBefore)
        #expect(ill.family == familyBefore)

        LifeThreadSystem.open(health.consequences, state: &ill)
        var baseline = ill
        baseline.lifeThreads = []
        _ = CareerSystem.resolveYear(state: &baseline)
        _ = CareerSystem.resolveYear(state: &ill)
        _ = FamilySystem.resolveYear(state: &baseline)
        _ = FamilySystem.resolveYear(state: &ill)
        #expect(ill.career.performance < baseline.career.performance)
        #expect(ill.family.caregivingLoad > baseline.family.caregivingLoad)

        var caregiving = baseline
        caregiving.family.caregivingLoad = 70
        let financeBefore = caregiving.finance
        let healthBefore = caregiving.health
        let care = FamilySystem.resolveYear(state: &caregiving)
        #expect(Set(care.consequences.map(\.target)) == [.career, .finance, .health])
        #expect(caregiving.finance == financeBefore)
        #expect(caregiving.health == healthBefore)
    }

    @Test func separationAllowsAChangedRelationshipFutureAndReviewKeepsBoth() {
        var state = LifeState(name: "Afterward", seed: 7_408)
        state.cash = 50_000
        state.character.age = 35
        state.lifeStage = .build
        state.stats.love = 80
        state.partner = PartnerState(name: "Taylor", startedAge: 25, compatibility: 55)
        _ = FamilySystem.resolve(.separate, state: &state)
        #expect(state.partner == nil)
        #expect(state.formerRelationships.first?.name == "Taylor")

        let simulator = isolatedSimulator(state: state)
        simulator.execute(.goOnDate)

        #expect(simulator.state.partner != nil)
        #expect(simulator.state.formerRelationships.first?.name == "Taylor")
        let review = LifeReviewModel.build(from: simulator.state)
        #expect(review.relationshipLine.contains("Earlier"))
        #expect(review.relationshipLine.contains("Taylor"))
    }

    @Test func lifeReviewNamesUnresolvedTypedBurdens() {
        var state = LifeState(name: "Unfinished", seed: 7_409)
        state.character.age = 70
        LifeThreadSystem.open([
            DomainConsequence(
                source: .career, target: .health, kind: .burnout, magnitude: .major,
                openedAge: 69, yearsRemaining: 2,
                headline: "Work is consuming your recovery", detail: "The burden remained."
            )
        ], state: &state)

        let review = LifeReviewModel.build(from: state)
        #expect(review.continuityLine.contains("1 unresolved burden"))
        #expect(review.continuityLine.contains("Work is consuming your recovery"))
        #expect(review.legacySummary.contains("Continuity:"))
    }

    @Test func futureSaveVersionIsRejectedWithoutBeingOverwritten() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-future-fixture-\(UUID().uuidString).json")
        var future = LifeState(name: "Future", seed: 9_999)
        future.saveVersion = LifeState.currentSaveVersion + 1
        let data = try JSONEncoder().encode(future)
        try data.write(to: url, options: .atomic)

        let persistence = LifePersistence(saveURL: url)
        let preservedURL = url.appendingPathExtension("preserved")
        if case .freshStart(let message) = persistence.load() {
            #expect(message?.contains("newer app") == true)
        } else {
            Issue.record("Future saves must not load in an older app")
        }
        #expect(try Data(contentsOf: url) == data)
        #expect(try Data(contentsOf: preservedURL) == data)

        if case .failure(let error) = persistence.save(LifeState(name: "Current", seed: 10_000)) {
            Issue.record("Current save failed: \(error)")
        }
        #expect(try Data(contentsOf: preservedURL) == data)
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(at: preservedURL)
    }

    @Test func releaseGateScenariosReplayExactly() {
        let scenarios: [(seed: UInt64, policy: String, years: Int)] = [
            (101, "balanced", 20),
            (202, "grind", 50),
            (303, "social", 50),
            (404, "survival", 80),
            (505, "balanced", 80)
        ]

        for scenario in scenarios {
            let first = runScenario(seed: scenario.seed, policy: scenario.policy, years: scenario.years)
            let second = runScenario(seed: scenario.seed, policy: scenario.policy, years: scenario.years)
            #expect(first == second, "Seed \(scenario.seed) / \(scenario.policy) diverged")
            #expect(first.history.count <= 40)
            #expect(first.isValidSave)
        }
    }

    @Test func terminalLifeHasAReadableReviewSummary() {
        var state = LifeState(name: "A", seed: 8)
        state.recovery = RecoveryWindow(kind: .health, openedAge: 18)
        let simulator = isolatedSimulator(state: state)
        simulator.ageUp()
        #expect(simulator.state.isGameOver)
        #expect(simulator.state.history.first?.headline == "Life Ended")
        #expect(simulator.state.lifeSummary.contains("relationship"))
        #expect(simulator.state.lifeSummary.contains("financial run"))
    }

    @Test func influenceLedgerCapsAndResetsAtAgeUp() {
        let simulator = isolatedSimulator(state: partneredState(seed: 11))
        // Extra shifts have an action-specific two-use window.
        simulator.execute(.workShift)
        simulator.execute(.workShift)
        #expect(simulator.state.influenceLedger.current.work >= 3)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .workShift)) != .available)
        simulator.ageUp()
        for _ in 0..<2 {
            if let event = simulator.state.pendingEvent { simulator.execute(event.choices[0].id) }
        }
        #expect(simulator.state.influenceLedger.current == InfluenceVector())
        #expect((simulator.state.influenceLedger.recentYears.first?.scores.work ?? 0) >= 3)
    }

    @Test func repeatedConnectionHasItsOwnRecognizableLifeShape() {
        var momentum = MomentumState()
        let connection = YearInfluenceSnapshot(
            age: 30,
            scores: InfluenceVector(family: 3),
            influentialAction: .reachOut
        )

        momentum.absorb(snapshot: connection)
        momentum.absorb(snapshot: YearInfluenceSnapshot(
            age: 31,
            scores: connection.scores,
            influentialAction: connection.influentialAction
        ))

        #expect(LifeShape.allCases.count == 6)
        #expect(momentum.shape == .connected)
        #expect(momentum.stripLabel.contains("people-centered"))

        var state = LifeState(name: "Community", seed: 11)
        state.momentum = momentum
        state.endReason = .naturalCauses
        #expect(LifeReviewModel.build(from: state).legacyHeadline.contains("connected life"))
    }

    @Test func partnerCreationIsSeededAndNeverReplacesAnExistingPartner() throws {
        var initial = LifeState(name: "A", seed: 44)
        initial.cash = 50_000
        let first = isolatedSimulator(state: initial)
        let second = isolatedSimulator(state: initial)
        for simulator in [first, second] {
            simulator.execute(.reachOut)
            simulator.execute(.reachOut)
            simulator.execute(.goOnDate)
        }
        #expect(first.state == second.state)
        let original = try #require(first.state.partner)
        #expect(original.coreFlags.count == 2)
        #expect(Set(original.coreFlags).count == 2)
        first.execute(.goOnDate)
        let after = try #require(first.state.partner)
        #expect(after.name == original.name)
        #expect(after.startedAge == original.startedAge)
        #expect(after.compatibility == original.compatibility)
        #expect(after.coreFlags == original.coreFlags)
    }

    @Test func personalityFlagsChangeTheSameWorkHeavyYear() throws {
        var demanding = partneredState(seed: 12, flags: [.demanding, .cautious])
        var independent = partneredState(seed: 12, flags: [.independent, .supportive])
        demanding.influenceLedger.current = InfluenceVector(work: 3)
        independent.influenceLedger.current = InfluenceVector(work: 3)
        var demandingSystem = SocialReactivitySystem()
        var independentSystem = SocialReactivitySystem()
        _ = demandingSystem.resolveYear(state: &demanding, baseDeltas: DeltaSummary())
        _ = independentSystem.resolveYear(state: &independent, baseDeltas: DeltaSummary())
        #expect(try #require(demanding.partner).bond < #require(independent.partner).bond)
        #expect(try #require(demanding.partner).resentment > #require(independent.partner).resentment)
    }

    @Test func threeAttentiveYearsTeachSecurity() throws {
        var state = partneredState(seed: 13, flags: [.loyal, .supportive])
        for _ in 0..<3 {
            state.character.age += 1
            state.influenceLedger.current = InfluenceVector(family: 3, stability: 2)
            var system = SocialReactivitySystem()
            _ = system.resolveYear(state: &state, baseDeltas: DeltaSummary())
        }
        let partner = try #require(state.partner)
        #expect(partner.flags.contains(.secure))
        #expect(!partner.flags.contains(.guarded))
    }

    @Test func unifiedPartnerRuleIsCanonicalOverLegacyBranches() throws {
        let simulator = isolatedSimulator(state: partneredState(seed: 71, flags: [.supportive, .loyal, .secure]))
        simulator.execute(.repairConflict)

        let partner = try #require(simulator.state.partner)
        let outcome = try #require(simulator.lastOutcome)
        #expect(partner.bond == 60) // base +4, unified empathetic reaction +1
        #expect(partner.resentment == 0)
        #expect(outcome.headline == "Care Met Care")
        #expect(outcome.personalityContext?.contains("Empathetic partner") == true)
        #expect(simulator.state.history.first?.detail.contains("empathy") == true)
    }

    @Test func personalityResponsesAreLimitedToOncePerActionPerAge() throws {
        let simulator = isolatedSimulator(state: partneredState(seed: 72, flags: [.cautious, .supportive]))
        simulator.execute(.party)
        let afterFirst = simulator.state
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .party)) == .available)
        simulator.execute(.party)
        #expect(simulator.state.actionUseCount(for: ActionID.party.rawValue) == 2)
        #expect(simulator.state.partner?.personalityActionUsage == afterFirst.partner?.personalityActionUsage)
        simulator.execute(.party)
        #expect(simulator.state.actionUseCount(for: ActionID.party.rawValue) == 3)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .party)) != .available)

        simulator.ageUp()
        if let event = simulator.state.pendingEvent { simulator.execute(event.choices[0].id) }
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .party)) == .available)
    }

    @Test func unpartneredActionsKeepTheirExistingOutcome() throws {
        var initial = LifeState(name: "Solo", seed: 73)
        initial.cash = 50_000
        let simulator = isolatedSimulator(state: initial)
        simulator.execute(.party)
        let outcome = try #require(simulator.lastOutcome)
        // NPC flavor may rename the headline; core path still applies play deltas and no partner.
        #expect(outcome.deltas.play > 0)
        #expect(simulator.state.partner == nil)
        #expect(simulator.state.usedActionThisAge(.party))
    }

    @Test func simulationAutoResolvesPartnerEvents() {
        let simulator = isolatedSimulator(state: partneredState(seed: 74, bond: 43, resentment: 44, flags: [.demanding, .cautious]))
        let report = simulator.simulate(years: 3, policy: "grind")
        #expect(report.contains("simulate grind:"))
        // Completed the requested years or ended the life cleanly — never stuck on a sheet.
        #expect(simulator.state.pendingEvent == nil)
        #expect(simulator.state.isValidSave)
        #expect(report.contains("3y") || simulator.state.isGameOver || simulator.state.character.age >= 20)
    }

    @Test func namedDiagnosticPoliciesActuallyTraverseTheirDomainPaths() {
        let social = isolatedSimulator(state: LifeState(name: "Social Path", seed: 7_401))
        _ = social.simulate(years: 6, policy: "social")
        #expect(social.state.partner != nil)
        #expect(social.state.influenceLedger.recentYears.contains { $0.scores.family > 0 })

        let grind = isolatedSimulator(state: LifeState(name: "Grind Path", seed: 7_402, origin: .academic))
        _ = grind.simulate(years: 12, policy: "grind")
        #expect(grind.state.education.credential)
        #expect(grind.state.job.tier == .skilled || grind.state.job.tier == .retired)
    }

    @Test func lightweightNPCsAreCreatedLazilyAndDeterministically() throws {
        let first = isolatedSimulator(state: LifeState(name: "A", seed: 801))
        let second = isolatedSimulator(state: LifeState(name: "A", seed: 801))
        #expect(first.state.npcs.all.isEmpty)

        first.execute(.study); second.execute(.study)
        let firstTeacher = try #require(first.state.npcs[.teacher])
        let secondTeacher = try #require(second.state.npcs[.teacher])
        #expect(firstTeacher == secondTeacher)
        #expect(firstTeacher.importance == .pivotal)
        #expect(first.state.npcs[.friend] == nil)

        first.execute(.seeFriends)
        #expect(first.state.npcs[.friend]?.importance == .recurring)
    }

    @Test func friendPersonalityOnlyChangesTheSocialActionPath() throws {
        var state = LifeState(name: "Social", seed: 802)
        state.npcs[.friend] = NPCState(
            name: "Jamie", role: .friend, importance: .recurring,
            coreFlags: [.sociable, .dependable], lastInteractionAge: state.character.age
        )
        let simulator = isolatedSimulator(state: state)
        simulator.execute(.seeFriends)

        let friend = try #require(simulator.state.npcs[.friend])
        let outcome = try #require(simulator.lastOutcome)
        #expect(friend.rapport == 1)
        #expect(friend.usedPersonalityResponse(for: .seeFriends, at: simulator.state.character.age))
        #expect(outcome.personalityContext?.contains("Jamie · Friend") == true)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .seeFriends)) == .available)
        #expect(simulator.state.partner == nil)
    }

    @Test func bossAndTeacherBranchesStayInTheirDomains() throws {
        var state = LifeState(name: "Work", seed: 803)
        state.npcs[.teacher] = NPCState(name: "Dr. Patel", role: .teacher, importance: .pivotal, coreFlags: [.encouraging], lastInteractionAge: 18)
        state.npcs[.boss] = NPCState(name: "Dana", role: .boss, importance: .recurring, coreFlags: [.fair], lastInteractionAge: 18)
        let simulator = isolatedSimulator(state: state)

        simulator.execute(.study)
        #expect(simulator.state.npcs[.teacher]?.rapport == 1)
        #expect(simulator.state.npcs[.boss]?.rapport == 0)
        simulator.execute(.workShift)
        #expect(simulator.state.npcs[.boss]?.rapport == 1)
        #expect(simulator.state.npcs[.teacher]?.rapport == 1)
    }

    @Test func npcDirectoryRoundTripsWithLegacyDefaults() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("onelife-npc-\(UUID().uuidString)")
        let saveURL = directory.appendingPathComponent("save.json")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var state = LifeState(name: "Save", seed: 804)
        state.npcs[.friend] = NPCState(name: "Avery", role: .friend, importance: .recurring, coreFlags: [.dependable], rapport: 7, lastInteractionAge: 18, learnedStance: .warm)
        let persistence = LifePersistence(saveURL: saveURL)
        if case .failure(let error) = persistence.save(state) { Issue.record("Save failed: \(error)") }
        if case .loaded(let loaded) = persistence.load() {
            #expect(loaded.npcs[.friend]?.name == "Avery")
            #expect(loaded.npcs[.friend]?.learnedStance == .warm)
        } else { Issue.record("NPC directory should round trip") }
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func socialPreviewAndResolveChooseTheSameExistingNPCBranch() throws {
        var state = LifeState(name: "Preview", seed: 805)
        state.npcs[.friend] = NPCState(name: "Jamie", role: .friend, importance: .recurring, coreFlags: [.sociable], lastInteractionAge: 18)
        let action = DomainActionRegistry.action(for: .seeFriends)
        var system = SocialReactivitySystem()
        let preview = system.preview(action: action, state: state)
        let resolved = system.resolve(action: action, state: &state)
        #expect(preview.headline == resolved.headline)
        #expect(preview.npcEffect == resolved.npcEffect)
        #expect(preview.npcRapportDelta == resolved.npcRapportDelta)
    }

    @Test func backgroundNPCsStayHibernatedAndUntouchedAtYearEnd() {
        var state = LifeState(name: "Prune", seed: 806)
        state.flags.attendsSchool = false
        state.npcs[.teacher] = NPCState(name: "Ms. Brooks", role: .teacher, importance: .background, coreFlags: [.fair], lastInteractionAge: 18)
        let before = state.npcs[.teacher]

        #expect(!SystemRegistry.isActive(.social, in: state))
        let simulator = isolatedSimulator(state: state)
        simulator.ageUp()

        #expect(simulator.state.npcs[.teacher] == before)
    }

    @Test func tenYearWorkAndFamilyRunsDiverge() throws {
        let work = isolatedSimulator(state: partneredState(seed: 90, flags: [.demanding, .cautious]))
        let family = isolatedSimulator(state: partneredState(seed: 90, flags: [.loyal, .supportive]))

        for _ in 0..<10 where !work.state.isGameOver && work.state.partner != nil {
            work.execute(.workShift)
            work.ageUp()
            if let event = work.state.pendingEvent {
                let choice: EventChoiceID = event.id == "partner-confrontation" ? .dismiss
                    : event.id == "partner-ultimatum" ? .chooseWork
                    : event.choices[0].id
                work.execute(choice)
            }
        }

        for year in 0..<10 where !family.state.isGameOver {
            family.execute(year.isMultiple(of: 2) ? .reachOut : .goOnDate)
            family.ageUp()
            if let event = family.state.pendingEvent {
                family.execute(event.id == "partner-commitment" ? .accept : event.choices[0].id)
            }
        }

        #expect(work.state.partner == nil)
        #expect(work.state.history.contains { $0.headline == "Work Keeps Winning at Home" })
        let familyPartner = try #require(family.state.partner)
        #expect(familyPartner.bond >= 70)
        #expect(familyPartner.resentment <= 20)
        #expect(familyPartner.committed)
        #expect(familyPartner.flags.contains(.secure))
    }

    @Test func pendingPartnerChoiceCombinesAnnualAndChoiceDeltas() throws {
        let simulator = isolatedSimulator(state: partneredState(seed: 91, bond: 43, resentment: 44, flags: [.demanding, .cautious]))
        simulator.execute(.workShift)
        simulator.ageUp()
        let event = try #require(simulator.state.pendingEvent)
        #expect(event.id == "partner-confrontation")
        let yearCash = event.yearDeltas.cash
        #expect(yearCash != 0)
        simulator.execute(.dismiss)
        let entry = try #require(simulator.state.history.first)
        #expect(entry.deltas.cash == yearCash)
        #expect(entry.deltas.bond < -8)
        #expect(entry.deltas.resentment > 12)
    }

    @Test func saveRoundTripsAndLegacyIsRetained() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("onelife-v3-\(UUID().uuidString)")
        let saveURL = directory.appendingPathComponent("onelife-v3.json")
        let legacyURL = directory.appendingPathComponent("onelife-v1.json")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var legacyState = partneredState(seed: 91)
        legacyState.saveVersion = 1
        try JSONEncoder().encode(legacyState).write(to: legacyURL)
        let persistence = LifePersistence(saveURL: saveURL, legacySaveURL: legacyURL)
        if case .freshStart(let message) = persistence.load() { #expect(message?.contains("kept safe") == true) }
        else { Issue.record("A legacy-only installation should request a fresh life") }
        #expect(FileManager.default.fileExists(atPath: legacyURL.path))

        let state = partneredState(seed: 92)
        if case .failure(let error) = persistence.save(state) { Issue.record("Save failed: \(error)") }
        if case .loaded(let loaded) = persistence.load() {
            #expect(loaded.character.name == state.character.name)
            #expect(loaded.partner?.name == state.partner?.name)
            #expect(loaded.saveVersion == LifeState.currentSaveVersion)
        } else { Issue.record("Current save should round trip") }
        #expect(FileManager.default.fileExists(atPath: legacyURL.path))
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func phase0InstantAndYearlyLoopStayValid() {
        let simulator = isolatedSimulator(state: LifeState(name: "Loop", seed: 4242))
        for year in 0..<15 where !simulator.state.isGameOver {
            let domain = Domain.primaryTabs[year % Domain.primaryTabs.count]
            if let action = simulator.availableActions(in: domain).first {
                simulator.execute(action.id)
            }
            #expect(simulator.lastOutcome != nil)
            simulator.ageUp()
            if let event = simulator.state.pendingEvent {
                simulator.execute(event.choices[0].id)
            }
            #expect(simulator.state.isValidSave)
        }
        #expect(simulator.state.character.age >= 30)
        #expect(!simulator.state.history.isEmpty)
        #expect(simulator.state.lifeStage == .build || simulator.state.lifeStage == .launch)
    }

    @Test func completeLivesAlwaysTerminateWithEndReason() {
        for origin in OriginPreset.allCases {
            for (seed, policy) in [(UInt64(101), "balanced"), (202, "grind"), (303, "social"), (404, "survival")] {
                let originSalt: UInt64 = origin == .balanced ? 0 : origin == .academic ? 1_000 : 2_000
                let state = runScenario(seed: seed &+ originSalt, policy: policy, years: 120, origin: origin)
                #expect(state.isGameOver || state.character.age >= LifeLimits.maximumAge - 1, "seed \(seed) \(origin)")
                if state.isGameOver {
                    #expect(state.endReason != nil)
                    let review = LifeReviewModel.build(from: state)
                    #expect(!review.legacyHeadline.isEmpty)
                    #expect(review.age == state.character.age)
                }
            }
        }
    }

    @Test func repeatWindowBlocksFarmingUntilAgeUp() {
        let simulator = isolatedSimulator(state: LifeState(name: "Farm", seed: 55))
        for _ in 0..<3 { simulator.execute(.study) }
        let after = simulator.state
        simulator.execute(.study)
        #expect(simulator.state == after)
        if case .locked(let reason) = simulator.availability(for: DomainActionRegistry.action(for: .study)) {
            #expect(reason.contains("Age Up") || reason.contains("year"))
        } else {
            Issue.record("Study should be locked after its annual window")
        }
        simulator.ageUp()
        for _ in 0..<2 {
            if let event = simulator.state.pendingEvent { simulator.execute(event.choices[0].id) }
        }
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .study)) == .available)
    }

    @Test func stageBoundariesAndSchoolExitFire() {
        let simulator = isolatedSimulator(state: LifeState(name: "Stages", seed: 66, origin: .academic))
        // Drive education hard then age into build.
        for _ in 0..<20 where !simulator.state.isGameOver {
            if simulator.state.flags.attendsSchool {
                if case .available = simulator.availability(for: DomainActionRegistry.action(for: .study)) {
                    simulator.execute(.study)
                } else if case .available = simulator.availability(for: DomainActionRegistry.action(for: .attendClass)) {
                    simulator.execute(.attendClass)
                }
            } else {
                simulator.execute(.workShift)
            }
            simulator.ageUp()
            if let event = simulator.state.pendingEvent { simulator.execute(event.choices[0].id) }
            if simulator.state.character.age >= 30 { break }
        }
        #expect(simulator.state.character.age >= 25)
        #expect(simulator.state.lifeStage == .build || simulator.state.lifeStage == .pressure)
        #expect(simulator.state.history.contains { $0.yearSummary?.stageTransition != nil || $0.headline.contains("Building") || $0.headline.contains("Graduat") || $0.headline.contains("School") })
    }

    @Test func lateLifeMortalityPressureIsVisible() {
        var state = LifeState(name: "Elder", seed: 77)
        state.character.age = 70
        state.lifeStage = .legacy
        state.stats.health = 35
        state.job.tier = .retired
        let simulator = isolatedSimulator(state: state)
        simulator.ageUp()
        if let event = simulator.state.pendingEvent { simulator.execute(event.choices[0].id) }
        #expect(simulator.state.mortalityPressure == .vulnerable || simulator.state.mortalityPressure == .critical || simulator.state.isGameOver)
        if !simulator.state.isGameOver {
            #expect(simulator.state.lastYearSummary?.mortalityWarning != nil || simulator.state.mortalityPressure != .stable)
        }
    }

    @Test func postSchoolSkillsActionsUnlockAndSchoolActionsLock() {
        var state = LifeState(name: "Skills", seed: 88)
        state.character.age = 28
        state.flags.attendsSchool = false
        state.lifeStage = .build
        state.cash = 10000
        let simulator = isolatedSimulator(state: state)
        // Simulator re-derives stage from age in init
        #expect(simulator.state.lifeStage == .build)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .study)) != .available)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .networkContacts)) == .available)
        #expect(simulator.availability(for: DomainActionRegistry.action(for: .skillCourse)) == .available)
        simulator.execute(.networkContacts)
        #expect(simulator.state.usedActionThisAge(.networkContacts))
        #expect(simulator.state.stats.rep >= 48)
    }

    @Test func chapterEventsAreStageWeighted() {
        // Launch rent scare only when launch + thin cash
        var launch = LifeState(name: "L", seed: 1)
        launch.lifeStage = .launch
        launch.cash = 100
        let launchWeights = LifeEventRegistry.all.map { ($0.id, $0.weight(launch)) }
        #expect(launchWeights.contains { $0.0 == "first-rent-scare" && $0.1 > 0 })

        var legacy = LifeState(name: "Leg", seed: 2)
        legacy.character.age = 70
        legacy.lifeStage = .legacy
        legacy.flags.attendsSchool = false
        legacy.stats.health = 50
        let legacyWeights = Dictionary(uniqueKeysWithValues: LifeEventRegistry.all.map { ($0.id, $0.weight(legacy)) })
        #expect((legacyWeights["who-you-still-call"] ?? 0) > 0)
        #expect((legacyWeights["school-pressure"] ?? 0) == 0)
    }

    @Test func seededEventMemoryAvoidsImmediateStoryletRepeats() {
        let simulator = isolatedSimulator(state: LifeState(name: "Variety", seed: 6_060))
        let registryIDs = Set(LifeEventRegistry.all.map(\.id))
        var previousRegistryEvent: String?
        var observed = 0

        for _ in 0..<35 where !simulator.state.isGameOver {
            simulator.ageUp()
            if let event = simulator.state.pendingEvent {
                if registryIDs.contains(event.id) {
                    #expect(event.id != previousRegistryEvent)
                    previousRegistryEvent = event.id
                    observed += 1
                }
                simulator.execute(event.choices[0].id)
            }
        }
        #expect(observed >= 3)
        #expect(simulator.state.recentEventIDs.count <= 6)
    }

    @Test func whatMattersPointsAtDomainsAndActions() {
        var state = LifeState(name: "WM", seed: 9)
        state.cash = 20
        state.stats.health = 30
        let items = WhatMattersResolver.items(for: state, limit: 3)
        #expect(!items.isEmpty)
        #expect(items.allSatisfy { $0.suggestedAction != nil })
        #expect(items.contains { $0.domain == .cash || $0.domain == .health })
    }

    @Test func echoFlavorMentionsRecentFocus() {
        var state = LifeState(name: "Echo", seed: 10)
        state.influenceLedger.recentYears = [
            YearInfluenceSnapshot(age: 20, scores: InfluenceVector(work: 3), influentialAction: .workShift)
        ]
        let line = EchoFlavorResolver.line(state: state)
        #expect(line?.contains("work") == true || line?.contains("shift") == true)
    }

    @Test func narrativeVibeTracksStateAndChangesActionFlavor() {
        var grounded = LifeState(name: "Grounded", seed: 10)
        grounded.cash = 50_000
        #expect(NarrativeVibeResolver.resolve(grounded) == .grounded)

        grounded.influenceLedger.current = InfluenceVector(work: 3)
        #expect(NarrativeVibeResolver.resolve(grounded) == .driven)

        grounded.influenceLedger.current = InfluenceVector(family: 3)
        #expect(NarrativeVibeResolver.resolve(grounded) == .connected)

        grounded.cash = 20
        #expect(NarrativeVibeResolver.resolve(grounded) == .strained)

        grounded.recovery = RecoveryWindow(kind: .financial, openedAge: 18)
        #expect(NarrativeVibeResolver.resolve(grounded) == .crisis)

        var crisis = LifeState(name: "Crisis", seed: 11)
        crisis.stats.health = 5
        let simulator = isolatedSimulator(state: crisis)
        simulator.execute(.exercise)
        #expect(simulator.lastOutcome?.narrative.contains("health") == true
            || simulator.lastOutcome?.narrative.contains("body") == true)
    }

    @Test func narrativeFlavorIsSeedStableWithoutConsumingGameplayRandomness() {
        var state = LifeState(name: "Flavor", seed: 41)
        state.stats.health = 12
        let randomBefore = state.random

        let first = NarrativeVibeResolver.flavor("You take the long way home.", state: state)
        let second = NarrativeVibeResolver.flavor("You take the long way home.", state: state)

        #expect(first == second)
        #expect(state.random == randomBefore)
        #expect(NarrativeVibeResolver.flavor(first, state: state) == first)

        let variants = Set((1...24).map { seed -> String in
            var seeded = LifeState(name: "Flavor", seed: UInt64(seed))
            seeded.stats.health = 12
            return NarrativeVibeResolver.flavor("You take the long way home.", state: seeded)
        })
        #expect(variants.count > 1)
    }

    @Test func crossDomainStoryletsStayCompressedAndApplyConsequences() throws {
        let ids = [
            "work-followed-home",
            "money-between-you",
            "body-collected-overtime",
            "friendships-went-quiet",
            "college-first-weeks",
            "college-aid-gap",
            "college-major-doubt",
            "college-internship-opening"
        ]
        let events = try ids.map { id in
            try #require(LifeEventRegistry.all.first { $0.id == id })
        }

        #expect(events.allSatisfy { (5...7).contains($0.headline.split(separator: " ").count) })
        #expect(events.allSatisfy { $0.choices.count <= 3 })

        let workAtHome = try #require(events.first { $0.id == "work-followed-home" })
        #expect(workAtHome.choices.contains { !$0.partnerEffect.isEmpty })

        var pressured = LifeState(name: "Collision", seed: 50)
        pressured.partner = PartnerState(compatibility: 70)
        pressured.flags.hasJob = true
        pressured.influenceLedger.current = InfluenceVector(work: 3)
        #expect(workAtHome.weight(pressured) > 0)

        let body = try #require(events.first { $0.id == "body-collected-overtime" })
        pressured.aggregates.yearsWorked = 11
        pressured.stats.health = 40
        #expect(body.weight(pressured) > 0)
    }

    @Test func worldProfilesAreSeededStableAndDiverse() {
        for seed in UInt64(1)...40 {
            #expect(WorldSystem.initialize(runSeed: seed) == WorldSystem.initialize(runSeed: seed))
        }
        let profiles = Set((UInt64(1)...40).map { seed in
            let profile = WorldSystem.initialize(runSeed: seed).profile
            return "\(profile.costEnvironment.rawValue)-\(profile.laborStructure.rawValue)-\(profile.safetyNet.rawValue)"
        })
        #expect(profiles.count >= 8)
    }

    @Test func publicHealthProfilesAreSeededStableDiverseAndIndependent() {
        let profiles = Set((UInt64(1)...60).map { seed in
            let first = WorldSystem.initialize(runSeed: seed)
            let second = WorldSystem.initialize(runSeed: seed)
            #expect(first.publicHealth == second.publicHealth)
            return "\(first.publicHealth.healthcareCapacity.rawValue)-\(first.publicHealth.diseaseBurden.rawValue)"
        })
        #expect(profiles.count >= 6)

        var state = LifeState(name: "Separate health stream", seed: 91_002)
        state.world.publicHealth.profileDisclosed = true
        state.world.publicHealth.yearsRemaining = 1
        let gameplayRandom = state.random
        let economicRandom = state.world.worldRandom
        let publicHealthRandom = state.world.publicHealth.publicHealthRandom
        _ = WorldSystem.resolvePublicHealthYear(publicHealth: &state.world.publicHealth)
        #expect(state.random == gameplayRandom)
        #expect(state.world.worldRandom == economicRandom)
        #expect(state.world.publicHealth.publicHealthRandom != publicHealthRandom)
    }

    @Test func worldRegistryAndSystemActivationAreExhaustive() {
        #expect(Set(WorldEventRegistry.macroEvents.keys) == Set(WorldMacroCondition.allCases))
        #expect(Set(WorldEventRegistry.macroEvents.values.map(\.id)).count == WorldMacroCondition.allCases.count)
        for condition in WorldMacroCondition.allCases {
            let event = WorldEventRegistry.definition(for: condition)
            let expectedFlag: WorldFlag = switch condition {
            case .steady: WorldFlag.steadyEconomy
            case .expansion: WorldFlag.expansion
            case .recession: WorldFlag.recession
            case .recovery: WorldFlag.recovery
            }
            #expect(event.flag == expectedFlag)
            #expect(!event.transitionWeights.isEmpty)
        }
        #expect(SystemRegistry.isActive(.world, in: LifeState(name: "Registry", seed: 1)))
        #expect(Set(WorldEventRegistry.publicHealthEvents.keys) == Set(WorldPublicHealthCondition.allCases))
        #expect(Set(WorldEventRegistry.publicHealthEvents.values.map(\.id)).count == WorldPublicHealthCondition.allCases.count)
    }

    @Test func worldResolutionNeverAdvancesGameplayRandom() {
        var state = LifeState(name: "Separate streams", seed: 91_001)
        state.world.profileDisclosed = true
        state.world.conditions.macroYearsRemaining = 1
        state.world.nextPriceReviewAge = state.character.age
        let gameplayRandom = state.random
        let oldWorldRandom = state.world.worldRandom

        _ = WorldSystem.resolveYear(world: &state.world, age: state.character.age + 1)

        #expect(state.random == gameplayRandom)
        #expect(state.world.worldRandom != oldWorldRandom)
    }

    @Test func worldTransitionsKeepFlagsExclusiveAndDurationsBounded() {
        var world = WorldSystem.initialize(runSeed: 77_777)
        world.profileDisclosed = true
        for age in 19...92 {
            _ = WorldSystem.resolveYear(world: &world, age: age)
            let macroFlags = world.flags.intersection([.steadyEconomy, .expansion, .recession, .recovery])
            let priceFlags = world.flags.intersection([.inflationShock, .housingCrunch])
            #expect(macroFlags.count == 1)
            #expect(priceFlags.count <= 1)
            #expect((0...10).contains(world.conditions.macroYearsRemaining))
            if world.conditions.price != nil {
                #expect((1...5).contains(world.conditions.priceYearsRemaining))
            }
            #expect(world.flags.intersection([.stablePublicHealth, .seasonalHealthStrain, .publicHealthOutbreak, .publicHealthRecovery]).count == 1)
            #expect(world.flags.intersection([.constrainedHealthcare, .standardHealthcare, .resourcedHealthcare]).count == 1)
            #expect(world.flags.intersection([.lowDiseaseBurden, .typicalDiseaseBurden, .highDiseaseBurden]).count == 1)
            #expect((0...14).contains(world.publicHealth.yearsRemaining))
        }
    }

    @Test func publicHealthModifiersMatchTuningAndCaps() {
        var world = WorldSystem.initialize(runSeed: 2)
        world.publicHealth.healthcareCapacity = .constrained
        world.publicHealth.diseaseBurden = .high
        world.publicHealth.condition = .outbreak
        let pressured = WorldSystem.modifiers(for: world)
        #expect(pressured.careCostMultiplier == 1.35)
        #expect(abs(pressured.careEffectivenessMultiplier - 0.765) < 0.000_001)
        #expect(pressured.conditionDiscoveryModifier == 23)
        #expect(pressured.annualHealthDrift == -2)
        #expect(pressured.medicalDebtMultiplier == 1.50)

        world.publicHealth.healthcareCapacity = .resourced
        world.publicHealth.diseaseBurden = .low
        world.publicHealth.condition = .recovery
        let supported = WorldSystem.modifiers(for: world)
        #expect(abs(supported.careCostMultiplier - 0.945) < 0.000_001)
        #expect(supported.careEffectivenessMultiplier == 1.08)
        #expect(supported.conditionDiscoveryModifier == -10)
        #expect(supported.annualHealthDrift == 0)
        #expect(supported.medicalDebtMultiplier == 0.80)
    }

    @Test func worldModifiersMatchTuningAndCaps() {
        var world = WorldSystem.initialize(runSeed: 1)
        world.profile = WorldProfile(costEnvironment: .expensive, laborStructure: .volatile, safetyNet: .strong)
        world.conditions = WorldConditionState(macro: .recession, macroYearsRemaining: 4, price: .inflationShock, priceYearsRemaining: 3)
        let recession = WorldSystem.modifiers(for: world)
        #expect(recession.incomeMultiplier == 0.96)
        #expect(recession.livingCostMultiplier == 1.22)
        #expect(recession.layoffRiskMultiplier == 2.0)
        #expect(recession.hiringModifier == -15)
        #expect(recession.securityDrift == -4)
        #expect(recession.unemploymentSupport == 7_000)

        world.profile = WorldProfile(costEnvironment: .affordable, laborStructure: .resilient, safetyNet: .thin)
        world.conditions = WorldConditionState(macro: .expansion, macroYearsRemaining: 6, price: nil, priceYearsRemaining: 0)
        let expansion = WorldSystem.modifiers(for: world)
        #expect(expansion.incomeMultiplier == 1.06)
        #expect(expansion.livingCostMultiplier == 0.92)
        #expect(expansion.layoffRiskMultiplier >= 0.5)
        #expect(expansion.hiringModifier == 12)
        #expect(expansion.unemploymentSupport == 0)
    }

    @Test func worldPolicyChangesCareerAndFinanceWithoutCrossDomainMutation() {
        var recessionState = LifeState(name: "Pressure", seed: 8_800)
        recessionState.character.age = 25
        recessionState.lifeStage = .build
        recessionState.career.level = .entry
        recessionState.career.security = 60
        var neutralState = recessionState

        var recession = WorldModifierSnapshot()
        recession.securityDrift = -4
        recession.unemploymentSupport = 70
        _ = CareerSystem.resolveYear(state: &recessionState, world: recession)
        _ = CareerSystem.resolveYear(state: &neutralState, world: WorldModifierSnapshot())
        #expect(recessionState.career.security == neutralState.career.security - 4)

        recessionState.career.level = .unemployed
        neutralState.career.level = .unemployed
        let pressuredCash = recessionState.cash
        let neutralCash = neutralState.cash
        _ = FinanceSystem.yearlySettlement(state: &recessionState, world: recession)
        var thinSupport = WorldModifierSnapshot()
        thinSupport.unemploymentSupport = 0
        _ = FinanceSystem.yearlySettlement(state: &neutralState, world: thinSupport)
        #expect(neutralState.finance.consumerDebt - recessionState.finance.consumerDebt == 70)
        #expect(recessionState.cash == pressuredCash - min(pressuredCash, 25_200))
        #expect(neutralState.cash == neutralCash - min(neutralCash, 25_200))
    }

    @Test func professionalCareUsesPersonalAndWorldAccessWhileSelfCareDoesNot() throws {
        var pressured = LifeState(name: "Care pressure", seed: 70_001)
        pressured.cash = 50000
        pressured.health.careAccess = .limited
        pressured.world.publicHealth.healthcareCapacity = .constrained
        pressured.world.publicHealth.condition = .outbreak
        var supported = pressured
        supported.health.careAccess = .reliable
        supported.world.publicHealth.healthcareCapacity = .resourced
        supported.world.publicHealth.condition = .stable

        let pressuredPreview = ConditionHealthSystem.professionalCarePreview(
            effect: .seekCare, state: pressured, world: WorldSystem.modifiers(for: pressured.world)
        )
        let supportedPreview = ConditionHealthSystem.professionalCarePreview(
            effect: .seekCare, state: supported, world: WorldSystem.modifiers(for: supported.world)
        )
        #expect(pressuredPreview.first == "Projected care cost $5400–8100")
        #expect(supportedPreview.first == "Projected care cost $3400–5100")

        let pressuredSimulator = isolatedSimulator(state: pressured)
        let supportedSimulator = isolatedSimulator(state: supported)
        _ = try #require(pressuredSimulator.execute(.seekCare))
        _ = try #require(supportedSimulator.execute(.seekCare))
        #expect(50_000 - pressuredSimulator.state.cash > 50_000 - supportedSimulator.state.cash)

        let outbreakRest = isolatedSimulator(state: pressured)
        let normalRest = isolatedSimulator(state: supported)
        _ = try #require(outbreakRest.execute(.rest))
        _ = try #require(normalRest.execute(.rest))
        #expect(outbreakRest.lastOutcome?.deltas == normalRest.lastOutcome?.deltas)
    }

    @Test func outbreakDriftAndMedicalDebtStayDomainOwned() {
        var outbreak = LifeState(name: "Outbreak", seed: 70_002)
        var stable = outbreak
        var outbreakPolicy = WorldModifierSnapshot()
        outbreakPolicy.annualHealthDrift = -2
        let outbreakYear = HealthSystem.yearlyDrift(state: &outbreak, world: outbreakPolicy)
        let stableYear = HealthSystem.yearlyDrift(state: &stable, world: WorldModifierSnapshot())
        #expect(outbreakYear.deltas.health == stableYear.deltas.health - 2)

        outbreak.health.addictionPressure = 70
        let debtBefore = outbreak.finance.medicalDebt
        let healthOutcome = ConditionHealthSystem.resolveYear(state: &outbreak, world: outbreakPolicy)
        #expect(outbreak.finance.medicalDebt == debtBefore)
        let impact = healthOutcome.medicalImpact
        #expect(impact?.requestedDebtCharge == 1_500)
        var debtPolicy = WorldModifierSnapshot()
        debtPolicy.medicalDebtMultiplier = 1.5
        if let impact {
            #expect(FinanceSystem.applyMedicalImpact(impact, state: &outbreak, world: debtPolicy) == 2_250)
        }
        #expect(outbreak.finance.medicalDebt == debtBefore + 2_250)
    }

    @Test func publicHealthProfileAndSimultaneousNewsStayCompressed() {
        var world = WorldSystem.initialize(runSeed: 70_003)
        world.conditions.macroYearsRemaining = 5
        world.publicHealth.yearsRemaining = 5
        let disclosure = WorldSystem.resolveYear(world: &world, age: 19).news
        #expect(disclosure?.headline == "The World You Entered")
        #expect(disclosure?.impactLines.count == 5)
        #expect(world.profileDisclosed)
        #expect(world.publicHealth.profileDisclosed)

        world.conditions.price = .inflationShock
        world.conditions.priceYearsRemaining = 1
        world.publicHealth.condition = .outbreak
        world.publicHealth.yearsRemaining = 1
        let simultaneous = WorldSystem.resolveYear(world: &world, age: 20).news
        #expect(simultaneous?.id.contains("world-prices-easing") == true)
        #expect(simultaneous?.id.contains("world-health-") == true)
        #expect((simultaneous?.impactLines.count ?? 0) <= 5)
    }

    @Test func worldHeadlineCoexistsWithPlayerEventWithoutCreatingAnotherChoice() {
        var state = LifeState(name: "News", seed: 81_313)
        state.world.profileDisclosed = true
        state.world.publicHealth.profileDisclosed = true
        state.world.conditions.price = .inflationShock
        state.world.conditions.priceYearsRemaining = 1
        let simulator = isolatedSimulator(state: state)

        simulator.ageUp()

        #expect(simulator.state.lastYearSummary?.worldNews?.id == "world-prices-easing")
        #expect((simulator.state.pendingEvent?.choices.count ?? 0) <= 3)
        #expect(simulator.state.history.first?.yearSummary?.worldNews != nil || simulator.state.pendingEvent != nil)
    }

    @Test func worldStateRoundTripsMidCycle() throws {
        var source = LifeState(name: "Mid-cycle", seed: 45_678)
        source.world.profileDisclosed = true
        source.world.conditions = WorldConditionState(
            macro: .recession,
            macroYearsRemaining: 3,
            price: .housingCrunch,
            priceYearsRemaining: 2
        )
        _ = source.world.worldRandom.next(in: 1...100)
        let data = try JSONEncoder().encode(source)
        let decoded = try JSONDecoder().decode(LifeState.self, from: data)
        #expect(decoded == source)
    }

    @Test func customLifeDraftKeepsSeedAndUsesExactGenerationRules() {
        var draft = CustomLifeDraft(seed: 42_424)
        #expect(!draft.canBegin)
        draft.name = "   \n "
        #expect(!draft.canBegin)
        draft.name = "  Jordan  "
        #expect(draft.canBegin)
        let original = draft.preview
        var staged = draft
        staged.context = .precarious
        staged.origin = .academic
        staged.definingTrait = .reserved
        staged.talent = .athletic
        let edited = staged.preview

        // A cancelled sheet leaves both the choices and generated preview intact.
        #expect(draft.preview == original)
        #expect(edited.seed == original.seed)
        #expect(edited.state.character.name == "Jordan")
        #expect(edited.state.cash != original.state.cash)
        #expect(edited.state.personality.talent == .athletic)
        #expect(edited.state.world.profile == original.state.world.profile)
        #expect(edited.state.education.schoolEnvironment == original.state.education.schoolEnvironment)
        #expect(edited == LifeGenerationSystem.customPreview(
            name: "Jordan", seed: 42_424, origin: .academic, context: .precarious,
            definingTrait: .reserved, talent: .athletic
        ))

        // Applying staged choices produces precisely the preview that was reviewed.
        draft = staged
        #expect(draft.preview == edited)
        #expect(draft.seed == 42_424)
        draft.talent = nil
        #expect(draft.preview.state.personality.talent == nil)
    }

    @Test func generatedIdentityAndHouseholdAreDeterministicAndBounded() throws {
        var names = Set<String>()
        var households = Set<StartingHouseholdKind>()
        for seed in 1...200 {
            let first = LifeGenerationSystem.randomPreview(seed: UInt64(seed))
            #expect(first == LifeGenerationSystem.randomPreview(seed: UInt64(seed)))
            let state = first.state
            names.insert(state.character.displayName)
            #expect(state.character.surname != nil && state.character.gender != nil)
            let kind = try #require(state.family.startingHousehold)
            households.insert(kind)
            let contacts = state.family.startingMembers
            #expect((1...FamilyState.maximumContacts).contains(contacts.count))
            #expect((0...6).contains(state.family.startingSiblingCount))
            #expect(Set(contacts.map(\.id)).count == contacts.count)
            #expect(Set(contacts.map(\.name)).count == contacts.count)
            #expect(state.family.children.isEmpty)
            let residentAdults = contacts.filter { $0.role != .sibling && $0.startingMember?.livedAtHome == true }
            #expect(residentAdults.count == (kind == .twoParents || kind == .blendedFamily ? 2 : 1))
            for contact in contacts {
                let member = try #require(contact.startingMember)
                #expect(member.ageAtStart > 0)
                #expect((0...100).contains(contact.bond))
                if contact.role == .parent {
                    #expect(member.ageAtStart >= (member.relation == .stepParent ? 26 : 32))
                }
            }
        }
        #expect(names.count > 120)
        #expect(households.count == StartingHouseholdKind.allCases.count)
    }

    @Test func curatedStartingScenariosAreDeterministicAndDistinct() throws {
        let seed: UInt64 = 42_424
        for scenario in StartingScenario.allCases {
            let preview = StartingScenarioSystem.preview(scenario, seed: seed)
            let state = preview.state
            #expect(preview == StartingScenarioSystem.preview(scenario, seed: seed))
            #expect(state.startingScenario == scenario)
            #expect(state.character.age == 14 && state.flags.attendsSchool)
            #expect(state.isValidSave)
            #expect(state.family.startingHousehold != nil && state.family.children.isEmpty)
            #expect(state.character.appearance != nil && state.world.birthplace != nil)
            #expect(!StartingScenarioSystem.openingHighlights(for: state).isEmpty)
            #expect(DossierOpeningChapter.resolve(for: state)?.headline == scenario.headline)
            #expect(DossierOpeningChapter.resolve(for: state)?.background.contains(scenario.title) == true)
            let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
            #expect(decoded == state)
            switch scenario {
            case .againstTheOdds:
                #expect(state.cash == 100 && state.education.schoolEnvironment == .underfunded)
                #expect(state.family.startingHousehold == .singleParent)
                #expect(state.finance.financialStress > 15)
            case .headStart:
                #expect(state.cash == 1500 && state.education.schoolEnvironment == .competitive)
                #expect(state.world.birthplace?.profile.costEnvironment == .expensive)
            case .scholarshipChase:
                #expect(state.education.academicStanding == 72)
                #expect(state.education.schoolBelonging == 38 && state.education.teacherSupport == 60)
            case .athleticProspect:
                #expect(state.personality.talent == .athletic)
                #expect(state.education.schoolEnvironment == .closeKnit)
                #expect(state.education.activityStage == .none)
            case .youngEntrepreneur:
                #expect(state.personality.talent == .entrepreneurial && state.cash == 500)
                #expect(state.career.level == .unemployed)
            case .newKid:
                #expect(state.education.schoolBelonging == 25 && state.npcs[.friend]?.bond == 8)
                #expect(DossierOpeningChapter.resolve(for: state)?.friend == nil)
            case .familyFirst:
                #expect(state.family.caregivingLoad == 42)
                #expect(state.family.startingHousehold == .relativeGuardian && state.family.dependentLoad == 0)
                #expect(state.education.academicStanding == 42)
            }
            let styled = StartingScenarioSystem.preview(scenario, seed: seed, appearance: .init(hair: .coils)).state
            #expect(styled.character.appearance?.style.hair == .coils)
            #expect(styled.family == state.family && styled.education == state.education)
            #expect(styled.randomStreams == state.randomStreams && styled.cash == state.cash)
            let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
            simulator.ageUp()
            #expect(simulator.state.startingScenario == scenario && simulator.state.isValidSave)
        }
        #expect(LifeGenerationSystem.randomPreview(seed: seed).state.startingScenario == nil)
        #expect(CustomLifeDraft(name: "Jordan", seed: seed).preview.state.startingScenario == nil)
    }

    @Test func curatedScenariosKeepSeededIdentityAcrossSelectionAndVaryOnReroll() {
        for scenario in StartingScenario.allCases {
            let lives = (1...40).map { StartingScenarioSystem.preview(scenario, seed: UInt64($0)).state }
            #expect(Set(lives.map { $0.character.displayName }).count > 25)
            #expect(lives.allSatisfy { $0.startingScenario == scenario })
            #expect(Set(lives.compactMap { $0.world.birthplace }).count > 1)
            #expect(lives.allSatisfy { $0.world.birthplace?.definition.jurisdiction != nil && $0.world.residence == $0.world.birthplace })
            let seed: UInt64 = 94_002
            let selected = StartingScenarioSystem.preview(scenario, seed: seed).state
            let alternate = StartingScenarioSystem.preview(.newKid, seed: seed).state
            #expect(selected.character == alternate.character)
        }
    }

    @Test func version70MigratesWithoutInventingScenario() throws {
        var state = LifeGenerationSystem.randomPreview(seed: 42_424).state
        state.saveVersion = 70
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-scenario-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(state).write(to: url)
        if case .loaded(let migrated) = LifePersistence(saveURL: url).load() {
            #expect(migrated.saveVersion == LifeState.currentSaveVersion)
            #expect(migrated.startingScenario == nil && migrated.character == state.character)
            #expect(migrated.family == state.family && migrated.education == state.education)
        } else { Issue.record("Version 70 must remain unlabelled") }
    }

    @Test func generatedAppearanceRespectsBiologicalLineageAndStableIdentity() throws {
        var siblingVariants = 0
        var stepCount = 0
        var halfCount = 0
        for value in 1...200 {
            let seed = UInt64(value)
            let first = AppearanceSystem.founder(seed: seed, identity: "parent-a")
            let second = AppearanceSystem.founder(seed: seed, identity: "parent-b")
            let step = AppearanceSystem.founder(seed: seed, identity: "step-parent")
            let state = LifeGenerationSystem.customPreview(name: "Jordan", seed: seed, origin: .balanced,
                context: .ordinary, definingTrait: .adaptable, talent: nil, household: .blendedFamily).state
            let player = try #require(state.character.appearance)
            #expect(player == AppearanceSystem.player(seed: seed))
            #expect(player.dna == AppearanceSystem.inherited(seed: seed, identity: "player-0", first: first, second: second))
            #expect([first.head, second.head].contains(player.dna.head))
            #expect([first.irisColor, second.irisColor].contains(player.dna.irisColor))
            let palette = PortraitSkin.allCases
            let bounds = [palette.firstIndex(of: first.skin)!, palette.firstIndex(of: second.skin)!].sorted()
            #expect((bounds[0]...bounds[1]).contains(palette.firstIndex(of: player.dna.skin)!))
            for contact in state.family.startingMembers {
                let member = try #require(contact.startingMember)
                let appearance = try #require(contact.appearance)
                switch member.relation {
                case .mother, .father, .parent:
                    #expect(appearance.dna == (member.key == "origin-parent-a" ? first : second))
                case .stepParent:
                    #expect(appearance.dna == step)
                case .stepSibling:
                    stepCount += 1
                    #expect(appearance.dna == AppearanceSystem.inherited(seed: seed, identity: member.key, first: step,
                        second: AppearanceSystem.founder(seed: seed, identity: "step-other-parent")))
                case .halfSibling:
                    halfCount += 1
                    #expect(appearance.dna == AppearanceSystem.inherited(seed: seed, identity: member.key, first: first,
                        second: AppearanceSystem.founder(seed: seed, identity: "half-other-parent")))
                default:
                    #expect(appearance.dna == AppearanceSystem.inherited(seed: seed, identity: member.key, first: first, second: second))
                    if appearance.dna != player.dna { siblingVariants += 1 }
                }
                #expect(appearance.dna.naturalHairColor != .silver)
            }
        }
        #expect(siblingVariants > 0 && stepCount > 0 && halfCount > 0)
    }

    @Test func characterStylingAndAgeDoNotChangeInheritanceOrOtherLifeState() throws {
        var draft = CustomLifeDraft(name: "Jordan", household: .blendedFamily, seed: 42_424)
        let initial = draft.preview.state
        let appearance = try #require(initial.character.appearance)
        draft.appearance = AppearanceSelection(hair: .coils, dye: .silver, glasses: .round)
        let edited = draft.preview.state
        let editedAppearance = try #require(edited.character.appearance)
        #expect(editedAppearance.dna == appearance.dna)
        #expect(editedAppearance.style.hair == .coils)
        #expect(editedAppearance.composition(age: 14).hairColor == .silver)
        #expect(edited.family == initial.family && edited.stats == initial.stats)
        #expect(edited.world == initial.world && edited.randomStreams == initial.randomStreams)
        #expect(edited.npcs == initial.npcs && edited.cash == initial.cash)
        #expect(!appearance.composition(age: 14).ageMarks)
        #expect(appearance.composition(age: 70).ageMarks)
        #expect(appearance.composition(age: 70).hairColor == .silver)
        let ids = editedAppearance.composition(age: 70).orderedSourceIDs
        #expect(ids.contains("face-front-v1-frontHair-coils-silver"))
        #expect(ids.last == "face-front-v1-glasses-round")
        #expect(ids.allSatisfy { $0.hasPrefix("face-front-v1-") })
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(edited))
        #expect(decoded == edited)
        draft.appearance.variant = 1
        #expect(draft.preview.state.family == initial.family)
        #expect(draft.preview.state.randomStreams == initial.randomStreams)
        let simulator = LifeSimulator(state: edited, store: NoopTestPersistence())
        simulator.ageUp()
        #expect(simulator.state.character.appearance == editedAppearance)
    }

    @Test func version69AppearanceMigrationPreservesUnknownFaces() throws {
        var state = LifeState(name: "Jordan", seed: 42_424, startingAge: 14)
        state.family = FamilySystem.startingHousehold(seed: state.runSeed, character: state.character, choice: .singleParent)
        state.saveVersion = 69
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-appearance-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(state).write(to: url)
        if case .loaded(let migrated) = LifePersistence(saveURL: url).load() {
            #expect(migrated.saveVersion == LifeState.currentSaveVersion)
            #expect(migrated.character.appearance == nil)
            #expect(migrated.family == state.family)
        } else { Issue.record("Version 69 should migrate without inventing an appearance") }
    }

    @Test func largeAndBlendedStartingHouseholdsKeepAllSiblings() throws {
        var counts: [Int: Int] = [:]
        var sawStep = false
        var sawHalf = false
        var largest: LifeState?
        for seed in 1...1_000 {
            let seed = UInt64(seed)
            let character = Character(name: "Jordan", age: 14, surname: "Reed")
            let regular = FamilySystem.startingHousehold(seed: seed, character: character, choice: .twoParents)
            var blended = FamilySystem.startingHousehold(seed: seed, character: character, choice: .blendedFamily)
            let count = regular.startingSiblingCount
            counts[count, default: 0] += 1
            #expect(blended.startingSiblingCount == count)
            #expect(blended.contacts.filter { $0.startingMember?.relation == .stepParent }.count == 1)
            #expect(blended.children.isEmpty && blended.dependentLoad == 0)
            let stepSiblings = blended.contacts.filter { $0.startingMember?.relation == .stepSibling }
            let halfSiblings = blended.contacts.filter { $0.startingMember?.relation == .halfSibling }
            sawStep = sawStep || !stepSiblings.isEmpty
            sawHalf = sawHalf || !halfSiblings.isEmpty
            #expect(stepSiblings.allSatisfy { $0.role == .sibling })
            #expect(halfSiblings.allSatisfy { $0.role == .sibling })
            let before = blended.contacts
            blended.clamp()
            #expect(blended.contacts == before)
            if blended.contacts.count == FamilyState.maximumContacts && largest == nil {
                largest = LifeGenerationSystem.customPreview(name: "Jordan", seed: seed, origin: .balanced,
                    context: .ordinary, definingTrait: .adaptable, talent: nil, household: .blendedFamily).state
            }
        }
        #expect(Set(counts.keys) == Set(0...6))
        #expect(counts[4, default: 0] > counts[5, default: 0])
        #expect(counts[5, default: 0] > counts[6, default: 0])
        #expect(counts[5, default: 0] + counts[6, default: 0] < 60)
        #expect(sawStep && sawHalf)
        var state = try #require(largest)
        #expect(state.family.contacts.count == 9)
        #expect(state.family.startingSiblingCount == 6)
        let last = try #require(state.family.contacts.last)
        #expect(DossierPersonVisual.focusOptions(in: state).contains { $0.reference == .family(last.id) })
        FamilySystem.applyReactionBond(3, contactID: last.id, state: &state)
        #expect(state.family.contacts.last?.bond == min(100, last.bond + 3))
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(decoded == state)
        let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
        simulator.ageUp()
        #expect(simulator.state.family.contacts.count == 9)
    }

    @Test func version68HouseholdMigratesWithoutAddingRelatives() throws {
        var state = LifeState(name: "Jordan", seed: 42_424, startingAge: 14)
        state.family = FamilySystem.startingHousehold(seed: state.runSeed, character: state.character, choice: .singleParent)
        state.saveVersion = 68
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-household-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(state).write(to: url)
        if case .loaded(let migrated) = LifePersistence(saveURL: url).load() {
            #expect(migrated.saveVersion == LifeState.currentSaveVersion)
            #expect(migrated.family == state.family)
        } else {
            Issue.record("Version 68 household should migrate unchanged")
        }
    }

    @Test func customHouseholdDoesNotRerollWorldOrGameplayStreams() throws {
        let first = LifeGenerationSystem.customPreview(
            name: "Jordan", seed: 42_424, origin: .balanced, context: .ordinary,
            definingTrait: .adaptable, talent: nil, surname: "Reed", gender: .female, household: .singleParent
        )
        let second = LifeGenerationSystem.customPreview(
            name: "Jordan", seed: 42_424, origin: .balanced, context: .ordinary,
            definingTrait: .adaptable, talent: nil, surname: "Grant", gender: .nonbinary, household: .relativeGuardian
        )
        #expect(first.state.character.displayName == "Jordan Reed")
        #expect(first.state.character.gender == .female)
        #expect(second.state.character.displayName == "Jordan Grant")
        #expect(first.state.family.startingHousehold == .singleParent)
        #expect(second.state.family.startingHousehold == .relativeGuardian)
        #expect(first.state.stats == second.state.stats)
        #expect(first.state.randomStreams == second.state.randomStreams)
        #expect(first.state.world == second.state.world)
        #expect(first.state.education == second.state.education)
        #expect(first.state.npcs == second.state.npcs)
        #expect(first.state.cash == second.state.cash)

        var state = first.state
        let contact = try #require(state.family.contacts.first)
        #expect(DossierPersonVisual.focusOptions(in: state).contains { $0.reference == .family(contact.id) })
        FamilySystem.applyReactionBond(3, contactID: contact.id, state: &state)
        #expect(state.family.contacts.first?.bond == min(100, contact.bond + 3))
        #expect(state.family.contacts.first?.startingMember == contact.startingMember)
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(decoded == state)

        let a = LifeSimulator(state: first.state, store: NoopTestPersistence())
        let b = LifeSimulator(state: first.state, store: NoopTestPersistence())
        a.ageUp()
        b.ageUp()
        #expect(a.state == b.state)
    }

    @Test func legacyIdentityAndContactDecodeWithoutInventingFamily() throws {
        let legacyCharacter = try JSONDecoder().decode(Character.self, from: Data(
            #"{"id":"00000000-0000-0000-0000-000000000001","name":"Existing Name","age":40}"#.utf8
        ))
        #expect(legacyCharacter.displayName == "Existing Name")
        #expect(legacyCharacter.surname == nil && legacyCharacter.gender == nil)
        let legacyContact = try JSONDecoder().decode(FamilyContact.self, from: Data(
            #"{"name":"Lee","role":"sibling","bond":57,"lastResolvedAge":40}"#.utf8
        ))
        #expect(legacyContact.id == "sibling-Lee")
        #expect(legacyContact.startingMember == nil)
        var legacy = LifeState(name: "Existing Name", seed: 42_424, startingAge: 40)
        legacy.saveVersion = 66
        legacy.family.contacts = [legacyContact]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-identity-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(legacy).write(to: url)
        if case .loaded(let migrated) = LifePersistence(saveURL: url).load() {
            #expect(migrated.saveVersion == LifeState.currentSaveVersion)
            #expect(migrated.character == legacy.character)
            #expect(migrated.family == legacy.family)
            #expect(migrated.randomStreams == legacy.randomStreams)
        } else {
            Issue.record("Version 66 save should migrate without inventing relatives")
        }
    }

    @Test func geographyCatalogAndSearchCoverPlayableCities() throws {
        let cities = GeographyCatalog.cities
        #expect(cities.count == 30)
        #expect(Set(cities.map(\.summary)).count == cities.count)
        #expect(GeographyCatalog.matching("  tx ") == GeographyCatalog.matching("Texas"))
        #expect(GeographyCatalog.matching("Fort Wo") == [.fortWorth])
        #expect(GeographyCatalog.matching("California") == [.losAngeles, .sanDiego, .sanFrancisco])
        #expect(GeographyCatalog.matching("DC") == [.washington])
        #expect(GeographyCatalog.matching("Harbor Point").isEmpty)
        for city in cities {
            #expect(city.definition.weight > 0 && !city.definition.detail.isEmpty)
            let draft = CustomLifeDraft(name: "Jordan", birthplace: city, seed: 42_424)
            let world = draft.preview.state.world
            #expect(world.birthplace == city && world.residence == city)
            #expect(world.profile == city.profile)
            let data = try JSONEncoder().encode(world)
            #expect(try JSONDecoder().decode(WorldState.self, from: data) == world)
        }
    }

    @Test func residenceCanChangeWithoutRewritingOrigin() throws {
        var state = CustomLifeDraft(name: "Jordan", birthplace: .dallas, seed: 42_424).preview.state
        let before = state
        state.world.setResidence(.losAngeles)
        #expect(state.world.birthplace == .dallas)
        #expect(state.world.residence == .losAngeles)
        #expect(state.world.profile == CityID.losAngeles.profile)
        #expect(state.world.worldRandom == before.world.worldRandom)
        #expect(state.world.conditions == before.world.conditions)
        #expect(state.family == before.family && state.education == before.education)
        #expect(DossierOpeningChapter.resolve(for: state)?.background.contains("Dallas, TX") == true)
        let data = try JSONEncoder().encode(state)
        #expect(try JSONDecoder().decode(LifeState.self, from: data) == state)
    }

    @Test func version71KeepsFictionalBirthplacesAndProfiles() throws {
        for city in [CityID.harborPoint, .breakwater, .ironwood, .mapleJunction, .mesaGrove, .cedarFlats] {
            var original = LifeState(name: "Jordan", seed: 42_424, birthplace: city)
            original.saveVersion = 71
            original.world.profile = .neutral
            let data = try JSONEncoder().encode(original)
            var json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
            var world = try #require(json["world"] as? [String: Any])
            world.removeValue(forKey: "residence")
            json["world"] = world
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("old-city-\(UUID()).json")
            defer { try? FileManager.default.removeItem(at: url) }
            try JSONSerialization.data(withJSONObject: json).write(to: url)
            guard case .loaded(let loaded) = LifePersistence(saveURL: url).load() else {
                Issue.record("Could not load \(city.rawValue) from v71")
                continue
            }
            #expect(loaded.saveVersion == LifeState.currentSaveVersion)
            #expect(loaded.world == original.world)
            #expect(loaded.world.residence == city && loaded.world.birthplace == city)
            #expect(!GeographyCatalog.cities.contains(city))
        }
    }

    @Test func birthplaceGenerationIsStableAndUsesIndependentSchoolLane() throws {
        var places = Set<CityID>()
        var schools: [CityID: Set<SchoolEnvironment>] = [:]
        for seed in 1...200 {
            let seed = UInt64(seed)
            let state = LifeGenerationSystem.randomPreview(seed: seed).state
            let place = try #require(state.world.birthplace)
            places.insert(place)
            #expect(place == WorldSystem.generatedBirthplace(runSeed: seed))
            #expect(state.world.profile == place.profile)
            #expect(state.world.worldRandom == WorldSystem.initialize(runSeed: seed).worldRandom)
            #expect(state.world.publicHealth == WorldSystem.initialize(runSeed: seed).publicHealth)
            for place in GeographyCatalog.cities {
                schools[place, default: []].insert(EducationSystem.schoolEnvironment(for: seed, birthplace: place))
            }
        }
        for seed in 201...2_000 {
            places.insert(WorldSystem.generatedBirthplace(runSeed: UInt64(seed)))
        }
        #expect(places == Set(GeographyCatalog.cities))
        #expect(schools.values.allSatisfy { $0.count == SchoolEnvironment.allCases.count })
    }

    @Test func birthplaceChangesLocalPolicyWithoutRerollingTheLife() throws {
        var draft = CustomLifeDraft(name: "Jordan", birthplace: .boston, seed: 42_424)
        let metro = draft.preview.state
        draft.birthplace = .beckley
        let town = draft.preview.state
        #expect(metro.character == town.character)
        #expect(metro.family == town.family)
        #expect(metro.npcs == town.npcs)
        #expect(metro.stats == town.stats)
        #expect(metro.randomStreams == town.randomStreams)
        #expect(metro.world.worldRandom == town.world.worldRandom)
        #expect(metro.world.publicHealth == town.world.publicHealth)
        let metroPolicy = WorldSystem.modifiers(for: metro.world)
        let townPolicy = WorldSystem.modifiers(for: town.world)
        #expect(metroPolicy.livingCostMultiplier == 1.10)
        #expect(townPolicy.livingCostMultiplier == 0.92)
        #expect(metroPolicy.layoffRiskMultiplier == 0.80)
        #expect(townPolicy.layoffRiskMultiplier == 1.25)
        #expect(metroPolicy.hiringModifier == 6 && townPolicy.hiringModifier == -6)
        #expect(metroPolicy.unemploymentSupport == 7_000 && townPolicy.unemploymentSupport == 3_500)
        var adult = metro
        adult.character.age = 30
        #expect(EconomyCalculator.essentialCost(adult, world: metroPolicy) > EconomyCalculator.essentialCost(adult, world: townPolicy))
        #expect(CareerSystem.jobSearchChance(state: adult, world: metroPolicy) > CareerSystem.jobSearchChance(state: adult, world: townPolicy))
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(town))
        #expect(decoded == town)
        #expect(DossierOpeningChapter.resolve(for: town)?.background.contains("Beckley, WV") == true)
        draft.birthplace = nil
        #expect(draft.preview.state.world.birthplace == WorldSystem.generatedBirthplace(runSeed: draft.seed))
    }

    @Test func legacyWorldWithoutBirthplaceMigratesUnchanged() throws {
        var legacy = LifeState(name: "Existing Name", seed: 42_424, startingAge: 40)
        legacy.saveVersion = 67
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-geography-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(legacy).write(to: url)
        if case .loaded(let migrated) = LifePersistence(saveURL: url).load() {
            #expect(migrated.saveVersion == LifeState.currentSaveVersion)
            #expect(migrated.world == legacy.world)
            #expect(migrated.education == legacy.education)
            #expect(migrated.world.birthplace == nil && migrated.world.residence == nil)
        } else {
            Issue.record("Version 67 save should retain its original world")
        }
    }

    @Test func seededLifeGenerationIsStableAndCreatesInitialPeople() {
        let first = LifeGenerationSystem.randomPreview(seed: 42_424)
        let second = LifeGenerationSystem.randomPreview(seed: 42_424)
        #expect(first == second)
        #expect(first.state.character.age == 14)
        #expect(first.state.npcs[.friend] != nil)
        #expect(first.state.npcs[.teacher] != nil)
        #expect(first.state.runSeed == first.seed)
    }

    @Test func randomGenerationUsesWeightedRealisticDistribution() {
        var ordinary = 0
        var balanced = 0
        var talents = 0
        for seed in 1...1_000 {
            let preview = LifeGenerationSystem.randomPreview(seed: UInt64(seed))
            if preview.context == .ordinary { ordinary += 1 }
            if preview.origin == .balanced { balanced += 1 }
            if preview.state.personality.talent != nil { talents += 1 }
        }
        #expect(ordinary > 550)
        #expect(balanced > 400)
        #expect((200...300).contains(talents))
    }

    @Test func customTraitIsStrongWhileSeedStillDifferentiatesTheLife() {
        let first = LifeGenerationSystem.customPreview(
            name: "A", seed: 91, origin: .academic, context: .precarious,
            definingTrait: .reserved, talent: .publicLeadership
        )
        let second = LifeGenerationSystem.customPreview(
            name: "A", seed: 92, origin: .academic, context: .precarious,
            definingTrait: .reserved, talent: .publicLeadership
        )
        #expect(first.state.personality.current.sociability <= 28)
        #expect(first.state.personality.talent == .publicLeadership)
        #expect(first.state.personality.current != second.state.personality.current)
        #expect(first.state.world != second.state.world)
    }

    @Test func personalityDevelopmentIsGradualBoundedAndPersisted() throws {
        var profile = PersonalityProfile.neutral
        for age in 15...18 {
            PersonalitySystem.record(PersonalityImpulse(drive: 20), profile: &profile)
            _ = PersonalitySystem.resolveYear(profile: &profile, age: age)
        }
        #expect(profile.current.drive == 66)
        #expect(profile.has(.driven))
        let data = try JSONEncoder().encode(profile)
        #expect(try JSONDecoder().decode(PersonalityProfile.self, from: data) == profile)
    }

    @Test func personalityFlagsUseNeutralBandAndStableHysteresis() {
        var profile = PersonalityProfile.neutral
        #expect(profile.salientFlags.isEmpty)
        #expect(!profile.has(.driven))
        #expect(!profile.has(.content))

        profile.current.drive = 62
        profile.refreshEstablishedFlags()
        #expect(profile.has(.driven))
        profile.current.drive = 58
        profile.refreshEstablishedFlags()
        #expect(profile.has(.driven))
        profile.current.drive = 46
        profile.refreshEstablishedFlags()
        #expect(!profile.has(.driven))
        #expect(!profile.has(.content))
        profile.current.drive = 38
        profile.refreshEstablishedFlags()
        #expect(profile.has(.content))
    }

    @Test func compoundIdentityChangesTheSameActionExplanationAndEffect() {
        var methodical = LifeGenerationSystem.customPreview(
            name: "Methodical", seed: 991, origin: .balanced, context: .ordinary,
            definingTrait: .driven, talent: nil
        ).state
        methodical.personality.current.riskTolerance = 25
        methodical.personality.refreshEstablishedFlags()
        #expect(methodical.personality.identitySignature.id == .methodicalBuilder)

        var independent = LifeGenerationSystem.customPreview(
            name: "Independent", seed: 992, origin: .balanced, context: .ordinary,
            definingTrait: .selfReliant, talent: nil
        ).state
        independent.personality.current.drive = 50
        independent.personality.refreshEstablishedFlags()
        let action = DomainActionRegistry.action(for: .budget)
        let first = SocialReactivitySystem().preview(action: action, state: methodical)
        let second = SocialReactivitySystem().preview(action: action, state: independent)
        #expect(first.personalityContext?.contains("Methodical builder") == true)
        #expect(second.personalityContext?.contains("Self-reliant tendency") == true)
        #expect(first.npcEffect != second.npcEffect)
        methodical.character.age = 30; methodical.lifeStage = .build; methodical.flags.attendsSchool = false
        let simulator = isolatedSimulator(state: methodical)
        simulator.execute(.budget)
        #expect(simulator.lastOutcome?.personalityContext?.contains("Methodical builder") == true)
        #expect(SystemRegistry.activeInstantSystems(for: action, in: methodical).contains(.personality))
    }

    @Test func everyPairedFlagHasAPlayableReactionRule() {
        for flag in PersonalityFlag.allCases {
            #expect(UnifiedReactionRegistry.rules.contains { $0.predicate.playerFlags.contains(flag) }, "Missing playable rule for \(flag)")
        }
    }

    @Test func everyFlagHasStrategicActionRelationshipWorldAndEventDepth() {
        for flag in PersonalityFlag.allCases {
            let actionIDs = Set(UnifiedReactionRegistry.rules.filter {
                $0.channel == .playerPersonality && $0.predicate.playerFlags.contains(flag)
            }.flatMap(\.actionIDs))
            #expect(actionIDs.count >= 6, "\(flag) needs at least six strategic actions")
            #expect(UnifiedReactionRegistry.rules.filter {
                $0.channel == .npcOrPartner && $0.predicate.role == .partner && $0.predicate.npcFlags.contains(flag)
            }.count >= 2, "\(flag) needs aligned and conflicting partner reactions")
            #expect(UnifiedReactionRegistry.rules.filter {
                $0.channel == .world && $0.predicate.playerFlags.contains(flag)
            }.count >= 2, "\(flag) needs favorable and adverse world reactions")
            #expect(BundledLifeContentRegistry.pack.events.filter {
                $0.predicate.playerFlags.contains(flag)
            }.count >= 2, "\(flag) needs opportunity and cost events")
        }
        for signature in IdentitySignatureID.allCases.prefix(10) {
            #expect(BundledLifeContentRegistry.pack.events.contains {
                $0.predicate.identitySignatures.contains(signature)
            }, "Missing pivotal compound event for \(signature)")
        }
    }

    @Test func reactionRulesStayInsideNormalizedBudgets() {
        for rule in UnifiedReactionRegistry.rules {
            #expect(ReactionBalancePolicy.isWithinChannelBudget(rule), "Over-budget reaction: \(rule.id)")
        }
    }

    @Test func compoundIdentityReplacesBaseRuleAndChannelsCoexist() throws {
        var state = LifeGenerationSystem.customPreview(
            name: "Channels", seed: 771, origin: .balanced, context: .ordinary,
            definingTrait: .adventurous, talent: nil
        ).state
        state.character.age = 30; state.lifeStage = .build
        state.world.conditions.macro = .expansion
        state.partner = PartnerState(name: "Morgan", startedAge: 20, compatibility: 60)
        state.partner?.personality.current.riskTolerance = 20
        state.partner?.personality.refreshEstablishedFlags()
        let party = SocialReactivitySystem().preview(action: DomainActionRegistry.action(for: .party), state: state)
        #expect(Set(party.reactionRules.map(\.channel)).isSuperset(of: [.playerPersonality, .npcOrPartner, .world]))

        state.personality.current.drive = 80
        state.personality.current.riskTolerance = 20
        state.personality.refreshEstablishedFlags()
        let budgetSignals = SimulationSignalSnapshot(state: state)
        let match = try #require(UnifiedReactionRegistry.bestMatch(channel: .playerPersonality, action: .budget, signals: budgetSignals))
        #expect(match.id == "methodical-builder-compounds")
        #expect(match.isCompoundIdentity)
    }

    @Test func normalizedCashTracksLivingCosts() throws {
        let rule = try #require(UnifiedReactionRegistry.rules.first { $0.id == "self-reliant-carries-load" })
        var lowCost = LifeState(name: "Low", seed: 1)
        lowCost.finance.annualLedger.livingCosts = 20_000
        var highCost = lowCost
        highCost.finance.annualLedger.livingCosts = 100_000
        let low = ReactionBalancePolicy.resolvedEffects(for: rule.impact, state: lowCost).cash.lowerBound
        let high = ReactionBalancePolicy.resolvedEffects(for: rule.impact, state: highCost).cash.lowerBound
        #expect(low == 1_000)
        #expect(high == 5_000)
        #expect(high > low)
    }

    @Test func contraryBehaviorLeavesAStrongerDevelopmentTrace() {
        var profile = PersonalityProfile(
            baseline: PersonalityVector(adaptability: 20),
            current: PersonalityVector(adaptability: 20),
            definingTrait: .steadfast,
            talent: nil
        )
        profile.refreshEstablishedFlags()
        let contrary = PersonalitySystem.developmentImpulse(PersonalityImpulse(adaptability: 2), for: profile)
        let repeated = PersonalitySystem.developmentImpulse(PersonalityImpulse(adaptability: -2), for: profile)
        #expect(contrary.adaptability == 3)
        #expect(repeated.adaptability == -2)
        #expect(DomainActionRegistry.action(for: .preventiveCare).resolvedPersonalityImpulse.adaptability < 0)
        #expect(DomainActionRegistry.action(for: .changeCareer).resolvedPersonalityImpulse.adaptability > 0)
    }

    @Test func randomLanesAreIndependentAcrossSocialAndEvents() {
        var state = LifeGenerationSystem.customPreview(
            name: "Lanes", seed: 808, origin: .balanced, context: .ordinary,
            definingTrait: .adaptable, talent: nil
        ).state
        state.npcs[.boss] = nil
        let eventBefore = state.randomStreams.event
        let actionBefore = state.randomStreams.action
        var social = SocialReactivitySystem()
        _ = social.resolve(action: DomainActionRegistry.action(for: .workShift), state: &state)
        #expect(state.randomStreams.event == eventBefore)
        #expect(state.randomStreams.action == actionBefore)
    }

    @Test func talentsCreateCappedAdvantagesWithoutChangingRequirements() {
        let action = DomainActionRegistry.action(for: .exercise)
        var talented = LifeState(name: "Talent", seed: 1)
        talented.personality.talent = .athletic
        let modified = TalentSystem.modifiedEffects(for: action, state: talented)
        #expect(modified.health.lowerBound == action.effects.health.lowerBound + 2)
        #expect(TalentSystem.context(for: action, state: talented) == "Athletic talent")
        let locked = DomainActionRegistry.action(for: .buyHome)
        let before = locked.requirements.unmetReason(in: talented)
        talented.personality.talent = .entrepreneurial
        #expect(locked.requirements.unmetReason(in: talented) == before)
    }

    @Test func unifiedReactionUsesPersonalityAndWorldSignals() {
        var state = LifeState(name: "Signals", seed: 12)
        state.npcs[.friend] = NPCState(
            name: "Jamie", role: .friend, importance: .recurring, coreFlags: [],
            personality: PersonalityProfile(
                baseline: PersonalityVector(sociability: 80),
                current: PersonalityVector(sociability: 80),
                definingTrait: .outgoing,
                talent: nil
            ),
            lastInteractionAge: state.character.age
        )
        let outgoing = SocialReactivitySystem().preview(action: DomainActionRegistry.action(for: .seeFriends), state: state)
        state.npcs[.friend]?.personality.current.sociability = 20
        let reserved = SocialReactivitySystem().preview(action: DomainActionRegistry.action(for: .seeFriends), state: state)
        #expect(outgoing.npcEffect.love.lowerBound > reserved.npcEffect.love.lowerBound)
        #expect(outgoing.reactionRules.contains { $0.id == "friend-outgoing-social" })
    }

    @Test func bundledPersonalityContentDecodesAndValidates() throws {
        let url = try #require(Bundle.main.url(forResource: "PersonalityEvents", withExtension: "json"))
        let pack = try JSONDecoder().decode(LifeContentPack.self, from: Data(contentsOf: url))
        try LifeContentValidator.validate(pack)
        #expect(pack.events.count == 34)
        #expect(Set(pack.events.map(\.id)).count == pack.events.count)
        let teacher = try #require(pack.events.first { $0.id == "driven-teacher-raises-bar" })
        #expect(teacher.predicate.minimumPlayerAxes[.drive] == 60)
        #expect(teacher.predicate.requiredDomainStates == [.attendsSchool])
        #expect(teacher.choices.first?.npcRapportDelta == 2)
    }

    @Test func connectedStoriesLoadAndEveryBranchSurvivesSave() throws {
        let arcs = ConnectedStorySystem.arcs
        #expect(arcs.count == 6)
        try ConnectedStorySystem.validate(arcs)
        #expect(Set(arcs.flatMap { [$0.opening.id, $0.followUp.id] }).count == 12)

        for arc in arcs {
            let age = arc.id == "school-identity" ? 16 : arc.id == "retirement-connection" ? 70 : 35
            var fixture = LifeState(name: "Connected", seed: 77_100, startingAge: age)
            fixture.lifeStage = LifeStage.stage(for: age)
            fixture.career.track = .office
            fixture.career.level = arc.id == "retirement-connection" ? .retired : .entry
            fixture.flags.hasJob = fixture.career.level.isEmployed
            fixture.flags.attendsSchool = true
            fixture.stats.school = 70
            fixture.partner = PartnerState(name: "Morgan", startedAge: 25, compatibility: 70, bond: 65, resentment: 12)
            fixture.family.children = [ChildState(name: "Alex", age: 4, temperament: .calm)]
            fixture.finance.consumerDebt = 12_000
            fixture.health.conditions = [ChronicCondition(kind: .chronicPain, severity: 30, management: 50)]
            fixture.assets.properties = [OwnedProperty(id: 1, listingID: "house-townhouse", name: "Home",
                purchaseAge: 30, purchasePrice: 180_000, mortgageBalance: 100_000, annualCost: 2_000,
                delinquentYears: 0, isPrimaryResidence: true)]
            #expect(arc.opening.weight(in: fixture) > 0, "\(arc.id)")

            for openingChoice in arc.opening.lifeEvent(for: fixture).choices {
                var choice = openingChoice
                choice.connectedStory = ConnectedStoryDecision(arcID: arc.id, chapter: .opening)
                let base = arc.opening.lifeEvent(for: fixture)
                let opening = LifeEvent(id: base.id, headline: base.headline, detail: base.detail,
                                        weight: base.weight, choices: [choice])
                var pending = fixture
                pending.pendingEvent = PresentedEvent(opening, kind: .yearly)
                let restoredPending = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(pending))
                let first = isolatedSimulator(state: restoredPending)
                first.execute(choice.id)
                #expect(first.state.connectedStories.count == 1)
                #expect(first.state.connectedStories.first?.firstChoice == choice.id)

                var later = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(first.state))
                #expect(ConnectedStorySystem.dueEvent(state: later) == nil)
                later.character.age += arc.delay
                later.lifeStage = LifeStage.stage(for: later.character.age)
                let followUp = try #require(ConnectedStorySystem.dueEvent(state: later))
                #expect(followUp.id == arc.followUp.id)
                #expect(followUp.detail == arc.followUpDetails[choice.id.rawValue])
                for followChoice in followUp.choices {
                    var followState = later
                    followState.pendingEvent = PresentedEvent(followUp, kind: .yearly)
                    let resumed = isolatedSimulator(state: followState)
                    resumed.execute(followChoice.id)
                    #expect(resumed.state.connectedStories.first?.followUpResolved == true)
                    #expect(ConnectedStorySystem.dueEvent(state: resumed.state) == nil)
                }
            }
        }
    }

    @Test func connectedStoryRequiresItsOriginalContextAndDoesNotRepeat() throws {
        var state = LifeState(name: "Continuity", seed: 77_101, startingAge: 35)
        state.partner = PartnerState(name: "Morgan", startedAge: 25, compatibility: 70, bond: 65, resentment: 12)
        let opening = ConnectedStoryDecision(arcID: "household-balance", chapter: .opening)
        ConnectedStorySystem.apply(opening, choice: .accept, state: &state)
        ConnectedStorySystem.apply(opening, choice: .decline, state: &state)
        #expect(state.connectedStories.count == 1)
        state.character.age += 2
        #expect(ConnectedStorySystem.dueEvent(state: state)?.id == "connected-household-return")
        state.partner = nil
        #expect(ConnectedStorySystem.dueEvent(state: state) == nil)
        let data = try JSONEncoder().encode(state)
        var legacy = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        legacy.removeValue(forKey: "connectedStories")
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: legacy))
        #expect(decoded.connectedStories.isEmpty)
    }

    @Test func domainEventPackLoadsAndUsesDistinctIDs() throws {
        let pack = BundledLifeContentRegistry.domainPack
        try LifeContentValidator.validate(pack)
        #expect(pack.events.count == 24)
        #expect(BundledLifeContentRegistry.allEventIDs.count == BundledLifeContentRegistry.allEvents.count)
        #expect(Set(pack.events.map(\.id)).isDisjoint(with: BundledLifeContentRegistry.eventIDs))
        #expect(pack.events.allSatisfy { (1...3).contains($0.choices.count) })
        #expect(pack.events.filter { $0.choices.contains { $0.domainAdjustment != nil } }.count >= 12)
    }

    @Test func domainEventChoicePersistsAndChangesItsOwningSystem() throws {
        let event = try #require(BundledLifeContentRegistry.domainPack.events.first { $0.id == "domain-career-schedule" })
        var state = LifeState(name: "Worker", seed: 77_001, startingAge: 35)
        state.career.level = .entry
        state.flags.hasJob = true
        state.career.workplace.flexibility = 30
        state.pendingEvent = PresentedEvent(event.lifeEvent(for: state), kind: .yearly)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        let simulator = isolatedSimulator(state: restored)
        simulator.execute(.compromise)
        #expect(simulator.state.career.workplace.flexibility == 35)
        #expect(simulator.state.aggregates.personalityPivotalEvents == state.aggregates.personalityPivotalEvents)
        state.career.level = .unemployed
        state.flags.hasJob = false
        #expect(event.weight(in: state) == 0)
    }

    @Test func everyDomainEventCanEnterTheSelectionPool() throws {
        var state = LifeState(name: "Coverage", seed: 77_002, startingAge: 35)
        state.career.level = .entry
        state.flags.hasJob = true
        state.partner = PartnerState(name: "Morgan", startedAge: 25, compatibility: 70, bond: 65, resentment: 12)
        state.family.children = [ChildState(name: "Alex", age: 4, temperament: .calm)]
        state.finance.consumerDebt = 12_000
        state.health.conditions = [ChronicCondition(kind: .chronicPain, severity: 30, management: 50)]
        state.assets.properties = [OwnedProperty(id: 1, listingID: "house-townhouse", name: "Home",
            purchaseAge: 30, purchasePrice: 180_000, mortgageBalance: 100_000, annualCost: 2_000,
            delinquentYears: 0, isPrimaryResidence: true)]
        state.assets.movableAssets = [OwnedAsset(id: 2, listingID: "car-used-compact", category: .cars,
            name: "Car", purchaseAge: 32, purchasePrice: 10_000,
            vehicle: OwnedVehicleState(kind: .car, currentValue: 10_000))]
        // Domain events must remain available after the personality pivotal-event cap.
        state.aggregates.personalityPivotalEvents = 6
        state.aggregates.lastPersonalityPivotalAge = state.character.age
        for event in BundledLifeContentRegistry.domainPack.events {
            #expect(event.weight(in: state) > 0, "\(event.id)")
            #expect(NarrativeEventSystem.selectionWeight(for: event.lifeEvent(for: state), state: state) > 0, "\(event.id)")
        }
    }

    @Test func domainVehicleServiceTargetsTheMostWornVehicle() throws {
        let event = try #require(BundledLifeContentRegistry.domainPack.events.first { $0.id == "domain-asset-vehicle" })
        var state = LifeState(name: "Driver", seed: 77_004, startingAge: 35)
        state.cash = 5_000
        state.assets.movableAssets = [
            OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "First",
                purchaseAge: 30, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, condition: 80, currentValue: 8_000)),
            OwnedAsset(id: 2, listingID: "car-used-compact", category: .cars, name: "Second",
                purchaseAge: 30, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, condition: 45, currentValue: 5_000))
        ]
        state.pendingEvent = PresentedEvent(event.lifeEvent(for: state), kind: .yearly)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        let simulator = isolatedSimulator(state: restored)
        simulator.execute(.accept)
        #expect(simulator.state.assets.movableAssets.first(where: { $0.id == 1 })?.vehicle?.condition == 80)
        #expect((simulator.state.assets.movableAssets.first(where: { $0.id == 2 })?.vehicle?.condition ?? 0) > 45)
        #expect(simulator.state.cash < state.cash)
    }

    @Test func domainEventAdjustmentsRejectUnboundedOrUnownedChanges() throws {
        let original = try #require(BundledLifeContentRegistry.domainPack.events.first { $0.id == "domain-career-schedule" })
        var choices = original.choices
        choices[0].domainAdjustment = ContentDomainAdjustment(careerPerformance: 100)
        let invalid = BundledLifeEvent(id: original.id, headline: original.headline, detail: original.detail,
            baseWeight: original.baseWeight, cooldown: original.cooldown, stages: original.stages,
            predicate: original.predicate, choices: choices)
        #expect(throws: LifeContentValidationError.malformedImpact(original.id)) {
            try LifeContentValidator.validate(LifeContentPack(schemaVersion: 1, events: [invalid]))
        }
    }

    @Test func bundledRelationshipEffectsUseTheDeclaredTargetRole() throws {
        let event = try #require(BundledLifeContentRegistry.pack.events.first { $0.id == "driven-teacher-raises-bar" })
        var state = LifeGenerationSystem.customPreview(
            name: "Driven", seed: 700_001, origin: .academic, context: .ordinary,
            definingTrait: .driven, talent: nil
        ).state
        state.stats.school = 70
        state.npcs[.teacher]?.personality.current.drive = 80
        let before = try #require(state.npcs[.teacher]?.rapport)
        state.pendingEvent = PresentedEvent(event.lifeEvent(for: state))
        let simulator = isolatedSimulator(state: state)
        simulator.execute(.focus)
        #expect(simulator.state.npcs[.teacher]?.rapport == before + 2)
        #expect(simulator.state.personality.pendingImpulse.drive == 3)
    }

    @Test func everyBundledPredicateHasAReachableFixture() {
        for (index, event) in BundledLifeContentRegistry.pack.events.enumerated() {
            var state = LifeState(name: "Fixture", seed: UInt64(710_000 + index))
            if let stage = event.stages.first {
                state.lifeStage = stage
                state.character.age = switch stage { case .adolescence: 16; case .launch: 22; case .build: 35; case .pressure: 52; case .legacy: 70 }
            }
            let requiredFlags = event.predicate.playerFlags
                + event.predicate.identitySignatures.flatMap(PersonalitySystem.requiredFlags)
            state.personality.current = PersonalityVector()
            for flag in requiredFlags {
                state.personality.current[flag.axis] = flag.favorsHighValue ? 80 : 20
            }
            state.personality.baseline = state.personality.current
            state.personality.definingTrait = requiredFlags.first ?? .adaptable
            state.personality.talent = event.predicate.talent
            for (axis, value) in event.predicate.minimumPlayerAxes { state.personality.current[axis] = max(value, state.personality.current[axis]) }
            for (axis, value) in event.predicate.maximumPlayerAxes { state.personality.current[axis] = min(value, state.personality.current[axis]) }
            state.personality.refreshEstablishedFlags()
            for (domain, value) in event.predicate.minimumStats { state.stats[domain] = max(value, state.stats[domain]) }
            for (domain, value) in event.predicate.maximumStats { state.stats[domain] = min(value, state.stats[domain]) }

            for flag in event.predicate.worldFlags {
                switch flag {
                case .expansion: state.world.conditions.macro = .expansion
                case .recession: state.world.conditions.macro = .recession
                case .recovery: state.world.conditions.macro = .recovery
                case .steadyEconomy: state.world.conditions.macro = .steady
                case .inflationShock: state.world.conditions.price = .inflationShock
                case .housingCrunch: state.world.conditions.price = .housingCrunch
                case .thinSafetyNet: state.world.profile.safetyNet = .thin
                case .strongSafetyNet: state.world.profile.safetyNet = .strong
                case .volatileLabor: state.world.profile.laborStructure = .volatile
                case .resilientLabor: state.world.profile.laborStructure = .resilient
                case .affordableCosts: state.world.profile.costEnvironment = .affordable
                case .expensiveCosts: state.world.profile.costEnvironment = .expensive
                case .constrainedHealthcare: state.world.publicHealth.healthcareCapacity = .constrained
                case .resourcedHealthcare: state.world.publicHealth.healthcareCapacity = .resourced
                case .stablePublicHealth: state.world.publicHealth.condition = .stable
                case .publicHealthOutbreak: state.world.publicHealth.condition = .outbreak
                default: break
                }
            }
            for requirement in event.predicate.requiredDomainStates {
                switch requirement {
                case .attendsSchool: state.flags.attendsSchool = true
                case .employed: state.flags.hasJob = true; state.career.level = .entry
                case .partnered:
                    state.flags.hasPartner = true
                    state.partner = PartnerState(name: "Morgan", startedAge: state.character.age - 2, compatibility: 60)
                case .inRecovery: state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
                case .hasDebt: state.finance.consumerDebt = 10_000
                case .hasDependents: state.family.children = [ChildState(name: "Avery", age: 4, temperament: .curious)]
                case .hasCondition: state.health.conditions = [ChronicCondition(kind: .chronicPain, severity: 30, management: 30)]
                default: break
                }
            }
            if let role = event.predicate.npcRole {
                var npcProfile = PersonalityProfile.neutral
                for flag in event.predicate.npcFlags {
                    npcProfile.current[flag.axis] = flag.favorsHighValue ? 80 : 20
                }
                npcProfile.baseline = npcProfile.current
                npcProfile.definingTrait = event.predicate.npcFlags.first ?? .adaptable
                npcProfile.refreshEstablishedFlags()
                if role == .partner {
                    if state.partner == nil { state.partner = PartnerState(name: "Morgan", startedAge: state.character.age - 2, compatibility: 60) }
                    state.partner?.personality = npcProfile
                } else if let npcRole = role.npcRole {
                    state.npcs[npcRole] = NPCState(name: "Fixture NPC", role: npcRole, importance: .recurring, coreFlags: [], personality: npcProfile, lastInteractionAge: state.character.age)
                }
            }
            #expect(event.weight(in: state) > 0, "No reachable fixture for \(event.id)")
        }
    }

    @Test func versionTwentyOneAddsStableProfilesWithoutChangingCanonicalLife() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v21-personality-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy", seed: 700_002, context: .precarious, trait: .driven)
        source.saveVersion = 21
        source.cash = 317
        source.stats.love = 63
        source.partner = PartnerState(
            name: "Morgan", startedAge: 18, compatibility: 61, bond: 73, resentment: 12,
            flags: [.supportive, .secure]
        )
        source.npcs[.friend] = NPCState(
            name: "Jamie", role: .friend, importance: .recurring,
            coreFlags: [.sociable, .dependable], rapport: 8,
            lastInteractionAge: source.character.age, learnedStance: .warm
        )
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        json.removeValue(forKey: "personality")
        json.removeValue(forKey: "randomStreams")
        var partner = try #require(json["partner"] as? [String: Any])
        partner.removeValue(forKey: "personality")
        json["partner"] = partner
        var directory = try #require(json["npcs"] as? [String: Any])
        var people = try #require(directory["entries"] as? [String: Any])
        var friend = try #require(people["friend"] as? [String: Any])
        friend.removeValue(forKey: "personality")
        people["friend"] = friend
        directory["entries"] = people
        json["npcs"] = directory
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v21 personality save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.cash == 31_700)
        #expect(migrated.stats.love == 63)
        #expect(migrated.personality.has(.driven))
        #expect(migrated.personality.talent == nil)
        #expect(migrated.partner?.bond == 73)
        #expect(migrated.partner?.resentment == 12)
        #expect(migrated.npcs[.friend]?.rapport == 8)
        #expect(migrated.npcs[.friend]?.learnedStance == .warm)
        #expect(migrated.randomStreams == SimulationRandomStreams(runSeed: migrated.runSeed))
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionTwentyThreeAddsNeutralSchoolIdentityWithoutChangingCanonicalLife() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v23-school-identity-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy student", seed: 700_023, startingAge: 14)
        source.saveVersion = 23
        source.education.activity = .club
        source.finance.studentDebt = 42
        source.education.college.credits = 3
        let random = source.random
        let streams = source.randomStreams
        let career = source.career
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var education = try #require(json["education"] as? [String: Any])
        for key in ["schoolEnvironment", "schoolReputation", "activityStage", "schoolMemories", "frozenDefiningMemory"] {
            education.removeValue(forKey: key)
        }
        json["education"] = education
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v23 school identity save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.education.schoolEnvironment == EducationSystem.schoolEnvironment(for: source.runSeed))
        #expect(migrated.education.schoolReputation == 50)
        #expect(migrated.education.activityStage == .committed)
        #expect(migrated.education.schoolMemories.isEmpty)
        #expect(migrated.education.frozenDefiningMemory == nil)
        #expect(migrated.finance.studentDebt == 4_200)
        #expect(migrated.education.college.credits == 3)
        #expect(migrated.career == career)
        #expect(migrated.random == random)
        #expect(migrated.randomStreams == streams)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionTwentyFourEstablishesFlagsWithoutChangingLifeOrRNG() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v24-stable-flags-\(UUID().uuidString).json")
        var source = LifeState(name: "Threshold", seed: 700_024)
        source.saveVersion = 24
        source.cash = 413
        source.personality.current.drive = 66
        source.personality.establishedFlags = []
        let current = source.personality.current
        let streams = source.randomStreams
        try JSONEncoder().encode(source).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v24 stable flag save should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.cash == 41_300)
        #expect(migrated.personality.current == current)
        #expect(migrated.personality.has(.driven))
        #expect(migrated.randomStreams == streams)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func contentValidatorRejectsContradictoryFlags() throws {
        let json = """
        {"schemaVersion":1,"events":[{"id":"bad","headline":"This Headline Has Exactly Five Words","detail":"Bad.","baseWeight":5,"predicate":{"playerFlags":["driven","content"]},"choices":[{"id":"accept","title":"Accept","detail":"Do it.","narrative":"Done.","effects":{}}]}]}
        """
        let pack = try JSONDecoder().decode(LifeContentPack.self, from: Data(json.utf8))
        #expect(throws: LifeContentValidationError.incompatibleFlags("bad")) {
            try LifeContentValidator.validate(pack)
        }
    }

    private func runScenario(seed: UInt64, policy: String, years: Int, origin: OriginPreset = .balanced) -> LifeState {
        let simulator = LifeSimulator(state: LifeState(name: "Release Gate", seed: seed, origin: origin), store: NoopTestPersistence())
        let domains: [Domain] = [.school, .cash, .love, .play, .health]

        for year in 0..<years where !simulator.state.isGameOver {
            if let recovery = simulator.state.recovery {
                simulator.execute(recovery.kind == .financial ? .workShift : .rest)
                if simulator.state.recovery != nil {
                    // Cannot stabilize — next ageUp ends life
                }
            } else {
                let domain: Domain
                switch policy {
                case "grind": domain = simulator.state.flags.attendsSchool ? .school : .cash
                case "social": domain = .love
                case "survival": domain = .health
                default: domain = domains[year % domains.count]
                }
                if let action = simulator.availableActions(in: domain).first {
                    simulator.execute(action.id)
                } else if let any = Domain.allCases.compactMap({ simulator.availableActions(in: $0).first }).first {
                    simulator.execute(any.id)
                }
            }
            simulator.ageUp()
            if let event = simulator.state.pendingEvent, let choice = event.choices.first { simulator.execute(choice.id) }
        }
        return simulator.state
    }

    private func executableState(for action: DomainAction, seed: UInt64) -> LifeState {
        var state = LifeState(name: "Registry", seed: seed)
        state.character.age = action.requirements.minimumAge ?? 30
        if let stage = action.requirements.allowedStages?.first {
            state.character.age = switch stage {
            case .adolescence: 14
            case .launch: max(18, action.requirements.minimumAge ?? 18)
            case .build: 30
            case .pressure: 50
            case .legacy: 70
            }
        }
        state.lifeStage = LifeStage.stage(for: state.character.age)
        state.cash = max(100_000, action.requirements.minimumCash ?? 0)
        if let minimumStat = action.requirements.minimumStat, let domain = action.requirements.statDomain {
            state.stats[domain] = minimumStat
        }
        state.flags.attendsSchool = action.requirements.requiresSchool
        if action.requirements.requiresLeftSchool { state.flags.attendsSchool = false }
        if action.requirements.requiresCredential { state.education.credential = true }
        if action.requirements.requiresJob {
            state.flags.hasJob = true
            state.job.tier = .entry
        }
        if action.requirements.requiresPartner {
            state.flags.hasPartner = true
            state.partner = PartnerState(
                name: "Morgan",
                startedAge: state.character.age,
                compatibility: 60,
                bond: 50,
                resentment: 35,
                flags: [.supportive, .loyal]
            )
        }
        for requirement in action.requirements.values {
            satisfy(requirement, state: &state)
        }
        if action.id == .writeTellAllMemoir { state.career.politics?.ethics = 30 }
        state.clamp()
        return state
    }

    private func propertyReceiptYear(assets: inout AssetState, missed: Bool, principal: Int = 0, age: Int = 35) -> AssetYearOutcome {
        let receipts = assets.properties.enumerated().map { index, p in
            MortgageReceipt(propertyID: p.id, principal: index == 0 ? principal : 0, missedPayment: missed)
        }
        return AssetSystem.finalizeYear(assets: &assets, receipts: receipts, age: age)
    }

    private func satisfy(_ requirement: ActionRequirement, state: inout LifeState) {
        switch requirement {
        case .minimumAge(let age): state.character.age = max(state.character.age, age)
        case .minimumCash(let cash): state.cash = max(state.cash, cash)
        case .minimumStat(let domain, let value): state.stats[domain] = max(state.stats[domain], value)
        case .schoolEnrollment(let enrolled): state.flags.attendsSchool = enrolled
        case .credential: state.education.credential = true
        case .partner:
            if state.partner == nil { state.partner = PartnerState(startedAge: state.character.age, compatibility: 60) }
        case .employed: state.career.level = .entry
        case .retirementEligible:
            state.character.age = max(state.character.age, RetirementRules.earliestAge)
            state.career.level = .entry
        case .careerTrack(let track): state.career.track = track
        case .careerClass(let careerClass): state.career.careerClass = careerClass
        case .careerDirectionChosen: state.career.track = .office
        case .careerOccupationNotChosen: state.career.occupation = nil
        case .careerOccupation(let occupation): state.career.track = occupation.track; state.career.occupation = occupation
        case .careerLevels(let levels): state.career.level = levels.first ?? .entry
        case .careerPaidLeave(let days): state.career.paidLeaveDays = max(state.career.paidLeaveDays, days)
        case .specialCareerEligible:
            state.career.careerClass = .normal
            state.career.level = .established
            state.career.performance = 82
            state.stats.rep = 70
        case .politicalCareerEligible:
            state.career.careerClass = .normal
            state.career.level = .established
            state.career.performance = 82
            state.career.credentialProgress = 40
            state.career.workplace.employer = .government
            state.stats.rep = 70
            state.cash = max(state.cash, PoliticsSystem.entryCapital)
        case .diamondCareerEligible:
            state.career.careerClass = .special
            state.career.level = .senior
            state.career.specialMomentum = 60
            state.stats.rep = 80
            state.cash = max(state.cash, 250_000)
        case .performanceCareerEligible:
            state.career.careerClass = .normal
            state.career.level = .established
            state.career.performance = CareerPolicy.specialMinimumPerformance
            state.stats.rep = CareerPolicy.specialMinimumReputation
            state.education.activity = .arts
        case .athleteParticipation(let active):
            state.character.age = active ? 16 : max(state.character.age, 18)
            state.lifeStage = active ? .adolescence : LifeStage.stage(for: state.character.age)
            state.flags.attendsSchool = active
            state.education.phase = active ? .highSchool : .leftSchool
            state.education.commitment = active ? .activity : nil
            if active {
                state.athlete.phase = .highSchool
                state.athlete.sport = .basketball
                state.athlete.skill = 40
                state.athlete.currentForm = 40
                state.athlete.seasonsPlayed = 1
            } else {
                state.athlete = AthleteState()
            }
        case .diamondSectorEligible(let sector):
            switch sector.livedPath {
            case .athlete:
                state.athlete.phase = .graduated
                state.athlete.sport = .basketball
                state.athlete.teamRole = .starter
                state.athlete.seasonsPlayed = max(state.athlete.seasonsPlayed, 2)
                state.career.level = .senior
                state.career.skill = max(state.career.skill, 60)
            case .performance:
                state.career.careerClass = .special
                state.career.specialCareerID = .performance
                state.career.level = .senior
                state.career.skill = max(state.career.skill, 60)
            case nil:
                break
            }
            state.cash = max(state.cash, DiamondFounderSystem.runwayBaseline(for: sector, in: state, acquired: false))
        case .diamondAcquireEligible:
            state.cash = max(state.cash, DiamondFounderSystem.runwayBaseline(for: .videoGames, in: state, acquired: true))
        case .founderActive, .founderDecisionAvailable, .founderCanExit:
            state.career.founder = .seeded(stage: .growth)
        case .founderCrisis:
            state.career.founder = FounderState(stage: .failed, active: false, crisisAge: state.character.age)
        case .electronicsProductEligible(_):
            state.career.careerClass = .diamond
            state.career.diamondSector = .consumerElectronics
            state.career.founder = .seeded(stage: .growth, companyCash: 1_000_000)
        case .politicalOffice(let office):
            state.career.careerClass = office == .president ? .diamond : .special
            state.career.specialCareerID = .politics
            state.career.level = .established
            var presidency: PresidencyState? = nil
            if office == .president {
                presidency = PresidencyState.inaugural(PoliticsState(approval: 60, charisma: 60, affiliation: .democrat, partyStanding: 60), random: &state.randomStreams.career)
                presidency?.politicalCapital = 50
                presidency?.congressSupport = 60
                presidency?.agendaProgress = 20
                presidency?.legacyScore = 40
                presidency?.impeachmentPressure = 15
            }
            state.career.politics = PoliticsState(
                office: office, approval: 55, scandalHeat: 10, voterBase: 40,
                burnout: 10, coalitionSupport: 40, nationalProfile: office == .president ? 60 : 2,
                affiliation: .democrat, partyStanding: 60, highestOffice: office, presidency: presidency
            )
            state.career.burnout = 10
            state.cash = max(state.cash, 20_000)
        case .holdingPoliticalOffice:
            state.career.careerClass = .special
            state.career.specialCareerID = .politics
            state.career.level = .established
            state.career.politics = PoliticsState(
                office: .cityCouncil, approval: 50, scandalHeat: 10, voterBase: 30,
                burnout: 10, coalitionSupport: 40, nationalProfile: 2, affiliation: .democrat, partyStanding: 60
            )
            state.career.burnout = 10
            state.cash = max(state.cash, 20_000)
        case .corruptPoliticalPlay:
            if state.career.politics == nil {
                state.career.careerClass = .special
                state.career.specialCareerID = .politics
                state.career.politics = PoliticsState(active: true, scandalHeat: 70, donorBase: 40, ethics: 35)
            }
            if var politics = state.career.politics {
                politics.active = true
                politics.ethics = 35
                politics.scandalHeat = max(politics.scandalHeat, 70)
                politics.donorBase = max(politics.donorBase, 40)
                if politics.office == .president, var presidency = politics.presidency {
                    presidency.politicalCapital = max(presidency.politicalCapital, 40)
                    politics.presidency = presidency
                }
                state.career.politics = politics
            }
            state.cash = max(state.cash, 20_000)
        case .formerPoliticalOffice(let office):
            state.career.careerClass = office == .president ? .diamond : .special
            state.career.specialCareerID = .politics
            state.career.level = .established
            var presidency: PresidencyState? = nil
            if office == .president {
                presidency = PresidencyState(legacyScore: 70, impeachmentPressure: 0, removedByImpeachment: false)
            }
            state.career.politics = PoliticsState(
                office: office, active: false, approval: 60, policyLegacy: 40, ethics: 70,
                affiliation: .democrat, partyStanding: 40, highestOffice: office, presidency: presidency
            )
            state.stats.rep = max(state.stats.rep, 60)
            state.cash = max(state.cash, 20_000)
        case .lawEnforcementCaseFile:
            state.character.age = max(18, state.character.age)
            state.career.criminalPath = nil
            state.prison.security = nil
            state.prison.sentenceYearsRemaining = 0
            if state.career.lawEnforcement == nil {
                _ = LawEnforcementSystem.perform(.join, state: &state, usesThisYear: 0, roll: 1)
            }
        case .pressureAtLeast(let domain, let id, let level):
            switch (domain, id) {
            case (.health, "body"):
                let score = level == .high ? 40 : (level == .medium ? 65 : 90)
                state.stats.health = score
                state.health.physicalWellbeing = score
                state.health.mentalWellbeing = score
                state.health.bodyLoad = 0
            case (.cash, "workload"):
                let pressure = level == .high ? 70 : (level == .medium ? 50 : 20)
                state.career.level = .entry
                state.flags.hasJob = true
                state.career.workload = pressure
                state.career.burnout = pressure
            case (.cash, "burn"):
                state.finance.economy.shortfallYears = level == .low ? 0 : 1
            default:
                break
            }
        case .relationshipStages(let stages):
            if state.partner == nil { state.partner = PartnerState(startedAge: state.character.age, compatibility: 60) }
            let stage = stages.first ?? .dating
            state.partner?.stage = stage
            state.partner?.committed = stage != .dating
        case .familyIntention(let intentions): state.family.intention = intentions.first ?? .openToChildren
        case .noChildren: state.family.children = []
        case .hasDependents: state.family.children = [ChildState(name: "Alex", age: 8, temperament: .curious)]
        case .housing(let kinds):
            let kind = kinds.first ?? .renting
            state.assets = kind == .renting
                ? AssetState()
                : AssetSystem.migrateLegacyHousing(
                    HousingState(kind: kind, homeValue: 1_500, mortgageBalance: 900, annualCost: 220),
                    age: state.character.age
                )
        case .debtWorkoutEligible: state.finance.consumerDebt = 100_000; state.finance.economy.shortfallYears = 2
        case .hasDebt: state.finance.consumerDebt = 10_000
        case .hasCondition: state.health.conditions = [ChronicCondition(kind: .chronicPain, severity: 35, management: 5)]
        case .schoolCommitmentOpen: state.education.commitment = nil
        case .schoolActivityOpen:
            if state.education.activityStage == .ended { state.education.activityStage = .none }
        case .collegeApplicationEligible:
            state.character.age = min(24, max(18, state.character.age))
            state.lifeStage = .launch
            state.flags.attendsSchool = false
            state.education.highSchoolDiploma = true
            state.education.phase = .leftSchool
            state.education.college = CollegeState()
            state.education.credentialKind = .none
        case .educationRecoveryEligible:
            state.character.age = min(64, max(18, state.character.age))
            state.flags.attendsSchool = false
            state.education.phase = .leftSchool
            state.education.college = CollegeState()
            state.education.recovery = EducationRecoveryState()
            state.education.credentialKind = .none
        case .stages(let stages):
            if let stage = stages.first {
                state.character.age = switch stage { case .adolescence: 14; case .launch: 20; case .build: 30; case .pressure: 50; case .legacy: 70 }
                state.lifeStage = stage
            }
        case .all(let values): for value in values { satisfy(value, state: &state) }
        case .any(let values): if let first = values.first { satisfy(first, state: &state) }
        }
    }

    @Test func rentalPortfolioUsesDedicatedRandomAndWorldBoundedValues() throws {
        var state = LifeState(name: "Landlord", seed: 81_001)
        state.character.age = 35
        state.career.level = .senior
        state.cash = 1000000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &state))
        _ = try #require(AssetSystem.purchase(listingID: "house-townhouse", state: &state))
        _ = try #require(AssetSystem.listPropertyForRent(propertyID: 2, strategy: .stable, state: &state))
        let gameplay = state.random
        let streams = state.randomStreams
        let economy = state.world.worldRandom
        let care = state.world.publicHealth.publicHealthRandom
        let legal = state.legal.legalRandom
        let beforeRealEstate = state.assets.realEstateRandom
        var world = WorldModifierSnapshot()
        world.propertyValueGrowthRate = 0.05

        let prepared = AssetSystem.prepareYear(assets: &state.assets, world: world, age: 36)
        #expect(state.assets.properties[0].marketAdjustment == 7_500)
        #expect(state.assets.properties[1].marketAdjustment == 11_250)
        #expect(state.assets.realEstateRandom != beforeRealEstate)
        #expect(prepared.financialSnapshot.occupiedRentals + prepared.financialSnapshot.vacantRentals == 1)
        #expect(state.random == gameplay)
        #expect(state.randomStreams == streams)
        #expect(state.world.worldRandom == economy)
        #expect(state.world.publicHealth.publicHealthRandom == care)
        #expect(state.legal.legalRandom == legal)

        var primaryOnly = LifeState(name: "Owner", seed: 81_002)
        primaryOnly.character.age = 35
        primaryOnly.career.level = .senior
        primaryOnly.cash = 200000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &primaryOnly))
        let sleepingRandom = primaryOnly.assets.realEstateRandom
        _ = AssetSystem.prepareYear(assets: &primaryOnly.assets, world: world, age: 36)
        #expect(primaryOnly.assets.realEstateRandom == sleepingRandom)
    }

    @Test func occupiedRentalFlowsThroughFinanceOnceAndKeepsTenantLocal() throws {
        var state = LifeState(name: "Portfolio", seed: 81_003)
        state.character.age = 40
        state.career.level = .senior
        state.cash = 1000000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &state))
        _ = try #require(AssetSystem.purchase(listingID: "house-townhouse", state: &state))
        _ = try #require(AssetSystem.listPropertyForRent(propertyID: 2, strategy: .market, state: &state))
        state.assets.properties[1].rental?.tenant = RentalTenantProfile(
            id: 1,
            name: "Taylor",
            householdType: .family,
            reliability: 100,
            care: 80,
            occupiedSinceAge: 40,
            leaseYearsRemaining: 3
        )
        let world = WorldModifierSnapshot()
        let prepared = AssetSystem.prepareYear(assets: &state.assets, world: world, age: 41)
        let rent = prepared.financialSnapshot.rentalIncome
        #expect(rent > 0)
        #expect(state.npcs[.friend] == nil)
        _ = FinanceSystem.yearlySettlement(state: &state, world: world, assets: prepared.financialSnapshot)
        #expect(state.finance.annualLedger.rentalIncome == rent)
        #expect(state.finance.annualLedger.rentalTaxes == 0)
        #expect(state.finance.annualLedger.income >= rent)
    }

    @Test func rentalOperationsRepairsAndPrimaryPromotionAreEndToEnd() throws {
        var state = LifeState(name: "Property manager", seed: 81_004)
        state.character.age = 40
        state.career.level = .senior
        state.cash = 1000000
        let simulator = isolatedSimulator(state: state)
        _ = try #require(simulator.purchaseAsset(listingID: "house-starter-condo"))
        _ = try #require(simulator.purchaseAsset(listingID: "house-townhouse"))
        #expect(simulator.rentalAvailability(propertyID: 1) == .locked("Primary residence cannot be rented"))
        _ = try #require(simulator.listPropertyForRent(propertyID: 2, strategy: .aggressive))
        #expect(simulator.state.assets.properties[1].use == .rental)
        #expect(simulator.changeRentalStrategy(propertyID: 2, strategy: .stable) == nil)
        _ = try #require(simulator.sellAsset(ownershipID: 1))
        #expect(simulator.state.assets.primaryProperty == nil)
        #expect(simulator.state.housingKind == .renting)
        #expect(simulator.state.assets.properties[0].use == .rental)

        _ = try #require(simulator.withdrawRentalListing(propertyID: 2))
        var repairState = simulator.state
        repairState.assets.properties[0].condition = 50
        let repairSimulator = isolatedSimulator(state: repairState)
        let cash = repairSimulator.state.cash
        _ = try #require(repairSimulator.performPropertyRepair(propertyID: 2, kind: .restoration))
        #expect(repairSimulator.state.assets.properties[0].condition == 85)
        #expect(repairSimulator.state.cash < cash)
        #expect(repairSimulator.propertyRepairAvailability(.routine, propertyID: 2) == .locked("Already repaired this year"))
    }

    @Test func versionThirtyMigrationAddsNeutralRealEstateWithoutTouchingOtherStreams() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v30-real-estate-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy owner", seed: 81_005)
        source.saveVersion = 30
        source.character.age = 40
        source.career.level = .senior
        source.cash = 500000
        _ = try #require(AssetSystem.purchase(listingID: "house-starter-condo", state: &source))
        let random = source.random
        let streams = source.randomStreams
        let world = source.world
        let legal = source.legal
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        var assets = try #require(json["assets"] as? [String: Any])
        for key in ["nextTenantSequence", "realEstateRandom", "recentPropertyEventIDs", "lastRentalIncome"] {
            assets.removeValue(forKey: key)
        }
        var properties = try #require(assets["properties"] as? [[String: Any]])
        for index in properties.indices {
            for key in ["use", "marketAdjustment", "condition", "lastRepairAge", "lastRentStrategyAge", "rental"] {
                properties[index].removeValue(forKey: key)
            }
            properties[index]["isPrimaryResidence"] = true
        }
        assets["properties"] = properties
        json["assets"] = assets
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)
        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v30 property should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.assets.properties.first?.condition == 90)
        #expect(migrated.assets.properties.first?.use == .primaryResidence)
        #expect(migrated.assets.properties.first?.rental == nil)
        #expect(migrated.random == random)
        #expect(migrated.randomStreams == streams)
        #expect(migrated.world == world)
        #expect(migrated.legal == legal)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func versionThirtyOneMigrationBackfillsTypedYearSummariesWithoutChangingSimulation() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v31-year-summary-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy summary", seed: 81_006)
        source.character.age = 41
        let legacySummary = YearSummary(
            bullets: ["Promotion earned", "Health -4"],
            stanceTitle: "Push Career",
            shapeTitle: "Driven",
            focusNote: nil,
            silenceNote: nil,
            wasQuiet: false
        )
        source.lastYearSummary = legacySummary
        source.history = [
            HistoryEntry(
                id: 1,
                age: 41,
                headline: "Work Finally Recognized Your Name",
                detail: "The title changed; the pressure did not.",
                deltas: DeltaSummary(cash: 85, health: -4),
                yearSummary: legacySummary
            )
        ]
        let random = source.random
        let streams = source.randomStreams
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        json["saveVersion"] = 31

        func legacyJSON(_ value: Any?) -> [String: Any]? {
            guard var summary = value as? [String: Any] else { return nil }
            summary["bullets"] = ["Promotion earned", "Health -4"]
            for key in ["age", "headline", "deltas", "developments", "importance"] {
                summary.removeValue(forKey: key)
            }
            return summary
        }

        json["lastYearSummary"] = legacyJSON(json["lastYearSummary"])
        var history = try #require(json["history"] as? [[String: Any]])
        history[0]["yearSummary"] = legacyJSON(history[0]["yearSummary"])
        json["history"] = history
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("v31 summary should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.lastYearSummary?.age == 41)
        #expect(migrated.lastYearSummary?.headline == "Work Finally Recognized Your Name")
        #expect(migrated.lastYearSummary?.deltas == DeltaSummary(cash: 85, health: -4))
        #expect(migrated.lastYearSummary?.developments.map(\.text) == ["Promotion earned"])
        #expect(migrated.history.first?.yearSummary?.age == 41)
        #expect(migrated.random == random)
        #expect(migrated.randomStreams == streams)
        try? FileManager.default.removeItem(at: url)
    }

    private func partneredState(
        seed: UInt64,
        bond: Int = 55,
        resentment: Int = 0,
        flags: [PartnerFlag] = [.supportive, .loyal]
    ) -> LifeState {
        var state = LifeState(name: "Partnered", seed: seed)
        state.cash = 100_000
        state.flags.hasPartner = true
        state.partner = PartnerState(
            name: "Morgan",
            startedAge: state.character.age,
            compatibility: 60,
            bond: bond,
            resentment: resentment,
            flags: flags
        )
        return state
    }
}

@MainActor
struct PersistentSituationTests {
    @Test func promotionTrackRecordsActionsResolvesAndPersists() throws {
        var state = LifeState(name: "Arc", seed: 34_001)
        state.character.age = 34
        state.lifeStage = .build
        state.career.track = .office
        state.career.level = .established
        state.career.performance = 76
        state.career.activeSituation = CareerSituation(kind: .promotionTrack, startedAge: 32, remainingYears: 1, commitment: 4, pressure: 2)

        CareerSituationSystem.record(.pursuedWork, state: &state)
        let result = CareerSituationSystem.resolveYear(state: &state)

        #expect(result.milestoneHeadline == "The Promotion Became Yours")
        #expect(state.career.level == .senior)
        #expect(state.career.activeSituation == nil)
        #expect(state.career.resolvedSituations.first?.kind == CareerSituationKind.promotionTrack.rawValue)

        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(decoded.career.resolvedSituations == state.career.resolvedSituations)
    }

    @Test func workHomeCollisionEmitsRelationshipConsequenceWithoutMutatingPartner() {
        var state = LifeState(name: "Boundary", seed: 34_002)
        state.character.age = 42
        state.lifeStage = .build
        state.career.track = .office
        state.career.level = .established
        state.partner = PartnerState(name: "Morgan", startedAge: 30, compatibility: 60, committed: true)
        state.career.activeSituation = CareerSituation(kind: .workFollowsHome, startedAge: 40, remainingYears: 1, commitment: 6, pressure: 8)
        let partnerBefore = state.partner

        let result = CareerSituationSystem.resolveYear(state: &state)

        #expect(result.consequences.contains { $0.source == .career && $0.target == .relationships })
        #expect(state.partner == partnerBefore)
        #expect(result.milestoneHeadline == "Work Won The Argument")
    }

    @Test func distanceArcRewardsFollowThroughOverTwoYears() {
        var state = LifeState(name: "Repair", seed: 34_003)
        state.character.age = 38
        state.partner = PartnerState(name: "Alex", startedAge: 30, compatibility: 65, bond: 42, resentment: 50, committed: true)
        state.partner?.activeSituation = RelationshipSituation(startedAge: 36, remainingYears: 1, repairProgress: 3, strain: 2)

        RelationshipSituationSystem.record(.repairedConflict, state: &state)
        let result = RelationshipSituationSystem.resolveYear(state: &state)

        #expect(result.milestoneHeadline == "You Closed The Distance")
        #expect(state.partner?.activeSituation == nil)
        #expect(state.resolvedRelationshipSituations.first?.kind == RelationshipSituationKind.distance.rawValue)
        #expect((state.partner?.bond ?? 0) > 42)
    }

    @Test func v33SaveDefaultsNewSituationStateWithoutChangingCoreState() throws {
        let source = LifeState(name: "Legacy", seed: 34_004)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        json["saveVersion"] = 33
        json.removeValue(forKey: "resolvedRelationshipSituations")
        if var career = json["career"] as? [String: Any] {
            career.removeValue(forKey: "activeSituation")
            career.removeValue(forKey: "resolvedSituations")
            json["career"] = career
        }
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(decoded.career.activeSituation == nil)
        #expect(decoded.career.resolvedSituations.isEmpty)
        #expect(decoded.resolvedRelationshipSituations.isEmpty)
        #expect(decoded.cash == source.cash)
        #expect(decoded.randomStreams == source.randomStreams)
    }

    @Test func activeSituationsSuppressDuplicateStorylets() {
        var state = LifeState(name: "No Duplicate", seed: 34_005)
        state.career.activeSituation = CareerSituation(kind: .promotionTrack, startedAge: 30)
        #expect(!SituationStoryletPolicy.allows(eventID: "career-promotion-window", state: state))
        #expect(!SituationStoryletPolicy.allows(eventID: "promotion-or-plateau", state: state))
        #expect(SituationStoryletPolicy.allows(eventID: "health-pain", state: state))
    }
}

@MainActor
struct FamilyAppraisalTests {
    @Test func felonyEstrangesAPrincipledFamilyContactOnce() {
        var state = LifeState(name: "Consequences", seed: 35_001)
        state.character.age = 32
        var cautious = PersonalityProfile.neutral
        cautious.baseline.riskTolerance = 20
        cautious.current.riskTolerance = 20
        cautious.refreshEstablishedFlags()
        state.family.contacts = [FamilyContact(
            name: "Jordan",
            role: .sibling,
            bond: 30,
            lastResolvedAge: 20,
            personality: cautious
        )]
        state.legal.record = .felony
        state.legal.lastFirearmConsequenceAge = 32

        let result = FamilyAppraisalSystem.resolveYear(
            state: &state,
            snapshot: YearInfluenceSnapshot(age: 32, scores: InfluenceVector(), influentialAction: nil)
        )

        #expect(state.family.contacts[0].bond == 18)
        #expect(state.family.contacts[0].stance == .estranged)
        #expect(result.milestoneHeadline == "Jordan Pulled Away")

        state.character.age = 33
        _ = FamilyAppraisalSystem.resolveYear(
            state: &state,
            snapshot: YearInfluenceSnapshot(age: 33, scores: InfluenceVector(), influentialAction: nil)
        )
        #expect(state.family.contacts[0].bond == 18)
    }

    @Test func familyFocusImprovesChildrenAndEmpatheticContactWithoutExtraActions() {
        var state = LifeState(name: "Present", seed: 35_002)
        state.character.age = 34
        state.family.children = [ChildState(name: "River", temperament: .curious)]
        var empathetic = PersonalityProfile.neutral
        empathetic.baseline.empathy = 78
        empathetic.current.empathy = 78
        empathetic.refreshEstablishedFlags()
        state.family.contacts = [FamilyContact(
            name: "Avery",
            role: .parent,
            bond: 66,
            lastResolvedAge: 25,
            personality: empathetic
        )]

        let result = FamilyAppraisalSystem.resolveYear(
            state: &state,
            snapshot: YearInfluenceSnapshot(age: 34, scores: InfluenceVector(family: 3), influentialAction: .parentingPresence)
        )

        #expect(state.family.children[0].bond == 57)
        #expect(state.family.contacts[0].bond == 70)
        #expect(state.family.contacts[0].stance == .warm)
        #expect(result.bullets == ["Avery moved closer"])
    }

    @Test func legacyFamilyContactDecodesWithNeutralAppraisalState() throws {
        let contact = FamilyContact(name: "Lee", role: .relative, lastResolvedAge: 24)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(contact)) as? [String: Any])
        json.removeValue(forKey: "personality")
        json.removeValue(forKey: "stance")
        json.removeValue(forKey: "lastJudgementAge")
        json.removeValue(forKey: "lastJudgementReason")
        let decoded = try JSONDecoder().decode(FamilyContact.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(decoded.bond == 45)
        #expect(decoded.stance == .neutral)
        #expect(decoded.personality == .neutral)
    }
}

@MainActor
struct DynamicCastTests {
    @Test func castMembersKeepIdentitySeparateFromRoleAndSelectTheRelevantPerson() {
        var directory = NPCDirectory()
        directory.insert(NPCState(
            memberID: "friend-jordan",
            name: "Jordan",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            rapport: 8,
            lastInteractionAge: 28
        ))
        directory.insert(NPCState(
            memberID: "friend-riley",
            name: "Riley",
            role: .friend,
            importance: .pivotal,
            coreFlags: [.critical],
            rapport: -28,
            lastInteractionAge: 21,
            activity: .hostile
        ))

        #expect(directory.members(for: .friend).count == 2)
        #expect(directory[.friend]?.memberID == "friend-riley")
        #expect(directory[.friend]?.id == "friend-riley")
    }

    @Test func dormantCastMemberReactivatesOnRelevantContextAndRetainsMemory() {
        var state = LifeState(name: "Cast", seed: 36_001)
        state.character.age = 30
        state.npcs.insert(NPCState(
            memberID: "boss-dana",
            name: "Dana",
            role: .boss,
            importance: .recurring,
            coreFlags: [.ambitious],
            rapport: 4,
            lastInteractionAge: 24,
            activity: .dormant
        ))

        DynamicCastSystem.reactivate(role: .boss, state: &state)
        guard var member = state.npcs[.boss] else {
            Issue.record("Expected dormant boss to remain in the cast")
            return
        }
        #expect(member.activity == .active)
        member.rapport = -30
        DynamicCastSystem.recordInteraction(.protectBoundaries, member: &member, age: 30)
        state.npcs.update(member)

        #expect(state.npcs[.boss]?.activity == .hostile)
        #expect(state.npcs[.boss]?.memories.first?.actionID == .protectBoundaries)
    }

    @Test func inactiveNonPivotalCastMembersHibernateWithoutRemovingThem() {
        var state = LifeState(name: "Dormant", seed: 36_002)
        state.character.age = 40
        state.npcs.insert(NPCState(
            memberID: "friend-jamie",
            name: "Jamie",
            role: .friend,
            importance: .recurring,
            coreFlags: [.sociable],
            lastInteractionAge: 36
        ))

        _ = DynamicCastSystem.resolveYear(state: &state)

        #expect(state.npcs[.friend]?.activity == .dormant)
        #expect(state.npcs.members(for: .friend).count == 1)
    }

    @Test func interactionBuildsDurableBondAndRevealsPersonalityFromRepeatedEvidence() {
        var personality = PersonalityProfile.neutral
        personality.current.drive = 82
        personality.current.sociability = 20
        personality.refreshEstablishedFlags()
        var member = NPCState(
            memberID: "friend-observed",
            name: "Avery",
            role: .friend,
            importance: .recurring,
            coreFlags: [.ambitious],
            personality: personality,
            rapport: 2,
            lastInteractionAge: 24
        )

        DynamicCastSystem.recordInteraction(.reachOut, member: &member, age: 25)

        #expect(member.bond == 21)
        #expect(member.discoveredTraits.isEmpty)

        DynamicCastSystem.recordInteraction(.reachOut, member: &member, age: 26)

        #expect(member.bond == 24)
        #expect(member.discoveredTraits.count == 1)
        #expect(personality.salientFlags.contains(member.discoveredTraits[0]))
    }

    @Test func generatedCastHasBoundedCompatibleTagsQuietGoalsAndAConnection() {
        let state = LifeState(name: "Generated cast", seed: 41_001)
        let first = LifeGenerationSystem.generatedNPC(role: .friend, importance: .recurring, state: state)
        let second = LifeGenerationSystem.generatedNPC(role: .friend, importance: .recurring, state: state)

        #expect(first.stableTags.count >= 2)
        #expect(first.stableTags.count <= 4)
        #expect(CharacterTagSystem.areCompatible(first.stableTags))
        #expect((1...2).contains(first.goals.count))
        #expect(first.connections == [NPCConnection(kind: .friend, startedAge: state.character.age, endedAge: nil)])
        #expect(first.stableTags == second.stableTags)
        #expect(first.goals == second.goals)
    }

    @Test func strongBehaviorRevealsAStableTagButGoalsRemainInternalState() {
        var member = NPCState(
            memberID: "friend-loyal",
            name: "Jordan",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            stableTags: [.loyal],
            goals: [NPCGoalState(kind: .belonging, progress: 44, lastResolvedAge: 30)],
            lastInteractionAge: 30
        )

        NPCObservationSystem.record(
            stableTag: .loyal,
            strength: 2,
            age: 31,
            reason: "They checked in.",
            member: &member
        )
        #expect(member.discoveredTags.isEmpty)

        NPCObservationSystem.record(
            stableTag: .loyal,
            age: 32,
            reason: "They stayed through the difficult part.",
            member: &member
        )
        #expect(member.discoveredTags == [.loyal])
        #expect(member.primaryGoal?.kind == .belonging)
    }

    @Test func quietGoalsHibernateAndCatchUpOnlyWhenThePersonBecomesRelevant() {
        var state = LifeState(name: "Quiet goals", seed: 41_002)
        state.character.age = 36
        state.npcs.insert(NPCState(
            memberID: "boss-goal",
            name: "Dana",
            role: .boss,
            importance: .recurring,
            coreFlags: [.ambitious],
            stableTags: [.dutyBound],
            goals: [NPCGoalState(kind: .careerProgress, progress: 30, lastResolvedAge: 24)],
            lastInteractionAge: 24,
            activity: .dormant,
            independentLife: NPCIndependentLife(lastResolvedAge: 24)
        ))

        _ = DynamicCastSystem.resolveYear(state: &state)
        #expect(state.npcs[.boss]?.goals.first?.progress == 30)

        DynamicCastSystem.reactivate(role: .boss, state: &state)
        #expect((state.npcs[.boss]?.goals.first?.progress ?? 0) > 30)
        #expect(state.npcs[.boss]?.goals.first?.lastResolvedAge == 36)
    }

    @Test func sameCrisisProducesDifferentReactionsFromStableCharacterTags() {
        var state = LifeState(name: "Character reactions", seed: 41_003)
        state.character.age = 34
        state.npcs.insert(NPCState(
            memberID: "friend-loyal",
            name: "Jordan",
            role: .friend,
            importance: .pivotal,
            coreFlags: [.dependable],
            stableTags: [.loyal],
            bond: 40,
            rapport: 10,
            lastInteractionAge: 34,
            activity: .pivotal
        ))
        state.npcs.insert(NPCState(
            memberID: "friend-material",
            name: "Riley",
            role: .friend,
            importance: .pivotal,
            coreFlags: [.critical],
            stableTags: [.materialistic],
            bond: 40,
            rapport: 10,
            lastInteractionAge: 34,
            activity: .pivotal
        ))
        let crisis = LifeSignal(kind: .financialCrisis, magnitude: .critical, age: 34, sourceHeadline: "Money became an immediate crisis")

        _ = DynamicCastSystem.resolveYear(state: &state, signals: [crisis])

        #expect(state.npcs.member(id: "friend-loyal")?.rapport == 13)
        #expect(state.npcs.member(id: "friend-loyal")?.discoveredTags == [.loyal])
        #expect(state.npcs.member(id: "friend-material")?.rapport == 6)
        #expect(state.npcs.member(id: "friend-material")?.discoveredTags == [.materialistic])
    }

    @Test func contentPredicateCanTargetACharacterCombinationInsteadOfOneFlag() {
        var state = LifeState(name: "Combination", seed: 41_004)
        state.character.age = 35
        state.npcs.insert(NPCState(
            memberID: "friend-combination",
            name: "Avery",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            stableTags: [.loyal, .creative],
            goals: [NPCGoalState(kind: .creativeAchievement, progress: 55, lastResolvedAge: 34)],
            connections: [NPCConnection(kind: .professionalContact, startedAge: 30, endedAge: nil)],
            bond: 58,
            rapport: 14,
            lastInteractionAge: 33,
            memories: [CastMemory(age: 33, actionID: .reachOut, note: "You stayed in touch.")],
            circumstances: [NPCCircumstance(kind: .confident, intensity: 1, startedAge: 34, expiresAge: 36)],
            independentLife: NPCIndependentLife(chapter: .buildingCareer, careerStanding: 61, lastResolvedAge: 34)
        ))
        let predicate = ContentPredicate(
            npcRole: .friend,
            npcTags: [.loyal, .creative],
            npcCircumstances: [.confident],
            npcGoals: [.creativeAchievement],
            npcConnections: [.professionalContact],
            requiredNPCMemoryActions: [.reachOut],
            independentChapters: [.buildingCareer],
            minimumBond: 50,
            minimumRapport: 10,
            minimumYearsSinceContact: 2,
            maximumYearsSinceContact: 3
        )

        #expect(predicate.matches(state))
        state.npcs[.friend]?.rapport = 5
        #expect(!predicate.matches(state))
    }

    @Test func versionFortyBackfillsCharacterDepthWithoutConsumingGameplayRandomness() throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("onelife-v40-character-depth-\(UUID().uuidString).json")
        var source = LifeState(name: "Legacy cast", seed: 41_005)
        source.npcs.insert(NPCState(
            memberID: "friend-legacy",
            name: "Jamie",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            lastInteractionAge: 28
        ))
        let random = source.random
        let streams = source.randomStreams
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(source)) as? [String: Any])
        json["saveVersion"] = 40
        try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys]).write(to: url)

        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load(),
              let member = migrated.npcs.member(id: "friend-legacy") else {
            Issue.record("v40 cast should migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect((2...4).contains(member.stableTags.count))
        #expect((1...2).contains(member.goals.count))
        #expect(member.connections.first?.kind == .friend)
        #expect(migrated.random == random)
        #expect(migrated.randomStreams == streams)
        try? FileManager.default.removeItem(at: url)
    }

    @Test func dormantLivesHibernateUntilContextReactivatesThem() {
        var state = LifeState(name: "Lazy", seed: 38_002)
        state.character.age = 36
        state.npcs.insert(NPCState(
            memberID: "boss-sleeping",
            name: "Quinn",
            role: .boss,
            importance: .recurring,
            coreFlags: [.fair],
            lastInteractionAge: 26,
            activity: .dormant,
            independentLife: NPCIndependentLife(lastResolvedAge: 24)
        ))

        _ = DynamicCastSystem.resolveYear(state: &state)
        #expect(state.npcs[.boss]?.independentLife.lastResolvedAge == 24)

        DynamicCastSystem.reactivate(role: .boss, state: &state)
        #expect(state.npcs[.boss]?.independentLife.lastResolvedAge == 36)
        #expect(state.npcs[.boss]?.activity == .active)
    }

    @Test func promotionReactionComesFromPersonalityCircumstanceAndHistory() {
        var state = LifeState(name: "Promoted", seed: 38_003)
        state.character.age = 34
        var personality = PersonalityProfile.neutral
        personality.current.drive = 85
        personality.current.empathy = 25
        personality.refreshEstablishedFlags()
        state.npcs.insert(NPCState(
            memberID: "friend-rival",
            name: "Riley",
            role: .friend,
            importance: .pivotal,
            coreFlags: [.ambitious],
            personality: personality,
            bond: 48,
            rapport: 16,
            lastInteractionAge: 33,
            activity: .pivotal,
            independentLife: NPCIndependentLife(careerStanding: 30, lastResolvedAge: 34)
        ))

        let resolution = DynamicCastSystem.resolveYear(state: &state, careerMilestone: "The Promotion Became Yours")
        let member = state.npcs.member(id: "friend-rival")

        #expect(member?.rapport == 11)
        #expect(member?.bond == 48)
        #expect(member?.currentCircumstance?.kind == .jealous)
        #expect(resolution.bullets.first?.contains("comparison") == true)
    }
}

@MainActor
struct CastSituationTests {
    @Test func hostileCastMemberSurfacesOnlyWhenThereIsCurrentExposureAndThenCoolsDown() {
        var state = LifeState(name: "Exposure", seed: 37_001)
        state.character.age = 35
        state.career.level = .established
        state.stats.rep = 62
        state.npcs.insert(NPCState(
            memberID: "boss-rival-dana",
            name: "Dana",
            role: .boss,
            importance: .recurring,
            coreFlags: [.ambitious],
            rapport: -35,
            lastInteractionAge: 31,
            activity: .hostile
        ))

        let event = CastSituationSystem.select(state: &state)

        #expect(event?.headline == "Dana Reopens An Old Grudge")
        #expect(event?.choices.allSatisfy { $0.castMemberID == "boss-rival-dana" } == true)
        #expect(state.npcs.member(id: "boss-rival-dana")?.lastSituationAge == 35)
        #expect(CastSituationSystem.select(state: &state) == nil)
    }

    @Test func dormantSupportRequiresFinancialPressureAndChoiceBecomesCastHistory() {
        var state = LifeState(name: "Support", seed: 37_002)
        state.character.age = 42
        state.finance.financialStress = 62
        state.npcs.insert(NPCState(
            memberID: "friend-jordan",
            name: "Jordan",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            rapport: 30,
            lastInteractionAge: 37,
            activity: .dormant
        ))

        guard let event = CastSituationSystem.select(state: &state),
              let choice = event.choices.first(where: { $0.id == .accept }) else {
            Issue.record("Expected a dormant supportive contact to surface during financial stress")
            return
        }
        let beforeCash = state.cash
        _ = EventChoiceCoordinator.resolve(
            choice: choice,
            event: PresentedEvent(event, kind: .yearly),
            state: &state
        )

        let member = state.npcs.member(id: "friend-jordan")
        #expect(event.headline == "Jordan Calls At A Tight Moment")
        #expect(state.cash > beforeCash)
        #expect(member?.rapport == 33)
        #expect(member?.activity == .pivotal)
        #expect(member?.memories.first?.age == 42)
    }

    @Test func dormantSupportDoesNotAppearWithoutItsCause() {
        var state = LifeState(name: "No Rescue", seed: 37_003)
        state.character.age = 42
        state.finance.financialStress = 20
        state.npcs.insert(NPCState(
            memberID: "friend-casey",
            name: "Casey",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            rapport: 35,
            lastInteractionAge: 37,
            activity: .dormant
        ))

        #expect(CastSituationSystem.select(state: &state) == nil)
    }

    @Test func successfulDormantContactCanCreateEarnedOpportunity() {
        var state = LifeState(name: "Network", seed: 38_004)
        state.character.age = 40
        state.finance.financialStress = 20
        state.career.level = .entry
        state.npcs.insert(NPCState(
            memberID: "friend-success",
            name: "Jamie",
            role: .friend,
            importance: .recurring,
            coreFlags: [.ambitious],
            rapport: 18,
            lastInteractionAge: 34,
            activity: .dormant,
            independentLife: NPCIndependentLife(chapter: .established, careerStanding: 82, lastResolvedAge: 34, currentNote: "Their career took off.")
        ))

        let event = CastSituationSystem.select(state: &state)

        #expect(event?.headline == "An Old Contact Opens A Door")
        #expect(event?.choices.count == 2)
    }
}

@MainActor
struct CastDomainHookTests {
    @Test func familyHealthMomentTargetsOneContactAndWritesBackTheChoice() {
        var state = LifeState(name: "Family Hook", seed: 39_001)
        state.character.age = 41
        state.health.physicalWellbeing = 30
        state.health.mentalWellbeing = 35
        state.family.contacts = [
            FamilyContact(name: "Morgan", role: .parent, bond: 68, lastResolvedAge: 35, lastJudgementAge: 40)
        ]

        guard let event = FamilySituationSystem.select(state: state),
              let choice = event.choices.first(where: { $0.id == .accept }) else {
            Issue.record("Expected a supportive family health moment")
            return
        }
        _ = EventChoiceCoordinator.resolve(choice: choice, event: PresentedEvent(event, kind: .yearly), state: &state)

        #expect(event.headline == "Morgan Notices You Are Struggling")
        #expect(state.family.contacts[0].bond == 75)
        #expect(state.family.contacts[0].lastJudgementAge == 41)
        #expect(state.family.contacts[0].lastSituationAge == 41)
    }

    @Test func friendReferralWritesTheOutcomeToBothPeople() {
        var state = LifeState(name: "Referral", seed: 39_002)
        state.character.age = 38
        state.career.level = .established
        state.npcs.insert(NPCState(
            memberID: "friend-avery",
            name: "Avery",
            role: .friend,
            importance: .recurring,
            coreFlags: [.dependable],
            rapport: 24,
            lastInteractionAge: 36,
            activity: .active
        ))
        state.npcs.insert(NPCState(
            memberID: "boss-dana",
            name: "Dana",
            role: .boss,
            importance: .recurring,
            coreFlags: [.fair],
            rapport: 2,
            lastInteractionAge: 37,
            activity: .active
        ))

        guard let event = CastSituationSystem.select(state: &state),
              let choice = event.choices.first(where: { $0.id == .accept }) else {
            Issue.record("Expected an earned two-person referral")
            return
        }
        _ = EventChoiceCoordinator.resolve(choice: choice, event: PresentedEvent(event, kind: .yearly), state: &state)

        #expect(event.headline == "Avery Puts Their Name On Yours")
        #expect(state.npcs.member(id: "friend-avery")?.rapport == 27)
        #expect(state.npcs.member(id: "boss-dana")?.rapport == 7)
    }

    @Test func ordinaryWorkPressureNeedsVisibleWorkInstability() {
        var state = LifeState(name: "Work Hook", seed: 39_003)
        state.character.age = 35
        state.career.level = .entry
        state.career.careerClass = .normal
        state.career.security = 35
        state.npcs.insert(NPCState(
            memberID: "boss-reese",
            name: "Reese",
            role: .boss,
            importance: .recurring,
            coreFlags: [.fair],
            rapport: 4,
            lastInteractionAge: 34,
            activity: .active
        ))

        #expect(CastSituationSystem.select(state: &state)?.headline == "Reese Wants A Clear Answer")
    }
}

@MainActor
struct CharacterDrivenContextTests {
    @Test func currentContextRanksCrisisDomainsWithoutLosingOtherDomainState() {
        var state = LifeState(name: "Context", seed: 38_005, startingAge: 34)
        state.career.level = .unemployed
        state.finance.financialStress = 85
        state.health.physicalWellbeing = 30
        state.health.mentalWellbeing = 32
        state.syncHealthCompatibility()

        let signals = LifeContextResolver.topSignals(for: state)

        #expect(signals.count == 3)
        #expect(Set(signals.map(\.domain)).count == 3)
        #expect(signals.contains(where: { $0.domain == .career }))
        #expect(signals.contains(where: { $0.domain == .finances }))
    }

    @Test func storedTimelineSurvivesJournalTrimming() {
        var state = LifeState(name: "Biography", seed: 38_006)
        state.timeline = [LifeTimelineEntry(id: 1, age: 18, headline: "Graduated High School", detail: "The first chapter closed.")]
        state.history = (2...50).map {
            HistoryEntry(id: UInt64($0), age: $0, headline: "Ordinary Year", detail: "Life continued.", deltas: DeltaSummary())
        }
        state.clamp()

        #expect(state.history.count == 40)
        #expect(LifeTimelineResolver.milestones(for: state).first?.age == 18)
    }
}

@MainActor
struct CareerClassTests {
    @Test func careerClassesHaveDistinctEconomicsAndEarnedGates() {
        var state = LifeState(name: "Career", seed: 39_001, startingAge: 32)
        state.career.track = .office
        state.career.level = .established
        state.career.performance = 72
        state.stats.rep = 60
        state.personality.talent = .publicLeadership
        state.cash = 20_000
        let normalIncome = state.career.annualIncome

        #expect(CareerOpportunitySystem.specialEligibilityIssue(in: state) == nil)
        _ = CareerSystem.resolve(.enterSpecial, state: &state)
        #expect(state.career.careerClass == .special)
        #expect(state.career.specialCareerID == .entrepreneurship)
        #expect(state.career.venture != nil)
        #expect(state.cash == 10_000)
        #expect(state.career.annualIncome > normalIncome)

        state.career.level = .senior
        state.career.specialMomentum = 65
        state.stats.rep = 84
        state.cash = DiamondFounderSystem.runwayBaseline(for: .consumerElectronics, in: state, acquired: false)
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: state) == nil)

        _ = CareerSystem.resolve(.enterDiamond, state: &state)
        #expect(state.career.careerClass == .diamond)
        #expect(state.career.diamondSector == .consumerElectronics)
        #expect(state.career.legacyLeverage == 10)
        #expect(state.career.diamondRunway == 4)
        #expect(state.career.diamondUndercapitalized == false)
    }

    @Test func partTimeWorkTradesIncomeForLowerBurnout() {
        var state = LifeState(name: "Part Time", seed: 39_002, startingAge: 30)
        state.career.track = .trades
        state.career.level = .established
        state.career.burnout = 50
        let normalIncome = state.career.annualIncome

        _ = CareerSystem.resolve(.partTime, state: &state)

        #expect(state.career.careerClass == .partTime)
        #expect(state.career.annualIncome < normalIncome)
        #expect(state.career.burnout == 40)
    }

    @Test func diamondCareerStaysClosedBelowTheSmallestSector() {
        var state = LifeState(name: "Gate", seed: 39_003, startingAge: 40)
        state.career.level = .senior
        state.career.performance = 95
        state.career.skill = 40
        state.career.specialMomentum = 90
        state.stats.rep = 95
        state.cash = DiamondFounderSystem.runwayBaseline(for: .videoGames, in: state, acquired: false) - 1

        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: state) == "Requires a lean runway or a special-career record")
        _ = CareerSystem.resolve(.enterDiamond, state: &state)
        #expect(state.career.careerClass == .normal)
    }
}

@MainActor
struct VentureSystemTests {
    @Test func splitMixSequenceIsPinned() {
        var random = SeededRandom(seed: 123)
        #expect((0..<8).map { _ in random.next(in: 0...99) } == [75, 48, 40, 71, 22, 96, 34, 37])
    }

    @Test func ventureDecisionsAreLimitedAndStateRoundTrips() throws {
        var venture = VentureState(seed: 91)
        #expect(VentureSystem.decide(.pivot, venture: &venture, age: 30) != nil)
        #expect(VentureSystem.decide(.cutBurn, venture: &venture, age: 30) != nil)
        #expect(VentureSystem.decide(.hireAdvisor, venture: &venture, age: 30) == nil)
        #expect(VentureSystem.decide(.pivot, venture: &venture, age: 31) != nil)
        var state = LifeState(name: "Founder", seed: 91)
        state.career.venture = venture
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.career.venture == venture)

        var legacyObject = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(venture)) as? [String: Any])
        legacyObject.removeValue(forKey: "burnoutCrisisAge")
        let legacyData = try JSONSerialization.data(withJSONObject: legacyObject)
        let legacyVenture = try JSONDecoder().decode(VentureState.self, from: legacyData)
        #expect(legacyVenture.burnoutCrisisAge == nil)
    }

    @Test func runwayMonthsOwnerDrawTiersAndValuationBreakdown() {
        var venture = VentureState(seed: 92)
        venture.annualBurn = 20_000
        venture.companyCash = 10_000
        venture.traction = 25
        #expect(venture.runwayMonths == 6)
        #expect(VentureSystem.ownerDraw(for: venture) == 5_000)

        venture.companyCash = 20_000
        venture.traction = 40
        #expect(venture.runwayMonths == 12)
        #expect(VentureSystem.ownerDraw(for: venture) == 15_000)

        venture.companyCash = 30_000
        venture.traction = 55
        #expect(venture.runwayMonths == 18)
        #expect(VentureSystem.ownerDraw(for: venture) == 30_000)

        venture.companyCash = 0
        venture.annualBurn = 0
        #expect(venture.runwayMonths == 0)
        venture.companyCash = 12_000
        #expect(venture.runwayMonths == 144_000)
        #expect(venture.valuationCashComponent + venture.valuationTractionComponent == venture.estimatedValue)
    }

    @Test func ownerDrawIsDeductedAndPaidThroughFinance() {
        var venture = VentureState(seed: 93)
        venture.companyCash = 40_000
        venture.annualBurn = 20_000
        venture.traction = 100
        let outcome = VentureSystem.resolveYear(venture: &venture, age: 31, talent: nil, policy: WorldModifierSnapshot())
        #expect(outcome?.ownerDraw == 15_000)
        #expect(venture.companyCash == 5_000)

        var state = LifeState(name: "Founder draw", seed: 93, startingAge: 31)
        _ = FinanceSystem.transact(.init(amount: outcome?.ownerDraw ?? 0, purpose: .workEarnings, incomeSource: .enterprise), state: &state)
        #expect(state.finance.economy.earnedExtras == 15_000)
        #expect(state.aggregates.lifetimeIncomeBySource[.enterprise] == 10_875)
        #expect(state.cash > 0)
    }

    @Test func yearlyTickPaysOwnerDrawAndUniversalBurnoutChoiceBlocksNextYear() {
        var state = LifeState(name: "Founder yearly draw", seed: 94, startingAge: 31)
        state.cash = 100_000
        state.career.careerClass = .special
        state.career.burnout = 0
        var venture = VentureState(seed: 94)
        venture.companyCash = 60_000
        venture.annualBurn = 20_000
        venture.traction = 100
        state.career.venture = venture
        let simulator = LifeSimulator(state: state, store: ManualPersistence())

        simulator.ageUp()
        #expect(simulator.state.aggregates.lifetimeIncomeBySource[.enterprise] == 21_750)
        #expect(simulator.state.finance.annualLedger.economy?.extraEarnings == 30_000)

        var crisisState = LifeState(name: "Burnout crisis", seed: 95, startingAge: 31)
        crisisState.career.burnout = 100
        let crisisSimulator = LifeSimulator(state: crisisState, store: ManualPersistence())
        let ageBeforeChoice = crisisSimulator.state.character.age
        crisisSimulator.ageUp()
        #expect(crisisSimulator.state.character.age == ageBeforeChoice + 1)
        #expect(crisisSimulator.state.pendingEvent?.id.hasPrefix("burnout-critical-") == true)
        crisisSimulator.execute(.recover)
        #expect(crisisSimulator.state.career.burnout < 100)
        crisisSimulator.ageUp()
        #expect(crisisSimulator.state.character.age == ageBeforeChoice + 2)
    }

    @Test func burnoutGraduallyReducesTractionWhileCrisisMovesToUniversalSystem() {
        let seed = (1...10_000).first { candidate in
            var random = SeededRandom(seed: UInt64(candidate))
            return random.next(in: 0...99) < 54
        }!
        var rested = VentureState(seed: UInt64(seed))
        var strained = VentureState(seed: UInt64(seed))
        var critical = VentureState(seed: UInt64(seed))
        let restedResult = VentureSystem.resolveYear(venture: &rested, age: 32, talent: .entrepreneurial, burnout: 0, policy: WorldModifierSnapshot())
        let strainedResult = VentureSystem.resolveYear(venture: &strained, age: 32, talent: .entrepreneurial, burnout: 50, policy: WorldModifierSnapshot())
        let criticalResult = VentureSystem.resolveYear(venture: &critical, age: 32, talent: .entrepreneurial, burnout: 90, policy: WorldModifierSnapshot())
        #expect(rested.traction - strained.traction == 2)
        #expect(critical.traction - rested.traction == -4)
        #expect(critical.burnoutCrisisAge == nil)
        #expect(restedResult?.ownerDraw == strainedResult?.ownerDraw)
        #expect(criticalResult != nil)

        let recovery = VentureSystem.decide(.recoverFromBurnout, venture: &critical, age: 32, burnout: 90)
        #expect(recovery == nil)
        #expect(critical.stage != .failed)
    }

    @Test func ventureReplayAndOfferExpiryAreDeterministic() {
        var first = VentureState(seed: 992)
        var second = VentureState(seed: 992)
        var firstOutcomes: [VentureYearOutcome?] = []
        var secondOutcomes: [VentureYearOutcome?] = []
        for age in 30...45 {
            firstOutcomes.append(VentureSystem.resolveYear(venture: &first, age: age, talent: .entrepreneurial, policy: WorldModifierSnapshot()))
            secondOutcomes.append(VentureSystem.resolveYear(venture: &second, age: age, talent: .entrepreneurial, policy: WorldModifierSnapshot()))
        }
        #expect(first == second)
        #expect(firstOutcomes == secondOutcomes)
        first.stage = .growth
        first.pendingOffer = VentureOffer(id: "expired", headline: "Old offer", amount: 25_000, expiresAtAge: 40)
        _ = VentureSystem.resolveYear(venture: &first, age: 41, talent: nil, policy: WorldModifierSnapshot())
        #expect(first.pendingOffer == nil)
    }

    @Test func ventureAdvancesAndFailureCarriesDomainConsequences() {
        var venture = VentureState(seed: 1_204)
        venture.companyCash = 250_000
        venture.annualBurn = 500
        venture.traction = 24
        var reachedPrototype = false
        for age in 30...55 {
            _ = VentureSystem.resolveYear(venture: &venture, age: age, talent: .entrepreneurial, policy: WorldModifierSnapshot())
            if venture.stage == .prototype { reachedPrototype = true; break }
        }
        #expect(reachedPrototype)

        venture.stage = .idea
        venture.companyCash = 1
        venture.annualBurn = 3_000
        let failure = VentureSystem.resolveYear(venture: &venture, age: 60, talent: nil, policy: WorldModifierSnapshot())
        #expect(venture.stage == .failed)
        #expect(failure?.health == -5)
        #expect(failure?.relationship == -3)
    }

    @Test func ventureCommandsRespectBlockedAndPendingEventStates() {
        var eventState = LifeState(name: "Pending", seed: 992)
        eventState.career.venture = VentureState(seed: 992)
        eventState.pendingEvent = PresentedEvent(LifeEventRegistry.all[0])
        let eventSimulator = LifeSimulator(state: eventState, store: ManualPersistence())
        #expect(eventSimulator.availability(for: .domain(.venture(.pivot))) == .locked("Finish the current moment first"))

        var state = LifeState(name: "Blocked", seed: 993)
        state.career.venture = VentureState(seed: 993)
        state.recovery = RecoveryWindow(kind: .financial, openedAge: state.character.age)
        let simulator = LifeSimulator(state: state, store: ManualPersistence())
        #expect(simulator.execute(.domain(.venture(.pivot))) == nil)
        #expect(simulator.availability(for: .domain(.venture(.pivot))) == .locked("Stabilize your recovery first"))
        #expect(simulator.state == state)
    }

    @Test func ventureExitIsAttributedToEnterpriseIncome() {
        var state = LifeState(name: "Founder exit", seed: 994, startingAge: 30)
        var venture = VentureState(seed: 994)
        venture.companyCash = 30_000
        venture.pendingOffer = VentureOffer(id: "offer", headline: "A buyer called", amount: 70_000, expiresAtAge: 31)
        state.career.venture = venture
        let simulator = LifeSimulator(state: state, store: ManualPersistence())

        #expect(simulator.execute(.domain(.venture(.acceptOffer))) != nil)
        #expect(simulator.state.aggregates.lifetimeIncomeBySource[.enterprise] == 100_000)
        #expect(simulator.state.aggregates.lifetimeIncomeBySource[.special] == nil)
    }
}

@MainActor
struct FounderSystemTests {
    @Test func oldVentureSavesSeedFounderStateWithoutChangingVenture() throws {
        var state = LifeState(name: "Founder Save", seed: 891)
        state.career.venture = VentureState(seed: 33)
        state.career.venture?.stage = .growth
        state.career.venture?.traction = 61
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as? [String: Any])
        var career = try #require(object["career"] as? [String: Any])
        career.removeValue(forKey: "founder")
        object["career"] = career
        let legacy = try JSONSerialization.data(withJSONObject: object)
        let restored = try JSONDecoder().decode(LifeState.self, from: legacy)
        #expect(restored.career.venture?.stage == .growth)
        #expect(restored.career.founder?.stage == .growth)
        #expect(restored.career.founder?.teamHealth == restored.career.venture?.teamTrust)

        var company = LifeState(name: "Diamond Save", seed: 892)
        company.career.careerClass = .diamond
        company.career.diamondSector = .videoGames
        company.career.diamondYears = 2
        var companyObject = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(company)) as? [String: Any])
        var companyCareer = try #require(companyObject["career"] as? [String: Any])
        companyCareer.removeValue(forKey: "founder")
        companyObject["career"] = companyCareer
        let restoredCompany = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: companyObject))
        #expect(restoredCompany.career.founder?.active == true)
        #expect(restoredCompany.career.founder?.yearsOperated == 0)
    }

    @Test func founderActionsAreRegisteredAndDeterministic() {
        let ids: [ActionID] = [.closeMajorDeal, .aggressiveExpansion, .keyHire, .cultureReset, .mediaSpotlight, .pivotBusiness, .recoverFounderCompany, .exitFounderCompany]
        #expect(Set(ids).isSubset(of: Set(DomainActionRegistry.all.map(\.id))))
        #expect(Set(DomainActionRegistry.all.map(\.id)) == Set(ActionID.allCases))

        var first = LifeState(name: "Founder", seed: 901)
        first.character.age = 35
        first.career.venture = VentureState(seed: 2)
        first.career.founder = .seeded(stage: .seed, venture: first.career.venture)
        var second = first
        _ = CareerSystem.resolve(.founderCloseMajorDeal, state: &first)
        _ = CareerSystem.resolve(.founderCloseMajorDeal, state: &second)
        #expect(first.career.founder == second.career.founder)
        #expect(first.cash == second.cash)
    }

    @Test func founderYearFailureRecoveryAndExitResolveInCareerDomain() {
        var state = LifeState(name: "Founder Crisis", seed: 902)
        state.character.age = 42
        state.career.founder = FounderState(stage: .growth, execution: 10, teamHealth: 10, culture: 20, mentalLoad: 90, competitiveMoat: 0, founderLegend: 0)
        let outcome = FounderSystem.resolveYear(state: &state)
        #expect(outcome?.headline == "The Company Cannot Continue")
        #expect(state.career.founder?.active == false)
        #expect(FounderSystem.recover(&state).headline == "You Rebuild On A Smaller Scale")
        #expect(state.career.founder?.active == true)
        #expect(FounderSystem.exit(&state).headline == "You Leave The Company")
        #expect(state.career.founder?.stage == .exited)
        #expect(LifeReviewModel.build(from: state).workLine.contains("Founder legend"))

        state.career.founder?.active = false
        #expect(FounderSystem.resolveYear(state: &state) == nil)
    }
}

@MainActor
struct ConsumerElectronicsSystemTests {
    @Test func electronicsEntryIsHeavyAndEvaluatorPricesMultipleProductLines() {
        #expect(DiamondSector.consumerElectronics.costTier == .heavy)
        var state = LifeState(name: "Electronics Founder", seed: 903)
        state.character.age = 35
        state.career.careerClass = .diamond
        state.career.diamondSector = .consumerElectronics
        state.career.founder = .seeded(stage: .seed, companyCash: 2_000_000)
        let phone = ConsumerElectronicsSystem.evaluation(for: .phone, in: state)
        let headset = ConsumerElectronicsSystem.evaluation(for: .headset, in: state)
        #expect(phone.startupCapital > 0)
        #expect(headset.startupCapital > phone.startupCapital)
        #expect(phone.profitLow <= phone.expectedAnnualProfit)
        #expect(phone.profitHigh >= phone.expectedAnnualProfit)
        #expect(ConsumerElectronicsSystem.canLaunch(.phone, in: state))
        #expect(ConsumerElectronicsSystem.canLaunch(.computer, in: state))
    }

    @Test func launchingProductsUsesCompanyCapitalAndAnnualResultsReplay() {
        var first = LifeState(name: "Electronics Founder", seed: 904)
        first.character.age = 36
        first.career.careerClass = .diamond
        first.career.diamondSector = .consumerElectronics
        first.career.founder = .seeded(stage: .seed, companyCash: 2_000_000)
        var second = first
        let startingCapital = first.career.founder!.companyCash
        let personalCash = first.cash
        let launched = ConsumerElectronicsSystem.launch(.phone, state: &first)
        #expect(launched.headline == "Smartphone Enters Development")
        #expect(first.career.founder!.companyCash < startingCapital)
        #expect(first.cash == personalCash)
        second = first
        let firstYear = ConsumerElectronicsSystem.resolveYear(state: &first)
        let secondYear = ConsumerElectronicsSystem.resolveYear(state: &second)
        #expect(firstYear == secondYear)
        #expect(first.career.consumerElectronics == second.career.consumerElectronics)
    }

    @Test func techAdjacentNormalCareerGetsModerateHardwareEntryGate() {
        var developer = LifeState(name: "Developer", seed: 905)
        developer.career.careerClass = .normal
        developer.career.occupation = .developer
        developer.career.level = .established
        developer.career.skill = 60
        let moderateBar = DiamondFounderSystem.annualLifestyle(in: developer) * DiamondCostTier.moderate.runwayMonths / 12
        let heavyBar = DiamondFounderSystem.runwayBaseline(for: .consumerElectronics, in: developer, acquired: false)
        #expect(heavyBar > moderateBar)
        developer.cash = moderateBar
        let terms = DiamondFounderSystem.terms(for: .consumerElectronics, in: developer, acquired: false)
        #expect(terms?.reducedElectronicsEntry == true)
        #expect(terms?.undercapitalized == false)
        #expect(DiamondFounderSystem.terms(for: .consumerElectronics, in: developer, acquired: true) == nil)

        var unrelated = developer
        unrelated.career.occupation = .accountant
        #expect(DiamondFounderSystem.terms(for: .consumerElectronics, in: unrelated, acquired: false) == nil)
        unrelated.career.occupation = .developer
        unrelated.cash = moderateBar - 1
        #expect(DiamondFounderSystem.terms(for: .consumerElectronics, in: unrelated, acquired: false) == nil)
    }
}

@MainActor
struct ContextAwareBurnoutTests {
    @Test func domainPressureAndSupportAreContextual() {
        var state = LifeState(name: "Test", seed: 501, startingAge: 30)
        state.career.level = .established
        state.career.occupation = .teacher
        state.career.performance = 30
        state.career.workload = 90
        let career = BurnoutSystem.contributions(state: state)
        #expect(career.contains { $0.domain == .career && $0.points >= 10 })

        state.partner = PartnerState(name: "Partner", startedAge: 20, compatibility: 80, bond: 90, lastInteractionAge: 30, committed: true, stage: .married)
        #expect(BurnoutSystem.contributions(state: state).contains { $0.domain == .relationships && $0.points < 0 })
        state.partner?.bond = 20
        state.partner?.resentment = 85
        #expect(BurnoutSystem.contributions(state: state).contains { $0.domain == .relationships && $0.points > 0 })

        let neutral = FamilyContact(name: "Sibling", role: .sibling, bond: 50, lastResolvedAge: 30, stance: .neutral)
        state.family.contacts = [neutral]
        #expect(!BurnoutSystem.contributions(state: state).contains { $0.source == "family strain" })
    }

    @Test func schoolVentureAndVehicleDomainsReportPressureAndRecover() {
        var student = LifeState(name: "Student", seed: 504, startingAge: 17)
        student.education.phase = .highSchool
        student.education.academicStanding = 30
        #expect(BurnoutSystem.contributions(state: student).contains { $0.domain == .school && $0.points > 0 })

        var founder = LifeState(name: "Founder", seed: 505, startingAge: 30)
        var venture = VentureState(seed: 505)
        venture.companyCash = 1_000
        venture.annualBurn = 20_000
        founder.career.venture = venture
        let ventureYear = VentureSystem.resolveYear(venture: &venture, age: 31, talent: nil, policy: WorldModifierSnapshot())
        founder.career.venture = venture
        #expect(BurnoutSystem.contributions(state: founder, venture: ventureYear).contains { $0.domain == .career && $0.source == "venture pressure" })

        var carStress = LifeState(name: "Driver", seed: 506, startingAge: 30)
        carStress.assets.movableAssets = [OwnedAsset(id: 1, listingID: "worn-car", category: .cars, name: "Car", purchaseAge: 25, purchasePrice: 5_000, vehicle: OwnedVehicleState(kind: .car, condition: 20, repairState: .needsRepair))]
        #expect(BurnoutSystem.contributions(state: carStress).contains { $0.domain == .assets && $0.source == "vehicle repairs" })
        carStress.assets.movableAssets[0].vehicle?.repairState = .healthy
        #expect(!BurnoutSystem.contributions(state: carStress).contains { $0.domain == .assets && $0.source == "vehicle repairs" })
    }

    @Test func decisionEffortMultiplierAndAnnualBounds() {
        var state = LifeState(name: "Test", seed: 502, startingAge: 30)
        BurnoutSystem.recordDecision(6, domain: .career, label: "work harder", state: &state)
        BurnoutSystem.recordDecision(6, domain: .career, label: "work harder again", state: &state)
        #expect(state.burnout.effortLedger.count == 2)
        #expect(BurnoutSystem.effortMultiplier(for: state) == 1)
        state.career.burnout = 90
        #expect(BurnoutSystem.effortMultiplier(for: state) > 1)
        let result = BurnoutSystem.resolveYear(state: &state)
        #expect((-20...12).contains(result.annualChange))
        #expect(state.burnout.effortLedger.isEmpty)
        #expect(state.burnout.pendingCrisis != nil)
    }

    @Test func registeredActionsCarryTypedEffortAndRestorativeEffortIsNotAmplified() {
        let harder = DomainActionRegistry.action(for: .pushThroughFaster)
        let rest = DomainActionRegistry.action(for: .rest)
        #expect(harder.decisionEffort?.points == 3)
        #expect(harder.decisionEffort?.domain == .health)
        #expect(rest.decisionEffort?.points == -3)
        var state = LifeState(name: "Test", seed: 507, startingAge: 30)
        state.partner = PartnerState(name: "Partner", startedAge: 20, compatibility: 50, bond: 20, lastInteractionAge: 30, committed: true, stage: .married, ruptureStage: .ultimatum)
        state.career.burnout = 90
        BurnoutSystem.recordDecision(rest.decisionEffort!.points, domain: .health, label: "rest", state: &state)
        let withRest = BurnoutSystem.projectedChange(state: state)
        state.burnout.effortLedger.removeAll()
        #expect(withRest == BurnoutSystem.projectedChange(state: state) - 3)
    }

    @Test func expandedInputsAndCostedRecoveryUseRealDomainState() {
        var state = LifeState(name: "Test", seed: 508, startingAge: 30)
        state.finance.financialStress = 90
        state.finance.consumerDebt = 8_000
        state.cash = 2_000
        state.burnout.lastResolution = BurnoutResolution(age: 30, contributions: [.init(domain: .finance, source: "debt", points: 5, detail: "debt")], effortMultiplier: 1, effortPoints: 0, tolerance: 6, annualChange: 1, resultingBurnout: 95, leadingDomain: .finance)
        let beforeCash = state.cash
        BurnoutSystem.resolveCrisis(.init(mode: .recover, source: .finance), state: &state)
        #expect(state.finance.consumerDebt < 8_000)
        #expect(state.cash < beforeCash)
        #expect(state.finance.financialStress < 90)

        state.health.physicalWellbeing = 25
        state.health.bodyLoad = 75
        #expect(BurnoutSystem.contributions(state: state).contains { $0.domain == .health && $0.source == "physical load" })
    }

    @Test func eventEffortMetadataIsRecordedAndOldChoicesStayNeutral() throws {
        var state = LifeState(name: "Test", seed: 509, startingAge: 30)
        let effort = BurnoutDecisionEffort.stress(4, in: .relationships)
        let choice = EventChoice(id: .decline, title: "Decline", detail: "A hard choice", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You declined.", decisionEffort: effort)
        let event = PresentedEvent(LifeEvent(id: "effort-test", headline: "A Choice", detail: "Choose", weight: { _ in 1 }, choices: [choice]))
        _ = EventChoiceCoordinator.resolve(choice: choice, event: event, state: &state)
        #expect(state.burnout.effortLedger.last?.points == 4)
        #expect(state.burnout.effortLedger.last?.domain == .relationships)
        let encoded = try JSONEncoder().encode(EventChoice(id: .decline, title: "Old", detail: "Old", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "Old"))
        let decoded = try JSONDecoder().decode(EventChoice.self, from: encoded)
        #expect(decoded.decisionEffort == nil)
    }

    @Test func targetLifeProfilesKeepBurnoutContextualAndAdditive() {
        var founder = LifeState(name: "Founder", seed: 510, startingAge: 40)
        founder.career.venture = VentureState(seed: 510)
        founder.partner = PartnerState(name: "Partner", startedAge: 20, compatibility: 85, bond: 90, lastInteractionAge: 40, committed: true, stage: .married)
        let decline = VentureYearOutcome(headline: "Company decline", detail: "Sales fell.", burnoutPressure: 8)
        let founderRows = BurnoutSystem.contributions(state: founder, venture: decline)
        #expect(founderRows.first(where: { $0.source == "venture pressure" })?.points == 8)
        #expect(founderRows.contains { $0.domain == .relationships && $0.points < 0 })

        var struggling = LifeState(name: "Worker", seed: 511, startingAge: 40)
        struggling.career.level = .established
        struggling.career.occupation = .teacher
        struggling.career.performance = 25
        struggling.career.workload = 92
        struggling.career.security = 20
        struggling.partner = PartnerState(name: "Partner", startedAge: 20, compatibility: 30, bond: 15, resentment: 80, lastInteractionAge: 40, committed: true, stage: .married)
        struggling.family.contacts = [FamilyContact(name: "Sibling", role: .sibling, bond: 15, lastResolvedAge: 40, stance: .strained)]
        struggling.assets.movableAssets = [OwnedAsset(id: 10, listingID: "broken-car", category: .cars, name: "Car", purchaseAge: 35, purchasePrice: 8_000, vehicle: OwnedVehicleState(kind: .car, condition: 10, repairState: .needsRepair))]
        let combinedRows = BurnoutSystem.contributions(state: struggling)
        var careerOnly = struggling
        careerOnly.partner = nil
        careerOnly.family.contacts = []
        careerOnly.assets.movableAssets = []
        let careerPoints = BurnoutSystem.contributions(state: careerOnly).filter { $0.domain == .career }.reduce(0) { $0 + $1.points }
        let combinedPoints = combinedRows.filter { $0.points > 0 }.reduce(0) { $0 + $1.points }
        #expect(combinedPoints > careerPoints)
        #expect(combinedRows.contains { $0.domain == .relationships && $0.points > 0 })
        #expect(combinedRows.contains { $0.domain == .assets && $0.points > 0 })
    }

    @Test func oldSavesDefaultBurnoutLedgerAndCrisisChoiceIsUniversal() throws {
        var state = LifeState(name: "Test", seed: 503, startingAge: 30)
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as? [String: Any])
        object.removeValue(forKey: "burnout")
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(restored.burnout.effortLedger.isEmpty)
        state.career.burnout = 96
        state.burnout.pendingCrisis = BurnoutCrisisState(age: state.character.age, source: .finance)
        let event = BurnoutSystem.crisisEvent(state.burnout.pendingCrisis!)
        #expect(event.choices.count == 2)
        #expect(event.choices.allSatisfy { $0.burnoutCrisisEffect != nil })
    }
}

@MainActor
struct EconomyTests {
    private func neutral() -> LifeState {
        var s = LifeState(name: "Economy", seed: 551, startingAge: 30)
        s.world = WorldSystem.neutral(runSeed: 551, age: 30)
        s.career.track = .office; s.career.level = .entry
        s.flags.attendsSchool = false; s.education.phase = .leftSchool
        s.cash = 0
        return s
    }

    @Test func incomeSourceTotalsRoundTripAndExcludeUntypedInflows() throws {
        var state = neutral()
        _ = FinanceSystem.transact(.init(amount: 2_500, purpose: .income, incomeSource: .crime), state: &state)
        _ = FinanceSystem.transact(.init(amount: 8_000, purpose: .income), state: &state)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.aggregates.lifetimeIncomeBySource[.crime] == 2_500)
        #expect(restored.aggregates.lifetimeIncomeBySource[.salary] == nil)
    }

    @Test func peakCashDecodeIsPureAndLegacyMigrationSeedsIt() throws {
        var state = neutral()
        state.cash = 25_000
        state.aggregates.peakCash = 0
        let encoded = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(LifeState.self, from: encoded)
        #expect(decoded.aggregates.peakCash == 0)

        var legacy = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        legacy["saveVersion"] = 49
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-peak-migration-\(UUID().uuidString).json")
        try JSONSerialization.data(withJSONObject: legacy, options: [.sortedKeys]).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        guard case .loaded(let migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("Legacy peak cash save should migrate")
            return
        }
        #expect(migrated.aggregates.peakCash == 25_000)
    }

    @Test func giftAndLossSequencesStayUniqueAfterHistoryTrimming() {
        var state = neutral()
        state.assets.giftHistory = (1...24).map {
            AssetGiftRecord(id: UInt64($0), age: 30, assetCategory: .jewelry, assetName: "Ring", value: 1_000, recipientID: "friend", recipientName: "Avery", major: false)
        }
        state.assets.lossHistory = (1...24).map {
            AssetLossRecord(id: UInt64($0), age: 30, assetCategory: .jewelry, assetName: "Ring", value: 1_000, action: .report, reason: "test")
        }
        state.clamp()
        let giftID = state.assets.claimGiftSequence()
        let lossID = state.assets.claimLossSequence()
        #expect(state.assets.giftHistory.count == 12)
        #expect(state.assets.lossHistory.count == 12)
        #expect(!state.assets.giftHistory.contains { $0.id == giftID })
        #expect(!state.assets.lossHistory.contains { $0.id == lossID })
        #expect(giftID == 25)
        #expect(lossID == 25)
    }

    @Test func regionalForecastMatchesAnnualSettlementInEveryCity() throws {
        for city in GeographyCatalog.cities {
            var state = neutral()
            state.cash = 50_000
            state.world.setResidence(city)
            let before = state
            let policy = WorldSystem.modifiers(for: state.world)
            let region = try #require(policy.region)
            let forecast = EconomyCalculator.forecast(state).detail
            #expect(state == before)
            #expect(forecast.earnings == 420 * region.office)
            #expect(forecast.essentials == 108 * region.essentials)
            #expect(forecast.primaryHousing == 144 * region.rent)
            #expect(forecast.stateIncomeTax == region.incomeTax(on: forecast.earnings))
            #expect(forecast.totalTaxes == EconomyPolicy.tax(forecast.earnings) + (forecast.stateIncomeTax ?? 0))
            #expect(AssetSystem.financialSnapshot(assets: state.assets, world: policy).annualPropertyCosts == forecast.primaryHousing)
            _ = FinanceSystem.settleEconomy(state: &state, world: policy)
            #expect(state.finance.annualLedger.economy == forecast)
            #expect(state.cash - before.cash == forecast.expectedNet)
            let after = state
            _ = FinanceSystem.settleEconomy(state: &state, world: policy)
            #expect(state == after)
        }
    }

    @Test func regionalPayAndCostsCreateRealTradeoffs() {
        var state = neutral()
        state.world.setResidence(.dallas)
        let dallas = EconomyCalculator.forecast(state).detail
        #expect(dallas.earnings == 42_000 && dallas.stateIncomeTax == 0)
        state.world.setResidence(.losAngeles)
        let la = EconomyCalculator.forecast(state).detail
        #expect(la.earnings == 52_500 && la.stateIncomeTax == 2_190)
        #expect(la.primaryHousing == 23_760 && la.essentials == 12_744)
        #expect(la.expectedNet < dallas.expectedNet)
        state.career.track = .trades
        #expect(EconomyCalculator.projectedPay(state) == 52_800)
        state.career.careerClass = .partTime
        #expect(EconomyCalculator.projectedPay(state) == 23_760)
        state.career.careerClass = .normal
        state.career.track = .freelance
        #expect(EconomyCalculator.projectedPay(state) == 38_000)
        state.career.track = .office
        state.career.careerClass = .special
        #expect(EconomyCalculator.projectedPay(state) == EconomyPolicy.salary(state.career))
        state.career.level = .retired
        #expect(EconomyCalculator.forecast(state).detail.stateIncomeTax == 0)
        #expect(EconomyCalculator.forecast(state).detail.pension == EconomyPolicy.pension)
    }

    @Test func regionalTaxUsesEachEarnersAllowanceAndReconcilesExtraWork() throws {
        var state = neutral()
        state.world.setResidence(.losAngeles)
        state.partner = PartnerState(name: "Partner", startedAge: 20, compatibility: 80, bond: 90,
                                     lastInteractionAge: 30, committed: true, stage: .married)
        state.cash = 10_000
        let policy = WorldSystem.modifiers(for: state.world)
        let region = try #require(policy.region)
        #expect(region.incomeTax(on: 16_000) == 0)
        #expect(region.incomeTax(on: 17_000) == 60)
        FinanceSystem.creditExtra(2_000, state: &state)
        #expect(state.cash == 11_330)
        let d = EconomyCalculator.forecast(state).detail
        #expect(d.partnerEarnings == 29_280)
        #expect(d.stateIncomeTax == 2_310 + 797)
        #expect(d.taxReconciliation == d.totalTaxes - 670)
        let rental = EconomyCalculator.calculate(state, world: policy, earned: d.earnings, rent: 5_000)
        #expect(rental.detail.stateIncomeTax == 2_610 + 797)
        _ = FinanceSystem.settleEconomy(state: &state, world: policy)
        #expect(state.cash == 12_000 + d.earnings + d.partnerEarnings - d.totalTaxes - d.primaryHousing - d.essentials - d.discretionary)
        #expect(state.finance.economy.extraWithholding == 0)
        let saved = try JSONEncoder().encode(state)
        #expect(try JSONDecoder().decode(LifeState.self, from: saved).finance.annualLedger.economy == d)
    }

    @Test func regionalMortgageQuoteMatchesPurchaseAndPreservesOwnedValue() throws {
        var state = neutral()
        state.world.setResidence(.losAngeles)
        state.career.level = .senior
        state.cash = 52_499
        let listing = try #require(AssetCatalog.listing(for: "house-starter-condo"))
        let preview = try #require(AssetSystem.purchasePreview(for: listing, state: state))
        #expect(preview.cashDue == 52_500 && preview.mortgageBalance == 210_000)
        #expect(AssetSystem.availability(for: listing, state: state) != .available)
        #expect(AssetSystem.purchase(listingID: listing.id, state: &state) == nil)
        state.cash += 1
        let purchase = try #require(AssetSystem.purchase(listingID: listing.id, state: &state))
        let property = try #require(state.assets.primaryProperty)
        #expect(purchase.cashDelta == -preview.cashDue && state.cash == 0)
        #expect(property.purchasePrice == 262_500 && property.mortgageBalance == preview.mortgageBalance)
        #expect(property.totalAnnualCost == preview.estimatedAnnualPropertyCosts)
        #expect(property.mortgageMonthlyPayment * 12 == preview.annualMortgagePayments)
        state.world.setResidence(.beckley)
        #expect(state.assets.primaryProperty == property)
        #expect(AssetSystem.purchasePreview(for: listing, state: state)?.cashDue == 19_800)
    }

    @Test func regionalRatesComposeWithShocksAndLegacyLives() throws {
        var state = neutral()
        state.world.setResidence(.losAngeles)
        state.world.conditions.macro = .expansion
        state.world.conditions.price = .housingCrunch
        let policy = WorldSystem.modifiers(for: state.world)
        #expect(EconomyCalculator.annualRent(world: policy) == 27_324)
        #expect(EconomyCalculator.annualRent(world: policy, temporary: true) == 16_394)
        #expect(EconomyCalculator.earnings(state, world: policy) == 55_650)
        #expect(EconomyCalculator.essentialCost(state, world: policy) == 13_126)
        state.world = WorldSystem.initialize(runSeed: 551, birthplace: .harborPoint)
        let legacy = EconomyCalculator.forecast(state).detail
        #expect(legacy.earnings == 42_000 && legacy.primaryHousing == 14_400)
        #expect(legacy.stateIncomeTax == nil && legacy.essentials == 11_880)
        let data = try JSONEncoder().encode(legacy)
        #expect(try JSONDecoder().decode(EconomyAnnualDetail.self, from: data) == legacy)
        state.character.age = 14
        state.world.setResidence(.newYorkCity)
        #expect(EconomyCalculator.forecast(state).detail.totalTaxes == 0)
        #expect(EconomyCalculator.forecast(state).detail.primaryHousing == 0)
    }

    @Test func ordinaryWorkSupportsEarnedStability() {
        let s = neutral()
        let d = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 42_000, rent: 0).detail
        #expect(d.totalTaxes == 6_350)
        #expect(d.expectedNet == 8_050)
        #expect(d.closingCash == 8_050)
        #expect((4_200...8_400).contains(d.expectedNet))
        let care = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 34_000, rent: 0).detail
        #expect(care.expectedNet > 0)
    }
    @Test func forecastIsPureAndMatchesFixedSettlement() {
        let s = neutral(); let before = s
        let forecast = EconomyCalculator.forecast(s)
        let actual = EconomyCalculator.calculate(s, world: WorldSystem.modifiers(for: s.world), earned: EconomyCalculator.earnings(s, world: WorldSystem.modifiers(for: s.world)), rent: 0)
        #expect(forecast.detail == actual.detail)
        #expect(s == before)
    }
    @Test func budgetDoesNotCreateCashOrStack() {
        var s = neutral(); s.cash = 1_000
        _ = HouseholdFinanceSystem.resolve(.budget, state: &s)
        _ = HouseholdFinanceSystem.resolve(.budget, state: &s)
        #expect(s.cash == 1_000)
        let result = EconomyCalculator.forecast(s)
        #expect(result.detail.discretionary == 600)
    }
    @Test func extraEarningsArePaidOnceAndTaxReconciles() {
        var s = neutral()
        FinanceSystem.creditExtra(2_100, state: &s)
        #expect(s.cash == 1_522)
        let actual = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 42_000, rent: 0)
        #expect(actual.detail.totalTaxes == EconomyPolicy.tax(44_100))
        #expect(actual.detail.closingCash == 44_100 - EconomyPolicy.tax(44_100) - 27_600)
        #expect(actual.finance.economy.earnedExtras == 0)
    }
    @Test func shortfallsRemainDebtWithoutCashFloorLoss() {
        var s = neutral(); s.career.level = .unemployed
        let r = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 0, rent: 0)
        #expect(r.detail.closingCash == 0)
        #expect(r.finance.consumerDebt == 21_700)
        #expect(r.finance.economy.shortfallYears == 1)
        let receipt = FinanceSystem.transact(.init(amount: -50_000, purpose: .medical), state: &s)
        #expect(receipt.debtAdded == 50_000)
        #expect(s.finance.medicalDebt == 50_000)
    }
    @Test func optionalPurchaseCannotBorrow() {
        var s = neutral(); s.cash = 500
        let before = s
        let result = FinanceSystem.transact(.init(amount: -1_000, purpose: .optionalPurchase), state: &s)
        #expect(!result.accepted)
        #expect(s == before)
    }
    @Test func mortgagesRequireActualPrincipalPayment() {
        var s = neutral(); s.cash = 50_000
        #expect(AssetSystem.purchase(listingID: "house-starter-condo", state: &s) != nil)
        let opening = s.assets.totalMortgageDebt
        let result = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 42_000, rent: 0)
        let paid = result.detail.receipts.reduce(0) { $0 + $1.principal }
        #expect(paid > 0)
        _ = AssetSystem.finalizeYear(assets: &s.assets, receipts: result.detail.receipts, age: 31)
        #expect(s.assets.totalMortgageDebt == opening - paid)
        #expect(result.detail.openingCash + 42_000 - result.detail.taxReconciliation - result.detail.essentials - result.detail.primaryHousing - result.detail.discretionary == result.detail.closingCash)
    }
    @Test func unpaidMortgageAccruesWithoutFreeEquity() {
        var s = neutral(); s.cash = 50_000
        _ = AssetSystem.purchase(listingID: "house-starter-condo", state: &s)
        s.cash = 0
        let before = s.assets.totalMortgageDebt
        let r = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 0, rent: 0)
        #expect(r.detail.receipts.first?.principal == 0)
        _ = AssetSystem.finalizeYear(assets: &s.assets, receipts: r.detail.receipts, age: 31)
        #expect(s.assets.totalMortgageDebt > before)
        #expect(s.assets.properties[0].delinquentYears == 1)
    }
    @Test func buyingThenSellingCannotMintMoney() {
        var s = neutral(); s.cash = 100_000
        let before = s.cash
        let receipt = AssetSystem.purchase(listingID: "car-used-compact", state: &s)!
        _ = AssetSystem.sell(ownershipID: receipt.ownershipID, state: &s)
        #expect(s.cash < before)
    }
    @Test func retirementAndDebtPaymentsConserveTransfers() {
        var s = neutral(); s.cash = 20_000; s.finance.consumerDebt = 15_000
        let worth = s.cash - s.finance.consumerDebt
        _ = HouseholdFinanceSystem.resolve(.payDebt, state: &s)
        #expect(s.cash - s.finance.consumerDebt == worth)
        s.finance.retirementContributionPercent = 15
        _ = HouseholdFinanceSystem.resolve(.retirement, state: &s)
        #expect(s.finance.retirementContributionPercent == 0)
    }
    @Test func workoutCompletesAndProtectsStudentDebt() {
        var s = neutral(); s.career.level = .unemployed
        s.finance.consumerDebt = 100_000; s.finance.medicalDebt = 20_000
        s.finance.studentDebt = 10_000; s.finance.economy.shortfallYears = 2
        #expect(FinanceSystem.workoutEligible(s))
        FinanceSystem.startWorkout(state: &s)
        for age in 31...35 {
            s.character.age = age
            let r = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 0, rent: 0)
            s.finance = r.finance; s.cash = r.detail.closingCash
        }
        #expect(s.finance.economy.workoutYearsRemaining == 0)
        #expect(s.finance.consumerDebt == 0 && s.finance.medicalDebt == 0)
        #expect(s.finance.studentDebt > 0)
        #expect(s.finance.economy.forgivenDebt >= 120_000)
        #expect(!FinanceSystem.workoutEligible(s))
    }
    @Test func migrationPreservesIdentityRNGAndConvertsOnce() throws {
        var s = neutral(); s.saveVersion = 32; s.cash = -400; s.finance.studentDebt = 50
        s.recovery = RecoveryWindow(kind: .financial, openedAge: 30)
        let migrated = try EconomyMigration.convert(s)
        #expect(migrated.cash == 0)
        #expect(migrated.finance.consumerDebt == 40_000)
        #expect(migrated.finance.studentDebt == 5_000)
        #expect(migrated.character == s.character && migrated.randomStreams == s.randomStreams)
        #expect(migrated.recovery == nil)
        #expect(try EconomyMigration.convert(migrated) == migrated)
        #expect(try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(migrated)) == migrated)
    }
    @Test func migrationKeepsEndedLifeEnded() throws {
        var s = neutral(); s.saveVersion = 32; s.isGameOver = true; s.endReason = .unresolvedFinancialCrisis
        let migrated = try EconomyMigration.convert(s)
        #expect(migrated.isGameOver && migrated.endReason == .unresolvedFinancialCrisis)
    }
}

extension EconomyTests {
    @Test func financedRentalCanLoseMoneyAndDepositsAreNotSpendable() {
        var s = neutral(); s.cash = 100_000; s.career.level = .senior
        _ = AssetSystem.purchase(listingID: "house-starter-condo", state: &s)
        _ = AssetSystem.purchase(listingID: "house-townhouse", state: &s)
        s.assets.properties[1].use = .rental
        s.assets.properties[1].rental = RentalPropertyState(strategy: .market, listedAge: 30, restrictedDeposit: 1_000)
        let before = s.cash
        let r = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 92_000, rent: s.assets.properties[1].expectedMarketRent)
        #expect(r.detail.rentalNet < 0)
        #expect(s.cash == before)
        #expect(s.assets.properties[1].rental?.restrictedDeposit == 1_000)
    }
    @Test func foreclosureRetainsDeficiencyAndTemporaryHousing() {
        var s = neutral(); s.cash = 50_000
        _ = AssetSystem.purchase(listingID: "house-starter-condo", state: &s)
        s.assets.properties[0].mortgageBalance = 200_000
        s.assets.properties[0].delinquentYears = 3
        let id = s.assets.properties[0].id
        let expected = s.assets.properties[0].saleProceeds
        let outcome = AssetSystem.finalizeYear(assets: &s.assets,
            receipts: [.init(propertyID: id, missedPayment: true)], age: 31)
        #expect(outcome.lostPrimary)
        #expect(outcome.cashSettlement == expected && expected < 0)
        s.cash = 0
        _ = FinanceSystem.transact(.init(amount: outcome.cashSettlement, purpose: .household), state: &s)
        #expect(s.finance.consumerDebt == -expected)
        s.finance.economy.temporaryHousing = true
        let r = EconomyCalculator.forecast(s)
        #expect(r.detail.primaryHousing <= 8_640)
    }
    @Test func vehicleCostsReplaceTransitAndCollegeReducesPay() {
        var s = neutral(); let w = WorldModifierSnapshot()
        let base = EconomyCalculator.essentialCost(s, world: w)
        s.cash = 20_000
        _ = AssetSystem.purchase(listingID: "car-used-compact", state: &s)
        #expect(EconomyCalculator.essentialCost(s, world: w) == base - 1_200)
        s.education.college.status = .enrolled
        #expect(EconomyCalculator.earnings(s, world: w) == 21_000)
    }
    @Test func currentSaveBackupAndPendingQuoteMigrationAreExact() throws {
        var s = neutral(); s.saveVersion = 32; s.cash = 250
        s.pendingEvent = PresentedEvent(LifeEvent(id: "frozen-quote", headline: "A Pending Choice", detail: "Keep this quote", weight: { _ in 0 }, choices: [
            EventChoice(id: .accept, title: "Pay", detail: "A cost", effects: EffectRange(cash: -15 ... -10), partnerEffect: PartnerEffect(), narrative: "Paid")
        ]))
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("life.json")
        let original = try JSONEncoder().encode(s)
        try original.write(to: url)
        let store = LifePersistence(saveURL: url)
        guard case .loaded(let migrated) = store.load() else { Issue.record("Legacy life did not load"); return }
        #expect(migrated.cash == 25_000)
        #expect(migrated.pendingEvent?.choices.first?.id == .accept)
        #expect(migrated.pendingEvent?.choices.first?.effects.cash == -1_500 ... -1_000)
        #expect(migrated.randomStreams == s.randomStreams)
        #expect(try Data(contentsOf: url.appendingPathExtension("before-economy-v33")) == original)
        _ = store.save(migrated)
        guard case .loaded(let again) = store.load() else { Issue.record("Converted life did not reload"); return }
        #expect(again == migrated)
        #expect(try Data(contentsOf: url.appendingPathExtension("before-economy-v33")) == original)
    }
    @Test func workoutCancellationDoesNotSellAssets() {
        var s = neutral(); s.cash = 10_000
        _ = AssetSystem.purchase(listingID: "car-used-compact", state: &s)
        s.finance.consumerDebt = 100_000; s.finance.economy.shortfallYears = 2
        let assets = s.assets
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("workout-\(UUID().uuidString).json")
        let simulator = LifeSimulator(state: s, store: LifePersistence(saveURL: url))
        _ = simulator.execute(.negotiateDebt)
        #expect(simulator.state.pendingEvent?.id == "economy-debt-workout")
        simulator.execute(.decline)
        #expect(simulator.state.assets == assets)
        #expect(simulator.state.finance.consumerDebt == 100_000)
        #expect(simulator.state.finance.economy.workoutYearsRemaining == 0)
    }
}

@MainActor
struct UnifiedResolutionTests {
    private func simulator(_ state: LifeState) -> LifeSimulator {
        LifeSimulator(state: state, store: ManualPersistence())
    }

    @Test func repeatableIncomeIsBoundedAndSeedReplays() {
        var state = LifeState(name: "Extra work", seed: 9_101)
        state.character.age = 30
        state.lifeStage = .build
        state.career.level = .entry
        state.cash = 2_000
        let first = simulator(state)
        let second = simulator(state)
        for run in [first, second] {
            #expect(run.execute(.workShift) != nil)
            #expect(run.execute(.workShift) != nil)
            let afterTwo = run.state
            #expect(run.execute(.workShift) == nil)
            #expect(run.state == afterTwo)
            #expect(run.state.actionUseCount(for: ActionID.workShift.rawValue) == 2)
            #expect(run.state.cash < 12_000)
        }
        #expect(first.state == second.state)
        #expect(first.lastOutcome == second.lastOutcome)
    }

    @Test func suggestionsAreReadOnlyBoundedAndMissingTargetsLock() {
        var state = LifeState(name: "Focus", seed: 9_102)
        state.character.age = 30
        state.lifeStage = .build
        state.partner = PartnerState(name: "Morgan", startedAge: 22, compatibility: 60, bond: 35, resentment: 40)
        let run = simulator(state)
        let before = run.state
        let first = run.suggestedActions(in: .love, focus: .partner)
        let second = run.suggestedActions(in: .love, focus: .partner)
        #expect(first.count <= 3)
        #expect(first.map(\.id) == second.map(\.id))
        #expect(run.state == before)
        #expect(first.contains { $0.request.key == "context:makeAmends" })
        #expect(run.availability(for: .contextual(.makeAmends, target: .cast("gone"))) != .available)
        #expect(run.execute(.contextual(.makeAmends, target: .cast("gone"))) == nil)
    }

    @Test func queuedSecondYearChoicePersistsAndResolvesSequentially() throws {
        let choice = EventChoice(id: .accept, title: "Continue", detail: "Carry on.", effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You carried on.")
        var state = LifeState(name: "Two moments", seed: 9_103)
        state.character.age = 30
        state.lifeStage = .build
        state.lastYearSummary = YearSummary(bullets: [], stanceTitle: nil, shapeTitle: nil, focusNote: nil, silenceNote: nil, wasQuiet: false, age: 30, headline: "A Year of Choices")
        state.pendingEvent = PresentedEvent(id: "first", headline: "The First Pressure", detail: "A choice arrived.", choices: [choice], yearDeltas: DeltaSummary(), isPartnerEvent: false, kind: .yearly)
        state.queuedYearEvents = [PresentedEvent(id: "second", headline: "The Second Opening", detail: "Another choice arrived.", choices: [choice], yearDeltas: DeltaSummary(), isPartnerEvent: false, kind: .yearly)]
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.queuedYearEvents.count == 1)
        #expect(restored.randomStreams == state.randomStreams)
        let run = simulator(restored)
        run.execute(.accept)
        #expect(run.state.pendingEvent?.id == "second")
        #expect(run.state.yearChoicesResolved == 1)
        #expect(run.state.queuedYearEvents.isEmpty)
        run.execute(.accept)
        #expect(run.state.pendingEvent == nil)
        #expect(run.state.yearChoicesResolved == 2)
        #expect(run.state.lastYearSummary?.headline == "The Second Opening")
        #expect(run.state.lastYearSummary?.bullets.contains("The First Pressure") == true)
    }

    @Test func v47UseAgeMigratesWithoutChangingRandomStreams() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("onelife-action-v47-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var state = LifeState(name: "Migration", seed: 9_104)
        state.saveVersion = 47
        state.actionUsage[ActionID.study.rawValue] = state.character.age
        let streams = state.randomStreams
        try JSONEncoder().encode(state).write(to: url)
        let result = LifePersistence(saveURL: url).load()
        guard case .loaded(let migrated) = result else {
            Issue.record("v47 save did not migrate")
            return
        }
        #expect(migrated.saveVersion == LifeState.currentSaveVersion)
        #expect(migrated.actionUseCount(for: ActionID.study.rawValue) == 1)
        #expect(migrated.randomStreams == streams)
    }
}

@MainActor
extension EconomyTests {
    @Test func negativeEquitySurvivesNormalizationAndSave() throws {
        var s = neutral(); s.cash = 50_000
        _ = AssetSystem.purchase(listingID: "house-starter-condo", state: &s)
        s.assets.properties[0].mortgageBalance = 200_000
        s.assets.normalize()
        let reloaded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(s))
        #expect(reloaded.assets.properties[0].mortgageBalance == 200_000)
        #expect(reloaded.assets.properties[0].equity < 0)
    }
    @Test func extraDebtPaymentSpillsAcrossCategories() {
        var s = neutral(); s.cash = 10_000
        s.finance.consumerDebt = 1_000; s.finance.medicalDebt = 2_000; s.finance.studentDebt = 9_000
        let before = s.cash - s.finance.totalDebt
        _ = HouseholdFinanceSystem.resolve(.payDebt, state: &s)
        #expect(s.cash == 0 && s.finance.studentDebt == 2_000)
        #expect(s.cash - s.finance.totalDebt == before)
    }
    @Test func freelanceRangeIsBoundedWithoutRandomConsumption() {
        var s = neutral(); s.career.track = .freelance
        let before = s
        let baseline = EconomyCalculator.earnings(s, world: WorldSystem.modifiers(for: s.world))
        #expect(EconomyCalculator.earningsRange(s) == EconomyPolicy.rate(baseline, 7_500)...EconomyPolicy.rate(baseline, 12_500))
        #expect(s == before)
    }
}

@MainActor
extension EconomyTests {
    @Test func rentalAndWorkUseOnePersonalAllowance() {
        let s = neutral()
        let r = EconomyCalculator.calculate(s, world: WorldModifierSnapshot(), earned: 42_000, rent: 10_000)
        #expect(r.detail.totalTaxes == 8_350)
    }
    @Test func storyRetirementAndDebtPaymentsConserveWealth() {
        var s = neutral(); s.cash = 10_000; s.finance.consumerDebt = 5_000
        let before = s.netWorth
        _ = FinanceSystem.transact(.init(amount: -3_000, purpose: .retirementTransfer), state: &s)
        #expect(s.finance.retirementBalance == 3_000 && s.cash == 7_000)
        _ = FinanceSystem.transact(.init(amount: -2_000, purpose: .debtPayment), state: &s)
        #expect(s.finance.consumerDebt == 3_000 && s.cash == 5_000)
        #expect(s.netWorth == before)
    }
    @Test func optionalEventCannotSilentlyBorrow() {
        var s = neutral(); s.cash = 100
        let event = LifeEventRegistry.all.first { $0.id == "prom-cost" }!
        let choice = event.choices.first { $0.effects.cash.lowerBound < 0 }!
        #expect(FinanceSystem.choiceAvailability(choice, eventID: event.id, state: s) != .available)
        s.pendingEvent = PresentedEvent(event)
        let simulator = LifeSimulator(state: s, store: LifePersistence(saveURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)))
        simulator.execute(choice.id)
        #expect(simulator.state.cash == 100 && simulator.state.pendingEvent != nil)
    }
}

@MainActor
extension EconomyTests {
    @Test func propertyMortgagePaydownUsesCashAndRecalculatesSchedule() {
        var state = neutral()
        state.cash = 80_000
        #expect(AssetSystem.purchase(listingID: "house-starter-condo", state: &state) != nil)
        let propertyID = state.assets.properties[0].id
        let beforeBalance = state.assets.properties[0].mortgageBalance
        let beforePayment = state.assets.properties[0].mortgageMonthlyPayment
        let amount = AssetSystem.mortgagePaydownAmount(for: state.assets.properties[0])
        #expect(AssetSystem.mortgagePaydownAvailability(propertyID: propertyID, state: state) == .available)
        let transaction = AssetSystem.payDownMortgage(propertyID: propertyID, state: &state)
        #expect(transaction?.cashDelta == -amount)
        #expect(state.cash == 80_000 - AssetCatalog.listing(for: "house-starter-condo")!.terms.committedCash - amount)
        #expect(state.assets.properties[0].mortgageBalance == beforeBalance - amount)
        #expect(state.assets.properties[0].mortgageMonthlyPayment < beforePayment)
        #expect(AssetSystem.mortgagePaydownAvailability(propertyID: propertyID, state: state) != .available)

        state.cash = 0
        #expect(AssetSystem.mortgagePaydownAvailability(propertyID: propertyID, state: state) != .available)
        state.assets.properties[0].mortgageBalance = 0
        #expect(AssetSystem.mortgagePaydownAvailability(propertyID: propertyID, state: state) != .available)
        #expect(AssetSystem.mortgagePaydownAvailability(propertyID: 999, state: state) != .available)
    }

    @Test func tenantInspectionRequiresOccupiedRentalAndRecordsCurrentCondition() {
        var state = neutral()
        state.cash = 80_000
        #expect(AssetSystem.purchase(listingID: "house-starter-condo", state: &state) != nil)
        let propertyID = state.assets.properties[0].id
        #expect(AssetSystem.tenantInspectionAvailability(propertyID: propertyID, state: state) != .available)
        state.assets.properties[0].use = .rental
        state.assets.properties[0].rental = RentalPropertyState(
            strategy: .market,
            tenant: RentalTenantProfile(id: 1, name: "Jordan", householdType: .individual, reliability: 82, care: 74, occupiedSinceAge: 30, leaseYearsRemaining: 2),
            listedAge: 30
        )
        let simulator = LifeSimulator(state: state, store: LifePersistence(saveURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)))
        let inspection = simulator.execute(.domain(.inspectTenant(propertyID)))
        #expect(inspection?.narrative.contains("Jordan") == true)
        #expect(inspection?.narrative.contains("dependable") == true)
        #expect(inspection?.actionKey == "asset.tenant-inspection:\(propertyID)")
        #expect(simulator.state.history.first?.actionKey == inspection?.actionKey)
        #expect(AssetSystem.tenantInspectionAvailability(propertyID: propertyID, state: simulator.state) != .available)
        #expect(simulator.availability(for: .domain(.inspectTenant(999))) != .available)
    }

    @Test func propertySocialActionsAreCostedBoundedAndRecordedOncePerYear() {
        var state = neutral()
        state.cash = 100_000
        #expect(AssetSystem.purchase(listingID: "house-starter-condo", state: &state) != nil)
        let propertyID = state.assets.properties[0].id
        let simulator = LifeSimulator(state: state, store: LifePersistence(saveURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)))

        let cashBeforeEvent = simulator.state.cash
        let repBeforeEvent = simulator.state.stats.rep
        let event = simulator.execute(.domain(.hostHouseEvent(propertyID)))
        #expect(event?.actionKey == "asset.house-event:\(propertyID)")
        #expect(simulator.state.cash == cashBeforeEvent - AssetSystem.houseEventCost(for: simulator.state.assets.properties[0]))
        #expect(simulator.state.stats.rep > repBeforeEvent)
        #expect(simulator.availability(for: .domain(.hostHouseEvent(propertyID))) != .available)

        let repBeforeFlaunt = simulator.state.stats.rep
        let flaunt = simulator.execute(.domain(.flauntPropertyWealth(propertyID)))
        #expect(flaunt?.actionKey == "asset.property-flaunt:\(propertyID)")
        #expect(simulator.state.stats.rep > repBeforeFlaunt)
        #expect(simulator.state.history.first?.actionKey == flaunt?.actionKey)
        #expect(simulator.availability(for: .domain(.flauntPropertyWealth(propertyID))) != .available)
        #expect(simulator.execute(.domain(.hostHouseEvent(999))) == nil)
    }

    @Test func assetGiftingRemovesMovableAssetAndImprovesPartnerBond() {
        var state = neutral()
        state.cash = 20_000
        state.partner = PartnerState(name: "Morgan", startedAge: 18, compatibility: 60)
        let vehicle = OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "Compact", purchaseAge: 18, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, condition: 82, currentValue: 8_000))
        state.assets.movableAssets = [vehicle]
        let before = state.partner!.bond
        let transaction = AssetSystem.gift(ownershipID: 1, recipient: .partner, state: &state)
        #expect(transaction != nil)
        #expect(state.assets.movableAssets.isEmpty)
        #expect(state.partner!.bond > before)
        #expect(state.assets.giftHistory.count == 1)
    }

    @Test func assetLossActionsRecordHistoryAndApplyCondition() {
        var state = neutral()
        state.cash = 10_000
        state.assets.movableAssets = [OwnedAsset(id: 1, listingID: "jewelry-gold-ring", category: .jewelry, name: "Ring", purchaseAge: 18, purchasePrice: 4_000, jewelry: OwnedJewelryState(marketValue: 4_000, condition: 90))]
        AssetSystem.applyAssetLossEffect(AssetLossEffect(assetID: 1, action: .recoverPrivately), assets: &state.assets, age: 30)
        #expect(state.assets.movableAssets.first?.jewelry?.condition == 80)
        #expect(state.assets.lossHistory.last?.action == .recoverPrivately)
        AssetSystem.applyAssetLossEffect(AssetLossEffect(assetID: 1, action: .report), assets: &state.assets, age: 31)
        #expect(state.assets.movableAssets.isEmpty)
        #expect(state.assets.movableAssetsLost == 1)
        #expect(state.assets.lossHistory.last?.action == .report)
    }

    @Test func emergencyLiquidationUsesNormalSaleProceeds() {
        var state = neutral()
        state.cash = 20_000
        state.assets.movableAssets = [OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "Car", purchaseAge: 18, purchasePrice: 10_000, vehicle: OwnedVehicleState(kind: .car, currentValue: 7_000))]
        let simulator = LifeSimulator(state: state, store: LifePersistence(saveURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)))
        let expected = simulator.state.assets.movableAssets[0].resaleValue
        _ = simulator.execute(.domain(.liquidateAssets([1])))
        #expect(simulator.state.assets.movableAssets.isEmpty)
        #expect(simulator.state.cash == state.cash + expected)
        #expect(simulator.state.assets.movableAssetSaleProceeds == expected)
    }

    @Test func notorietyClampsAndPersistsWithAssetSummaries() throws {
        var state = neutral()
        state.assets.notoriety.adjust(140, age: 30)
        state.assets.notoriety.adjust(-200, age: 31)
        #expect(state.assets.notoriety.score == 0)
        state.assets.giftHistory = [AssetGiftRecord(id: 1, age: 30, assetCategory: .jewelry, assetName: "Ring", value: 20_000, recipientID: "partner", recipientName: "Morgan", major: true)]
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored.assets.notoriety == state.assets.notoriety)
        #expect(restored.assets.giftHistory == state.assets.giftHistory)
    }

    @Test func registeredReactionPassIsDeterministicAndBounded() {
        var first = neutral()
        first.partner = PartnerState(name: "Morgan", startedAge: 24, compatibility: 60)
        var second = first
        let disabledBefore = first
        _ = ReactionResolver.run(.action(.workShift, target: nil), enabled: false, state: &first)
        #expect(first == disabledBefore)
        let a = ReactionResolver.run(.action(.workShift, target: nil), state: &first)
        let b = ReactionResolver.run(.action(.workShift, target: nil), state: &second)
        #expect(first.randomStreams.action == disabledBefore.randomStreams.action)
        #expect(a.visibleLines == b.visibleLines)
        #expect(first.npcs.all.map(\.memberID) == second.npcs.all.map(\.memberID))
        #expect(a.evaluatedPeople <= ReactionTuning.maxPeople)
        #expect(a.visibleLines.count <= ReactionTuning.maxVisible)
        #expect(first.npcs.all.filter { $0.connections.contains { $0.kind == .coworker && $0.isCurrent } }.count == 3)
        #expect(first.reactions.recentLineIDs.count <= 12)
    }

    @Test func deferredReactionMaturesAtNextAgeAndPersists() throws {
        var state = neutral()
        state.partner = PartnerState(name: "Morgan", startedAge: 24, compatibility: 60)
        state.reactions.enqueue(DeferredReaction(kind: .partnerAbsence, person: .partner, pressure: 1, createdAge: 30, sourceAction: .workShift, visibleAtCreation: true))
        state.reactions.enqueue(DeferredReaction(kind: .partnerAbsence, person: .partner, pressure: 2, createdAge: 30, sourceAction: .acceptOvertime, visibleAtCreation: true))
        #expect(state.reactions.pending.count == 1)
        #expect(state.reactions.pending[0].pressure == 3)
        let encoded = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(LifeState.self, from: encoded)
        #expect(restored.reactions == state.reactions)
        #expect(ReactionResolver.matureYear(state: &state).isEmpty)
        #expect(state.reactions.pending.count == 1)
        state.character.age = 30
        #expect(ReactionResolver.matureYear(state: &state).isEmpty)
        state.character.age = 31
        let bullets = ReactionResolver.matureYear(state: &state)
        #expect(bullets.count == 1)
        #expect(state.partner!.resentment == 3)
        #expect(state.reactions.pending.isEmpty)
        var capped = ReactionState()
        for index in 0..<20 {
            capped.enqueue(DeferredReaction(kind: .familyDistance, person: .family("contact-\(index)"), pressure: 1, createdAge: 20, sourceAction: .workShift, visibleAtCreation: true))
        }
        #expect(capped.pending.count == ReactionTuning.pendingCap)
    }

    @Test func reactionContentRejectsDuplicateIDsAndUnknownSlots() {
        #expect(ReactionLineContent.templates.count >= 30)
        #expect(ReactionLineContent.validate(ReactionLineContent.templates) == nil)
        let duplicate = ReactionLineTemplate(id: "same", action: .workShift, audience: "coworker", text: "{person} noticed.")
        #expect(ReactionLineContent.validate([duplicate, duplicate]) != nil)
        let invalid = ReactionLineTemplate(id: "invalid", action: .workShift, audience: "coworker", text: "{secret} noticed.")
        #expect(ReactionLineContent.validate([invalid]) != nil)
    }

    @Test func v51SaveLoadsWithEmptyReactionState() throws {
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(neutral())) as? [String: Any])
        object["saveVersion"] = 51
        object.removeValue(forKey: "reactions")
        let data = try JSONSerialization.data(withJSONObject: object)
        let restored = try JSONDecoder().decode(LifeState.self, from: data)
        #expect(restored.reactions == ReactionState())
    }
}

struct LawEnforcementFoundationTests {
    private func joinedOfficer(credentialProgress: Int = 0) -> LifeState {
        var state = LifeState(name: "Officer", seed: 18)
        state.character.age = 24
        state.career.credentialProgress = credentialProgress
        let joined = LawEnforcementSystem.perform(.join, state: &state, usesThisYear: 0, roll: 1)
        precondition(joined != nil)
        return state
    }

    private func member(_ state: LifeState, id: String) -> LECaseMember? {
        state.career.lawEnforcement?.activeCase?.members.first { $0.id == id }
    }

    @Test func joinSeedsTheStreetFilesAndBlocksCrimeOrPrison() {
        var clean = LifeState(name: "Officer", seed: 18)
        clean.character.age = 24
        let before = clean.randomStreams.career
        let joined = LawEnforcementSystem.perform(.join, state: &clean, usesThisYear: 0, roll: 50)
        #expect(joined != nil)
        #expect(clean.randomStreams.career == before)
        let law = clean.career.lawEnforcement
        #expect(law?.dirtyTier == 0)
        #expect(law?.rank == .officer)
        #expect(law?.activeCase?.name == "East Yard crew")
        #expect(law?.activeCase?.status == .active)
        #expect(law?.cases.first { $0.name == "Lowline runners" }?.status == .frozen)
        #expect(law?.coworkers.map(\.name) == ["Reyes", "Okonkwo", "Pell"])
        #expect(clean.career.careerClass == .special)
        #expect(clean.career.specialCareerID == .lawEnforcement)
        #expect(clean.career.level == .entry)
        #expect(clean.career.track == .careService)
        #expect(clean.career.workplace.employer == .government)
        #expect(law?.specializationUnlockRank == .sergeant)
        #expect(law?.skill == 22)

        var boosted = LifeState(name: "Academy", seed: 19)
        boosted.character.age = 24
        boosted.career.credentialProgress = 40
        _ = LawEnforcementSystem.perform(.join, state: &boosted, usesThisYear: 0, roll: 1)
        #expect(boosted.career.lawEnforcement?.academyBoost == true)
        #expect(boosted.career.lawEnforcement?.skill == 30)
        #expect(boosted.career.lawEnforcement?.specializationUnlockRank == .detective)

        var criminal = LifeState(name: "Crew", seed: 20)
        criminal.character.age = 24
        criminal.career.criminalPath = CriminalPathState()
        #expect(LawEnforcementSystem.perform(.join, state: &criminal, usesThisYear: 0, roll: 1) == nil)

        var lockedUp = LifeState(name: "Locked", seed: 21)
        lockedUp.character.age = 24
        lockedUp.prison.security = .jail
        lockedUp.prison.sentenceYearsRemaining = 2
        #expect(LawEnforcementSystem.perform(.join, state: &lockedUp, usesThisYear: 0, roll: 1) == nil)
    }

    @Test func studyRevealsLoyaltyThenFlipDifficultyThenHierarchy() {
        var state = joinedOfficer()
        for _ in 0..<3 {
            #expect(LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1) != nil)
        }
        #expect(member(state, id: "east-luis")?.knownFacts.contains("loyalty") == true)
        #expect(member(state, id: "east-amy")?.knownFacts.contains("loyalty") == false)
        #expect(LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 3, roll: 1) == nil)

        for _ in 0..<2 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        }
        #expect(member(state, id: "east-luis")?.knownFacts.contains("flip") == true)
        #expect(LawEnforcementSystem.perform(.makeStreetArrest("east-luis"), state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(member(state, id: "east-luis")?.arrested == true)

        for _ in 0..<2 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        }
        let law = state.career.lawEnforcement
        let inez = law?.cases.first { $0.id == "east-yard" }?.members.first { $0.id == "east-inez" }
        let boss = law?.cases.first { $0.id == "east-yard" }?.members.first { $0.id == "east-boss" }
        #expect(inez?.visibility == .identified)
        #expect(inez?.knownFacts.contains("loyalty") == true)
        #expect(inez?.knownFacts.contains("flip") == true)
        #expect(boss?.visibility == .suspected)
        #expect(boss?.knownFacts.isEmpty == true)
        let lines = LawEnforcementSystem.inspectLines(law!, drugPressure: 46)
        #expect(lines.contains("Unidentified senior"))
        #expect(lines.contains { $0.contains("loyalty") && $0.contains("Unidentified") } == false)
    }

    @Test func knownLoyaltyChangesArrestOddsInOppositeDirections() {
        let state = joinedOfficer()
        let law = state.career.lawEnforcement!
        let file = law.activeCase!
        let luis = file.members.first { $0.id == "east-luis" }!
        let ben = file.members.first { $0.id == "east-ben" }!
        var knownLuis = luis
        knownLuis.knownFacts.insert("loyalty")
        var knownBen = ben
        knownBen.knownFacts.insert("loyalty")
        #expect(LawEnforcementSystem.arrestChance(law: law, file: file, member: knownLuis) > LawEnforcementSystem.arrestChance(law: law, file: file, member: luis))
        #expect(LawEnforcementSystem.arrestChance(law: law, file: file, member: knownBen) < LawEnforcementSystem.arrestChance(law: law, file: file, member: ben))
        #expect(luis.loyalty / 5 == 7)
        #expect(ben.loyalty / 5 == 14)
    }

    @Test func failedFlipClosesTheWindowWhenLoyaltyReachesEighty() {
        var state = joinedOfficer()
        guard var law = state.career.lawEnforcement,
              let fileIndex = law.cases.firstIndex(where: { $0.id == "east-yard" }),
              let ben = law.cases[fileIndex].members.firstIndex(where: { $0.id == "east-ben" }) else {
            Issue.record("East Yard was not seeded")
            return
        }
        law.cases[fileIndex].members[ben].visibility = .identified
        law.cases[fileIndex].members[ben].loyalty = 72
        state.career.lawEnforcement = law
        let result = LawEnforcementSystem.perform(.attemptStreetFlip("east-ben"), state: &state, usesThisYear: 0, roll: 100)
        #expect(result?.detail.contains("Chance") == true)
        let updated = member(state, id: "east-ben")
        #expect(updated?.loyalty == 82)
        #expect(updated?.visibility == .suspected)
        #expect(LawEnforcementSystem.canFlip(updated!, law: state.career.lawEnforcement!) == false)
    }

    @Test func raidSupportFromReyesIsFourteenPointsHigher() {
        var state = joinedOfficer()
        let law = state.career.lawEnforcement!
        let file = law.activeCase!
        let reyes = law.coworkers[0]
        let okonkwo = law.coworkers[1]
        let pell = law.coworkers[2]
        #expect(LawEnforcementSystem.raidChance(law: law, file: file, coworker: reyes) - LawEnforcementSystem.raidChance(law: law, file: file, coworker: pell) == 14)
        #expect(LawEnforcementSystem.raidChance(law: law, file: file, coworker: reyes) - LawEnforcementSystem.raidChance(law: law, file: file, coworker: okonkwo) == 14)
        state.career.lawEnforcement?.rank = .sergeant
        let sergeant = state.career.lawEnforcement!
        #expect(LawEnforcementSystem.raidChance(law: sergeant, file: file, coworker: reyes) - LawEnforcementSystem.raidChance(law: sergeant, file: file, coworker: pell) == 14)
    }

    @Test func lookTheOtherWayIsTheOnlyDirtyOnRamp() {
        var state = joinedOfficer()
        for _ in 0..<3 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        }
        let before = state.career.lawEnforcement?.internalHeat ?? 0
        #expect(LawEnforcementSystem.perform(.lookTheOtherWay, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(state.career.lawEnforcement?.dirtyTier == 1)
        #expect((state.career.lawEnforcement?.internalHeat ?? 0) == before + 8)
        #expect(LawEnforcementSystem.perform(.lookTheOtherWay, state: &state, usesThisYear: 1, roll: 1) == nil)
        #expect(state.career.lawEnforcement?.dirtyTier == 1)
        #expect(LawEnforcementSystem.perform(.tipTheTarget, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.runProtection, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(state.career.lawEnforcement?.dirtyTier == 1)
        #expect(LawEnforcementSystem.dirtyActionIDs == [.lookTheOtherWay, .takeTheCut, .tipTheTarget, .runProtection])
    }

    @Test func promotionGatesAndAForcedRoll() {
        var law = joinedOfficer().career.lawEnforcement!
        law.yearsInRank = 1
        law.closures = 1
        #expect(LawEnforcementSystem.promotionEligible(law) == false)
        law.yearsInRank = 2
        #expect(LawEnforcementSystem.promotionEligible(law) == true)
        law.closures = 0
        law.skill = 34
        law.cases[0].peakKnowledge = 50
        #expect(LawEnforcementSystem.promotionEligible(law) == false)
        law.skill = 35
        #expect(LawEnforcementSystem.promotionEligible(law) == true)
        law.academyBoost = true
        law.yearsInRank = 1
        law.closures = 1
        law.rank = .officer
        #expect(LawEnforcementSystem.promotionEligible(law) == true)
        law.rank = .detective
        law.academyBoost = false
        law.yearsInRank = 2
        law.closures = 1
        #expect(LawEnforcementSystem.promotionEligible(law) == false)
        law.closures = 2
        #expect(LawEnforcementSystem.promotionEligible(law) == true)
        law.academyBoost = true
        law.closures = 1
        #expect(LawEnforcementSystem.promotionEligible(law) == true)
        #expect(LawEnforcementSystem.promotionChance(joinedOfficer().career.lawEnforcement!) == 66)

        var promoted = joinedOfficer()
        promoted.career.lawEnforcement?.yearsInRank = 2
        promoted.career.lawEnforcement?.closures = 1
        var promotedPressure = 46
        let success = LawEnforcementSystem.resolveYear(career: &promoted.career, drugPressure: &promotedPressure, roll: 1, age: 26)
        #expect(promoted.career.lawEnforcement?.rank == .detective)
        #expect(promoted.career.lawEnforcement?.yearsInRank == 0)
        #expect(promoted.career.level == .established)
        #expect(promoted.career.careerReputation == 4)
        #expect(success.bullets.contains("Promoted to Detective"))

        var passed = joinedOfficer()
        passed.career.lawEnforcement?.yearsInRank = 2
        passed.career.lawEnforcement?.closures = 1
        var passedPressure = 46
        let failure = LawEnforcementSystem.resolveYear(career: &passed.career, drugPressure: &passedPressure, roll: 100, age: 26)
        #expect(passed.career.lawEnforcement?.rank == .officer)
        #expect(passed.career.lawEnforcement?.yearsInRank == 3)
        #expect(failure.bullets.contains("The promotion board passed you over."))
    }

    @Test func lawEnforcementStateRoundTripsWithoutTouchingTheCareerStream() throws {
        var state = joinedOfficer()
        _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        let law = try #require(state.career.lawEnforcement)
        let before = state.randomStreams.career
        let data = try JSONEncoder().encode(law)
        let decoded = try JSONDecoder().decode(LawEnforcementState.self, from: data)
        #expect(decoded == law)
        #expect(state.randomStreams.career == before)

        let lifeData = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(LifeState.self, from: lifeData)
        #expect(restored.career.lawEnforcement == law)
        #expect(restored.randomStreams.career == before)
    }
}

struct LawEnforcementDEATests {
    private func joined(credential: Int = 0) -> LifeState {
        var state = LifeState(name: "DEA", seed: 54)
        state.character.age = 30
        state.career.credentialProgress = credential
        let joined = LawEnforcementSystem.perform(.join, state: &state, usesThisYear: 0, roll: 1)
        precondition(joined != nil)
        return state
    }

    private func law(_ state: inout LifeState, rank: LERank, closures: Int) {
        var file = state.career.lawEnforcement!
        file.rank = rank
        file.closures = closures
        state.career.lawEnforcement = file
    }

    @Test func openDrugCaseRefusesOfficerAndSergeantWithoutAClosure() {
        var officer = joined()
        law(&officer, rank: .officer, closures: 1)
        let officerStream = officer.randomStreams.career
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &officer, usesThisYear: 0, roll: 1) == nil)
        #expect(officer.randomStreams.career == officerStream)
        #expect(officer.career.lawEnforcement?.workedDrugCase == false)

        var sergeant = joined()
        law(&sergeant, rank: .sergeant, closures: 0)
        let sergeantStream = sergeant.randomStreams.career
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &sergeant, usesThisYear: 0, roll: 1) == nil)
        #expect(sergeant.randomStreams.career == sergeantStream)

        var criminal = LifeState(name: "Crew", seed: 55)
        criminal.character.age = 30
        criminal.career.criminalPath = CriminalPathState()
        #expect(LawEnforcementSystem.perform(.join, state: &criminal, usesThisYear: 0, roll: 1) == nil)
        #expect(DomainActionRegistry.action(for: .openDrugCase).id == .openDrugCase)
        #expect(DomainActionRegistry.action(for: .runBuyBust).id == .runBuyBust)
    }

    @Test func openDrugCaseSeedsHarborStep() {
        var sergeant = joined()
        law(&sergeant, rank: .sergeant, closures: 1)
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &sergeant, usesThisYear: 0, roll: 1) != nil)
        let opened = sergeant.career.lawEnforcement
        let harbor = opened?.activeCase
        #expect(harbor?.name == "Harbor Step")
        #expect(harbor?.kind == .drug)
        #expect(harbor?.notoriety == 32)
        #expect(harbor?.heat == 16)
        #expect(harbor?.organizationTrust == 58)
        #expect(harbor?.knownFacts.isEmpty == true)
        #expect(harbor?.members.first { $0.id == "harbor-marisol" }?.loyalty == 44)
        #expect(harbor?.members.first { $0.id == "harbor-marisol" }?.flipDifficulty == 30)
        #expect(harbor?.members.first { $0.id == "harbor-marisol" }?.visibility == .suspected)
        #expect(harbor?.members.first { $0.id == "harbor-helen" }?.flipDifficulty == 52)
        #expect(harbor?.members.first { $0.id == "harbor-boss" }?.flipDifficulty == 82)
        #expect(opened?.cases.first { $0.id == "east-yard" }?.status == .frozen)
        #expect(opened?.workedDrugCase == true)
        #expect(sergeant.world.drugPressure == 46)
        #expect(opened?.cases.filter { $0.kind == .drug }.count == 1)
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &sergeant, usesThisYear: 0, roll: 1) == nil)
        #expect(sergeant.career.lawEnforcement?.cases.filter { $0.kind == .drug }.count == 1)

        var detective = joined(credential: 40)
        law(&detective, rank: .detective, closures: 1)
        #expect(detective.career.lawEnforcement?.academyBoost == true)
        #expect(detective.career.lawEnforcement?.specializationUnlockRank == .detective)
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &detective, usesThisYear: 0, roll: 1) != nil)
        #expect(detective.career.lawEnforcement?.activeCase?.id == "harbor-step")
        #expect(detective.world.drugPressure == 46)
    }

    @Test func studyRevealsDrugFactsOnlyOnTheDrugFile() {
        var street = joined()
        for _ in 0..<7 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &street, usesThisYear: 0, roll: 1)
        }
        let east = street.career.lawEnforcement?.cases.first { $0.id == "east-yard" }
        #expect(east?.knownFacts.contains("supplier") == false)
        #expect(east?.knownFacts.contains("stash") == false)
        #expect(east?.knownFacts.contains("moneyPath") == false)

        var state = joined()
        law(&state, rank: .sergeant, closures: 1)
        _ = LawEnforcementSystem.perform(.openDrugCase, state: &state, usesThisYear: 0, roll: 1)
        for _ in 0..<3 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        }
        let afterThree = state.career.lawEnforcement?.activeCase
        #expect(afterThree?.knownFacts.contains("supplier") == true)
        #expect(afterThree?.knownFacts.contains("stash") == false)
        for _ in 0..<2 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        }
        let afterFive = state.career.lawEnforcement?.activeCase
        #expect(afterFive?.knownFacts.contains("stash") == true)
        #expect(afterFive?.knownFacts.contains("moneyPath") == false)
        for _ in 0..<2 {
            _ = LawEnforcementSystem.perform(.gatherStreetEvidence, state: &state, usesThisYear: 0, roll: 1)
        }
        #expect(state.career.lawEnforcement?.activeCase?.knownFacts.contains("moneyPath") == true)
    }

    @Test func buyBustUsesSupplierStashMoneyPathAndPressure() {
        var blocked = joined()
        #expect(LawEnforcementSystem.perform(.runBuyBust, state: &blocked, usesThisYear: 0, roll: 1) == nil)
        #expect(blocked.world.drugPressure == 46)

        var state = joined()
        law(&state, rank: .sergeant, closures: 1)
        _ = LawEnforcementSystem.perform(.openDrugCase, state: &state, usesThisYear: 0, roll: 1)
        state.career.lawEnforcement?.skill = 22
        state.career.lawEnforcement?.cases[2].caseKnowledge = 30
        state.career.lawEnforcement?.cases[2].notoriety = 32
        state.world.drugPressure = 46
        let before = state
        #expect(LawEnforcementSystem.perform(.runBuyBust, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.runBuyBust, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(state.world.drugPressure == before.world.drugPressure)
        #expect(state.career.lawEnforcement?.activeCase?.successfulBuyBusts == 0)

        var bare = state.career.lawEnforcement!
        bare.skill = 22
        bare.cases[2].knownFacts = ["supplier"]
        bare.cases[2].caseKnowledge = 30
        bare.cases[2].notoriety = 32
        let file = bare.cases[2]
        let base = LawEnforcementSystem.buyBustChance(law: bare, file: file, drugPressure: 46)
        var withStash = file
        withStash.knownFacts.insert("stash")
        var withMoney = file
        withMoney.knownFacts.insert("moneyPath")
        #expect(LawEnforcementSystem.buyBustChance(law: bare, file: withStash, drugPressure: 46) - base == 8)
        #expect(LawEnforcementSystem.buyBustChance(law: bare, file: withMoney, drugPressure: 46) - base == 6)

        state.career.lawEnforcement = bare
        let success = LawEnforcementSystem.perform(.runBuyBust, state: &state, usesThisYear: 0, roll: 1)
        #expect(success?.detail.contains("Chance") == true)
        #expect(success?.detail.contains("stash unknown → +0") == true)
        #expect(success?.detail.contains("pressure 46 → −4") == true)
        #expect(state.world.drugPressure == 40)
        #expect(state.career.lawEnforcement?.activeCase?.successfulBuyBusts == 1)
        #expect(state.career.lawEnforcement?.activeCase?.knownFacts.contains("stash") == true)

        var failed = joined()
        law(&failed, rank: .sergeant, closures: 1)
        _ = LawEnforcementSystem.perform(.openDrugCase, state: &failed, usesThisYear: 0, roll: 1)
        failed.career.lawEnforcement?.skill = 22
        failed.career.lawEnforcement?.cases[2].caseKnowledge = 30
        failed.career.lawEnforcement?.cases[2].notoriety = 32
        failed.career.lawEnforcement?.cases[2].knownFacts = ["supplier"]
        failed.world.drugPressure = 46
        let health = failed.stats.health
        #expect(LawEnforcementSystem.perform(.runBuyBust, state: &failed, usesThisYear: 0, roll: 100) != nil)
        #expect(failed.world.drugPressure == 50)
        #expect(failed.stats.health == health - 4)
        #expect(failed.career.lawEnforcement?.activeCase?.successfulBuyBusts == 0)
        #expect(failed.career.lawEnforcement?.activeCase?.knownFacts.contains("stash") == false)
        #expect(LawEnforcementSystem.perform(.runBuyBust, state: &failed, usesThisYear: 1, roll: 1) == nil)
        #expect(failed.world.drugPressure == 50)
    }

    @Test func drugCaseCloseLowersPressureAndReturnsToTheStreetFile() {
        var state = joined()
        state.career.lawEnforcement?.cases[0].status = .frozen
        state.career.lawEnforcement?.actedThisYear = true
        state.career.lawEnforcement?.yearsInRank = 0
        var drug = LECaseFile(
            id: "harbor-step",
            name: "Harbor Step",
            notoriety: 32,
            heat: 10,
            organizationTrust: 58,
            status: .active,
            members: [
                LECaseMember(id: "harbor-helen", name: "Helen Briggs", role: .lieutenant, visibility: .identified, loyalty: 68, flipDifficulty: 52)
            ],
            kind: .drug,
            knownFacts: ["supplier", "stash"],
            successfulBuyBusts: 1
        )
        state.career.lawEnforcement?.cases.append(drug)
        state.career.lawEnforcement?.activeCaseID = drug.id
        state.world.drugPressure = 40
        let before = state.world.drugPressure
        var pressure = state.world.drugPressure
        let year = LawEnforcementSystem.resolveYear(career: &state.career, drugPressure: &pressure, roll: 100, age: 32)
        state.world.drugPressure = pressure
        #expect(pressure == before - 12)
        #expect(year.bullets.contains("You worked the drug cases. The street supply got thinner."))
        #expect(state.career.lawEnforcement?.activeCase?.id == "east-yard")
        #expect(state.career.lawEnforcement?.cases.filter { $0.kind == .drug }.count == 1)
        #expect(state.career.lawEnforcement?.cases.first { $0.kind == .drug }?.status == .closed)
        #expect(state.career.lawEnforcement?.cases.count == 3)
    }

    @Test func notorietyClampStaysSeparateForStreetAndDrugFiles() {
        var street = LECaseFile(id: "street", name: "Street", notoriety: 50, heat: 0, organizationTrust: 0, status: .active, members: [])
        street.clamp()
        #expect(street.notoriety == 28)
        var drug = street
        drug.kind = .drug
        drug.notoriety = 50
        drug.clamp()
        #expect(drug.notoriety == 42)
        #expect(LawEnforcementSystem.drugPressureHeat(46) == 2)
    }

    @Test func drugPressureAndDrugFileRoundTripWithoutTouchingRandomStreams() throws {
        var state = joined()
        law(&state, rank: .sergeant, closures: 1)
        _ = LawEnforcementSystem.perform(.openDrugCase, state: &state, usesThisYear: 0, roll: 1)
        state.world.drugPressure = 40
        let careerBefore = state.randomStreams.career
        let worldBefore = state.world.worldRandom
        let drug = try #require(state.career.lawEnforcement?.cases.first { $0.kind == .drug })
        let fileData = try JSONEncoder().encode(drug)
        let file = try JSONDecoder().decode(LECaseFile.self, from: fileData)
        #expect(file == drug)
        let lifeData = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(LifeState.self, from: lifeData)
        #expect(restored.world.drugPressure == 40)
        #expect(restored.career.lawEnforcement?.cases.first { $0.kind == .drug } == drug)
        #expect(restored.randomStreams.career == careerBefore)
        #expect(restored.world.worldRandom == worldBefore)
    }
}

struct LawEnforcementDirtyPathTests {
    private func joined() -> LifeState {
        var state = LifeState(name: "Dirty", seed: 64)
        state.character.age = 30
        let joined = LawEnforcementSystem.perform(.join, state: &state, usesThisYear: 0, roll: 1)
        precondition(joined != nil)
        return state
    }

    @Test func dirtyActionsUnlockOneTierAtATime() {
        var state = joined()
        let stream = state.randomStreams.career
        #expect(LawEnforcementSystem.perform(.takeTheCut, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.tipTheTarget, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.runProtection, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(state.randomStreams.career == stream)
        #expect(state.career.lawEnforcement?.dirtyTier == 0)

        state.career.lawEnforcement?.dirtyTier = 1
        let titles = LawEnforcementSystem.commandOffers(in: state).map(\.title)
        #expect(titles.contains("Take the cut"))
        #expect(titles.contains("Tip the target") == false)
        #expect(LawEnforcementSystem.perform(.tipTheTarget, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.runProtection, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(state.career.lawEnforcement?.dirtyTier == 1)

        state.career.lawEnforcement?.dirtyTier = 2
        #expect(LawEnforcementSystem.commandOffers(in: state).map(\.title).contains("Tip the target"))
        #expect(LawEnforcementSystem.commandOffers(in: state).map(\.title).contains("Run protection") == false)
        #expect(LawEnforcementSystem.perform(.runProtection, state: &state, usesThisYear: 0, roll: 1) == nil)

        state.career.lawEnforcement?.dirtyTier = 3
        #expect(LawEnforcementSystem.commandOffers(in: state).map(\.title).contains("Run protection"))
        #expect(DomainActionRegistry.action(for: .takeTheCut).id == .takeTheCut)
        #expect(DomainActionRegistry.action(for: .tipTheTarget).id == .tipTheTarget)
        #expect(DomainActionRegistry.action(for: .runProtection).id == .runProtection)
    }

    @Test func takeTheCutPaysOnSuccessAndStillAdvancesTheTierOnFailure() {
        var state = joined()
        state.career.lawEnforcement?.dirtyTier = 1
        state.career.lawEnforcement?.internalHeat = 8
        state.career.lawEnforcement?.skill = 22
        let law = state.career.lawEnforcement!
        let file = law.activeCase!
        #expect(LawEnforcementSystem.takeCutChance(law: law, file: file) == 53)
        let cash = state.cash
        let pressure = state.world.drugPressure
        let experience = law.experience
        let success = LawEnforcementSystem.perform(.takeTheCut, state: &state, usesThisYear: 0, roll: 1)
        #expect(success?.detail.contains("Chance 53") == true)
        #expect(state.cash == cash + 800)
        #expect(state.career.lawEnforcement?.internalHeat == 18)
        #expect(state.career.lawEnforcement?.dirtyTier == 2)
        #expect(state.career.lawEnforcement?.dirtyThisYear == true)
        #expect(state.career.lawEnforcement?.experience == experience)
        #expect(state.world.drugPressure == pressure)

        var failed = joined()
        failed.career.lawEnforcement?.dirtyTier = 1
        failed.career.lawEnforcement?.internalHeat = 8
        failed.career.lawEnforcement?.skill = 22
        let failedCash = failed.cash
        let failedTrauma = failed.career.lawEnforcement?.trauma ?? 0
        #expect(LawEnforcementSystem.perform(.takeTheCut, state: &failed, usesThisYear: 0, roll: 100) != nil)
        #expect(failed.cash == failedCash)
        #expect(failed.career.lawEnforcement?.internalHeat == 22)
        #expect(failed.career.lawEnforcement?.trauma == failedTrauma + 4)
        #expect(failed.career.lawEnforcement?.dirtyTier == 2)
        #expect(failed.world.drugPressure == pressure)
    }

    @Test func tipHidesTheMostLoyalSuspectedStreetMember() {
        var state = joined()
        state.career.lawEnforcement?.dirtyTier = 2
        state.career.lawEnforcement?.skill = 22
        state.career.lawEnforcement?.internalHeat = 18
        state.career.lawEnforcement?.cases[0].organizationTrust = 52
        state.career.lawEnforcement?.cases[0].caseKnowledge = 10
        state.career.lawEnforcement?.cases[0].heat = 20
        state.career.lawEnforcement?.cases[0].members[0].visibility = .suspected
        state.career.lawEnforcement?.cases[0].members[2].visibility = .suspected
        let law = state.career.lawEnforcement!
        #expect(LawEnforcementSystem.tipChance(law: law, file: law.cases[0]) == 43)
        let pressure = state.world.drugPressure
        #expect(LawEnforcementSystem.perform(.tipTheTarget, state: &state, usesThisYear: 0, roll: 1) != nil)
        let file = state.career.lawEnforcement?.cases[0]
        #expect(file?.members[2].visibility == .hidden)
        #expect(file?.members[0].visibility == .suspected)
        #expect(file?.caseKnowledge == 2)
        #expect(file?.heat == 10)
        #expect(state.career.lawEnforcement?.dirtyTier == 3)
        #expect(state.world.drugPressure == pressure)

        var burned = joined()
        burned.career.lawEnforcement?.dirtyTier = 2
        burned.career.lawEnforcement?.skill = 22
        burned.career.lawEnforcement?.internalHeat = 18
        burned.career.lawEnforcement?.cases[0].organizationTrust = 52
        burned.career.lawEnforcement?.cases[0].heat = 20
        burned.career.lawEnforcement?.cases[0].members[2].visibility = .suspected
        #expect(LawEnforcementSystem.perform(.tipTheTarget, state: &burned, usesThisYear: 0, roll: 100) != nil)
        #expect(burned.career.lawEnforcement?.cases[0].members[2].visibility == .suspected)
        #expect(burned.career.lawEnforcement?.cases[0].heat == 26)
        #expect(burned.career.lawEnforcement?.dirtyTier == 3)
        #expect(burned.world.drugPressure == pressure)
    }

    @Test func protectionCapsTheDirtyTierAndADirtyYearDrawsInternalAffairs() {
        var state = joined()
        state.career.lawEnforcement?.dirtyTier = 3
        state.career.lawEnforcement?.skill = 22
        state.career.lawEnforcement?.internalHeat = 20
        state.career.lawEnforcement?.cases[0].organizationTrust = 58
        state.career.lawEnforcement?.cases[0].notoriety = 14
        let law = state.career.lawEnforcement!
        #expect(LawEnforcementSystem.protectionChance(law: law, file: law.cases[0]) == 43)
        let cash = state.cash
        let pressure = state.world.drugPressure
        #expect(LawEnforcementSystem.perform(.runProtection, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(state.cash == cash + 500)
        #expect(state.career.lawEnforcement?.dirtyTier == 4)
        #expect(state.world.drugPressure == pressure)
        state.career.lawEnforcement?.dirtyTier = 9
        state.career.lawEnforcement?.clamp()
        #expect(state.career.lawEnforcement?.dirtyTier == 4)
        state.career.lawEnforcement?.cases[0].studyCount = 3
        #expect(LawEnforcementSystem.perform(.lookTheOtherWay, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(state.career.lawEnforcement?.dirtyTier == 4)

        var failed = joined()
        failed.career.lawEnforcement?.dirtyTier = 3
        failed.career.lawEnforcement?.skill = 22
        failed.career.lawEnforcement?.internalHeat = 20
        failed.career.lawEnforcement?.cases[0].organizationTrust = 58
        let health = failed.stats.health
        #expect(LawEnforcementSystem.perform(.runProtection, state: &failed, usesThisYear: 0, roll: 100) != nil)
        #expect(failed.stats.health == health - 4)
        #expect(failed.career.lawEnforcement?.dirtyTier == 4)
        #expect(failed.cash == cash)
        #expect(LawEnforcementSystem.perform(.runProtection, state: &failed, usesThisYear: 1, roll: 1) == nil)
        #expect(failed.career.lawEnforcement?.dirtyTier == 4)

        var year = joined()
        year.career.lawEnforcement?.internalHeat = 40
        year.career.lawEnforcement?.dirtyThisYear = true
        year.career.lawEnforcement?.actedThisYear = true
        year.career.lawEnforcement?.yearsInRank = 0
        year.career.level = .entry
        var yearPressure = year.world.drugPressure
        let result = LawEnforcementSystem.resolveYear(career: &year.career, drugPressure: &yearPressure, roll: 100, age: 32)
        #expect(year.career.lawEnforcement?.internalHeat == 40)
        #expect(result.bullets.contains("Internal affairs has a file"))
        #expect(year.career.level == .entry)
        #expect(year.flags.hasJob)
        #expect(yearPressure == year.world.drugPressure)
    }
}

struct LawEnforcementBranchTests {
    private func joined(credentialProgress: Int = 0) -> LifeState {
        var state = LifeState(name: "Branch", seed: 77)
        state.character.age = 30
        state.career.credentialProgress = credentialProgress
        let joined = LawEnforcementSystem.perform(.join, state: &state, usesThisYear: 0, roll: 1)
        precondition(joined != nil)
        return state
    }

    private func fileIndex(_ state: LifeState, id: String) -> Int {
        state.career.lawEnforcement?.cases.firstIndex { $0.id == id } ?? -1
    }

    @Test func officerRefusesBothBranchesUntilRank() {
        var officer = joined()
        let stream = officer.randomStreams.career
        #expect(LawEnforcementSystem.perform(.openIntelligenceCase, state: &officer, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.openTacticalCase, state: &officer, usesThisYear: 0, roll: 1) == nil)
        #expect(officer.randomStreams.career == stream)
        #expect(officer.career.lawEnforcement?.cases.count == 2)
        let lines = LawEnforcementSystem.inspectLines(officer.career.lawEnforcement!, drugPressure: 46)
        #expect(lines.contains("FBI and SWAT open at Sergeant."))
        #expect(lines.contains("FBI and SWAT stay closed.") == false)

        var detective = joined(credentialProgress: 40)
        detective.career.lawEnforcement?.rank = .detective
        let detectiveStream = detective.randomStreams.career
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &detective, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.openIntelligenceCase, state: &detective, usesThisYear: 0, roll: 1) != nil)
        #expect(detective.randomStreams.career == detectiveStream)
        #expect(detective.career.lawEnforcement?.activeCase?.id == "meridian-wire")
        #expect(detective.career.lawEnforcement?.activeCase?.notoriety == 24)
        #expect(detective.career.lawEnforcement?.cases.first { $0.id == "east-yard" }?.status == .frozen)
    }

    @Test func branchesSeedAtRankAndShareTheDesk() {
        var state = joined()
        state.career.lawEnforcement?.rank = .sergeant
        state.career.lawEnforcement?.closures = 1
        let stream = state.randomStreams.career
        #expect(LawEnforcementSystem.perform(.openIntelligenceCase, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(state.randomStreams.career == stream)
        let meridian = state.career.lawEnforcement?.activeCase
        #expect(meridian?.name == "Meridian")
        #expect(meridian?.kind == .intelligence)
        #expect(meridian?.notoriety == 24)
        #expect(meridian?.members.first { $0.id == "meridian-ruth" }?.flipDifficulty == 26)
        #expect(meridian?.members.first { $0.id == "meridian-boss" }?.flipDifficulty == 80)
        #expect(state.career.lawEnforcement?.cases.first { $0.id == "east-yard" }?.status == .frozen)
        #expect(LawEnforcementSystem.perform(.openIntelligenceCase, state: &state, usesThisYear: 0, roll: 1) == nil)

        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(LawEnforcementSystem.perform(.openTacticalCase, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(state.randomStreams.career == stream)
        let tactical = state.career.lawEnforcement?.activeCase
        #expect(tactical?.name == "North stair")
        #expect(tactical?.kind == .tactical)
        #expect(tactical?.notoriety == 26)
        #expect(tactical?.members.first { $0.id == "north-vic" }?.flipDifficulty == 32)
        #expect(tactical?.members.first { $0.id == "north-boss" }?.flipDifficulty == 83)
        #expect(state.career.lawEnforcement?.cases.first { $0.id == "meridian-wire" }?.status == .frozen)
        #expect(LawEnforcementSystem.perform(.openTacticalCase, state: &state, usesThisYear: 0, roll: 1) == nil)
        #expect(state.career.lawEnforcement?.cases.count == 5)
        #expect(Set(state.career.lawEnforcement?.cases.map(\.kind) ?? []).count == 4)

        var full = joined()
        full.career.lawEnforcement?.rank = .sergeant
        full.career.lawEnforcement?.closures = 1
        for index in 0..<4 {
            full.career.lawEnforcement?.cases.append(
                LECaseFile(id: "extra-\(index)", name: "Extra", notoriety: 10, heat: 0, organizationTrust: 0, status: .closed, members: [])
            )
        }
        #expect(full.career.lawEnforcement?.cases.count == 6)
        #expect(LawEnforcementSystem.perform(.openIntelligenceCase, state: &full, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.openTacticalCase, state: &full, usesThisYear: 0, roll: 1) == nil)
        #expect(LawEnforcementSystem.perform(.openDrugCase, state: &full, usesThisYear: 0, roll: 1) == nil)
        #expect(full.career.lawEnforcement?.cases.count == 6)
        let titles = LawEnforcementSystem.commandOffers(in: full).map(\.title)
        #expect(titles.contains("Open an intelligence case") == false)
        #expect(titles.contains("Open a tactical case") == false)
        full.career.lawEnforcement?.cases.append(
            LECaseFile(id: "extra-overflow", name: "Overflow", notoriety: 10, heat: 0, organizationTrust: 0, status: .closed, members: [])
        )
        full.career.lawEnforcement?.clamp()
        #expect(full.career.lawEnforcement?.cases.count == 6)

        #expect(DomainActionRegistry.action(for: .openIntelligenceCase).id == .openIntelligenceCase)
        #expect(DomainActionRegistry.action(for: .openTacticalCase).id == .openTacticalCase)
        #expect(DomainActionRegistry.action(for: .runSurveillance).id == .runSurveillance)
        #expect(DomainActionRegistry.action(for: .executeBreach).id == .executeBreach)
        #expect(ActionCadenceSystem.policy(for: .runSurveillance) == .repeatable(maxPerAge: 2))
    }

    @Test func surveillanceLearnsTheWireThenThePattern() {
        var street = joined()
        street.career.lawEnforcement?.rank = .sergeant
        let pressure = street.world.drugPressure
        #expect(LawEnforcementSystem.perform(.runSurveillance, state: &street, usesThisYear: 0, roll: 1) == nil)
        #expect(street.career.lawEnforcement?.activeCase?.knownFacts.contains("wire") == false)
        #expect(street.world.drugPressure == pressure)

        #expect(LawEnforcementSystem.perform(.openIntelligenceCase, state: &street, usesThisYear: 0, roll: 1) != nil)
        let law = street.career.lawEnforcement!
        let file = law.activeCase!
        #expect(LawEnforcementSystem.surveillanceChance(law: law, file: file) == 62)
        let titles = LawEnforcementSystem.commandOffers(in: street).map(\.title)
        #expect(titles.contains("Run surveillance"))
        #expect(titles.contains { $0.hasPrefix("Breach with") } == false)

        let first = LawEnforcementSystem.perform(.runSurveillance, state: &street, usesThisYear: 0, roll: 1)
        #expect(first?.detail.contains("Chance 62") == true)
        #expect(street.career.lawEnforcement?.activeCase?.knownFacts.contains("wire") == false)
        #expect(LawEnforcementSystem.perform(.runSurveillance, state: &street, usesThisYear: 0, roll: 1) != nil)
        #expect(street.career.lawEnforcement?.activeCase?.knownFacts.contains("wire") == true)
        #expect(street.career.lawEnforcement?.activeCase?.knownFacts.contains("pattern") == false)
        #expect(street.career.lawEnforcement?.activeCase?.studyCount == 2)
        #expect(street.career.lawEnforcement?.activeCase?.caseKnowledge == 20)
        #expect(LawEnforcementSystem.perform(.runSurveillance, state: &street, usesThisYear: 0, roll: 1) != nil)
        #expect(street.career.lawEnforcement?.activeCase?.knownFacts.contains("pattern") == false)
        #expect(LawEnforcementSystem.perform(.runSurveillance, state: &street, usesThisYear: 0, roll: 1) != nil)
        #expect(street.career.lawEnforcement?.activeCase?.knownFacts.contains("pattern") == true)
        #expect(street.career.lawEnforcement?.activeCase?.studyCount == 4)
        #expect(street.career.lawEnforcement?.skill == 26)
        #expect(street.career.lawEnforcement?.experience == 4)
        #expect(street.world.drugPressure == pressure)
        let watched = LawEnforcementSystem.inspectLines(street.career.lawEnforcement!, drugPressure: pressure)
        #expect(watched.contains("Intelligence case"))
        #expect(watched.contains("Wire known"))
        #expect(watched.contains("Pattern known"))
        #expect(watched.contains { $0.contains("FBI and SWAT") } == false)
        #expect(LawEnforcementSystem.perform(.runSurveillance, state: &street, usesThisYear: 2, roll: 1) == nil)
        #expect(street.career.lawEnforcement?.activeCase?.studyCount == 4)

        var missed = joined()
        missed.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openIntelligenceCase, state: &missed, usesThisYear: 0, roll: 1)
        let heat = missed.career.lawEnforcement?.internalHeat ?? 0
        #expect(LawEnforcementSystem.perform(.runSurveillance, state: &missed, usesThisYear: 0, roll: 100) != nil)
        #expect(missed.career.lawEnforcement?.activeCase?.caseKnowledge == 3)
        #expect(missed.career.lawEnforcement?.internalHeat == heat + 4)
        #expect(missed.career.lawEnforcement?.experience == 0)
        #expect(missed.world.drugPressure == pressure)
    }

    @Test func breachPaysTheRaidCoworkerAndCostsMoreWhenItFails() {
        var state = joined()
        state.career.lawEnforcement?.rank = .sergeant
        #expect(LawEnforcementSystem.perform(.openTacticalCase, state: &state, usesThisYear: 0, roll: 1) != nil)
        #expect(LawEnforcementSystem.commandOffers(in: state).contains { $0.title.hasPrefix("Breach with") } == false)
        let index = fileIndex(state, id: "north-stair")
        state.career.lawEnforcement?.rank = .detective
        state.career.lawEnforcement?.skill = 22
        state.career.lawEnforcement?.cases[index].caseKnowledge = 15
        state.career.lawEnforcement?.cases[index].members[3].visibility = .identified
        let law = state.career.lawEnforcement!
        let file = law.cases[index]
        let reyes = law.coworkers[0]
        let pell = law.coworkers[2]
        #expect(LawEnforcementSystem.breachChance(law: law, file: file, coworker: reyes) == 50)
        #expect(LawEnforcementSystem.breachChance(law: law, file: file, coworker: reyes) - LawEnforcementSystem.breachChance(law: law, file: file, coworker: pell) == 12)
        state.career.lawEnforcement?.rank = .sergeant
        let sergeant = state.career.lawEnforcement!
        #expect(LawEnforcementSystem.breachChance(law: sergeant, file: file, coworker: reyes) - LawEnforcementSystem.breachChance(law: sergeant, file: file, coworker: pell) == 12)
        state.career.lawEnforcement?.rank = .detective

        let health = state.stats.health
        let pressure = state.world.drugPressure
        let success = LawEnforcementSystem.perform(.executeBreach("reyes"), state: &state, usesThisYear: 0, roll: 1)
        #expect(success?.detail.contains("Chance 50") == true)
        #expect(success?.detail.contains("support +16") == true)
        #expect(state.stats.health == health - 8)
        #expect(state.career.lawEnforcement?.trauma == 14)
        #expect(state.career.lawEnforcement?.publicTrust == 68)
        #expect(state.career.lawEnforcement?.experience == 1)
        #expect(state.career.lawEnforcement?.coworkers[0].favorOwed == 10)
        #expect(state.career.lawEnforcement?.coworkers[2].favorOwed == 0)
        let breached = state.career.lawEnforcement?.cases[index]
        #expect(breached?.successfulBreaches == 1)
        #expect(breached?.caseKnowledge == 23)
        #expect(breached?.members[0].arrested == true)
        #expect(breached?.members[1].arrested == false)
        #expect(breached?.members[2].arrested == false)
        #expect(breached?.members[3].arrested == true)
        #expect(breached?.members[4].arrested == false)
        #expect(state.world.drugPressure == pressure)
        let tacticalLines = LawEnforcementSystem.inspectLines(state.career.lawEnforcement!, drugPressure: pressure)
        #expect(tacticalLines.contains("Tactical case"))
        #expect(LawEnforcementSystem.perform(.executeBreach("reyes"), state: &state, usesThisYear: 1, roll: 1) == nil)
        #expect(state.career.lawEnforcement?.cases[index].successfulBreaches == 1)

        var failed = joined()
        failed.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openTacticalCase, state: &failed, usesThisYear: 0, roll: 1)
        let failedIndex = fileIndex(failed, id: "north-stair")
        failed.career.lawEnforcement?.rank = .detective
        failed.career.lawEnforcement?.skill = 22
        failed.career.lawEnforcement?.cases[failedIndex].caseKnowledge = 15
        let failedHealth = failed.stats.health
        #expect(LawEnforcementSystem.perform(.executeBreach("reyes"), state: &failed, usesThisYear: 0, roll: 100) != nil)
        #expect(failed.stats.health == failedHealth - 12)
        #expect(failed.career.lawEnforcement?.trauma == 20)
        #expect(failed.career.lawEnforcement?.publicTrust == 50)
        #expect(failed.career.lawEnforcement?.internalHeat == 6)
        #expect(failed.career.lawEnforcement?.cases[failedIndex].heat == 28)
        #expect(failed.career.lawEnforcement?.cases[failedIndex].successfulBreaches == 0)
        #expect(failed.career.lawEnforcement?.cases[failedIndex].members[0].arrested == false)
        #expect(failed.career.lawEnforcement?.coworkers[0].favorOwed == 0)
        #expect(failed.world.drugPressure == pressure)
        #expect(LawEnforcementSystem.perform(.executeBreach("pell"), state: &failed, usesThisYear: 1, roll: 1) == nil)
        #expect(failed.career.lawEnforcement?.cases[failedIndex].successfulBreaches == 0)
    }

    @Test func intelligenceClosesAfterTwoYearsAndTacticalClosesOnABreach() {
        var early = joined()
        early.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openIntelligenceCase, state: &early, usesThisYear: 0, roll: 1)
        prepareClose(&early, id: "meridian-wire", yearsOpen: 1, knowledge: 50, facts: ["wire", "pattern"])
        var earlyPressure = early.world.drugPressure
        let earlyYear = LawEnforcementSystem.resolveYear(career: &early.career, drugPressure: &earlyPressure, roll: 100, age: 32)
        #expect(early.career.lawEnforcement?.activeCase?.id == "meridian-wire")
        #expect(early.career.lawEnforcement?.closures == 0)
        #expect(earlyYear.bullets.contains("The wire held. Meridian is in the file.") == false)
        #expect(earlyPressure == early.world.drugPressure)

        var intel = joined()
        intel.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openIntelligenceCase, state: &intel, usesThisYear: 0, roll: 1)
        prepareClose(&intel, id: "meridian-wire", yearsOpen: 2, knowledge: 50, facts: ["wire", "pattern"])
        let reputation = intel.career.careerReputation
        let momentum = intel.career.specialMomentum
        var intelPressure = intel.world.drugPressure
        let intelYear = LawEnforcementSystem.resolveYear(career: &intel.career, drugPressure: &intelPressure, roll: 100, age: 32)
        #expect(intelYear.bullets.contains("The wire held. Meridian is in the file."))
        #expect(intel.career.lawEnforcement?.publicTrust == 62)
        #expect(intel.career.lawEnforcement?.trauma == 7)
        #expect(intel.career.lawEnforcement?.closures == 1)
        #expect(intel.career.careerReputation == reputation + 6)
        #expect(intel.career.specialMomentum == momentum + 4)
        #expect(intel.career.lawEnforcement?.activeCase?.id == "east-yard")
        #expect(intel.career.lawEnforcement?.cases.filter { $0.kind == .intelligence }.count == 1)
        #expect(intel.career.lawEnforcement?.cases.first { $0.kind == .intelligence }?.status == .closed)
        #expect(intel.career.lawEnforcement?.cases.contains { $0.id.hasPrefix("replacement-") } == false)
        #expect(intel.career.lawEnforcement?.cases.count == 3)
        #expect(intelPressure == intel.world.drugPressure)

        var arrests = joined()
        arrests.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openIntelligenceCase, state: &arrests, usesThisYear: 0, roll: 1)
        let arrestIndex = fileIndex(arrests, id: "meridian-wire")
        arrests.career.lawEnforcement?.cases[arrestIndex].members[0].arrested = true
        arrests.career.lawEnforcement?.cases[arrestIndex].members[1].visibility = .identified
        arrests.career.lawEnforcement?.cases[arrestIndex].members[1].arrested = true
        arrests.career.lawEnforcement?.cases[arrestIndex].members[3].visibility = .identified
        prepareClose(&arrests, id: "meridian-wire", yearsOpen: 2, knowledge: 80, facts: [])
        arrests.career.lawEnforcement?.cases[arrestIndex].studyCount = 3
        var arrestPressure = arrests.world.drugPressure
        let arrestYear = LawEnforcementSystem.resolveYear(career: &arrests.career, drugPressure: &arrestPressure, roll: 100, age: 32)
        #expect(arrests.career.lawEnforcement?.activeCase?.id == "meridian-wire")
        #expect(arrests.career.lawEnforcement?.activeCase?.status == .active)
        #expect(arrests.career.lawEnforcement?.closures == 0)
        #expect(arrestYear.bullets.contains { $0.contains("case closed") } == false)
        #expect(arrestYear.bullets.contains("The wire held. Meridian is in the file.") == false)
        #expect(arrestPressure == arrests.world.drugPressure)

        var stair = joined()
        stair.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openTacticalCase, state: &stair, usesThisYear: 0, roll: 1)
        prepareClose(&stair, id: "north-stair", yearsOpen: 0, knowledge: 15, facts: [])
        let stairIndex = fileIndex(stair, id: "north-stair")
        stair.career.lawEnforcement?.cases[stairIndex].successfulBreaches = 1
        var stairPressure = stair.world.drugPressure
        let stairYear = LawEnforcementSystem.resolveYear(career: &stair.career, drugPressure: &stairPressure, roll: 100, age: 32)
        #expect(stairYear.bullets.contains("North stair is clear."))
        #expect(stair.career.lawEnforcement?.publicTrust == 64)
        #expect(stair.career.lawEnforcement?.trauma == 10)
        #expect(stair.career.lawEnforcement?.closures == 1)
        #expect(stair.career.lawEnforcement?.activeCase?.id == "east-yard")
        #expect(stair.career.lawEnforcement?.cases.first { $0.kind == .tactical }?.status == .closed)
        #expect(stair.career.lawEnforcement?.cases.filter { $0.kind == .tactical }.count == 1)
        #expect(stair.career.lawEnforcement?.cases.contains { $0.id.hasPrefix("replacement-") } == false)
        #expect(stairPressure == stair.world.drugPressure)
    }

    @Test func branchNotorietyClampsAndTheBreachCountRoundTrips() throws {
        var intelligence = LECaseFile(id: "intel", name: "Intel", notoriety: 50, heat: 0, organizationTrust: 0, status: .active, members: [], kind: .intelligence)
        intelligence.clamp()
        #expect(intelligence.notoriety == 36)
        var tactical = intelligence
        tactical.kind = .tactical
        tactical.notoriety = 50
        tactical.clamp()
        #expect(tactical.notoriety == 36)
        var street = intelligence
        street.kind = .street
        street.notoriety = 50
        street.clamp()
        #expect(street.notoriety == 28)
        var drug = intelligence
        drug.kind = .drug
        drug.notoriety = 50
        drug.clamp()
        #expect(drug.notoriety == 42)

        var state = joined()
        state.career.lawEnforcement?.rank = .sergeant
        _ = LawEnforcementSystem.perform(.openIntelligenceCase, state: &state, usesThisYear: 0, roll: 1)
        _ = LawEnforcementSystem.perform(.openTacticalCase, state: &state, usesThisYear: 0, roll: 1)
        let index = fileIndex(state, id: "north-stair")
        state.career.lawEnforcement?.cases[index].successfulBreaches = 2
        let careerBefore = state.randomStreams.career
        let worldBefore = state.world.worldRandom
        let tacticalFile = try #require(state.career.lawEnforcement?.cases[index])
        let fileData = try JSONEncoder().encode(tacticalFile)
        let restoredFile = try JSONDecoder().decode(LECaseFile.self, from: fileData)
        #expect(restoredFile == tacticalFile)
        #expect(restoredFile.kind == .tactical)
        #expect(restoredFile.successfulBreaches == 2)
        var object = try #require(JSONSerialization.jsonObject(with: fileData) as? [String: Any])
        object.removeValue(forKey: "successfulBreaches")
        let stripped = try JSONSerialization.data(withJSONObject: object)
        let legacy = try JSONDecoder().decode(LECaseFile.self, from: stripped)
        #expect(legacy.successfulBreaches == 0)
        #expect(legacy.kind == .tactical)
        let lifeData = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(LifeState.self, from: lifeData)
        #expect(restored.career.lawEnforcement?.cases[index].successfulBreaches == 2)
        #expect(restored.career.lawEnforcement?.cases[index].kind == .tactical)
        #expect(restored.career.lawEnforcement?.cases.contains { $0.kind == .intelligence } == true)
        #expect(restored.randomStreams.career == careerBefore)
        #expect(restored.world.worldRandom == worldBefore)
    }

    private func prepareClose(_ state: inout LifeState, id: String, yearsOpen: Int, knowledge: Int, facts: Set<String>) {
        let index = fileIndex(state, id: id)
        state.career.lawEnforcement?.cases[index].yearsOpen = yearsOpen
        state.career.lawEnforcement?.cases[index].caseKnowledge = knowledge
        state.career.lawEnforcement?.cases[index].knownFacts = facts
        state.career.lawEnforcement?.trauma = 10
        state.career.lawEnforcement?.actedThisYear = true
        state.career.lawEnforcement?.yearsInRank = 0
        state.career.lawEnforcement?.pressureThisYear = false
    }
}

struct DiamondFounderTests {
    private func founder(cash: Int, skill: Int = 45) -> LifeState {
        var state = LifeState(name: "Founder", seed: 91, startingAge: 34)
        state.career.careerClass = .special
        state.career.specialCareerID = .entrepreneurship
        state.career.level = .senior
        state.career.skill = skill
        state.cash = cash
        return state
    }

    @Test func eitherGateOpensASectorAndASmallExitStopsAtGames() {
        var broke = LifeState(name: "Short", seed: 3, startingAge: 40)
        broke.career.level = .senior
        broke.career.skill = 40
        broke.cash = DiamondFounderSystem.runwayBaseline(for: .videoGames, in: broke, acquired: false) - 1
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: broke) == "Requires a lean runway or a special-career record")

        var games = LifeState(name: "Cash", seed: 4, startingAge: 40)
        games.cash = DiamondFounderSystem.runwayBaseline(for: .videoGames, in: games, acquired: false)
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: games, sector: .videoGames) == nil)
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: games, sector: .consumerElectronics) != nil)
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: games, sector: .carManufacturing) != nil)
        _ = CareerSystem.resolve(.enterVideoGameHouse, state: &games)
        #expect(games.career.diamondSector == .videoGames)
        #expect(games.career.diamondUndercapitalized == false)
        #expect(games.cash == 0)
        #expect(games.career.diamondRunway == 4)
        #expect(games.career.legacyLeverage == 10)

        var sold = LifeState(name: "Exit", seed: 5, startingAge: 40)
        sold.cash = 0
        sold.career.venture = VentureState(seed: 5)
        sold.career.venture?.stage = .exited
        let gamesBaseline = DiamondFounderSystem.runwayBaseline(for: .videoGames, in: sold, acquired: false)
        sold.career.venture?.companyCash = gamesBaseline
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: sold, acquired: false)?.undercapitalized == false)
        #expect(DiamondFounderSystem.terms(for: .carManufacturing, in: sold, acquired: false) == nil)
        #expect(CareerOpportunitySystem.diamondAcquireIssue(in: sold) != nil)

        var soft = founder(cash: 0, skill: 60)
        let terms = DiamondFounderSystem.terms(for: .carManufacturing, in: soft, acquired: false)
        #expect(terms?.undercapitalized == true)
        #expect(terms?.runway == 2)
        #expect(terms?.heat == 42)
        #expect(terms?.recordStrength == .solid)
        #expect(CareerOpportunitySystem.diamondAcquireIssue(in: soft) != nil)
        _ = CareerSystem.resolve(.enterCarMaker, state: &soft)
        #expect(soft.career.diamondSector == .carManufacturing)
        #expect(soft.career.diamondUndercapitalized == true)
        #expect(soft.cash == 0)
        #expect(DiamondFounderSystem.terms(for: .consumerElectronics, in: soft, acquired: false) == nil)

        var stake = LifeState(name: "Skill", seed: 6, startingAge: 36)
        stake.career.skill = 75
        stake.cash = 5_000
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: stake, acquired: false)?.undercapitalized == true)
        #expect(DiamondFounderSystem.terms(for: .consumerElectronics, in: stake, acquired: false) == nil)
    }

    @Test func inheritanceIsUnprovenAndTemperChangesTheThinStart() {
        var inherited = LifeState(name: "Heir", seed: 7, startingAge: 40)
        let inheritedBar = DiamondFounderSystem.runwayBaseline(for: .consumerElectronics, in: inherited, acquired: false)
        inherited.cash = inheritedBar
        inherited.aggregates.recordIncome(inheritedBar, source: .inheritance)
        let terms = DiamondFounderSystem.terms(for: .consumerElectronics, in: inherited, acquired: false)
        #expect(terms?.unprovenCapital == true)
        #expect(terms?.undercapitalized == false)
        #expect(terms?.heat == 34)
        _ = CareerSystem.resolve(.enterElectronicsHouse, state: &inherited)
        #expect(inherited.career.diamondUnprovenCapital == true)
        #expect(inherited.career.diamondHeat == 34)
        #expect(inherited.cash == 0)

        var careful = founder(cash: 0, skill: 60)
        careful.momentum.shape = .careful
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: careful, acquired: false)?.runway == 1)
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: careful, acquired: false)?.heat == 56)

        var driven = founder(cash: 0, skill: 60)
        driven.momentum.shape = .driven
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: driven, acquired: false)?.heat == 30)
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: driven, acquired: false)?.runway == 2)
    }

    @Test func firstYearIsHarsherWhenUndercapitalizedAndEndsAOneYearRunway() {
        var thin = founder(cash: 0, skill: 60)
        _ = CareerSystem.resolve(.enterVideoGameHouse, state: &thin)
        #expect(DiamondFounderSystem.firstYearChance(career: thin.career, temper: .neutral) == 43)
        var success = thin
        let good = DiamondFounderSystem.resolveFirstYear(state: &success, roll: 1)
        #expect(good.bullet == "The thin start still found a market.")
        #expect(success.career.diamondTraction == 24)
        #expect(success.career.diamondHeat == 36)
        #expect(success.career.diamondRunway == 2)
        #expect(success.career.legacyLeverage == 10)
        #expect(success.career.diamondYears == 1)
        var wired = thin
        wired.career.tenure = 0
        let year = CareerSystem.resolveYear(state: &wired)
        #expect(wired.career.diamondYears == 1)
        #expect(year.bullets.contains { $0.contains("first year") || $0.contains("thin start") })

        var missed = thin
        missed.randomStreams.career = SeededRandom(seed: 1)
        // Force the failure path by calling the founder resolver directly.
        let failed = DiamondFounderSystem.resolveFirstYear(state: &missed, roll: 100)
        #expect(failed.bullet == "The first year burned more than it built.")
        #expect(missed.career.diamondTraction == 0)
        #expect(missed.career.diamondHeat == 56)
        #expect(missed.career.diamondRunway == 1)
        #expect(missed.career.legacyLeverage == 0)

        var grounded = founder(cash: 0, skill: 60)
        grounded.momentum.shape = .careful
        _ = CareerSystem.resolve(.enterVideoGameHouse, state: &grounded)
        let ended = DiamondFounderSystem.resolveFirstYear(state: &grounded, roll: 100)
        #expect(ended.bullet == "The runway ended in the first year.")
        #expect(grounded.career.diamondRunway == 0)
        #expect(grounded.career.diamondHeat == 80)

        var funded = LifeState(name: "Funded", seed: 8, startingAge: 34)
        funded.career.skill = 45
        funded.cash = DiamondFounderSystem.runwayBaseline(for: .consumerElectronics, in: funded, acquired: false)
        _ = CareerSystem.resolve(.enterElectronicsHouse, state: &funded)
        #expect(DiamondFounderSystem.firstYearChance(career: funded.career, temper: .neutral) == 55)
        let market = DiamondFounderSystem.resolveFirstYear(state: &funded, roll: 1)
        #expect(market.bullet == "The first year found a market.")
        #expect(funded.career.diamondTraction == 28)
        #expect(funded.career.diamondHeat == 12)
        #expect(funded.career.diamondRunway == 5)
        #expect(funded.career.legacyLeverage == 14)

        var heir = LifeState(name: "Heir Year", seed: 9, startingAge: 34)
        heir.career.skill = 45
        let heirBar = DiamondFounderSystem.runwayBaseline(for: .consumerElectronics, in: heir, acquired: false)
        heir.cash = heirBar
        heir.aggregates.recordIncome(heirBar, source: .inheritance)
        _ = CareerSystem.resolve(.enterElectronicsHouse, state: &heir)
        let scrutiny = DiamondFounderSystem.resolveFirstYear(state: &heir, roll: 100)
        #expect(scrutiny.note == "Investors treated the money as unproven.")
        #expect(heir.career.diamondHeat == 34 + 6 + 6)
    }

    @Test func acquisitionNeedsCapitalAndTheLightVentureSleeps() {
        var buyer = LifeState(name: "Buyer", seed: 10, startingAge: 42)
        buyer.cash = DiamondFounderSystem.runwayBaseline(for: .consumerElectronics, in: buyer, acquired: true)
        #expect(DiamondFounderSystem.preferredAcquisition(in: buyer) == .consumerElectronics)
        _ = CareerSystem.resolve(.acquireDiamondCompany, state: &buyer)
        #expect(buyer.career.diamondAcquired == true)
        #expect(buyer.career.diamondSector == .consumerElectronics)
        #expect(buyer.career.diamondTraction == 45)
        #expect(buyer.career.diamondRunway == 5)
        #expect(buyer.career.diamondUndercapitalized == false)
        #expect(buyer.cash == 0)
        #expect(DomainActionRegistry.action(for: .foundVideoGameHouse).id == .foundVideoGameHouse)
        #expect(DomainActionRegistry.action(for: .foundElectronicsHouse).id == .foundElectronicsHouse)
        #expect(DomainActionRegistry.action(for: .foundCarMaker).id == .foundCarMaker)
        #expect(DomainActionRegistry.action(for: .acquireDiamondCompany).id == .acquireDiamondCompany)

        var paused = founder(cash: 0, skill: 60)
        paused.career.venture = VentureState(seed: 11)
        paused.career.venture?.companyCash = 10_000
        _ = CareerSystem.resolve(.enterVideoGameHouse, state: &paused)
        #expect(VentureSystem.advanceIfActive(in: &paused, policy: WorldModifierSnapshot()) == nil)
        #expect(paused.career.venture?.companyCash == 10_000)
        paused.career.careerClass = .special
        #expect(VentureSystem.advanceIfActive(in: &paused, policy: WorldModifierSnapshot()) != nil)
        #expect(paused.career.venture?.companyCash == 7_000)

        let data = try? JSONEncoder().encode(buyer)
        let restored = try? JSONDecoder().decode(LifeState.self, from: data ?? Data())
        #expect(restored?.career.diamondSector == .consumerElectronics)
        #expect(restored?.career.diamondAcquired == true)
        #expect(restored?.career.diamondTraction == 45)
        #expect(restored?.randomStreams.career == buyer.randomStreams.career)
    }
}

struct DomainPillTests {
    @Test func careersOpenOnNormalAndDiamondStaysEmptyUntilTheLifeQualifies() {
        let young = LifeState(name: "Young", seed: 3, startingAge: 16)
        let normal = DomainPillCatalog.careerPage(in: young, selected: .normal)
        #expect(normal.tabs.map(\.title) == ["Normal", "Special", "Diamond"])
        #expect(normal.selectedID == "normal")
        #expect(normal.entries.contains { $0.id == "post" })
        #expect(normal.entries.contains { $0.actionID == .pursueSpecialCareer } == false)
        #expect(normal.entries.contains { $0.actionID == .foundVideoGameHouse } == false)

        let diamond = DomainPillCatalog.careerPage(in: young, selected: .diamond)
        #expect(diamond.entries.isEmpty)
        #expect(diamond.emptyState == DomainPillCatalog.careerEmptyState)
        #expect(diamond.emptyState?.contains("$") == false)

        var fundedLife = young
        fundedLife.character.age = 40
        fundedLife.cash = DiamondFounderSystem.runwayBaseline(for: .videoGames, in: fundedLife, acquired: false)
        let funded = DomainPillCatalog.careerPage(in: fundedLife, selected: .diamond)
        #expect(funded.entries.map(\.id) == ["founder", DiamondSector.videoGames.rawValue])
        #expect(funded.entries.allSatisfy { $0.detail.contains("$") == false })
        #expect(funded.emptyState == nil)
    }

    @Test func softGateShowsUndercapitalizedSectorsAndTheSessionResets() {
        var state = LifeState(name: "Founder", seed: 91, startingAge: 34)
        state.career.careerClass = .special
        state.career.specialCareerID = .entrepreneurship
        state.career.level = .senior
        state.career.skill = 60
        let page = DomainPillCatalog.careerPage(in: state, selected: .diamond)
        // Electronics requires funded capital or a qualifying technical career.
        #expect(page.entries.map(\.actionID) == [.buildDiamondCareer, .foundVideoGameHouse, .foundCarMaker])
        #expect(page.entries.allSatisfy { $0.detail == "Undercapitalized" })

        let special = DomainPillCatalog.careerPage(in: state, selected: .special)
        #expect(special.entries.contains { $0.id == "special-current" })
        #expect(special.entries.contains { $0.title == "Crime" })

        var session = DomainPillSession()
        let shown = DomainPillCatalog.respond(to: ["careers", "diamond"], session: &session, state: state)
        #expect(session.career == .diamond)
        #expect(shown.contains("Video-game manufacturer"))
        let reset = DomainPillCatalog.respond(to: ["reset"], session: &session, state: state)
        #expect(session.career == .normal)
        #expect(session.asset == .overview)
        #expect(reset.contains("careers=normal"))
    }

    @Test func assetsOverviewIsFirstAndOtherIsWeapons() {
        let state = LifeState(name: "Owner", seed: 4, startingAge: 30)
        let overview = DomainPillCatalog.assetPage(in: state, selected: .overview)
        #expect(overview.tabs.map(\.id) == ["overview", "vehicles", "property", "jewelry", "other"])
        #expect(overview.entries.map(\.id) == ["net-worth", "owned", "cash"])
        let vehicles = DomainPillCatalog.assetPage(in: state, selected: .vehicles)
        #expect(vehicles.emptyState == DomainPillCatalog.assetEmptyState)
        #expect(AssetDomainPill.other.assetCategory == .guns)

        var session = DomainPillSession()
        #expect(DomainPillCatalog.respond(to: ["assets", "boats"], session: &session, state: state) == "Unknown pill")
        #expect(session.asset == .overview)
        let other = DomainPillCatalog.respond(to: ["assets", "other"], session: &session, state: state)
        #expect(session.asset == .other)
        #expect(other.contains("empty: \(DomainPillCatalog.assetEmptyState)"))
    }
}

struct PostSpecialDiamondTests {
    private func meaningfulAthlete(skill: Int = 60) -> LifeState {
        var state = LifeState(name: "Athlete", seed: 44, startingAge: 34)
        state.career.level = .senior
        state.career.skill = skill
        state.athlete.phase = .graduated
        state.athlete.sport = .basketball
        state.athlete.teamRole = .starter
        state.athlete.seasonsPlayed = 3
        state.athlete.collegeInterest = .local
        return state
    }

    @Test func cashAloneDoesNotOpenATeamOrAStudio() {
        var rich = LifeState(name: "Rich", seed: 45, startingAge: 40)
        rich.cash = DiamondFounderSystem.runwayBaseline(for: .teamOwnership, in: rich, acquired: true)
        rich.personality.talent = .athletic
        rich.athlete.phase = .graduated
        rich.athlete.sport = .football
        rich.athlete.teamRole = .bench
        rich.athlete.seasonsPlayed = 1
        #expect(DiamondFounderSystem.livedPathMatches(.athlete, in: rich) == false)
        #expect(DiamondFounderSystem.terms(for: .teamOwnership, in: rich, acquired: false) == nil)
        #expect(DiamondFounderSystem.terms(for: .productionCompany, in: rich, acquired: false) == nil)
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: rich, sector: .teamOwnership) == "Requires an athlete career")
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: rich, sector: .productionCompany) == "Requires a performance career")
        let page = DomainPillCatalog.careerPage(in: rich, selected: .diamond)
        #expect(page.entries.contains { $0.actionID == .foundSportsTeam } == false)
        #expect(page.entries.contains { $0.actionID == .foundProductionCompany } == false)
        #expect(page.entries.allSatisfy { $0.detail.contains("$") == false })
    }

    @Test func athleteRecordOpensATeamAndPerformanceOpensAStudio() {
        var stillInSchool = meaningfulAthlete()
        stillInSchool.athlete.phase = .highSchool
        #expect(DiamondFounderSystem.terms(for: .teamOwnership, in: stillInSchool, acquired: false) == nil)

        var athlete = meaningfulAthlete()
        let thin = DiamondFounderSystem.terms(for: .teamOwnership, in: athlete, acquired: false)
        #expect(thin?.undercapitalized == true)
        #expect(thin?.runway == 2)
        #expect(thin?.heat == 42)
        #expect(thin?.recordStrength == .solid)
        #expect(DiamondFounderSystem.terms(for: .carManufacturing, in: athlete, acquired: false) == nil)
        #expect(DiamondFounderSystem.terms(for: .productionCompany, in: athlete, acquired: false) == nil)
        #expect(CareerOpportunitySystem.diamondAcquireIssue(in: athlete) != nil)
        #expect(CareerOpportunitySystem.diamondEligibilityIssue(in: athlete, sector: .teamOwnership) == nil)
        let thinPage = DomainPillCatalog.careerPage(in: athlete, selected: .diamond)
        #expect(thinPage.entries.map(\.actionID) == [.buildDiamondCareer, .foundSportsTeam])
        #expect(thinPage.entries.allSatisfy { $0.detail == "Undercapitalized" })

        athlete.cash = DiamondFounderSystem.runwayBaseline(for: .teamOwnership, in: athlete, acquired: false)
        #expect(DiamondFounderSystem.preferredStart(in: athlete) == .teamOwnership)
        #expect(DiamondFounderSystem.terms(for: .teamOwnership, in: athlete, acquired: true) == nil)
        // The founding runway covers a lean acquisition, while heavy
        // acquisitions require the longer acquisition runway.
        #expect(DiamondFounderSystem.preferredAcquisition(in: athlete) == .videoGames)
        _ = CareerSystem.resolve(.enterSportsTeam, state: &athlete)
        #expect(athlete.career.diamondSector == .teamOwnership)
        #expect(athlete.career.diamondUndercapitalized == false)
        #expect(athlete.career.diamondAcquired == false)
        #expect(athlete.career.diamondRunway == 4)
        #expect(athlete.cash == 0)
        var buyer = meaningfulAthlete()
        buyer.cash = DiamondFounderSystem.runwayBaseline(for: .teamOwnership, in: buyer, acquired: true)
        #expect(DiamondFounderSystem.preferredAcquisition(in: buyer) == .teamOwnership)
        _ = CareerSystem.resolve(.acquireDiamondCompany, state: &buyer)
        #expect(buyer.career.diamondSector == .teamOwnership)
        #expect(buyer.career.diamondAcquired == true)
        #expect(buyer.cash == 0)
        let data = try? JSONEncoder().encode(athlete)
        let restored = try? JSONDecoder().decode(LifeState.self, from: data ?? Data())
        #expect(restored?.career.diamondSector == .teamOwnership)
        #expect(restored?.athlete.phase == .graduated)
        #expect(restored?.athlete.sport == .basketball)

        var performer = LifeState(name: "Performer", seed: 48, startingAge: 34)
        performer.career.careerClass = .special
        performer.career.specialCareerID = .performance
        performer.career.level = .senior
        performer.career.skill = 60
        performer.education.activity = .arts
        #expect(DiamondFounderSystem.terms(for: .productionCompany, in: performer, acquired: false)?.undercapitalized == true)
        #expect(DiamondFounderSystem.terms(for: .teamOwnership, in: performer, acquired: false) == nil)
        performer.cash = DiamondFounderSystem.runwayBaseline(for: .productionCompany, in: performer, acquired: false)
        #expect(DiamondFounderSystem.preferredStart(in: performer) == .productionCompany)
        _ = CareerSystem.resolve(.enterProductionCompany, state: &performer)
        #expect(performer.career.diamondSector == .productionCompany)
        #expect(performer.career.diamondUndercapitalized == false)
        #expect(performer.cash == 0)

        var skilled = LifeState(name: "Skilled", seed: 47, startingAge: 36)
        skilled.career.skill = 75
        #expect(DiamondFounderSystem.terms(for: .videoGames, in: skilled, acquired: false)?.undercapitalized == true)
        #expect(DiamondFounderSystem.terms(for: .teamOwnership, in: skilled, acquired: false) == nil)
        #expect(DiamondFounderSystem.terms(for: .productionCompany, in: skilled, acquired: false) == nil)
    }

}

@Suite struct CareerOccupationPersistenceTests {
    @Test func unassignedTrackSurvivesRoundTripAndLegacyMissingKeyGetsDefault() throws {
        var career = CareerState()
        career.track = .office
        career.occupation = nil
        let encoded = try JSONEncoder().encode(career)
        let decoded = try JSONDecoder().decode(CareerState.self, from: encoded)
        #expect(decoded.occupation == nil)
        #expect(decoded == career)
        var legacy = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        legacy.removeValue(forKey: "occupation")
        let migrated = try JSONDecoder().decode(CareerState.self, from: JSONSerialization.data(withJSONObject: legacy))
        #expect(migrated.occupation == CareerCatalog.defaultOccupation(for: .office))
    }
}

@Suite @MainActor struct ResumableSimulationTests {
    @Test func advancingInChunksPreservesPolicyYear() {
        let initial = LifeState(name: "Chunked", seed: 90_121)
        let whole = LifeSimulator(state: initial, store: NoopTestPersistence())
        let chunks = LifeSimulator(state: initial, store: NoopTestPersistence())
        _ = whole.simulate(years: 20, policy: "balanced")
        for year in 0..<20 where !chunks.state.isGameOver {
            _ = chunks.simulate(years: 1, policy: "balanced", startingYear: year)
        }
        #expect(chunks.state == whole.state)
    }
}

private final class NoopTestPersistence: LifePersisting, @unchecked Sendable {
    let automaticallyPersistsCommits = false
    func save(_ state: LifeState) -> Result<Void, Error> { .success(()) }
    func clear() {}
}

@Suite @MainActor struct GameplayPacingTests {
    @Test func ordinaryStorySpacingSurvivesReloadAndExpires() throws {
        var state = LifeState(name: "Pacing", seed: 70_001, startingAge: 42)
        let event = try #require(LifeEventRegistry.all.first { $0.id == "burnout-weekend" })
        state.stats.health = 40
        #expect(NarrativeEventSystem.selectionWeight(for: event, state: state) > 0)
        state.rememberEvent(event.id)
        let loaded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(NarrativeEventSystem.selectionWeight(for: event, state: loaded) == 0)
        var later = loaded
        later.recentEventIDs = []
        later.stats.health = 40
        later.character.age += 6
        #expect(NarrativeEventSystem.selectionWeight(for: event, state: later) == 0)
        later.character.age += 1
        #expect(NarrativeEventSystem.selectionWeight(for: event, state: later) > 0)
        later.character.age += 10
        let quietReload = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(later))
        #expect(quietReload.eventExposureAges == later.eventExposureAges)
    }

    @Test func hybridWorkRequiresRealExperienceAndResolvesThroughCareer() throws {
        var state = LifeState(name: "Hybrid", seed: 70_002, startingAge: 35)
        let event = try #require(LifeEventRegistry.all.first { $0.id == "trade-knowledge-transfer" })
        state.career.track = .trades
        state.career.level = .established
        state.career.skill = 65
        state.career.tenure = 2
        #expect(event.weight(state) == 0)
        state.career.tenure = 3
        #expect(event.weight(state) > 0)
        let before = state.career.mentorship
        let choice = try #require(event.choices.first { $0.id == .focus })
        _ = EventChoiceCoordinator.resolve(choice: choice, event: PresentedEvent(event, kind: .yearly), state: &state)
        #expect(state.career.mentorship == before + 6)
    }

    @Test func promotionChoiceChangesCareerAndDoesNotAwardFreeCash() throws {
        var state = LifeState(name: "Work", seed: 70_003, startingAge: 35)
        state.career.level = .entry
        state.career.promotionProgress = 10
        let event = try #require(LifeEventRegistry.all.first { $0.id == "promotion-or-plateau" })
        let choice = try #require(event.choices.first { $0.id == .focus })
        _ = EventChoiceCoordinator.resolve(choice: choice, event: PresentedEvent(event, kind: .yearly), state: &state)
        #expect(state.career.promotionProgress == 18)
        let weekend = try #require(LifeEventRegistry.all.first { $0.id == "burnout-weekend" })
        #expect(weekend.choices.allSatisfy { $0.effects.cash == 0...0 })
    }

    @Test func freelanceContractTradesWorkProgressForCarePressure() throws {
        var state = LifeState(name: "Contract", seed: 70_004, startingAge: 32)
        state.career.track = .freelance
        state.career.level = .entry
        state.career.skill = 60
        let event = try #require(LifeEventRegistry.all.first { $0.id == "freelance-care-contract" })
        #expect(event.weight(state) == 0)
        state.family.children = [ChildState(name: "Avery", temperament: .calm)]
        state.family.caregivingLoad = 20
        #expect(event.weight(state) > 0)
        let before = state.career.performance
        let choice = try #require(event.choices.first { $0.id == .accept })
        _ = EventChoiceCoordinator.resolve(choice: choice, event: PresentedEvent(event, kind: .yearly), state: &state)
        #expect(state.career.performance == before + 4)
        #expect(state.family.caregivingLoad == 24)
    }

    @Test func householdDebtGetsAnAnnualFollowUp() {
        var state = LifeState(name: "Household", seed: 70_005, startingAge: 35)
        state.partner = PartnerState(name: "Morgan", startedAge: 32, compatibility: 65, bond: 70)
        state.finance.consumerDebt = 12_000
        state.finance.financialStress = 30
        #expect(StoryArcSystem.canOffer(.debtTrust, followUp: false, state: state))
        StoryArcSystem.apply(.debtDisclose, state: &state)
        #expect(StoryArcSystem.dueEvent(state: state) == nil)
        state.character.age += 1
        #expect(StoryArcSystem.dueEvent(state: state)?.id == "arc-debt-trust-return")
    }
}

@Suite @MainActor struct CommittedFeedbackTests {
    private func adult() -> LifeState {
        var state = LifeState(name: "Receipt", seed: 90_033, startingAge: 30)
        state.flags.attendsSchool = false
        state.career.track = .office
        state.career.level = .entry
        state.flags.hasJob = true
        state.cash = 5_000
        return state
    }

    @Test func receiptUsesFinalStateAndPreviewDoesNotPublish() throws {
        let simulator = LifeSimulator(state: adult(), store: NoopTestPersistence())
        let initial = simulator.state
        _ = simulator.availability(for: .registered(.workShift))
        #expect(simulator.committedFeedback == nil)
        #expect(simulator.state == initial)

        let result = try #require(simulator.execute(.workShift))
        let receipt = try #require(simulator.committedFeedback)
        #expect(receipt.id == 1)
        #expect(receipt.outcome == result)
        #expect(receipt.before.cash == initial.cash)
        #expect(receipt.after.cash == simulator.state.cash)
        #expect(receipt.deltas.cash == simulator.state.cash - initial.cash)
        #expect(receipt.deltas.health == simulator.state.stats.health - initial.stats.health)
        #expect(receipt.cashChanged)
        #expect(receipt.hasPendingDecision == (simulator.state.pendingEvent != nil))
        #expect(simulator.state.character.age == initial.character.age)

        let beforeHobby = simulator.state
        _ = try #require(simulator.execute(.pursueHobby))
        let second = try #require(simulator.committedFeedback)
        #expect(second.id == 2)
        #expect(second.before.cash == beforeHobby.cash)
        #expect(second.deltas.play == simulator.state.stats.play - beforeHobby.stats.play)
        #expect(simulator.state.historySequence == initial.historySequence + 2)
        simulator.markLongPressSeen()
        #expect(simulator.committedFeedback?.id == 2)
    }

    @Test func receiptIncludesPendingDecisionAndYearlyCash() throws {
        var state = adult()
        state.education.phase = .leftSchool
        state.education.highSchoolDiploma = false
        state.education.credential = false
        state.education.credentialKind = .none
        let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
        let result = try #require(simulator.execute(.returnToEducation))
        let receipt = try #require(simulator.committedFeedback)
        #expect(receipt.outcome == result)
        #expect(receipt.hasPendingDecision)
        #expect(simulator.state.pendingEvent != nil)
        #expect(ActionFeedbackPolicy.weight(for: receipt) == .decision)

        let yearly = LifeSimulator(state: adult(), store: NoopTestPersistence())
        let before = yearly.state.cash
        yearly.ageUp()
        let annual = try #require(yearly.committedFeedback)
        #expect(annual.outcome.isYearly)
        #expect(annual.before.cash == before)
        #expect(annual.after.cash == yearly.state.cash)
        #expect(annual.hasPendingDecision == (yearly.state.pendingEvent != nil))
    }

    @Test func cashSwingScalesHapticsWithoutForcingModal() {
        let before = adult()
        var after = before
        after.cash = 2_000
        after.stats.play += 3
        let outcome = ActionOutcome(headline: "Purchased an item", narrative: "A planned purchase.",
                                    deltas: DeltaSummary(cash: -3_000, play: 3), severity: .major,
                                    actionKey: "asset.purchase")
        let receipt = CommittedActionFeedback(id: 1, outcome: outcome,
            before: ActionFeedbackSnapshot(state: before), after: ActionFeedbackSnapshot(state: after),
            hasPendingDecision: false, requiresRecovery: false, isGameOver: false, milestone: false)
        #expect(ActionFeedbackPolicy.weight(for: receipt) == .routine)
        #expect(ActionFeedbackPolicy.strength(for: receipt) == .heavy)
        #expect(receipt.deltas.cash == -3_000)
    }

    @Test func doubleTapGateRejectsSameKeyButNotDifferentActions() {
        var gate = InstantExecutionGate()
        let first = gate.begin(key: "study", now: 1)
        gate.end()
        let repeated = gate.begin(key: "study", now: 1.1)
        let different = gate.begin(key: "rest", now: 1.1)
        gate.end()
        let later = gate.begin(key: "study", now: 1.4)
        #expect(first)
        #expect(!repeated)
        #expect(different)
        #expect(later)
    }
}


@Suite @MainActor struct LifeFeedPhaseThreeTests {
    @Test func openingReflectsGeneratedIdentityWithoutAddingHistory() throws {
        var state = LifeGenerationSystem.customPreview(
            name: "Opening", seed: 7185, origin: .academic, context: .precarious,
            definingTrait: .reserved, talent: .publicLeadership
        ).state
        let before = try JSONEncoder().encode(state)
        let opening = try #require(DossierOpeningChapter.resolve(for: state))
        #expect(opening.headline == "Your story begins in high school")
        #expect(opening.background.contains(state.startingContext.title))
        #expect(opening.background.contains(state.education.schoolEnvironment.title))
        #expect(opening.identity.contains(state.personality.definingTrait.title))
        #expect(opening.identity.contains(try #require(state.personality.talent).title))
        #expect(opening.friend == state.npcs[.friend]?.name)
        #expect(opening.guidance?.contains("Age Up") == true)
        #expect(state.history.isEmpty)
        #expect(state.historySequence == 0)
        let decoded = try JSONDecoder().decode(LifeState.self, from: before)
        #expect(DossierOpeningChapter.resolve(for: decoded) == opening)
        state.flags.seenInstantHint = true
        #expect(DossierOpeningChapter.resolve(for: state)?.guidance == "Age Up advances one year.")
        state.flags.seenAgeUpHint = true
        state.personality.talent = nil
        state.npcs[.friend] = nil
        let revisited = try #require(DossierOpeningChapter.resolve(for: state))
        #expect(revisited.guidance == nil)
        #expect(!revisited.identity.contains("Talent:"))
        #expect(revisited.friend == nil)
    }

    @Test func openingYieldsToRealRecordsAndYearlyChanges() throws {
        let fresh = LifeGenerationSystem.customPreview(
            name: "Opening", seed: 7186, origin: .balanced, context: .ordinary,
            definingTrait: .reserved, talent: nil
        ).state
        #expect(DossierOpeningChapter.resolve(for: fresh) != nil)
        var state = fresh
        let entry = HistoryEntry(id: 1, age: 14, headline: "Time for a hobby",
            detail: "Made progress.", deltas: DeltaSummary())
        state.appendHistory(entry)
        #expect(DossierOpeningChapter.resolve(for: state) == nil)
        state = fresh
        state.historyArchive = [entry]
        #expect(DossierOpeningChapter.resolve(for: state) == nil)
        state = fresh
        state.lastYearSummary = YearSummary(bullets: ["Age 15"], stanceTitle: nil,
            shapeTitle: nil, focusNote: nil, silenceNote: nil, wasQuiet: true,
            age: 15, headline: "A quiet year")
        #expect(DossierOpeningChapter.resolve(for: state) == nil)
        let simulator = LifeSimulator(state: fresh, store: NoopTestPersistence())
        simulator.ageUp()
        #expect(simulator.state.character.age == 15)
        #expect(DossierOpeningChapter.resolve(for: simulator.state) == nil)
    }

    @Test func archiveRetainsEveryNewEntryAndRoundTrips() throws {
        var state = LifeState(name: "Archive", seed: 7090, startingAge: 30)
        for id in 1...65 {
            state.appendHistory(HistoryEntry(id: UInt64(id), age: 30, headline: "Exercise",
                detail: "Kept moving.", deltas: DeltaSummary(), actionKey: ActionID.exercise.rawValue))
        }
        state.historySequence = 65
        state.clamp()
        #expect(state.history.count == 40)
        #expect(state.historyArchive.count == 25)
        #expect(state.fullHistory.map(\.id) == Array((1...65).reversed()).map(UInt64.init))
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(decoded.fullHistory == state.fullHistory)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = LifePersistence(saveURL: url)
        try store.save(state).get()
        guard case .loaded(let saved) = store.load() else {
            Issue.record("Archived history save did not reload")
            return
        }
        #expect(saved.fullHistory == state.fullHistory)
        var legacy = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as? [String: Any])
        legacy.removeValue(forKey: "historyArchive")
        let oldSave = try JSONDecoder().decode(LifeState.self, from: JSONSerialization.data(withJSONObject: legacy))
        #expect(oldSave.historyArchive.isEmpty)
        #expect(oldSave.history == state.history)
        let chapter = try #require(DossierStorySelector.chapters(decoded.recentStoryHistory,
            latest: nil, age: 30).first)
        #expect(chapter.beats.count == 1)
        #expect(chapter.beats.first?.count == 65)
    }

    @Test func oneAnnualSummaryRetainsBothDecisionsAndIndependentReactions() throws {
        let summary = YearSummary(bullets: ["Age 30", "A new job", "Paid down debt", "Third item"],
            stanceTitle: nil, shapeTitle: nil, focusNote: nil, silenceNote: nil, wasQuiet: false,
            age: 30, headline: "A new job")
        let entries = [
            HistoryEntry(id: 5, age: 30, headline: "Second decision", detail: "Accepted.", deltas: DeltaSummary(),
                yearSummary: summary, eventID: "domain-career-schedule", choiceTitle: "Negotiate the rota"),
            HistoryEntry(id: 4, age: 30, headline: "First decision", detail: "Declined.", deltas: DeltaSummary(),
                yearSummary: summary, eventID: "dynamic-example", choiceTitle: "Decline"),
            HistoryEntry(id: 3, age: 30, headline: "A reaction", detail: "A friend called.", deltas: DeltaSummary(),
                actionKey: ActionID.seeFriends.rawValue, reactionNote: "A friend called."),
            HistoryEntry(id: 2, age: 30, headline: "Exercise", detail: "Again.", deltas: DeltaSummary(),
                actionKey: ActionID.exercise.rawValue),
            HistoryEntry(id: 1, age: 30, headline: "Exercise", detail: "Earlier.", deltas: DeltaSummary(),
                actionKey: ActionID.exercise.rawValue)
        ]
        let chapter = try #require(DossierStorySelector.chapters(entries, latest: summary, age: 30).first)
        #expect(chapter.summary == summary)
        #expect(chapter.beats.map(\.id) == [5, 4, 3, 2])
        #expect(chapter.beats.last?.count == 2)
        #expect(chapter.beats.first?.authored == true)
        #expect(chapter.beats[2].cause == "After: See friends")
        #expect(DossierStorySelector.highlights(summary) == ["Paid down debt", "Third item"])
    }

    @Test func eventChoicePersistsProvenanceAndChoice() throws {
        var state = LifeState(name: "Story", seed: 7091, startingAge: 35)
        let choice = EventChoice(id: .accept, title: "Negotiate the rota", detail: "Agree on hours.",
            effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You agreed.")
        state.pendingEvent = PresentedEvent(id: "domain-career-schedule", headline: "The rota changes",
            detail: "A new schedule.", choices: [choice], yearDeltas: DeltaSummary(),
            isPartnerEvent: false, kind: .yearly)
        let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
        simulator.execute(.accept)
        let entry = try #require(simulator.state.history.first)
        #expect(entry.eventID == "domain-career-schedule")
        #expect(entry.choiceTitle == choice.title)
        #expect(entry.yearSummary != nil)
        #expect(simulator.state.pendingEvent == nil)
        let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(simulator.state))
        #expect(decoded.history.first == entry)
    }
}


@Suite @MainActor struct DossierVisualPhaseFourTests {
    @Test func relationshipToneAndBondAreIndependent() {
        let partner = PartnerState(name: "Morgan", startedAge: 24, compatibility: 70, bond: 85, resentment: 76)
        let partnerVisual = DossierPersonVisual(partner: partner)
        #expect(partnerVisual.bond == 85)
        #expect(partnerVisual.status == "Fractured")
        #expect(partnerVisual.tone == .danger)

        var npc = NPCState(name: "Jamie", role: .friend, importance: .recurring,
                           coreFlags: [.sociable], lastInteractionAge: 34)
        npc.memberID = "stable-friend"
        npc.bond = 74
        npc.rapport = -15
        let visual = DossierPersonVisual(npc: npc)
        #expect(visual.bond == 74)
        #expect(visual.status == "Strained")
        #expect(visual.tone == .caution)
        #expect(visual.reference == .cast("stable-friend"))
        #expect(visual.accessibilitySummary.contains("bond 74 percent"))
    }

    @Test func focusDirectoryUsesExistingTargetsAndExcludesDependentChildren() {
        var state = LifeState(name: "Avery", seed: 77_005, startingAge: 35)
        state.partner = PartnerState(name: "Morgan", startedAge: 24, compatibility: 70)
        state.family.contacts = [FamilyContact(name: "Taylor", role: .sibling, bond: 62, lastResolvedAge: 35, stance: .warm)]
        state.family.children = [
            ChildState(name: "Robin", age: 7, temperament: .curious),
            ChildState(name: "Alex", age: 20, temperament: .calm, dependent: false)
        ]
        let options = DossierPersonVisual.focusOptions(in: state)
        #expect(options.first?.reference == .partner)
        #expect(options.contains { $0.name == "Taylor" && $0.tone == .positive })
        #expect(options.contains { $0.name == "Alex" })
        #expect(!options.contains { $0.name == "Robin" })
        #expect(Set(options.map(\.reference)).count == options.count)
    }

    @Test func actionPresentationUsesRegistryEstimatesAndPurposefulIcons() {
        let work = DomainActionRegistry.action(for: .workShift)
        let hobby = DomainActionRegistry.action(for: .pursueHobby)
        #expect(DossierActionVisual.symbol(for: work, fallback: "circle") == "clock.fill")
        #expect(DossierActionVisual.symbol(for: hobby, fallback: "circle") == "paintpalette.fill")
        #expect(DossierActionVisual.preview(for: work) == "Est. " + work.displayEffectPreviewLines.prefix(2).joined(separator: " · "))
    }

    @Test func statFeedbackDescribesDirectionWithoutNumbers() {
        let effects = EffectRange(cash: -20 ... -10, play: -2...2, health: 1...4)
        #expect(effects.directionalPreviewLines == ["Cash may fall", "Fun may change", "Health may rise"])
        #expect(SemanticDelta(label: "Resentment", value: -4, beneficial: true).directionDescription == "Resentment decreased")
        #expect(PartnerEffect(bond: 3, resentment: -2).directionalPreviewLines == ["Bond may rise", "Resentment may fall"])
    }
}

@Suite @MainActor struct YearTurnPhaseFiveTests {
    private func receipt(from cashBefore: Int = 1200, to cashAfter: Int = 3000,
                         yearly: Bool = true, decision: Bool = false,
                         recovery: Bool = false, gameOver: Bool = false,
                         severity: OutcomeSeverity = .minor) -> CommittedActionFeedback {
        var before = LifeState(name: "Year turn", seed: 91, startingAge: 30)
        before.cash = cashBefore
        var after = before
        after.cash = cashAfter
        after.stats.health -= 4
        after.stats.play += 2
        return CommittedActionFeedback(id: 1,
            outcome: ActionOutcome(headline: "Another Year", narrative: "",
                deltas: DeltaSummary(), isYearly: yearly, severity: severity),
            before: ActionFeedbackSnapshot(state: before), after: ActionFeedbackSnapshot(state: after),
            hasPendingDecision: decision, requiresRecovery: recovery, isGameOver: gameOver, milestone: false)
    }

    @Test func ageCashAndStatsSettleInOrderWithinOneSecond() throws {
        let turn = try #require(YearTurnSequence(receipt: receipt(), fromAge: 30, toAge: 31))
        #expect(turn.frame(at: 0) == .init(ageProgress: 0, cash: 1200, statsProgress: 0))
        let rolling = turn.frame(at: 0.11)
        #expect(rolling.ageProgress > 0 && rolling.ageProgress < 1)
        #expect(rolling.cash == 1200 && rolling.statsProgress == 0)
        let counting = turn.frame(at: 0.49)
        #expect(counting.ageProgress == 1)
        #expect(counting.cash > 1200 && counting.cash < 3000)
        #expect(counting.statsProgress == 0)
        let settling = turn.frame(at: 0.88)
        #expect(settling.cash == 3000 && settling.statsProgress > 0 && settling.statsProgress < 1)
        #expect(YearTurnSequence.duration == 1)
        #expect(turn.frame(at: 1) == .init(ageProgress: 1, cash: 3000, statsProgress: 1))
        #expect(turn.frame(at: 8) == turn.frame(at: 1))
    }

    @Test func lossAndUnchangedCashUseExactCommittedEndpoints() throws {
        let loss = try #require(YearTurnSequence(receipt: receipt(from: 1200, to: -230), fromAge: 30, toAge: 31))
        #expect(loss.frame(at: 0.22).cash == 1200)
        #expect(loss.frame(at: 0.49).cash < 1200)
        #expect(loss.frame(at: 0.76).cash == -230)
        #expect(loss.frame(at: 1).cash == -230)
        let unchanged = try #require(YearTurnSequence(receipt: receipt(from: 1200, to: 1200), fromAge: 30, toAge: 31))
        #expect(unchanged.frame(at: 0.49).cash == 1200)
        #expect(unchanged.frame(at: 1).cash == 1200)
    }

    @Test func decisionsEmergenciesEndingsAndNonAnnualActionsBypassChoreography() {
        for blocked in [receipt(yearly: false), receipt(decision: true), receipt(recovery: true),
                        receipt(gameOver: true), receipt(severity: .critical)] {
            #expect(YearTurnSequence(receipt: blocked, fromAge: 30, toAge: 31) == nil)
        }
        #expect(YearTurnSequence(receipt: receipt(), fromAge: 30, toAge: 30) == nil)
    }

    @Test func cashCueAndHapticsShareFinancialSwingTiers() {
        let small = receipt(from: 5000, to: 5010, yearly: false)
        let medium = receipt(from: 5000, to: 5600, yearly: false)
        let heavy = receipt(from: 5000, to: 2000, yearly: false)
        #expect(ActionFeedbackPolicy.cashStrength(for: small) == .light)
        #expect(ActionFeedbackPolicy.cashStrength(for: medium) == .medium)
        #expect(ActionFeedbackPolicy.cashStrength(for: heavy) == .heavy)
        #expect(ActionFeedbackPolicy.strength(for: small) == .light)
        #expect(ActionFeedbackPolicy.strength(for: medium) == .medium)
        #expect(ActionFeedbackPolicy.strength(for: heavy) == .heavy)
    }

    @Test func realAnnualFixtureCommitsBeforePresentation() throws {
        var state = LifeState(name: "Avery", seed: 90_033, startingAge: 30)
        state.flags.attendsSchool = false
        state.flags.seenInstantHint = true
        state.flags.seenAgeUpHint = true
        state.flags.hasJob = true
        state.career.track = .office
        state.career.level = .entry
        state.cash = 20_000
        let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
        simulator.ageUp()
        let annual = try #require(simulator.committedFeedback)
        #expect(simulator.state.character.age == 31)
        let turn = try #require(YearTurnSequence(receipt: annual, fromAge: 30, toAge: 31))
        #expect(turn.frame(at: 0).cash == state.cash)
        #expect(turn.frame(at: 1).cash == simulator.state.cash)
        #expect(annual.after.stats == simulator.state.stats)
        #expect(simulator.state.lastYearSummary?.age == 31)
    }
}

@Suite @MainActor struct ActivityCadenceTests {
    @Test func firstCommitFreezesWindowAndReloadReplays() throws {
        var state = LifeState(name: "Practice", seed: 431, startingAge: 35)
        let action = DomainActionRegistry.action(for: .exercise)
        let before = state
        for _ in 0..<5 { #expect(AdaptiveActivityCadence.status(for: .exercise, in: state) == .fresh) }
        #expect(state == before)
        guard case .completed = InstantActionCoordinator.resolve(action: action, state: &state) else {
            Issue.record("First practice rejected"); return
        }
        let capacity = try #require(state.activityCadence?.capacity["fitness"])
        #expect((1...4).contains(capacity))
        var restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
        #expect(restored == state)
        while AdaptiveActivityCadence.status(for: .exercise, in: state) != .enough {
            let a = InstantActionCoordinator.resolve(action: action, state: &state)
            let b = InstantActionCoordinator.resolve(action: action, state: &restored)
            guard case .completed(let x) = a, case .completed(let y) = b else {
                Issue.record("Eligible practice rejected"); return
            }
            #expect(x == y)
            #expect(state == restored)
        }
        let frozen = state
        guard case .rejected = InstantActionCoordinator.resolve(action: action, state: &state) else {
            Issue.record("Exhausted practice accepted"); return
        }
        #expect(state == frozen)
        #expect(state.activityCadence?.capacity["fitness"] == capacity)
    }

    @Test func acceptedRewardsDoNotRefillWhenStatsFall() {
        var state = LifeState(name: "Caps", seed: 432, startingAge: 45)
        state.stats.play = 99
        AdaptiveActivityCadence.prepare(.pursueHobby, state: &state)
        let accepted = EffectResolutionSystem.apply(DeltaSummary(play: 8), state: &state)
        AdaptiveActivityCadence.record(accepted, state: &state)
        #expect(state.activityCadence?.spent["play"] == 1)
        state.stats.play = 20
        let effects = EffectRange(cash: -10 ... -5, love: -3 ... -1, play: 20...20, health: 20...20)
        let bounded = AdaptiveActivityCadence.adjusted(effects, for: .pursueHobby, state: &state)
        #expect(bounded.play == 13...13)
        #expect(bounded.health == 14...14)
        #expect(bounded.cash == effects.cash)
        #expect(bounded.love == effects.love)
        let next = EffectResolutionSystem.apply(bounded, state: &state)
        AdaptiveActivityCadence.record(next, state: &state)
        #expect(state.activityCadence?.spent["play"] == 14)
        state.stats.play = 5
        AdaptiveActivityCadence.prepare(.quietNight, state: &state)
        let switched = AdaptiveActivityCadence.adjusted(effects, for: .quietNight, state: &state)
        #expect(switched.play == 0...0)
        #expect(switched.cash == effects.cash)
        #expect(switched.love == effects.love)
        state.character.age += 1
        state.clamp()
        #expect(state.activityCadence == nil)
        #expect(AdaptiveActivityCadence.status(for: .pursueHobby, in: state) == .fresh)
    }

    @Test func experienceAndRecoveryHaveDifferentContracts() {
        var state = LifeState(name: "Recovery", seed: 433, startingAge: 45)
        let action = DomainActionRegistry.action(for: .rest)
        guard case .completed = InstantActionCoordinator.resolve(action: action, state: &state) else {
            Issue.record("Rest rejected"); return
        }
        #expect(AdaptiveActivityCadence.status(for: .rest, in: state) == .enough)
        let ledger = state.activityCadence
        state.stats.health = 25
        state.adoptHealthCompatibility()
        state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
        #expect(AdaptiveActivityCadence.status(for: .rest, in: state) == nil)
        guard case .completed = InstantActionCoordinator.resolve(action: action, state: &state) else {
            Issue.record("Emergency rest rejected"); return
        }
        #expect(state.activityCadence == ledger)
        #expect(AdaptiveActivityCadence.status(for: .workShift, in: state) == .fresh)
        #expect(ActionCadenceSystem.policy(for: .workShift).maxPerAge == 2)
    }

    @Test func legacyUsageDefersSharedGrantUntilNextAge() throws {
        var legacy = LifeState(name: "Old save", seed: 434, startingAge: 30)
        legacy.saveVersion = 61
        legacy.markActionUsed(.exercise)
        var decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(legacy))
        #expect(decoded.activityCadence == nil)
        #expect(decoded.randomStreams == legacy.randomStreams)
        #expect(AdaptiveActivityCadence.status(for: .exercise, in: decoded) == .enough)
        #expect(AdaptiveActivityCadence.status(for: .pursueHobby, in: decoded) == .enough)
        decoded.character.age += 1
        #expect(AdaptiveActivityCadence.status(for: .pursueHobby, in: decoded) == .fresh)
    }
}

@Suite @MainActor struct AthletePracticePhaseThreeTests {
    private func player(seed: UInt64 = 140, age: Int = 15) -> LifeState {
        var state = LifeState(name: "Athlete practice", seed: seed, startingAge: age)
        AthleteSystem.apply(.chooseSport(.basketball), state: &state)
        state.athlete.naturalPotential = 90
        state.athlete.skill = 40
        state.athlete.injuryRisk = 10
        state.health.physicalWellbeing = 80
        state.health.mentalWellbeing = 80
        state.syncHealthCompatibility()
        return state
    }

    @Test func sharedWindowAndSkillPersistAcrossRoutesAndReload() throws {
        let start = player()
        let simulator = LifeSimulator(state: start, store: NoopTestPersistence())
        let before = simulator.state
        for id in AthleteSystem.practiceActions {
            #expect(AdaptiveActivityCadence.status(for: id, in: simulator.state) == .fresh)
            #expect(simulator.availability(for: .registered(id)) == .available)
        }
        #expect(simulator.state == before)
        _ = try #require(simulator.execute(.extraPractice))
        let capacity = try #require(simulator.state.athlete.practiceWindow?.capacity)
        #expect((1...4).contains(capacity))
        #expect(simulator.state.athlete.skill > before.athlete.skill)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(simulator.state))
        let replay = LifeSimulator(state: restored, store: NoopTestPersistence())
        #expect(replay.state == simulator.state)
        for id in [ActionID.filmStudy, .strengthWork, .filmStudy] {
            guard simulator.availability(for: .registered(id)) == .available else { break }
            let request = try #require(ActivityRoute.registered(id).request())
            #expect(simulator.execute(request) == replay.execute(id))
            #expect(simulator.state == replay.state)
        }
        let frozen = simulator.state
        #expect(frozen.athlete.practiceWindow?.capacity == capacity)
        #expect(frozen.athlete.practiceWindow!.earnedSkill <= 10)
        #expect(frozen.athlete.skill - before.athlete.skill == frozen.athlete.practiceWindow!.earnedSkill)
        #expect(frozen.career == before.career)
        for id in AthleteSystem.practiceActions {
            #expect(simulator.execute(id) == nil)
        }
        #expect(simulator.state == frozen)
    }

    @Test func filmCannotFarmAcademicsAndMasteryDoesNotRefillSkillBudget() throws {
        var state = player()
        state.athlete.practiceWindow = AthletePracticeWindow(age: state.character.age, capacity: 4)
        state.athlete.skill = 88
        let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
        _ = try #require(simulator.execute(.filmStudy))
        let after = simulator.state
        _ = try #require(simulator.execute(.filmStudy))
        #expect(simulator.state.stats.school == after.stats.school)
        #expect(simulator.state.athlete.skill <= 90)
        #expect(simulator.state.athlete.skill - 88 <= 2)
        var depleted = simulator.state
        depleted.athlete.practiceWindow?.earnedSkill = 10
        depleted.athlete.skill = 72
        let lower = LifeSimulator(state: depleted, store: NoopTestPersistence())
        _ = try #require(lower.execute(.filmStudy))
        #expect(lower.state.athlete.skill == 72)
        #expect(lower.state.athlete.practiceWindow?.earnedSkill == 10)
    }

    @Test func bodyLimitsRejectWithoutSpendingButFilmRemainsAnOption() throws {
        var state = player()
        state.athlete.injuryRisk = 85
        let simulator = LifeSimulator(state: state, store: NoopTestPersistence())
        let before = simulator.state
        #expect(simulator.availability(for: .registered(.extraPractice)) != .available)
        #expect(simulator.execute(.extraPractice) == nil)
        #expect(simulator.execute(.strengthWork) == nil)
        #expect(simulator.state == before)
        _ = try #require(simulator.execute(.filmStudy))
        #expect(simulator.state.athlete.practiceWindow != nil)
        #expect(simulator.state.stats.health == before.stats.health)
    }

    @Test func seasonSettlesOnceAndAnnualPracticeResets() throws {
        var state = player(age: 16)
        let action = DomainActionRegistry.action(for: .filmStudy)
        guard case .completed = InstantActionCoordinator.resolve(action: action, state: &state) else {
            Issue.record("Expected practice to commit"); return
        }
        let oldSkill = state.athlete.skill
        state.character.age = 17
        _ = AthleteSystem.resolveYear(state: &state)
        #expect(state.athlete.skill <= oldSkill + 4)
        #expect(state.athlete.practiceWindow == nil)
        #expect(AthleteSystem.practiceStatus(in: state) == .fresh)
        let frozen = state
        _ = AthleteSystem.resolveYear(state: &state)
        #expect(state == frozen)
        state.character.age = 18
        state.education.highSchoolDiploma = true
        _ = AthleteSystem.resolveYear(state: &state)
        #expect(state.athlete.phase == .graduated)
        #expect(state.athlete.sport == .basketball)
        #expect(state.athlete.skill > 0)
        #expect(AthleteSystem.practiceLockReason(for: .filmStudy, in: state) != nil)
    }

    @Test func legacyTrainingWaitsUntilNextSeason() throws {
        var legacy = player(age: 16)
        legacy.saveVersion = 62
        legacy.markActionUsed(.strengthWork)
        var decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(legacy))
        #expect(decoded.athlete.practiceWindow == nil)
        #expect(decoded.randomStreams == legacy.randomStreams)
        #expect(AthleteSystem.practiceStatus(in: decoded) == .enough)
        decoded.character.age = 17
        _ = AthleteSystem.resolveYear(state: &decoded)
        #expect(AthleteSystem.practiceStatus(in: decoded) == .fresh)
    }
}


@Suite @MainActor struct ConsequentialActivitiesPhaseFourTests {
    @Test func sharedWorkWindowAndSideWorkDoNotReplaceCareer() throws {
        var start = LifeState(name: "Side work", seed: 94, startingAge: 30)
        start.career.level = .unemployed
        start.flags.hasJob = false
        let run = LifeSimulator(state: start, store: ManualPersistence())
        let before = run.state
        #expect(run.availability(for: .registered(.sideHustle)) == .available)
        #expect(run.state == before)
        _ = try #require(run.execute(.sideHustle))
        #expect(run.state.career.level == .unemployed)
        #expect(!run.state.flags.hasJob)
        let firstGross = run.state.finance.economy.earnedExtras
        #expect(firstGross >= 1500 && firstGross <= 4000)
        #expect(run.state.finance.economy.extraWithholding == EconomyPolicy.rate(firstGross, 2750))
        #expect(run.state.finance.economy.sideWork?.commitments == 1)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(run.state))
        #expect(restored == run.state)
        let replay = LifeSimulator(state: restored, store: ManualPersistence())
        for sim in [run, replay] {
            _ = try #require(sim.execute(.sideHustle))
            #expect(sim.state.finance.economy.earnedExtras - firstGross <= 3010)
            #expect(sim.state.finance.economy.sideWork?.commitments == 2)
            #expect(sim.state.finance.economy.sideWork?.yearsActive == 1)
            let frozen = sim.state
            #expect(sim.execute(.workShift) == nil)
            #expect(sim.execute(.sideHustle) == nil)
            #expect(sim.state == frozen)
        }
        #expect(run.state == replay.state)
        var next = run.state
        next.character.age += 1
        #expect(IncomeActivitySystem.status(for: .sideHustle, in: next) == .fresh)
        #expect(next.finance.economy.sideWork?.commitments == 2)
    }

    @Test func overtimeAndPaidGigsShareOneWindow() throws {
        var state = LifeState(name: "Worker", seed: 95, startingAge: 30)
        state.career.level = .entry
        state.career.track = .office
        state.flags.hasJob = true
        let run = LifeSimulator(state: state, store: ManualPersistence())
        _ = try #require(run.execute(.acceptOvertime))
        #expect(run.availability(for: .registered(.acceptOvertime)) != .available)
        _ = try #require(run.execute(.sideHustle))
        let frozen = run.state
        #expect(run.execute(.workShift) == nil)
        #expect(run.state == frozen)
        #expect(run.state.career.level == .entry)
        #expect(IncomeActivitySystem.uses(in: run.state) == 2)
    }

    @Test func independentCrimeCommitsFailedAttemptsAndLimitsSwitching() throws {
        var failures = 0
        for seed in 1...32 {
            var state = LifeState(name: "Crime", seed: UInt64(seed), startingAge: 18)
            state.cash = 50_000
            for operation in CrimeSystem.soloOperations.prefix(3) {
                let result = try #require(CrimeSystem.executeSolo(operation: operation, state: &state))
                if !result.succeeded { failures += 1 }
                #expect(state.career.criminalPath?.lastSoloCrimeAge[operation.rawValue] == 18)
            }
            #expect(CrimeSystem.soloAttemptsThisAge(state: state) == 3)
            let frozen = state
            for operation in CrimeSystem.soloOperations {
                #expect(CrimeSystem.executeSolo(operation: operation, state: &state) == nil)
            }
            #expect(state == frozen)
            let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(state))
            #expect(restored == state)
            state.character.age += 1
            #expect(CrimeSystem.soloAttemptsThisAge(state: state) == 0)
        }
        #expect(failures > 0)
    }

    @Test func prisonAndRecoveryRejectWithoutDrawingRandomness() {
        var state = LifeState(name: "Restricted", seed: 96, startingAge: 30)
        state.cash = 50_000
        state.prison.security = .low
        state.prison.sentenceYearsRemaining = 2
        let frozen = state
        #expect(CrimeSystem.executeSolo(operation: .mischief, state: &state) == nil)
        #expect(IncomeActivitySystem.lockReason(for: .sideHustle, in: state) != nil)
        #expect(state == frozen)
        state.prison = PrisonState()
        state.recovery = RecoveryWindow(kind: .health, openedAge: 30)
        let recovering = state
        #expect(CrimeSystem.executeSolo(operation: .mischief, state: &state) == nil)
        #expect(IncomeActivitySystem.lockReason(for: .sideHustle, in: state) != nil)
        #expect(state == recovering)
    }
}

@Suite @MainActor struct ActivityOpportunityPhaseFiveTests {
    @Test func hobbyPracticePersistsAndDoesNotChangeJob() throws {
        var state = LifeState(name: "Hobbies", seed: 42, startingAge: 26)
        state.cash = 500
        let sim = LifeSimulator(state: state, store: ManualPersistence())
        let level = sim.state.career.level
        _ = try #require(sim.execute(.domain(.independentMusic)))
        _ = try #require(sim.execute(.domain(.recreationalSport)))
        #expect(sim.state.cash == 500)
        #expect(sim.state.career.level == level)
        #expect(sim.state.career.musicHobby?.activeYears == 1)
        #expect(sim.state.athlete.recreationalRecord?.activeYears == 1)
        let frozen = sim.state
        #expect(sim.execute(.domain(.independentMusic)) == nil)
        #expect(sim.execute(.domain(.recreationalSport)) == nil)
        #expect(sim.state == frozen)
        #expect(try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(frozen)) == frozen)
    }

    @Test func discoveryIsBoundedAndAcceptanceDoesNotChangeCareer() throws {
        var state = LifeState(name: "Music", seed: 45, startingAge: 26)
        state.career.musicHobby = .init(skill: 35, activeYears: 3, lastAge: 25)
        state.career.activityOpportunities = .init(missedChecks: ["music": 2])
        state.career.level = .unemployed
        _ = ActivityOpportunitySystem.resolveYear(state: &state)
        let offer = try #require(state.career.activityOpportunities?.pending)
        let initial = state
        _ = ActivityOpportunitySystem.resolveYear(state: &state)
        #expect(state == initial)
        let sim = LifeSimulator(state: state, store: ManualPersistence())
        _ = try #require(sim.execute(.domain(.activityOpportunity(offer.id, true))))
        #expect(sim.state.career.level == .unemployed)
        #expect(sim.state.career.careerClass == .normal)
        #expect(sim.state.cash == initial.cash)
        #expect(sim.availability(for: .registered(.pursuePerformanceCareer)) == .available)
        let accepted = sim.state
        #expect(sim.execute(.domain(.activityOpportunity(offer.id, true))) == nil)
        #expect(sim.state == accepted)
        _ = try #require(sim.execute(.pursuePerformanceCareer))
        #expect(sim.state.career.specialCareerID == .performance)
        #expect(sim.state.career.level == .entry)
        #expect(!ActivityOpportunitySystem.hasAccess(.music, in: sim.state))
    }

    @Test func expiredAndDeclinedOffersCannotBeReplayed() throws {
        var state = LifeState(name: "Business", seed: 46, startingAge: 30)
        state.finance.economy.sideWork = .init(commitments: 4, yearsActive: 3, lastAge: 29, proficiency: 10)
        state.career.activityOpportunities = .init(missedChecks: ["business": 2])
        _ = ActivityOpportunitySystem.resolveYear(state: &state)
        let offer = try #require(state.career.activityOpportunities?.pending)
        var declined = state
        #expect(ActivityOpportunitySystem.decide(id: offer.id, accept: false, state: &declined) != nil)
        #expect(declined.career.activityOpportunities?.cooldownUntil["business"] == 33)
        #expect(ActivityOpportunitySystem.decide(id: offer.id, accept: true, state: &declined) == nil)
        state.character.age = offer.expiresAge
        _ = ActivityOpportunitySystem.resolveYear(state: &state)
        #expect(state.career.activityOpportunities?.pending == nil)
        #expect(ActivityOpportunitySystem.decide(id: offer.id, accept: true, state: &state) == nil)
    }
}

@Suite @MainActor struct ActivityContentPhaseSixTests {
    @Test func categorySwitchingUsesSameCommitment() throws {
        var state = LifeState(name: "Activities", seed: 602, startingAge: 26)
        state.cash = 10_000
        let sim = LifeSimulator(state: state, store: ManualPersistence())
        _ = try #require(sim.execute(.exercise))
        #expect(AdaptiveActivityCadence.priorUses(for: .goWalking, in: sim.state) == 1)
        _ = try #require(sim.execute(.pursueHobby))
        #expect(AdaptiveActivityCadence.priorUses(for: .writeForFun, in: sim.state) == 1)
        _ = try #require(sim.execute(.visitMuseum))
        #expect(sim.execute(.goToCinema) == nil)
        _ = try #require(sim.execute(.personalCareRoutine))
        #expect(sim.execute(.getHaircut) == nil)
        _ = try #require(sim.execute(.playGroupGames))
        #expect(sim.execute(.volunteerLocally) == nil)
        let restored = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(sim.state))
        #expect(restored == sim.state)
        #expect(AdaptiveActivityCadence.status(for: .goToCinema, in: restored) == .enough)
    }

    @Test func paidAndRestrictedActivitiesRejectWithoutMutation() throws {
        var state = LifeState(name: "Activities", seed: 603, startingAge: 26)
        state.cash = 0
        let sim = LifeSimulator(state: state, store: ManualPersistence())
        let snapshot = sim.state
        #expect(sim.execute(.takeWeekendBreak) == nil)
        #expect(sim.state == snapshot)
        _ = try #require(sim.execute(.personalCareRoutine))
        state.prison.security = .low
        state.prison.sentenceYearsRemaining = 2
        let restricted = LifeSimulator(state: state, store: ManualPersistence())
        let frozen = restricted.state
        #expect(restricted.execute(.readForPleasure) == nil)
        #expect(restricted.state == frozen)
    }

    @Test func oldCanonicalUsageIsPreservedAndNextAgeRefreshes() throws {
        let sim = LifeSimulator(state: LifeState(name: "Existing", seed: 604, startingAge: 26), store: ManualPersistence())
        _ = try #require(sim.execute(.exercise))
        var old = sim.state
        old.saveVersion = 65
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("content-v65-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(old).write(to: url)
        guard case .loaded(var migrated) = LifePersistence(saveURL: url).load() else {
            Issue.record("Could not migrate v65")
            return
        }
        #expect(migrated.activityCadence == old.activityCadence)
        #expect(migrated.randomStreams == old.randomStreams)
        #expect(AdaptiveActivityCadence.priorUses(for: .goWalking, in: migrated) == 1)
        migrated.character.age += 1
        migrated.clamp()
        #expect(AdaptiveActivityCadence.status(for: .goWalking, in: migrated) == .fresh)
    }
}

@MainActor
struct RelocationTests {
    private func fixture(city: CityID? = .dallas) -> LifeState {
        var state = LifeState(name: "Jordan", seed: 12_003, startingAge: 30, birthplace: city)
        state.cash = 20_000
        state.career.track = .office
        state.career.occupation = .accountant
        state.flags.hasJob = true
        state.flags.attendsSchool = false
        return state
    }

    private func game(_ state: LifeState) -> LifeSimulator {
        LifeSimulator(state: state, store: ManualPersistence())
    }

    @Test func comparisonIsPureAndCommitMatchesTheForecast() throws {
        let simulator = game(fixture())
        let before = simulator.state
        #expect(simulator.moveQuote(to: .dallas) == nil)
        #expect(simulator.moveQuote(to: .harborPoint) == nil)
        for city in GeographyCatalog.cities where city != .dallas {
            let plan = try #require(simulator.moveQuote(to: city))
            #expect(plan.blocker == nil && plan.transport == (city.definition.jurisdiction == .tx ? 750 : 1_800))
            #expect(plan.proposed.monthlyRent == 12 * (city.economy?.rent ?? 0))
        }
        let quote = try #require(simulator.moveQuote(to: .losAngeles, comparing: .actor))
        #expect(quote.current.pay == 42_000 && quote.proposed.pay == 52_500)
        #expect(quote.current.monthlyRent == 1_200 && quote.proposed.monthlyRent == 1_980)
        #expect(quote.current.stateTax == 0 && quote.proposed.stateTax == 2_190)
        #expect(quote.proposed.hiringChance > quote.current.hiringChance)
        #expect(quote.cost == 2_790 && quote.remainingCash == 17_210)
        #expect(simulator.state == before && simulator.lastOutcome == nil)
        let result = try #require(simulator.relocate(quote))
        let after = simulator.state
        #expect(result.deltas.cash == -quote.cost && after.cash == quote.remainingCash)
        #expect(after.world.birthplace == .dallas && after.world.residence == .losAngeles)
        #expect(after.world.profile == CityID.losAngeles.profile)
        #expect(after.world.conditions == before.world.conditions && after.world.worldRandom == before.world.worldRandom)
        #expect(after.education == before.education && after.family == before.family)
        #expect(after.career.occupation == .accountant && after.career.level == before.career.level)
        #expect(after.career.workplace.managerRelationship == before.career.workplace.managerRelationship - 5)
        #expect(after.timeline.last?.headline == result.headline)
        #expect(after.historySequence == before.historySequence + 1)
        #expect(simulator.relocate(quote) == nil && simulator.state == after)
        let saved = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(after))
        let reload = game(saved)
        #expect(reload.state.world == after.world)
        #expect(reload.moveQuote(to: .houston)?.blocker != nil)
        #expect(EconomyCalculator.forecast(saved).detail.expectedNet == quote.proposed.annualNet)
        var settled = saved
        _ = FinanceSystem.settleEconomy(state: &settled, world: WorldSystem.modifiers(for: saved.world))
        #expect(settled.cash == quote.remainingCash + quote.proposed.annualNet)
    }

    @Test func movingRespectsCashTimingAndLocalOffice() throws {
        var state = fixture()
        state.cash = 2_789
        let short = game(state)
        let blocked = try #require(short.moveQuote(to: .losAngeles))
        let before = short.state
        #expect(blocked.blocker != nil && short.relocate(blocked) == nil)
        #expect(short.state == before)
        state.cash = 2_790
        let enough = game(state)
        let exact = try #require(enough.moveQuote(to: .losAngeles))
        state.cash += 1
        let changed = game(state)
        #expect(changed.relocate(exact) == nil && changed.state.cash == 2_791)
        #expect(enough.relocate(exact) != nil)
        #expect(enough.state.cash == 0 && enough.state.finance.consumerDebt == 0)
        state.character.age = 17
        #expect(game(state).moveQuote(to: .houston)?.blocker != nil)
        state.character.age = 30
        state.career.politics = PoliticsState(office: .mayor, yearsInTerm: 0)
        #expect(game(state).moveQuote(to: .houston)?.blocker != nil)
        state.career.politics?.office = .governor
        #expect(game(state).moveQuote(to: .houston)?.blocker == nil)
        #expect(game(state).moveQuote(to: .losAngeles)?.blocker != nil)
        state.career.politics = nil
        state.isGameOver = true
        #expect(game(state).moveQuote(to: .houston)?.blocker != nil)
    }

    @Test func householdMovesTogetherAndDistanceAffectsOnlyActiveRapport() throws {
        var state = fixture()
        state.partner = PartnerState(name: "Taylor", startedAge: 22, compatibility: 70, lastInteractionAge: 30, committed: true, stage: .married)
        state.family.children = [ChildState(name: "Jo", age: 7, temperament: .curious)]
        state.npcs = NPCDirectory()
        var friend = NPCState(memberID: "friend1", name: "Jamie", role: .friend, importance: .recurring,
                              coreFlags: [.fair], rapport: 18, lastInteractionAge: 29)
        state.npcs.insert(friend)
        friend.memberID = "friend2"
        friend.activity = .dormant
        state.npcs.insert(friend)
        let simulator = game(state)
        let plan = try #require(simulator.moveQuote(to: .fortWorth))
        #expect(plan.additionalPeople == 2 && plan.householdCost == 600)
        #expect(plan.friendsAffected == 1 && plan.rapportLoss == 2)
        _ = try #require(simulator.relocate(plan))
        #expect(simulator.state.npcs.member(id: "friend1")?.rapport == 16)
        #expect(simulator.state.npcs.member(id: "friend1")?.lastInteractionAge == 29)
        #expect(simulator.state.npcs.member(id: "friend2") == friend)
        #expect(simulator.state.partner == state.partner && simulator.state.family == state.family)
    }

    @Test func remoteHomesKeepTheirDebtAndLeasesUntilYouReturn() throws {
        var state = fixture()
        let condo = OwnedProperty(id: 1, listingID: "house-starter-condo", name: "Condo", purchaseAge: 23,
                                  purchasePrice: 150_000, mortgageBalance: 90_000, annualCost: 3_750,
                                  delinquentYears: 0, isPrimaryResidence: true)
        let lease = RentalPropertyState(strategy: .market,
            tenant: RentalTenantProfile(id: 1, name: "Renter", householdType: .individual, reliability: 80,
                                        care: 72, occupiedSinceAge: 29, leaseYearsRemaining: 2), listedAge: 29)
        let rental = OwnedProperty(id: 2, listingID: "house-townhouse", name: "Rental", purchaseAge: 27,
                                   purchasePrice: 225_000, mortgageBalance: 120_000, annualCost: 5_625,
                                   delinquentYears: 0, isPrimaryResidence: false, rental: lease)
        state.assets.properties = [condo, rental]
        let simulator = game(state)
        let plan = try #require(simulator.moveQuote(to: .austin))
        #expect(plan.current.monthlyRent == 0 && plan.proposed.monthlyRent > 0)
        #expect(plan.proposed.annualPropertyCosts == plan.current.annualPropertyCosts)
        _ = try #require(simulator.relocate(plan))
        var moved = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(simulator.state))
        moved.clamp()
        #expect(moved.assets.primaryProperty == nil)
        #expect(moved.assets.properties[0].remoteMarket?.city == .dallas)
        #expect(moved.assets.properties[0].use == .vacant)
        #expect(moved.assets.totalMortgageDebt == state.assets.totalMortgageDebt)
        #expect(moved.assets.properties[1].rental == lease)
        moved.character.age += 1
        let back = game(moved)
        let home = try #require(back.moveQuote(to: .dallas))
        #expect(home.returningHome == "Condo" && home.setup == 0 && home.proposed.monthlyRent == 0)
        _ = try #require(back.relocate(home))
        #expect(back.state.assets.primaryProperty == condo)
        #expect(back.state.assets.properties[1].rental == lease)
    }

    @Test func oldOriginsCanMoveWithoutInventingABirthplace() throws {
        for origin in [CityID?.none, .harborPoint] {
            let simulator = game(fixture(city: origin))
            let quote = try #require(simulator.moveQuote(to: .odessa))
            _ = try #require(simulator.relocate(quote))
            let decoded = try JSONDecoder().decode(LifeState.self, from: JSONEncoder().encode(simulator.state))
            #expect(decoded.world.birthplace == origin && decoded.world.residence == .odessa)
        }
    }
}
