import SwiftUI
import UIKit

/// Privacy: One Life makes no network calls, uses no analytics or tracking identifiers,
/// and keeps life data only in this app's local container.
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var simulator: LifeSimulator?
    @State private var invalidationMessage: String?

    init() {
        let store = LifePersistence()
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") { store.clear() }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestLifeFeed") {
            var state = LifeState(name: "Avery", seed: 77_004, startingAge: 33)
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            for id in 1...45 {
                state.appendHistory(HistoryEntry(id: UInt64(id), age: 33,
                    headline: id == 1 ? "The Rota Changes Without Warning" : "Exercise",
                    detail: id == 1 ? "You found a compromise." : "You kept moving.",
                    deltas: DeltaSummary(),
                    actionKey: id == 1 ? nil : ActionID.exercise.rawValue,
                    eventID: id == 1 ? "domain-career-schedule" : nil,
                    choiceTitle: id == 1 ? "Negotiate the rota" : nil))
            }
            state.historySequence = 45
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestDomainEvent") {
            var state = LifeState(name: "Avery", seed: 77_003, startingAge: 35)
            state.flags.attendsSchool = false
            state.career.track = .office
            state.career.level = .entry
            state.flags.hasJob = true
            if let event = BundledLifeContentRegistry.domainPack.events.first(where: { $0.id == "domain-career-schedule" }) {
                state.pendingEvent = PresentedEvent(event.lifeEvent(for: state), kind: .yearly)
            }
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestStoryArc") {
            var state = LifeState(name: "Avery", seed: 49_200, startingAge: 35)
            state.flags.attendsSchool = false
            state.career.track = .office
            state.career.level = .established
            state.career.performance = 70
            state.family.caregivingLoad = 45
            if let event = CrossDomainStoryletRegistry.all.first(where: { $0.id == "arc-promotion-care" }) {
                state.pendingEvent = PresentedEvent(event, kind: .yearly)
            }
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestAgeTurn") {
            var state = LifeState(name: "Avery", seed: 90_033, startingAge: 30)
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            state.flags.hasJob = true
            state.career.track = .office
            state.career.level = .entry
            state.cash = 20_000
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestP4Prison")
            || ProcessInfo.processInfo.arguments.contains("-uiTestP4Recovery") {
            var state = LifeState(name: "Avery", seed: 90_034, startingAge: 30)
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            if ProcessInfo.processInfo.arguments.contains("-uiTestP4Prison") {
                state.prison.security = .low
                state.prison.sentenceYearsRemaining = 3
            } else {
                state.health.physicalWellbeing = 0
                state.health.mentalWellbeing = 0
                state.syncHealthCompatibility()
                state.recovery = RecoveryWindow(kind: .health, openedAge: state.character.age)
            }
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestEconomy") {
            var state = LifeState(name: "Avery", seed: 90_033, birthplace:
                ProcessInfo.processInfo.arguments.contains("-uiTestRegionalEconomy") ? .losAngeles : nil)
            state.character.age = 30
            state.lifeStage = LifeStage.stage(for: 30)
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            state.career.track = .office
            state.career.level = .entry
            state.cash = 5_000
            if ProcessInfo.processInfo.arguments.contains("-uiTestJobSearch") {
                state.career.level = .unemployed
                state.career.track = .freelance
                state.flags.hasJob = false
            }
            if ProcessInfo.processInfo.arguments.contains("-uiTestReadyForPromotion") {
                state.career.skill = 90
                state.career.performance = 90
                state.career.credentialProgress = 90
            }
            if ProcessInfo.processInfo.arguments.contains("-uiTestWorkout") {
                state.finance.consumerDebt = 80_000
                state.finance.economy.shortfallYears = 2
            }
            if ProcessInfo.processInfo.arguments.contains("-uiTestConversion") {
                state.saveVersion = 32
                state.cash = 50
                state = (try? EconomyMigration.convert(state)) ?? state
            }
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestVisualPeople") {
            var state = LifeState(name: "Avery", seed: 77_005, startingAge: 35)
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            state.partner = PartnerState(name: "Morgan", startedAge: 24, compatibility: 70, bond: 85, resentment: 76)
            state.flags.hasPartner = true
            var friend = NPCState(name: "Jamie", role: .friend, importance: .recurring,
                coreFlags: [.sociable], lastInteractionAge: 34)
            friend.bond = 74
            friend.rapport = -15
            state.npcs[.friend] = friend
            state.family.contacts = [FamilyContact(name: "Taylor", role: .sibling, bond: 62, lastResolvedAge: 35, stance: .warm)]
            state.family.children = [ChildState(name: "Robin", age: 7, temperament: .curious, bond: 68)]
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestPartnerConfrontation") {
            var state = LifeState(name: "Avery", seed: 777)
            state.flags.hasPartner = true
            state.partner = PartnerState(
                name: "Morgan",
                startedAge: 18,
                compatibility: 60,
                bond: 43,
                resentment: 44,
                flags: [.demanding, .cautious]
            )
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestQuietRecap") {
            var state = LifeState(name: "Avery", seed: 7_190)
            state.character.age = 33
            state.lifeStage = .build
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            state.lastYearSummary = YearSummarySystem.compose(
                age: 33,
                headline: "Another Year",
                bullets: [],
                deltas: DeltaSummary(),
                stanceTitle: "Drift",
                shapeTitle: "Balanced",
                focusNote: nil,
                silenceNote: "Life moved without asking for a verdict.",
                wasQuiet: true
            )
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestYearlyDecisionFlow") {
            var state = LifeState(name: "Avery", seed: 7_191)
            state.character.age = 33
            state.lifeStage = .build
            state.flags.attendsSchool = false
            let event = LifeEvent(
                id: "ui-yearly-decision",
                headline: "Work Followed You Home Again",
                detail: "The promotion paid more and took more than it promised.",
                weight: { _ in 0 },
                choices: [
                    EventChoice(
                        id: .accept,
                        title: "Keep carrying it",
                        detail: "Let the pressure remain unnamed.",
                        effects: EffectRange(cash: 10...10, health: -4 ... -4),
                        partnerEffect: PartnerEffect(),
                        narrative: "You kept carrying the work home."
                    )
                ]
            )
            let yearDeltas = DeltaSummary(cash: 20, health: -2)
            state.lastYearSummary = YearSummarySystem.compose(
                age: 33,
                headline: event.headline,
                bullets: [event.headline],
                deltas: yearDeltas,
                stanceTitle: "Push Career",
                shapeTitle: "Driven",
                focusNote: nil,
                silenceNote: nil,
                wasQuiet: false
            )
            state.pendingEvent = PresentedEvent(event, yearDeltas: yearDeltas, kind: .yearly)
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestTwoYearlyChoices") {
            var state = LifeState(name: "Avery", seed: 7_192)
            state.character.age = 33
            state.lifeStage = .build
            state.flags.attendsSchool = false
            state.lastYearSummary = YearSummary(
                bullets: ["A demanding year"], stanceTitle: nil, shapeTitle: nil,
                focusNote: nil, silenceNote: nil, wasQuiet: false, age: 33,
                headline: "A Demanding Year"
            )
            let choice = EventChoice(
                id: .accept, title: "Keep going", detail: "Make the choice.",
                effects: EffectRange(), partnerEffect: PartnerEffect(), narrative: "You kept going."
            )
            state.pendingEvent = PresentedEvent(
                id: "ui-first-yearly", headline: "Work Asked For Another Sacrifice",
                detail: "The pressure needed an answer.", choices: [choice],
                yearDeltas: DeltaSummary(), isPartnerEvent: false, kind: .yearly
            )
            state.queuedYearEvents = [PresentedEvent(
                id: "ui-second-yearly", headline: "A Friend Offered Another Way",
                detail: "The invitation arrived at the right time.", choices: [choice],
                yearDeltas: DeltaSummary(), isPartnerEvent: false, kind: .yearly
            )]
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestForceEnding") {
            var state = LifeState(name: "Avery", seed: 1)
            state.character.age = LifeLimits.maximumAge - 1
            state.lifeStage = .legacy
            state.stats.health = 18
            state.mortalityPressure = .critical
            state.job.tier = .retired
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestCollegeOffers") {
            var state = LifeState(name: "Avery", seed: 7_180, startingAge: 14)
            state.character.age = 18
            state.lifeStage = .launch
            state.education.academicStanding = 82
            state.education.futureReadiness = 78
            state.education.teacherSupport = 65
            state.education.legacyFlags = [.recommendationEarned]
            let outcome = EducationSystem.resolveYear(state: &state)
            state.pendingEvent = PresentedEvent(EducationSystem.offerEvent(
                id: "ui-college-offers",
                headline: outcome.milestoneHeadline ?? "High School Is Behind You",
                detail: outcome.milestoneDetail ?? "Your record created real options.",
                offers: outcome.graduationOffers
            ))
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestCollegeTransfer") {
            var state = LifeState(name: "Avery", seed: 7_182, startingAge: 14)
            state.character.age = 20
            state.lifeStage = .launch
            state.education.phase = .leftSchool
            state.education.highSchoolDiploma = true
            state.education.credential = true
            state.education.credentialKind = .associateDegree
            state.education.credentialField = .business
            state.education.college = CollegeState(status: .completed, institution: .communityCollege, field: .business, credits: 8, academicStanding: 65, campusBelonging: 55, yearsEnrolled: 2, lastTuitionAge: 20)
            state.flags.attendsSchool = false
            state.pendingEvent = PresentedEvent(EducationSystem.followUpEvent(.communityCompletion, state: state))
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestCollege") {
            var state = LifeState(name: "Avery", seed: 7_183, startingAge: 14)
            state.character.age = 20
            state.lifeStage = .launch
            state.education.phase = .postsecondary
            state.education.highSchoolDiploma = true
            state.education.postSchoolPath = .college
            state.education.college = CollegeState(status: .enrolled, institution: .publicUniversity, field: .appliedTechnical, credits: 5, academicStanding: 62, campusBelonging: 54, yearsEnrolled: 1, lastTuitionAge: 20)
            state.education.launchInfluenceYearsRemaining = 5
            state.flags.attendsSchool = true
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestEducationRecovery") {
            var state = LifeState(name: "Avery", seed: 7_184)
            state.character.age = 30
            state.lifeStage = .build
            state.flags.attendsSchool = false
            state.education.phase = .leftSchool
            state.education.highSchoolDiploma = false
            state.education.credential = false
            state.education.credentialKind = .none
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestSchoolLegacy") {
            var state = LifeState(name: "Avery", seed: 7_181, startingAge: 14)
            state.character.age = 24
            state.lifeStage = .launch
            state.flags.attendsSchool = false
            state.education.phase = .leftSchool
            state.education.highSchoolDiploma = true
            state.education.postSchoolPath = .training
            state.education.commitmentYears = [.activity: 3]
            state.education.legacyFlags = [.activityIdentity, .mentorBacked]
            state.education.launchInfluenceYearsRemaining = 1
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestAthletePractice") {
            var state = LifeState(name: "Avery", seed: 140, startingAge: 15)
            AthleteSystem.apply(.chooseSport(.basketball), state: &state)
            state.athlete.naturalPotential = 85
            state.athlete.skill = 40
            state.athlete.currentForm = 40
            state.health.physicalWellbeing = 80
            state.health.mentalWellbeing = 80
            state.syncHealthCompatibility()
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestHighSchoolIdentity") {
            var state = LifeGenerationSystem.customPreview(
                name: "Avery", seed: 7_185, origin: .social, context: .ordinary,
                definingTrait: .outgoing, talent: .publicLeadership
            ).state
            state.character.age = 16
            state.education.commitment = .activity
            state.education.activity = .service
            state.education.activityStage = .committed
            state.education.schoolReputation = 67
            state.npcs[.friend]?.rapport = 14
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestActivityOpportunity") {
            var state = LifeState(name: "Avery", seed: 45, startingAge: 26)
            state.cash = 500
            state.career.musicHobby = .init(skill: 35, activeYears: 3, lastAge: 25)
            state.career.activityOpportunities = .init(pending: .init(kind: .music, offeredAge: 26, expiresAge: 28))
            state.flags.seenInstantHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestActivityLegalCase") {
            var state = LifeState(name: "Avery", seed: 42, startingAge: 26)
            state.cash = 10_000
            state.legal.cases = [LegalCaseState(id: "test-case", operation: .mischief, severity: .petty, origin: .solo)]
            state.flags.seenInstantHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestSchoolEnrollment") {
            var state = LifeState(name: "Avery", seed: 140, startingAge: 15)
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestPostSchool") {
            var state = LifeState(name: "Avery", seed: 2)
            state.character.age = 26
            state.lifeStage = .build
            state.flags.attendsSchool = false
            state.education.credential = true
            state.education.progress = 12
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestWorldNews") {
            var state = LifeState(name: "Avery", seed: 9_001, startingAge: 19)
            state.world.profileDisclosed = true
            state.world.conditions.price = .inflationShock
            state.world.conditions.priceYearsRemaining = 1
            let world = WorldSystem.resolveYear(world: &state.world, age: 19)
            state.lastYearSummary = YearSummary(
                bullets: ["Age 19", "Stage Launch"],
                stanceTitle: nil,
                shapeTitle: nil,
                focusNote: nil,
                silenceNote: nil,
                wasQuiet: false,
                worldNews: world.news,
                age: 19,
                headline: world.news?.headline ?? "The World Shifted"
            )
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestPublicHealth") {
            var state = LifeState(name: "Avery", seed: 9_002, startingAge: 19)
            state.cash = 50_000
            state.world.profileDisclosed = true
            state.world.publicHealth.profileDisclosed = true
            state.world.publicHealth.healthcareCapacity = .constrained
            state.world.publicHealth.diseaseBurden = .high
            state.world.publicHealth.condition = .outbreak
            state.lastYearSummary = YearSummary(
                bullets: ["Age 19", "Stage Launch"],
                stanceTitle: nil,
                shapeTitle: nil,
                focusNote: nil,
                silenceNote: nil,
                wasQuiet: false,
                worldNews: WorldNews(
                    id: "world-health-outbreak",
                    headline: "A Public-Health Outbreak Escalates",
                    detail: "Widespread illness stretches care capacity.",
                    severity: .danger,
                    impactLines: ["Health −2/year", "Care costs rise sharply"]
                ),
                age: 19,
                headline: "A Public-Health Outbreak Escalates"
            )
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestContinuity") {
            var state = LifeState(name: "Avery", seed: 9_004)
            state.character.age = 32
            state.lifeStage = .build
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            LifeThreadSystem.open([
                DomainConsequence(
                    source: .career, target: .finance, kind: .layoff, magnitude: .major,
                    openedAge: 32, yearsRemaining: 3,
                    headline: "The layoff still shapes your choices",
                    detail: "Lost income is narrowing the household."
                )
            ], state: &state)
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestLateLifeDensity") {
            var state = LifeState(name: "Avery", seed: 9_005)
            state.character.age = 72
            state.lifeStage = .legacy
            state.cash = 5_400
            state.stats.health = 38
            state.stats.play = 42
            state.health.physicalWellbeing = 34
            state.health.mentalWellbeing = 49
            state.health.bodyLoad = 28
            state.health.careAccess = .basic
            state.finance.retirementBalance = 48_000
            state.finance.medicalDebt = 3_200
            state.finance.financialStress = 77
            state.family.caregivingLoad = 64
            state.mortalityPressure = .vulnerable
            state.job.tier = .retired
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            LifeThreadSystem.open([
                DomainConsequence(
                    source: .health, target: .family, kind: .illness, magnitude: .major,
                    openedAge: 71, yearsRemaining: 3,
                    headline: "Care needs reshaped the household",
                    detail: "Declining health is asking more of the people closest to you."
                ),
                DomainConsequence(
                    source: .finance, target: .health, kind: .debt, magnitude: .major,
                    openedAge: 70, yearsRemaining: 2,
                    headline: "Medical debt narrowed your options",
                    detail: "Care costs are competing with a limited retirement cushion."
                )
            ], state: &state)
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestAssets") {
            var state = LifeState(name: "Avery", seed: 9_003)
            let expandedAssetFixture = ProcessInfo.processInfo.arguments.contains("-uiTestAssetGuns")
                || ProcessInfo.processInfo.arguments.contains("-uiTestVehicles")
            state.character.age = expandedAssetFixture ? 25 : 20
            state.lifeStage = LifeStage.stage(for: state.character.age)
            state.cash = ProcessInfo.processInfo.arguments.contains("-uiTestVehicles") ? 20_000_000 : 500_000
            state.career.level = .senior
            state.career.track = .office
            state.assets.lastRentalIncome = 0
            state.flags.attendsSchool = false
            state.flags.seenInstantHint = true
            state.flags.seenAgeUpHint = true
            if ProcessInfo.processInfo.arguments.contains("-uiTestAssetAttention") {
                state.assets.movableAssets = [
                    OwnedAsset(id: 1, listingID: "car-used-compact", category: .cars, name: "Test car",
                               purchaseAge: 20, purchasePrice: 12_000,
                               vehicle: OwnedVehicleState(kind: .car, condition: 48, currentValue: 7_000, repairState: .needsRepair))
                ]
                state.assets.properties = [
                    OwnedProperty(id: 2, listingID: "house-starter-condo", name: "Test home", purchaseAge: 20,
                                  purchasePrice: 150_000, mortgageBalance: 110_000, annualCost: 3_750,
                                  delinquentYears: 0, isPrimaryResidence: true, condition: 42)
                ]
                state.assets.nextOwnershipSequence = 3
            }
            _simulator = State(initialValue: Self.makeSimulator(state: state))
            _invalidationMessage = State(initialValue: nil)
            return
        }
        #endif
        switch store.load() {
        case .loaded(let state):
            _simulator = State(initialValue: Self.makeSimulator(state: state))
        case .freshStart(let message):
            _simulator = State(initialValue: nil)
            _invalidationMessage = State(initialValue: message)
        }
    }

    var body: some View {
        Group {
            if let simulator {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-debugConsole") {
                    LifeConsoleView(
                        simulator: simulator,
                        onNew: { name, seed in
                            newLife(LifeGenerationSystem.customPreview(
                                name: name,
                                seed: seed,
                                origin: .balanced,
                                context: .ordinary,
                                definingTrait: .adaptable,
                                talent: nil
                            ))
                        },
                        onLoad: loadLife,
                        onQuit: { self.simulator = nil }
                    )
                } else {
                    LifeDashboardView(simulator: simulator, onNewLife: {
                        simulator.abandonLife()
                        self.simulator = nil
                    })
                }
                #else
                LifeDashboardView(simulator: simulator, onNewLife: {
                    simulator.abandonLife()
                    self.simulator = nil
                })
                #endif
            } else {
                StartLifeView(
                    message: invalidationMessage,
                    playtestRecommendation: PlaytestEnvironment.isEnabled
                        ? PlaytestEnvironment.cohortAnalysis().nextRecommendation
                        : nil,
                    start: { preview, style in
                        newLife(preview, playtestStyle: style)
                    }
                )
            }
        }
        .tint(GamePalette.ocean)
        .fontDesign(.rounded)
        #if DEBUG
        .preferredColorScheme(ProcessInfo.processInfo.arguments.contains("-uiTestDarkAppearance") ? .dark : nil)
        #endif
        .onChange(of: scenePhase) { _, phase in
            if phase == .background || phase == .inactive { simulator?.saveForLifecycle() }
        }
    }

    private func newLife(_ preview: LifeGenerationPreview, playtestStyle: PlaytestStyle? = nil) {
        simulator?.abandonLife()
        let committed = Self.makeSimulator(state: preview.state, origin: preview.origin)
        if let playtestStyle { committed.setPlaytestStyle(playtestStyle) }
        committed.saveForLifecycle()
        simulator = committed
        invalidationMessage = nil
    }

    private func loadLife() {
        if case .loaded(let state) = LifePersistence().load() {
            simulator = Self.makeSimulator(state: state)
        }
    }

    private static func makeSimulator(state: LifeState, origin: OriginPreset? = nil) -> LifeSimulator {
        LifeSimulator(
            state: state,
            playtestRecorder: PlaytestEnvironment.recorder(),
            playtestOrigin: origin
        )
    }
}

// MARK: - Start life

private struct StartLifeView: View {
    let message: String?
    let playtestRecommendation: PlaytestCohortRecommendation?
    let start: (LifeGenerationPreview, PlaytestStyle?) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var mode: CreationMode
    @State private var randomPreview: LifeGenerationPreview?
    @State private var randomAppearance = AppearanceSelection()
    @State private var selectedScenario: StartingScenario?
    @State private var scenarioSeed = UInt64.random(in: 1...UInt64.max)
    @State private var scenarioAppearance = AppearanceSelection()
    @State private var draft: CustomLifeDraft
    @State private var playtestStyle: PlaytestStyle?
    @State private var sheet: StartLifeSheet?

    init(
        message: String?,
        playtestRecommendation: PlaytestCohortRecommendation?,
        start: @escaping (LifeGenerationPreview, PlaytestStyle?) -> Void
    ) {
        self.message = message
        self.playtestRecommendation = playtestRecommendation
        self.start = start
        _mode = State(initialValue: playtestRecommendation == nil ? .random : .custom)
        _draft = State(initialValue: CustomLifeDraft(origin: playtestRecommendation?.origin ?? .balanced))
        _playtestStyle = State(initialValue: playtestRecommendation?.style)
    }

    var body: some View {
        let preview: LifeGenerationPreview? = switch mode {
        case .random: randomPreview
        case .custom: draft.preview
        case .scenario: selectedScenario.map { StartingScenarioSystem.preview($0, seed: scenarioSeed, appearance: scenarioAppearance) }
        }
        let commitPreview = mode == .custom && !draft.canBegin ? nil : preview
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                introduction.id("Start Life Top")
                if let message {
                    Label(message, systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(DossierTheme.attention)
                        .padding(12)
                        .gameSurface()
                }
                if let playtestRecommendation {
                    cohortCard(playtestRecommendation)
                }
                modeSelector

                if mode == .custom, let preview {
                    CustomLifeCreationView(
                        draft: $draft,
                        preview: preview,
                        edit: { sheet = .customize($0) },
                        review: { sheet = .review(preview) }
                    )
                    if draft.canBegin {
                        characterDesignButton(preview)
                    }
                } else if mode == .scenario {
                    if let scenario = selectedScenario, let preview {
                        HStack(alignment: .center) {
                            Label(scenario.title, systemImage: scenario.symbol)
                                .font(.headline)
                                .accessibilityIdentifier("Selected Scenario")
                            Spacer()
                            Button("Change") { selectedScenario = nil }
                                .font(.subheadline.weight(.semibold))
                                .accessibilityIdentifier("Change Scenario")
                        }
                        .padding(12).gameSurface()
                        GeneratedLifePreviewCard(preview: preview, reroll: {
                            scenarioSeed = UInt64.random(in: 1...UInt64.max)
                            scenarioAppearance = AppearanceSelection()
                        })
                        characterDesignButton(preview)
                    } else {
                        scenarioPicker
                    }
                } else if let preview {
                    GeneratedLifePreviewCard(preview: preview, reroll: { reroll() })
                    characterDesignButton(preview)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: mode) { _, _ in
            proxy.scrollTo("Start Life Top", anchor: .top)
        }
        .onChange(of: selectedScenario) { _, _ in
            proxy.scrollTo("Start Life Top", anchor: .top)
        }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            startDock(commitPreview)
        }
        .onAppear { if randomPreview == nil { reroll() } }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .customize(let section):
                CustomLifeSectionEditor(section: section, draft: $draft)
            case .review(let preview):
                StartLifeReviewSheet(preview: preview)
            case .appearance(let preview):
                let appearanceSelection: AppearanceSelection = switch mode {
                case .custom: draft.appearance
                case .scenario: scenarioAppearance
                case .random: randomAppearance
                }
                StartCharacterDesignSheet(preview: preview, selection: appearanceSelection) { selection in
                    if mode == .custom {
                        draft.appearance = selection
                    } else if mode == .scenario {
                        scenarioAppearance = selection
                    } else {
                        randomAppearance = selection
                        var state = preview.state
                        state.character.appearance = AppearanceSystem.player(seed: preview.seed, selection: selection)
                        randomPreview = LifeGenerationPreview(seed: preview.seed, origin: preview.origin,
                                                              context: preview.context, state: state)
                    }
                }
            }
        }
        .background(DossierTheme.paper.ignoresSafeArea())
        .foregroundStyle(DossierTheme.ink)
        .environment(\.dossierStyle, true)
        .fontDesign(.default)
        .tint(DossierTheme.teal)
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image("OneLifeIcon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
                Text("OneLife")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(DossierTheme.ink)
            }
            Text("Every life begins somewhere.")
                .font(.system(.title, design: .serif).weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text("Start at 14. Your choices shape your life.")
                .font(.subheadline)
                .foregroundStyle(DossierTheme.muted)
        }
    }

    private func cohortCard(_ recommendation: PlaytestCohortRecommendation) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Cohort Run Target").font(.headline)
            Text(recommendation.title)
                .font(.title3.bold())
                .accessibilityIdentifier("Playtest Cohort Target")
            Picker("Play style", selection: $playtestStyle) {
                ForEach(PlaytestStyle.allCases) { style in
                    Text(style.title).tag(Optional(style))
                }
            }
            Text("This target fills the next missing ten-life evidence slot. It affects the report only, never the simulation.")
                .font(.caption)
                .foregroundStyle(DossierTheme.muted)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .gameSurface()
    }

    private var modeSelector: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            ForEach(CreationMode.allCases) { item in
                Button {
                    mode = item
                } label: {
                    Label(item == .scenario ? "Scenarios" : item.title, systemImage: item.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(mode == item ? DossierTheme.onDark : DossierTheme.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(mode == item ? DossierTheme.profile : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 10))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("Creation Mode \(item.title)")
                .accessibilityAddTraits(mode == item ? .isSelected : [])
            }
        }
        .padding(4)
        .gameSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Creation Mode")
    }

    private var scenarioPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Choose where your story begins")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(StartingScenario.allCases) { scenario in
                Button {
                    selectedScenario = scenario
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: scenario.symbol)
                            .font(.headline)
                            .foregroundStyle(DossierTheme.teal)
                            .frame(width: 42, height: 42)
                            .background(DossierTheme.tealWash, in: RoundedRectangle(cornerRadius: 10))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(scenario.title)
                                .font(.system(.headline, design: .serif).weight(.semibold))
                            Text(scenario.selectionStory)
                                .font(.subheadline)
                                .foregroundStyle(DossierTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                            .foregroundStyle(DossierTheme.muted).accessibilityHidden(true)
                            .padding(.top, 4)
                    }
                    .padding(14)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                    .gameSurface()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("Scenario \(scenario.rawValue)")
            }
        }
    }

    private var startIdentifier: String {
        switch mode {
        case .random: "Start This Life"
        case .custom: "Start Custom Life"
        case .scenario: "Start Scenario Life"
        }
    }

    private func startDock(_ preview: LifeGenerationPreview?) -> some View {
        VStack(spacing: 0) {
            Divider().overlay(DossierTheme.line)
            Button {
                if let preview { start(preview, playtestStyle) }
            } label: {
                Text("Begin life")
                    .font(.headline)
                    .foregroundStyle(preview == nil ? DossierTheme.muted : DossierTheme.onDark)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(preview == nil ? DossierTheme.line : DossierTheme.ageUp,
                                in: RoundedRectangle(cornerRadius: DossierTheme.radius))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(startIdentifier)
            .accessibilityIdentifier(startIdentifier)
            .disabled(preview == nil)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(DossierTheme.paper)
    }

    private func characterDesignButton(_ preview: LifeGenerationPreview) -> some View {
        Button {
            sheet = .appearance(preview)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "person.crop.rectangle")
                    .foregroundStyle(DossierTheme.muted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Character design").font(.subheadline.weight(.semibold))
                    Text("Inherited features & styling").font(.caption).foregroundStyle(DossierTheme.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DossierTheme.muted)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .gameSurface()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("Character Design")
    }

    private func reroll() {
        randomAppearance = AppearanceSelection()
        randomPreview = LifeGenerationSystem.randomPreview(seed: UInt64.random(in: 1...UInt64.max))
    }
}

private enum StartLifeSheet: Identifiable {
    case customize(CustomLifeSection)
    case review(LifeGenerationPreview)
    case appearance(LifeGenerationPreview)

    var id: String {
        switch self {
        case .customize(let section): "customize-\(section.rawValue)"
        case .review: "review"
        case .appearance: "appearance"
        }
    }
}

private struct StartLifeReviewSheet: View {
    let preview: LifeGenerationPreview
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                GeneratedLifePreviewCard(preview: preview, initiallyExpanded: true)
                    .padding(20)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
            }
            .background(DossierTheme.paper)
            .navigationTitle("Life details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("Close Life Review")
                }
            }
        }
        .environment(\.dossierStyle, true)
        .foregroundStyle(DossierTheme.ink)
        .tint(DossierTheme.teal)
    }
}

private enum CreationMode: String, CaseIterable, Identifiable {
    case random, custom, scenario
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .random: "dice"
        case .custom: "slider.horizontal.3"
        case .scenario: "book"
        }
    }
}

private struct GeneratedLifePreviewCard: View {
    let preview: LifeGenerationPreview
    var reroll: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var detailsExpanded: Bool

    init(preview: LifeGenerationPreview, reroll: (() -> Void)? = nil, initiallyExpanded: Bool = false) {
        self.preview = preview
        self.reroll = reroll
        _detailsExpanded = State(initialValue: initiallyExpanded)
    }

    private var state: LifeState { preview.state }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            profile
            VStack(alignment: .leading, spacing: 12) {
                if let reroll {
                    Button(action: reroll) {
                        Label("Generate another life", systemImage: "dice")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DossierTheme.teal)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(DossierTheme.tealWash, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Reroll Life")
                    Divider()
                }
                metrics
                Divider()
                Text(contextDescription)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                if state.startingScenario != nil {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(StartingScenarioSystem.openingHighlights(for: state), id: \.self) { impact in
                            Text(impact).font(.caption.weight(.medium))
                                .foregroundStyle(DossierTheme.ink)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DossierTheme.paper, in: RoundedRectangle(cornerRadius: 10))
                }
                Divider()
                if let place = state.world.birthplace {
                    fact("Birthplace & school", value: place.summary + " · " + state.education.schoolEnvironment.title + " high school",
                         icon: "mappin.and.ellipse")
                } else {
                    fact("School", value: state.education.schoolEnvironment.title + " high school", icon: "graduationcap")
                }
                if let talent = state.personality.talent {
                    fact("Natural talent", value: talent.title, icon: "sparkles")
                }
                if state.family.startingHousehold != nil {
                    Divider()
                    StartingHouseholdPreview(family: state.family)
                }
                Divider()
                DisclosureGroup(isExpanded: $detailsExpanded) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let place = state.world.birthplace {
                            if place.definition.jurisdiction != nil {
                                fact("Local industries", value: place.definition.detail, icon: "building.2")
                                RegionalCostLine(world: state.world)
                            }
                            Text(place.tradeoffs)
                                .font(.caption).foregroundStyle(DossierTheme.muted)
                        }
                        fact("Starting point", value: preview.origin.title, icon: "signpost.right")
                        if state.personality.talent == nil {
                            fact("Natural talent", value: "None", icon: "sparkles")
                        }
                        Divider()
                        PersonalityProfileSummaryView(profile: state.personality)
                        Divider()
                        fact("Happiness", value: "\(state.stats.happy)%", icon: "face.smiling")
                        fact("Cost of living", value: state.world.profile.costEnvironment.rawValue.capitalized, icon: "banknote")
                        fact("Job market", value: state.world.profile.laborStructure.rawValue.capitalized, icon: "briefcase")
                        fact("Safety net", value: state.world.profile.safetyNet.rawValue.capitalized, icon: "shield")
                        Text("Seed \(preview.seed)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(DossierTheme.muted)
                            .textSelection(.enabled)
                    }
                    .padding(.top, 10)
                } label: {
                    Text("Life details").font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44, alignment: .leading)
                        .foregroundStyle(DossierTheme.ink)
                }
                .accessibilityIdentifier("Life Preview Details")
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
        .gameSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Life Preview")
    }

    private var profile: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return layout {
            PortraitPlaceholder(diameter: 76, appearance: state.character.appearance, age: state.character.age)
            VStack(alignment: .leading, spacing: 5) {
                Text(state.character.displayName.isEmpty ? "Your character" : state.character.displayName)
                    .font(.system(.title, design: .serif).weight(.bold))
                    .accessibilityIdentifier("Life Preview Name")
                    .accessibilityAddTraits(.isHeader)
                Text("Age \(state.character.age) · \(state.character.gender?.title ?? "Unspecified") · \(preview.context.title) background")
                    .font(.subheadline)
                Text(state.personality.identitySignature.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DossierTheme.brandGold)
            }
        }
        .foregroundStyle(DossierTheme.onDark)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DossierTheme.profile, in: RoundedRectangle(cornerRadius: DossierTheme.radius))
    }

    private var metrics: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        return layout {
            metric("Health", value: "\(state.stats.health)%")
            metric("Smart", value: "\(state.stats.school)%")
            metric("Cash", value: state.cash.formatted(.currency(code: "USD").precision(.fractionLength(0))))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Life Preview Stats")
    }

    private func metric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(DossierTheme.muted)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func fact(_ title: String, value: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(DossierTheme.muted)
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.caption).foregroundStyle(DossierTheme.muted)
                Text(value).font(.subheadline.weight(.medium))
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var contextDescription: String {
        if let scenario = state.startingScenario { return scenario.selectionStory }
        return switch preview.context {
        case .supported: "You enter high school with a financial cushion and less pressure to make ends meet."
        case .ordinary: "You enter high school with modest savings and no unusual financial advantage."
        case .precarious: "You enter high school with little cash and greater financial pressure."
        }
    }
}

private struct StartCharacterDesignSheet: View {
    let preview: LifeGenerationPreview
    let onApply: (AppearanceSelection) -> Void
    @State private var selection: AppearanceSelection
    @Environment(\.dismiss) private var dismiss

    init(preview: LifeGenerationPreview, selection: AppearanceSelection, onApply: @escaping (AppearanceSelection) -> Void) {
        self.preview = preview
        self.onApply = onApply
        _selection = State(initialValue: selection)
    }

    private var appearance: CharacterAppearance {
        AppearanceSystem.player(seed: preview.seed, selection: selection)
    }

    var body: some View {
        let current = appearance
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        PortraitPlaceholder(diameter: 88, appearance: current, age: preview.state.character.age)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(preview.state.character.displayName).font(DossierTheme.chapter)
                            Text("Age \(preview.state.character.age)").font(.subheadline)
                            if !PortraitLayerLoader.isAvailable(current, age: preview.state.character.age) {
                                Text("Portrait art pending").font(.caption).foregroundStyle(DossierTheme.muted)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(14).gameSurface()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Inherited features").font(.headline)
                        AppearanceTraitSummary(appearance: current)
                        Button {
                            selection.variant = (selection.variant + 1) % 10_000
                        } label: {
                            Label("Generate another face", systemImage: "dice")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("Generate Another Face")
                        Text("Reshuffles inherited features without changing your relatives or starting stats.")
                            .font(.caption).foregroundStyle(DossierTheme.muted)
                    }
                    .padding(14).gameSurface()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Styling").font(.headline)
                        Picker("Hair style", selection: Binding(
                            get: { appearance.style.hair },
                            set: { selection.hair = $0 }
                        )) {
                            ForEach(PortraitHair.allCases) { value in Text(value.title).tag(value) }
                        }
                        .accessibilityIdentifier("Appearance Hair Style")
                        Divider()
                        Picker("Hair color", selection: $selection.dye) {
                            Text("Natural").tag(nil as PortraitHairColor?)
                            ForEach(PortraitHairColor.allCases) { value in Text(value.title).tag(Optional(value)) }
                        }
                        .accessibilityIdentifier("Appearance Hair Color")
                        Divider()
                        Picker("Glasses", selection: Binding(
                            get: { appearance.style.glasses },
                            set: { selection.glasses = $0 }
                        )) {
                            ForEach(PortraitGlasses.allCases.filter { current.dna.head != .round || $0 != .angular }) { value in
                                Text(value.title).tag(value)
                            }
                        }
                        .accessibilityIdentifier("Appearance Glasses")
                        Text("Styling never changes inherited traits.").font(.caption).foregroundStyle(DossierTheme.muted)
                        Button("Reset appearance") { selection = AppearanceSelection() }
                            .font(.subheadline.weight(.semibold))
                            .accessibilityIdentifier("Reset Appearance")
                    }
                    .padding(14).gameSurface()
                    StartingHouseholdPreview(family: preview.state.family)
                        .padding(14).gameSurface()
                }
                .padding(20).frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
            .background(DossierTheme.paper)
            .navigationTitle("Character Design")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("Cancel Appearance")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") { onApply(selection); dismiss() }.accessibilityIdentifier("Apply Appearance")
                }
            }
        }
        .environment(\.dossierStyle, true)
        .foregroundStyle(DossierTheme.ink)
        .tint(DossierTheme.teal)
    }
}


#if DEBUG
#Preview("Life dossier · Random") {
    ScrollView {
        GeneratedLifePreviewCard(preview: LifeGenerationSystem.randomPreview(seed: 42_424), reroll: {})
            .padding()
    }
    .background(DossierTheme.paper)
    .environment(\.dossierStyle, true)
}

#Preview("Life dossier · Custom / accessible") {
    ScrollView {
        GeneratedLifePreviewCard(preview: LifeGenerationSystem.customPreview(
            name: "Jordan", seed: 42_424, origin: .academic,
            context: .precarious, definingTrait: .driven, talent: .athletic
        ))
        .padding()
    }
    .background(DossierTheme.paper)
    .environment(\.dossierStyle, true)
    .environment(\.dynamicTypeSize, .accessibility2)
    .preferredColorScheme(.dark)
}
#endif

// MARK: - Dashboard (Glance → Act)

private struct LifeDashboardView: View {
    @ObservedObject var simulator: LifeSimulator
    var onNewLife: () -> Void
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.uiTestReduceMotion) private var uiTestReduceMotion
    @State private var sheet: DashboardSheet?
    @State private var originDomain: Domain?
    @State private var decision: DomainAction?
    @State private var previewAction: ActionPreviewRequest?
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var moment: DashboardMoment?
    @State private var saveNotice: String?
    @State private var previousLevel: CareerLevel?
    @State private var selectedPerson: PersonReference?
    @State private var lastFeedbackID: UInt64 = 0
    @State private var feedback: CommittedActionFeedback?
    @State private var yearTurn: YearTurnSequence?
    @State private var yearTurnStartedAt = Date()
    @State private var yearTurnPlaying = false
    @State private var yearTurnTask: Task<Void, Never>?
    @Environment(\.scenePhase) private var scenePhase
    @State private var statusExpanded = false
    #if DEBUG
    @State private var dossierEnabled = !ProcessInfo.processInfo.arguments.contains("-classicDashboard")
    #else
    @State private var dossierEnabled = true
    #endif
    @State private var selectedDomain: Domain?
    @State private var feedbackTask: Task<Void, Never>?
    private var reduceMotion: Bool { accessibilityReduceMotion || uiTestReduceMotion }
    private var sheetDomain: Domain? {
        if case .domain(let domain) = sheet { return domain }
        if case .health = sheet { return .health }
        return sheet == nil ? selectedDomain : originDomain
    }
    private var keepsSheetOpen: Bool {
        switch sheet {
        case .work, .workTrack, .activityLegal, .activityCreative, .assets, .pressure, .domain, .health, .household, .prison: true
        default: false
        }
    }

    var body: some View {
        Group {
            if dossierEnabled {
                VStack(spacing: 0) {
                    NavigationStack {
                        if let domain = selectedDomain {
                            domainDestination(domain)
                                .id(domain)
                                .toolbar(.hidden, for: .navigationBar)
                        } else {
                            dashboard
                                .toolbar(.hidden, for: .navigationBar)
                        }
                    }
                    dossierControls(selected: selectedDomain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background(DossierTheme.paper.ignoresSafeArea(edges: .bottom))
                }
            } else {
                dashboard
            }
        }
        #if DEBUG
        .overlay(alignment: .topLeading) {
            if ProcessInfo.processInfo.arguments.contains("-uiTestMotionDiagnostics") {
                Text("Floating delta diagnostics")
                    .font(.system(size: 1))
                    .frame(width: 1, height: 1)
                    .opacity(0.01)
                    .accessibilityLabel("Floating Delta Layer")
                    .accessibilityValue("\(reduceMotion ? 0 : feedback.map { CommittedFeedbackCard.icons(for: $0).count } ?? 0)")
                    .accessibilityIdentifier("Floating Delta Layer")
                    .allowsHitTesting(false)
            }
        }
        #endif
        #if DEBUG
        .overlay(alignment: .topLeading) {
            if ProcessInfo.processInfo.arguments.contains("-uiTestMotionDiagnostics") {
                Text("Motion diagnostics")
                    .accessibilityLabel("Motion Diagnostics")
                    .accessibilityValue(reduceMotion ? "Reduced motion" : "Standard motion")
                    .accessibilityIdentifier("Motion Diagnostics")
                    .font(.system(size: 1))
                    .frame(width: 1, height: 1)
                    .opacity(0.01)
                    .allowsHitTesting(false)
            }
        }
        #endif
        .gameObscured(sheet != nil || moment != nil || saveNotice != nil)
        .background(dossierEnabled ? DossierTheme.paper : GamePalette.canvas)
        .overlay {
            if let sheet { presented(sheet) }
        }
        .environment(\.dossierStyle, dossierEnabled)
        .fontDesign(dossierEnabled ? .default : .rounded)
        .tint(dossierEnabled ? DossierTheme.brandAccent : GamePalette.ocean)
        .gamePanel(item: $previewAction, style: .dialog) { request in
            ActionPreviewSheet(action: request.action, availability: simulator.availability(for: .registered(request.action.id, target: request.target)), simulator: simulator, target: request.target)
                .tint(request.action.domain.gameColor).environment(\.gameColor, request.action.domain.gameColor)
        }
        .careerDecision($decision, simulator: simulator)
        .overlay(alignment: .top) {
            if moment == nil, decision == nil, previewAction == nil, saveNotice == nil,
               let feedback {
                if !dossierEnabled, let yearTurn, yearTurn.receipt.id == feedback.id, sheet == nil {
                    YearTurnCard(sequence: yearTurn, startedAt: yearTurnStartedAt,
                                 playing: yearTurnPlaying && !reduceMotion, skip: finishYearTurn)
                        .id(feedback.id)
                        .padding(.horizontal, 12).padding(.top, 6)
                        .allowsHitTesting(yearTurnPlaying && !reduceMotion)
                } else if !dossierEnabled {
                    let weight = ActionFeedbackPolicy.weight(for: feedback)
                    let cashOnly = feedback.outcome.isYearly || weight == .turningPoint || weight == .critical || (sheet?.id == "assets" && feedback.cashChanged)
                    if !cashOnly || feedback.cashChanged {
                        CommittedFeedbackCard(receipt: feedback, cashOnly: cashOnly)
                            .id(feedback.id)
                            .padding(.horizontal, 12).padding(.top, 6)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
            }
        }
        .gameObscured(moment != nil)
        .overlay {
            if moment != nil {
                LifeMomentOverlay(moment: $moment, simulator: simulator, reduceMotion: reduceMotion)
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if let feedback, feedback.cashChanged {
                            CommittedFeedbackCard(receipt: feedback, cashOnly: true)
                                .id(feedback.id)
                                .padding(.horizontal, 12).padding(.vertical, 4)
                                .allowsHitTesting(false)
                        }
                    }
                    .environment(\.dossierStyle, dossierEnabled)
            }
        }
        .onReceive(simulator.$saveErrorMessage) { saveNotice = $0 }
        .gameDecision("Save needs attention", isPresented: Binding(
            get: { saveNotice != nil }, set: { if !$0 { saveNotice = nil } }
        )) {
            Button("Try Again") { saveNotice = nil; simulator.saveForLifecycle() }
            Button("Continue", role: .cancel) { saveNotice = nil }
        } message: {
            Text(saveNotice ?? "")
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.19), value: sheet?.id)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.19), value: moment != nil)
        .onReceive(simulator.$state) { state in
            if state.finance.economy.conversionNotice { sheet = .economyConversion }
            else if state.isGameOver { sheet = .review }
            else {
                if state.prison.isIncarcerated, case .activityLegal = sheet { sheet = .prison }
                if let event = state.pendingEvent {
                    if case .event = moment { return }
                    moment = .event(event)
                }
            }
        }
        .onReceive(simulator.$committedFeedback) { receipt in
            if let receipt { receiveFeedback(receipt) }
        }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced { finishYearTurn() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { finishYearTurn() }
        }
        .onChange(of: selectedDomain) { _, domain in
            if domain != nil { dismissYearTurn() }
        }
        .onChange(of: moment != nil || sheet != nil || decision != nil || previewAction != nil || saveNotice != nil) { _, obstructed in
            if obstructed { dismissYearTurn() }
        }
        .onDisappear {
            dismissYearTurn()
            feedbackTask?.cancel()
            feedback = nil
        }
        .onChange(of: simulator.state.recovery != nil) { _, recovery in
            if dossierEnabled && recovery { selectLife() }
        }
        .onChange(of: sheet?.id) { _, _ in
            if sheet == nil { originDomain = nil }
        }
        .onAppear {
            previousLevel = simulator.state.career.level
            if simulator.state.finance.economy.conversionNotice { sheet = .economyConversion; return }
            if let event = simulator.state.pendingEvent { moment = .event(event) }
        }
    }

    private func domainDestination(_ domain: Domain) -> some View {
        DomainActionSheet(domain: domain, simulator: simulator,
                          selectedPerson: $selectedPerson, openSheet: openChild,
                          decision: $decision, previewAction: $previewAction,
                          canExecute: { moment == nil && previewAction == nil && decision == nil && saveNotice == nil }, fullPage: true,
                          banner: minorBanner?.receipt, bannerCashOnly: minorBanner?.cashOnly ?? false)
            .background(DossierTheme.paper)
            .tint(domain.gameColor)
            .environment(\.gameColor, domain.gameColor)
    }

    /// Minor results sit in the page. Yearly and life-altering moments keep their own presentations.
    private var minorBanner: (receipt: CommittedActionFeedback, cashOnly: Bool)? {
        guard dossierEnabled, moment == nil, decision == nil, previewAction == nil, saveNotice == nil,
              sheet == nil, let feedback else { return nil }
        if let yearTurn, yearTurn.receipt.id == feedback.id, selectedDomain == nil { return nil }
        let weight = ActionFeedbackPolicy.weight(for: feedback)
        let cashOnly = feedback.outcome.isYearly || weight == .turningPoint || weight == .critical
        if cashOnly && !feedback.cashChanged { return nil }
        return (feedback, cashOnly)
    }

    private func dossierControls(selected: Domain?) -> some View {
        BottomControls(presentedDomain: selected,
                       openHealth: { switchDomain(.health) },
                       openLedger: { sheet = .household },
                       openJournal: { sheet = .journal },
                       simulator: simulator, selectDomain: switchDomain, ageUp: ageUp,
                       dossier: true, openLife: {
                           if selectedDomain != nil { clearFeedbackForNavigation() }
                           selectLife()
                       },
                       schoolTitle: schoolPageTitle, skippingYear: yearTurnPlaying && !reduceMotion, feedback: feedback)
    }

    private var dashboard: some View {
        let opening = dossierEnabled ? DossierOpeningChapter.resolve(for: simulator.state) : nil
        return ScrollViewReader { proxy in
            VStack(spacing: 0) {
                dashboardHeader {
                    statusExpanded.toggle()
                    proxy.scrollTo("dashboardStart", anchor: .top)
                }
                if dossierEnabled, let banner = minorBanner {
                    CommittedFeedbackCard(receipt: banner.receipt, cashOnly: banner.cashOnly)
                        .id(banner.receipt.id)
                        .padding(.horizontal, 12)
                        .padding(.top, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .allowsHitTesting(false)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if dossierEnabled {
                            Button { sheet = .identity } label: {
                                LifeLogHeader(state: simulator.state)
                                    .padding(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(DossierTheme.profile, in: RoundedRectangle(cornerRadius: DossierTheme.radius))
                                    .foregroundStyle(DossierTheme.onDark)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("Character profile")
                        }
                        if simulator.state.prison.isIncarcerated && (!dossierEnabled || simulator.state.recovery == nil) {
                            PrisonGlanceCard(state: simulator.state) { sheet = .prison }
                        }

                        if let recovery = simulator.state.recovery {
                            RecoveryCard(recovery: recovery) {
                                let id: ActionID = recovery.kind == .financial ? .workShift : .rest
                                simulator.execute(id)
                            }
                        }

                        statusRow

                        if opening == nil && (!simulator.state.flags.seenInstantHint || !simulator.state.flags.seenAgeUpHint) {
                            FirstTimeHints(flags: simulator.state.flags)
                        }

                        lifeLog(opening: opening).id("lifeFeed")
                    }
                    .padding()
                    .id("dashboardStart")
                }
                .clearsDossierDock()
                .onChange(of: simulator.state.historySequence) { _, _ in
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                        proxy.scrollTo(dossierEnabled ? "lifeFeed" : "dashboardStart", anchor: .top)
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !dossierEnabled {
                        BottomControls(
                            presentedDomain: sheetDomain,
                            openHealth: { switchDomain(.health) },
                            openLedger: { sheet = .household },
                            openJournal: { sheet = .journal },
                            simulator: simulator, selectDomain: switchDomain, ageUp: ageUp
                        )
                        .padding(.horizontal).padding(.vertical, 6)
                        .background(GamePalette.surface)
                        .overlay(alignment: .top) { Divider() }
                    }
                }
            }
        }
        .background(dossierEnabled ? DossierTheme.paper : GamePalette.canvas)
    }

    private var schoolPageTitle: String { DossierDestination.schoolTitle(in: simulator.state) }

    private func selectLife() {
        sheet = nil
        originDomain = nil
        selectedDomain = nil
    }

    private func switchDomain(_ domain: Domain) {
        if dossierEnabled && Domain.primaryTabs.contains(domain) {
            if selectedDomain != domain { clearFeedbackForNavigation() }
            sheet = nil
            originDomain = nil
            selectedDomain = domain
        } else {
            originDomain = domain
            sheet = domain == .health ? .health : .domain(domain)
        }
    }

    private func clearFeedbackForNavigation() {
        // A receipt is contextual to its originating page. Do not make a
        // newly opened domain jump when an unrelated banner expires.
        dismissYearTurn()
        feedbackTask?.cancel()
        feedback = nil
    }

    private func openChild(_ child: DashboardSheet) {
        originDomain = sheetDomain
        sheet = child
    }

    @ViewBuilder private func presented(_ destination: DashboardSheet) -> some View {
        if case .confirmNewLife = destination {
            GameDialog {
                GameEmblem(symbol: "arrow.counterclockwise.circle.fill")
                Text("Start a new life?").font(.title2.bold())
                Text("This clears your current life and its saved progress.").foregroundStyle(.secondary)
                Button("Start New Life", role: .destructive) { sheet = nil; onNewLife() }
                Button("Keep Playing", role: .cancel) { sheet = nil }
            }.buttonStyle(GameChoiceStyle())
        } else {
            let active = sheetDomain
            let accent = destination.color ?? active?.gameColor ?? GamePalette.ocean
            GamePanelHost(style: destination.presentation, close: { sheet = nil }) {
                VStack(spacing: 0) {
                    panelContent(destination)
                        .environment(\.gameBack, backAction(for: destination))
                        .id(destination.id)
                        .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                    if !dossierEnabled && destination.showsTabs && verticalSizeClass != .compact {
                        Divider()
                        GameTabs(selected: active, inSchool: simulator.state.flags.attendsSchool, choose: switchDomain)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(GamePalette.surface)
                    }
                }
                .tint(accent)
                .environment(\.dossierStyle, false)
                .environment(\.gameColor, accent)
            }
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func backAction(for destination: DashboardSheet) -> (() -> Void)? {
        guard destination.presentation == .detail, let originDomain else { return nil }
        return { switchDomain(originDomain) }
    }

    @ViewBuilder private func panelContent(_ destination: DashboardSheet) -> some View {
                switch destination {
                case .domain(let domain):
                    DomainActionSheet(
                        domain: domain,
                        simulator: simulator,
                        selectedPerson: $selectedPerson, openSheet: openChild,
                        decision: $decision, previewAction: $previewAction, canExecute: { moment == nil && previewAction == nil && decision == nil && saveNotice == nil }
                    )
                case .suggestion(let id):
                    let action = DomainActionRegistry.action(for: id)
                    ActionPreviewSheet(action: action, availability: simulator.availability(for: action), simulator: simulator) {
                        guard simulator.availability(for: action) == .available else { return }
                        sheet = nil
                        simulator.execute(id)
                    }
                case .health:
                    DomainActionSheet(domain: .health, simulator: simulator, selectedPerson: $selectedPerson, openSheet: openChild, decision: $decision, previewAction: $previewAction, canExecute: { moment == nil && previewAction == nil && decision == nil && saveNotice == nil }, banner: feedback)
                case .review:
                    LifeReviewView(
                        review: simulator.lifeReview(),
                        state: simulator.state,
                        playtestExportURLs: simulator.playtestExportURLs(),
                        playtestOutcomeAssessment: simulator.playtestReport()?.outcomeAssessment,
                        onAssessPlaytestOutcome: { explanation, agrees in
                            simulator.assessPlaytestOutcome(explanation: explanation, reviewAgrees: agrees)
                            _ = simulator.playtestExportURLs()
                        },
                        onNewLife: {
                            simulator.archiveCompletedLife()
                            sheet = nil
                            onNewLife()
                        }
                    )
                case .journal:
                    JournalView(state: simulator.state)
                case .identity:
                    IdentityProfileView(state: simulator.state)
                case .athleteProfile:
                    AthleteProfileSheet(state: simulator.state)
                case .work:
                    WorkDetailView(simulator: simulator, decision: $decision)
                case .activityLegal:
                    WorkDetailView(simulator: simulator, decision: $decision, activityFocus: .crime)
                case .activityCreative:
                    WorkDetailView(simulator: simulator, decision: $decision, activityFocus: .creative)
                case .economyConversion:
                    EconomyConversionView(simulator: simulator)
                case .household:
                    EconomyHouseholdView(simulator: simulator) {
                        originDomain = .cash
                        sheet = .assets
                    }
                case .relocation:
                    RelocationView(simulator: simulator)
                case .assets:
                    AssetShopView(simulator: simulator)
                case .partner:
                    PartnerDetailView(state: simulator.state)
                case .family:
                    FamilyDetailView(state: simulator.state)
                case .people:
                    PeopleDetailView(state: simulator.state)
                case .prison:
                    PrisonDetailView(simulator: simulator)
                case .pressure(let pressure, let domain):
                    PressureDetailView(
                        pressure: pressure,
                        domain: domain,
                        simulator: simulator,
                        completed: {}
                    )
                #if DEBUG
                case .playtest:
                    PlaytestFeedbackView(simulator: simulator)
                #endif
                case .confirmNewLife: EmptyView()
                case .workTrack(let track):
                    WorkDetailView(simulator: simulator, initial: track, decision: $decision)
                }
    }

    private func dashboardHeader(toggle: @escaping () -> Void) -> some View {
        let compact = verticalSizeClass == .compact
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: dossierEnabled ? "book.closed.fill" : "circle.hexagongrid.circle.fill")
                    .foregroundStyle(dossierEnabled ? DossierTheme.brandGold : GamePalette.gold)
                    .accessibilityHidden(true)
                Text(dossierEnabled ? "Life Story" : "OneLife")
                    .font(dossierEnabled ? DossierTheme.chapter : .title2.weight(.heavy))
                Spacer()
                Button(action: toggle) {
                    Image(systemName: statusExpanded ? "info.circle.fill" : "info.circle")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Life details").accessibilityIdentifier("Status")
                Menu {
                    #if DEBUG
                    Button(dossierEnabled ? "Use classic dashboard" : "Try Life Dossier", systemImage: "book.closed") {
                        selectLife()
                        dossierEnabled.toggle()
                    }
                    .accessibilityIdentifier("Toggle Life Dossier")
                    #endif
                    Button("Identity", systemImage: "person.text.rectangle") { sheet = .identity }
                    Button("Journal", systemImage: "book.closed") { sheet = .journal }
                    #if DEBUG
                    if PlaytestEnvironment.isEnabled {
                        Button("Playtest Notes", systemImage: "checklist") { sheet = .playtest }
                            .accessibilityIdentifier("Playtest Notes Menu Item")
                    }
                    #endif
                    Button("New Life…", systemImage: "arrow.counterclockwise", role: .destructive) {
                        sheet = .confirmNewLife
                    }
                } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }
                .accessibilityLabel("Menu")
            }
            .font(.title3.bold())
            if !compact && !dossierEnabled {
                Button { sheet = .identity } label: { LifeLogHeader(state: simulator.state) }
                    .accessibilityIdentifier("Character profile")
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.bottom, compact ? 0 : 15)
        .background((dossierEnabled ? DossierTheme.dark : GamePalette.header).ignoresSafeArea(edges: .top))
    }

    private var attentionItems: [WhatMattersItem] {
        guard dossierEnabled else { return simulator.whatMatters(limit: 3) }
        return DossierGlanceSelection.priorities(simulator.whatMatters(limit: .max))
    }

    @ViewBuilder
    private var politicalOpportunitiesCard: some View {
        let opportunities = simulator.politicalOpportunityIDs()
        if !opportunities.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Political opportunities").font(.headline)
                ForEach(opportunities, id: \.self) { id in
                    let action = DomainActionRegistry.action(for: id)
                    Button {
                        sheet = .work
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(action.name).font(.subheadline.bold())
                                if case .locked(let reason) = simulator.availability(for: .registered(id)) {
                                    Text(reason).font(.caption).foregroundStyle(.secondary)
                                } else {
                                    Text(action.shortDescription).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            .accessibilityIdentifier("Political Opportunities")
        }
    }

    private var statusRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            politicalOpportunitiesCard
            if simulator.state.recovery == nil && (!dossierEnabled || !simulator.state.prison.isIncarcerated) {
                WhatMattersCard(items: attentionItems) { item in
                    if let id = item.suggestedAction {
                        sheet = .suggestion(id)
                    } else {
                        switchDomain(item.domain)
                    }
                }
            }
            if statusExpanded {
                StatIsland(state: simulator.state)
                StageContextStrip(state: simulator.state)
                CurrentLifeNarrativeCard(narrative: CurrentLifeNarrativeResolver.resolve(for: simulator.state))
                LifeContextCard(signals: LifeContextResolver.topSignals(for: simulator.state))
                if simulator.state.momentum.isActive || !simulator.state.influenceLedger.current.isEmpty {
                    MomentumStrip(momentum: simulator.state.momentum, ledger: simulator.state.influenceLedger)
                }
                if !simulator.state.lifeThreads.isEmpty {
                    ContinuityCard(threads: simulator.state.lifeThreads)
                }
            }
        }
    }

    private func lifeLog(opening: DossierOpeningChapter?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(dossierEnabled ? "Life feed" : "Life story")
                    .font(dossierEnabled ? DossierTheme.chapter : .title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button(dossierEnabled ? "Full journal" : "Journal") { sheet = .journal }
                    .accessibilityIdentifier("Journal")
                    .font(.subheadline.weight(.medium))
                    .frame(minHeight: 44)
            }
            // Annual feedback belongs to the story, not above the interactive
            // header. It scrolls with the feed even at accessibility sizes.
            if dossierEnabled, let yearTurn, yearTurn.receipt.id == feedback?.id,
               sheet == nil, moment == nil, decision == nil, previewAction == nil, saveNotice == nil {
                YearTurnCard(sequence: yearTurn, startedAt: yearTurnStartedAt,
                             playing: yearTurnPlaying && !reduceMotion, skip: finishYearTurn)
                    .id(yearTurn.receipt.id)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .allowsHitTesting(yearTurnPlaying && !reduceMotion)
            }
            let state = simulator.state
            let chapters = DossierStorySelector.chapters(state.recentStoryHistory, latest: state.lastYearSummary, age: state.character.age)
            ForEach(chapters) { chapter in
                Text("Age \(chapter.age)")
                    .font(dossierEnabled ? DossierTheme.chapter : .title3.bold())
                    .foregroundStyle(DossierTheme.teal)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("Life feed age \(chapter.age)")
                if let summary = chapter.summary {
                    LifeFeedYearCard(summary: summary, headlineRepeated: chapter.beats.contains { $0.entry.headline == summary.headline })
                }
                ForEach(chapter.beats) { beat in
                    LifeFeedBeatCard(beat: beat, historicalCutoff: state.finance.economy.historicalSequence)
                }
                if chapter.summary == nil && chapter.beats.isEmpty && chapter.age == state.character.age {
                    if let opening {
                        LifeFeedOpeningCard(chapter: opening)
                    } else {
                        Text(dossierEnabled ? "No entries recorded this year." : "Age up to write this year.")
                            .font(.subheadline)
                            .foregroundStyle(DossierTheme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("Life feed empty")
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Life Log")
    }

    private func ageUp() {
        // A second press during the visual turn only finishes presentation.
        if yearTurnPlaying {
            finishYearTurn()
            return
        }
        guard moment == nil, sheet == nil, decision == nil, previewAction == nil,
              saveNotice == nil, simulator.state.pendingEvent == nil,
              !simulator.state.isGameOver, simulator.state.recovery == nil else { return }
        if dossierEnabled { selectLife() }
        let oldAge = simulator.state.character.age
        let oldReceipt = simulator.committedFeedback?.id
        simulator.ageUp()
        // The whole yearly tick and persistence enqueue have completed at this
        // point. Never animate an uncommitted estimate or postpone a decision.
        if let receipt = simulator.committedFeedback, receipt.id != oldReceipt {
            // Consume this receipt before starting the sequence, even if
            // SwiftUI schedules its onReceive delivery for the next update.
            receiveFeedback(receipt)
            if dossierEnabled,
               let sequence = YearTurnSequence(receipt: receipt, fromAge: oldAge, toAge: simulator.state.character.age),
               simulator.state.pendingEvent == nil, simulator.state.recovery == nil,
               !simulator.state.isGameOver, saveNotice == nil {
                beginYearTurn(sequence)
            }
        }
        if simulator.state.isGameOver {
            sheet = .review
            moment = nil
        } else if let event = simulator.state.pendingEvent {
            sheet = nil
            moment = .event(event)
        }
    }

    private func beginYearTurn(_ sequence: YearTurnSequence) {
        yearTurnTask?.cancel()
        yearTurn = sequence
        yearTurnStartedAt = Date()
        yearTurnPlaying = !reduceMotion && !UIAccessibility.isVoiceOverRunning
        guard yearTurnPlaying else { return }
        yearTurnTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(YearTurnSequence.duration))
            guard !Task.isCancelled, yearTurn?.receipt.id == sequence.receipt.id else { return }
            finishYearTurn()
        }
    }

    private func finishYearTurn() {
        yearTurnTask?.cancel()
        yearTurnTask = nil
        yearTurnPlaying = false
    }

    private func dismissYearTurn() {
        let hadYear = yearTurn != nil
        finishYearTurn()
        yearTurn = nil
        // Do not replay the annual cash count if the player immediately
        // navigates away from the settled card.
        if hadYear, feedback?.outcome.isYearly == true {
            feedbackTask?.cancel()
            feedback = nil
        }
    }

    private func receiveFeedback(_ receipt: CommittedActionFeedback) {
        guard receipt.id > lastFeedbackID else { return }
        lastFeedbackID = receipt.id
        absorb(receipt)
        previousLevel = simulator.state.career.level
    }

    private func absorb(_ receipt: CommittedActionFeedback) {
        if yearTurn?.receipt.id != receipt.id { dismissYearTurn() }
        let outcome = receipt.outcome
        let weight = ActionFeedbackPolicy.weight(for: receipt)
        let strength = ActionFeedbackPolicy.strength(for: receipt)
        let style: UIImpactFeedbackGenerator.FeedbackStyle = switch strength {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        }
        UIImpactFeedbackGenerator(style: style).impactOccurred()

        if receipt.isGameOver {
            feedbackTask?.cancel()
            feedback = nil
            sheet = .review
            moment = nil
            return
        }
        showFeedback(receipt)
        if let event = simulator.state.pendingEvent {
            let dismissSheet = event.kind == .yearly || receipt.requiresRecovery || !keepsSheetOpen
            if dismissSheet { sheet = nil }
            if moment == nil { moment = .event(event) }
            return
        }
        if receipt.requiresRecovery {
            if dossierEnabled { selectLife() } else { sheet = nil }
            return
        }
        guard !outcome.isYearly, moment == nil else { return }
        if sheet != nil, !keepsSheetOpen { sheet = nil }
        // Confirmed asset transactions stay in their existing receipt flow.
        if case .assets = sheet { return }
        if weight == .turningPoint || weight == .critical {
            moment = .outcome(receipt, promoted: previousLevel != nil && previousLevel != simulator.state.career.level && simulator.state.career.lastTransition == .promoted)
        }
    }

    private func showFeedback(_ receipt: CommittedActionFeedback) {
        feedbackTask?.cancel()
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) { feedback = receipt }
        let weight = ActionFeedbackPolicy.weight(for: receipt)
        let seconds: Double = weight == .reaction || receipt.cashChanged ? 3.5 : 2.4
        feedbackTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, feedback?.id == receipt.id else { return }
            dismissYearTurn()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) { feedback = nil }
        }
        guard UIAccessibility.isVoiceOverRunning else { return }
        let impacts = receipt.deltas.semanticLines.map(\.directionDescription).joined(separator: ", ")
        let detail = receipt.outcome.reactionNote ?? receipt.outcome.narrative
        let cash = receipt.cashChanged ? " Cash balance \(MoneyText.exact(receipt.after.cash))." : ""
        UIAccessibility.post(notification: .announcement,
                             argument: "\(receipt.outcome.headline). \(detail). \(impacts).\(cash)")
    }

}

// MARK: - Sheets

private enum DashboardSheet: Identifiable {
    case workTrack(CareerDomainPill)
    case relocation
    case activityLegal, activityCreative
    case suggestion(ActionID)
    var presentation: GamePresentation {
        switch self {
        case .domain, .health: .domain
        case .suggestion, .confirmNewLife: .dialog
        case .review: .ending
        case .economyConversion: .required
        default: .detail
        }
    }
    var showsTabs: Bool {
        switch self {
        case .domain, .health, .work, .workTrack, .activityLegal, .activityCreative, .people, .partner, .family, .household, .athleteProfile, .prison, .pressure: true
        default: false
        }
    }
    var color: Color? {
        switch self {
        case .domain(let domain), .pressure(_, let domain): domain.gameColor
        case .health: GamePalette.health
        case .work, .workTrack: GamePalette.ocean
        case .activityLegal, .activityCreative: GamePalette.activities
        case .partner, .people, .family: GamePalette.people
        case .assets, .household, .relocation, .economyConversion: GamePalette.money
        case .suggestion(let id): DomainActionRegistry.action(for: id).domain.gameColor
        default: nil
        }
    }
    case health, review, journal, identity, athleteProfile, work, household, economyConversion, assets, partner, family, people, prison, pressure(DomainPressure, Domain), domain(Domain), confirmNewLife
    #if DEBUG
    case playtest
    #endif
    var id: String {
        switch self {
        case .workTrack(let track): "work-\(track.rawValue)"
        case .suggestion(let id): "suggestion-\(id.rawValue)"
        case .health: "health"
        case .review: "review"
        case .journal: "journal"
        case .identity: "identity"
        case .athleteProfile: "athlete-profile"
        case .work: "work"
        case .activityLegal: "activity-legal"
        case .activityCreative: "activity-creative"
        case .economyConversion: "economyConversion"
        case .household: "household"
        case .relocation: "relocation"
        case .assets: "assets"
        case .partner: "partner"
        case .family: "family"
        case .people: "people"
        case .prison: "prison"
        case .pressure(let pressure, let domain): "pressure-\(domain.rawValue)-\(pressure.id)"
        case .domain(let domain): "domain-\(domain.rawValue)"
        case .confirmNewLife: "new-life"
        #if DEBUG
        case .playtest: "playtest"
        #endif
        }
    }

}

private enum DashboardMoment {
    case event(PresentedEvent)
    case outcome(CommittedActionFeedback, promoted: Bool)
}

private struct ActionPreviewRequest: Identifiable {
    let action: DomainAction
    let target: PersonReference?
    var id: ActionID { action.id }
}

private struct LifeLogHeader: View {
    let state: LifeState
    @Environment(\.dossierStyle) private var dossier
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        if dossier {
            let layout = type.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 13))
            layout {
                PortraitPlaceholder(diameter: 44, appearance: state.character.appearance, age: state.character.age)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(state.character.displayName).font(DossierTheme.chapter).fixedSize(horizontal: false, vertical: true)
                    Text(roleLine).font(DossierTheme.detail)
                    let narrative = CurrentLifeNarrativeResolver.resolve(for: state)
                    Label(narrative.vibe.title, systemImage: narrative.vibe.symbol)
                        .font(.subheadline.weight(.semibold))
                }
                if !type.isAccessibilitySize {
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(state.character.displayName), \(roleLine), age \(state.character.age), \(NarrativeVibeResolver.resolve(state).title), \(CurrentLifeNarrativeResolver.resolve(for: state).chapter). View identity profile.")
            .accessibilityHint("Opens your profile")
        } else {
        HStack(spacing: 13) {
            PortraitPlaceholder(appearance: state.character.appearance, age: state.character.age)
            VStack(alignment: .leading, spacing: 3) {
                Text(state.character.displayName).font(.title2.weight(.heavy))
                Text(roleLine).font(.subheadline).foregroundStyle(.white.opacity(0.87))
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.bold()).opacity(0.7)
        }
        .contentShape(Rectangle())
        .lineLimit(1)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(state.character.displayName), \(roleLine)")
        .accessibilityHint("Opens your profile")
        }
    }

    private var roleLine: String {
        if state.prison.isIncarcerated {
            return state.prison.security?.title ?? "In custody"
        }
        if state.flags.attendsSchool {
            return "\(state.education.schoolYearTitle(for: state.character.age)) · School"
        }
        if let politics = state.career.politics, politics.active {
            return politics.office.title
        }
        if let occupation = state.career.occupation?.title {
            return occupation
        }
        return state.career.rankTitle
    }
}

private struct JournalHistoryRow: View {
    let entry: HistoryEntry
    let historicalCutoff: UInt64?
    var showsAge = true
    @Environment(\.dossierStyle) private var dossier

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if let cutoff = historicalCutoff, entry.id <= cutoff {
                    Text("Before economy update")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(showsAge ? "Age \(entry.age) · \(entry.headline)" : entry.headline)
                    .font(.subheadline.bold())
                if entry.isSilence {
                    Image(systemName: "moon.stars")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if let choiceTitle = entry.choiceTitle {
                Text("Chose: \(choiceTitle)").font(.caption.weight(.semibold))
            }
            Text(entry.detail)
                .font(dossier ? DossierTheme.body : .caption)
                .foregroundStyle(dossier ? DossierTheme.ink : .secondary)
            if !entry.deltas.lines.isEmpty {
                AdaptiveDeltaRow(deltas: YearSummarySystem.rankedImpacts(entry.deltas, limit: 3))
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Age \(entry.age). \(entry.headline). \(entry.detail). \(entry.deltas.semanticLines.map(\.directionDescription).joined(separator: ", "))")
    }
}

private struct PersonFocusPicker: View {
    @ObservedObject var simulator: LifeSimulator
    @Binding var selectedPerson: PersonReference?
    var showFaces = false
    var focusedSuggestions: [ActionSuggestion] = []
    var chooseSuggestion: ((ActionSuggestion) -> Void)? = nil
    @Environment(\.dossierStyle) private var dossier
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let people = DossierPersonVisual.focusOptions(in: simulator.state)
        VStack(alignment: .leading, spacing: 8) {
            Menu {
                Button("General") { selectedPerson = nil }
                ForEach(people) { person in
                    Button(person.reference == .partner ? person.name : "\(person.name) · \(person.role)") {
                        selectedPerson = person.reference
                    }
                }
            } label: {
                HStack {
                    Label("Focus", systemImage: "person.crop.circle")
                    Spacer(minLength: 8)
                    Text(selectedPerson.flatMap { simulator.state.name(for: $0) } ?? "General")
                        .fontWeight(.semibold)
                    Image(systemName: "chevron.down").font(.caption.weight(.semibold))
                }
                .font(.subheadline)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .frame(minHeight: 44)
                .foregroundStyle(dossier ? DossierTheme.ink : GamePalette.ink)
                .gameSurface()
            }
            .accessibilityIdentifier("Person Focus")
            .accessibilityValue(selectedPerson.flatMap { simulator.state.name(for: $0) } ?? "General")

            if type.isAccessibilitySize, !focusedSuggestions.isEmpty, let chooseSuggestion {
                SuggestedActionsRow(suggestions: focusedSuggestions, choose: chooseSuggestion)
            }
            if showFaces && !people.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 8) {
                        ForEach(people) { person in
                            DossierPersonFocusTile(person: person, selected: selectedPerson == person.reference) {
                                selectedPerson = selectedPerson == person.reference ? nil : person.reference
                            }
                        }
                    }.padding(.vertical, 2)
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("Person focus portraits")
            }
            if !type.isAccessibilitySize, !focusedSuggestions.isEmpty, let chooseSuggestion {
                SuggestedActionsRow(suggestions: focusedSuggestions, choose: chooseSuggestion)
            }
        }
        .onChange(of: people.map(\.reference)) { _, available in
            if let selectedPerson, !available.contains(selectedPerson) { self.selectedPerson = nil }
        }
    }
}

private struct LifeMomentOverlay: View {
    @Binding var moment: DashboardMoment?
    @ObservedObject var simulator: LifeSimulator
    var reduceMotion: Bool

    var body: some View {
        Group {
            switch moment {
            case .event(let event):
                DecisionMomentView(event: event, availability: { simulator.choiceAvailability($0, eventID: event.id) }, cue: DossierEventCue.resolve(event, state: simulator.state)) {
                    resolve($0, in: event)
                }.id(event.id)
            case .outcome(let receipt, let promoted):
                OutcomeDialog(receipt: receipt, promoted: promoted, state: simulator.state) { moment = nil }
            case nil: EmptyView()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Life Moment Popup")
        .transition(reduceMotion ? .opacity : .scale(scale: 0.96).combined(with: .opacity))
    }

    private func resolve(_ choice: EventChoiceID, in event: PresentedEvent) {
        guard simulator.state.pendingEvent?.id == event.id else { return }
        simulator.execute(choice)
        if simulator.state.isGameOver {
            moment = nil
        } else if let next = simulator.state.pendingEvent {
            moment = .event(next)
            announce(next.headline)
        } else {
            moment = nil
            if event.kind == .yearly, let summary = simulator.state.lastYearSummary {
                announce("Age \(summary.age). Year highlights in Life Story.")
            }
        }
    }

    private func announce(_ text: String) {
        if UIAccessibility.isVoiceOverRunning { UIAccessibility.post(notification: .announcement, argument: text) }
    }
}

private struct OutcomeDialog: View {
    let receipt: CommittedActionFeedback
    private var outcome: ActionOutcome { receipt.outcome }
    let promoted: Bool
    let state: LifeState
    let finish: () -> Void

    var body: some View {
        let negotiation = outcome.actionKey == ActionID.negotiateRaise.rawValue
        let promotion = outcome.actionKey == ActionID.pursuePromotion.rawValue
        GameDialog(fullScreen: true) {
            GameEmblem(symbol: promotion && promoted ? "trophy.fill" : negotiation || promotion ? "briefcase.fill" : "sparkles", size: 78)
            Text(negotiation || promotion ? "CAREER" : "LIFE UPDATE")
                .font(.caption.bold()).tracking(1.3).foregroundStyle(GamePalette.ocean)
            Text(outcome.headline).font(.title2.bold())
            Text(outcome.narrative).font(.subheadline).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 10) {
                if negotiation || promotion {
                    LabeledContent("Annual pay", value: MoneyText.exact(EconomyCalculator.projectedPay(state)))
                    Divider()
                    LabeledContent(negotiation ? "Leverage" : "Role", value: negotiation ? "\(state.career.negotiationLeverage)" : state.career.rankTitle)
                    LabeledContent("Burnout", value: "\(state.career.burnout)%")
                } else {
                    ForEach(outcome.impacts.prefix(3)) { impact in
                        Text(impact.change.map { "\(impact.label) \($0 > 0 ? "increased" : "decreased")" } ?? impact.label)
                    }
                }
                AdaptiveDeltaRow(deltas: YearSummarySystem.rankedImpacts(receipt.deltas, limit: 3), animate: true)
            }.font(.subheadline.bold()).padding(14).frame(maxWidth: .infinity).gameWash()
            Button("Continue", action: finish).buttonStyle(GamePrimary()).accessibilityIdentifier("Outcome Continue")
        }
    }
}

@MainActor
private func dossierConditions(for domain: Domain, simulator: LifeSimulator) -> [DomainPressure] {
    DossierConditions.visible(for: domain, state: simulator.state, pressures: simulator.pressures(for: domain))
}

private struct DomainActionSheet: View {
    let domain: Domain
    @ObservedObject var simulator: LifeSimulator
    @Binding var selectedPerson: PersonReference?
    let openSheet: (DashboardSheet) -> Void
    @Binding var decision: DomainAction?
    @Binding var previewAction: ActionPreviewRequest?
    let canExecute: () -> Bool
    var fullPage = false
    var banner: CommittedActionFeedback? = nil
    var bannerCashOnly = false
    @State private var executionGate = InstantExecutionGate()
    @State private var schoolPane: SchoolPane = .home
    @State private var actionJump = 0
    @Environment(\.dynamicTypeSize) private var type

    private enum SchoolPane: Hashable { case home, overview, team }

    private var highSchoolLanding: Bool {
        fullPage && domain == .school && simulator.state.education.phase == .highSchool
            && simulator.state.flags.attendsSchool && !simulator.state.prison.isIncarcerated
            && simulator.state.recovery == nil
    }

    var body: some View {
        let suggestions = DossierConditions.prioritized(
            simulator.suggestedActions(in: domain, focus: domain == .love ? selectedPerson : nil),
            for: dossierConditions(for: domain, simulator: simulator), domain: domain)
        let focusedSuggestions = fullPage && domain == .love && selectedPerson != nil && !simulator.state.prison.isIncarcerated
            ? suggestions : []
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                if fullPage {
                    Image(systemName: DossierTheme.symbol(for: domain, enrolled: simulator.state.flags.attendsSchool))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(DossierTheme.brandGold)
                        .accessibilityHidden(true)
                }
                Text(pageTitle)
                    .font(fullPage ? DossierTheme.chapter : .title.bold())
                    .foregroundStyle(fullPage ? DossierTheme.onDark : GamePalette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("Domain title")
                Spacer(minLength: 4)
                if fullPage && domain != .play && !highSchoolLanding && !simulator.visibleActions(in: domain).isEmpty {
                    Button { actionJump += 1 } label: {
                        Label("Actions", systemImage: "bolt.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DossierTheme.onDark)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Jump to domain actions")
                    .accessibilityHint("Moves to the available action list")
                }
                if !fullPage { GameClose().buttonStyle(.plain) }
            }
            .padding(.horizontal, 18).padding(.top, fullPage ? 8 : 0).padding(.bottom, fullPage ? 12 : 6)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .background((fullPage ? DossierTheme.dark : Color.clear).ignoresSafeArea(edges: .top))
            if fullPage, let banner {
                CommittedFeedbackCard(receipt: banner, cashOnly: bannerCashOnly)
                    .id(banner.id)
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .allowsHitTesting(false)
            }
            if domain == .play {
                ActivityHubView(simulator: simulator, selectedPerson: $selectedPerson,
                                openSheet: openSheet, previewAction: $previewAction,
                                canExecute: canExecute, feedback: banner)
            } else if highSchoolLanding {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        highSchoolContent
                    }
                    .padding()
                    .padding(.bottom, 12)
                }
                .id(schoolPane)
                .clearsDossierDock()
                .accessibilityIdentifier("School content")
                .onChange(of: simulator.state.athlete.isActive) { _, active in
                    if !active && schoolPane == .team { schoolPane = .home }
                }
            } else {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DossierTheme.spacing) {
                    if fullPage || domain == .health {
                        domainOverview
                    }
                    schoolContext
                    if fullPage && domain == .school && simulator.state.flags.attendsSchool && !simulator.state.education.college.isEnrolled {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Focus").font(.caption.weight(.semibold)).foregroundStyle(DossierTheme.teal)
                            Text(simulator.state.education.commitment?.title ?? simulator.state.lifeStage.focusLine)
                                .font(DossierTheme.heading)
                            Text("Age \(simulator.state.character.age) · \(simulator.state.lifeStage.title)")
                                .font(DossierTheme.detail).foregroundStyle(DossierTheme.muted)
                        }.dossierSurface(emphasized: true)
                    }
                    if fullPage && domain == .love && !simulator.state.prison.isIncarcerated {
                        PersonFocusPicker(simulator: simulator, selectedPerson: $selectedPerson, showFaces: true)
                    }
                    if domain != .school || !simulator.state.education.college.isEnrolled {
                        glance
                    }
                    if domain == .love && (!fullPage || simulator.state.prison.isIncarcerated) {
                        PersonFocusPicker(simulator: simulator, selectedPerson: $selectedPerson)
                    }
                    if !fullPage && domain != .health {
                        let pressures = dossierConditions(for: domain, simulator: simulator)
                        if !pressures.isEmpty {
                            DossierConditionRows(pressures: pressures) { openSheet(.pressure($0, domain)) }
                                .dossierSurface()
                        }
                    }
                    let actionSuggestions = focusedSuggestions.isEmpty ? suggestions : focusedSuggestions
                    if !actionSuggestions.isEmpty {
                        SuggestedActionsRow(suggestions: actionSuggestions, choose: executeSuggestion)
                    }
                    InstantActionGrid(
                        domain: domain,
                        simulator: simulator,
                        availabilityFor: { action in
                            simulator.availability(for: .registered(action.id, target: target(for: action)))
                        },
                        onTap: perform,
                        onLongPress: showPreview
                    )
                    .id("domain-instant-actions")
                    if fullPage && simulator.visibleActions(in: domain).isEmpty {
                        Text("No actions available in this chapter.").font(DossierTheme.body)
                            .dossierSurface()
                    }
                }
                .padding()
            }
            .clearsDossierDock()
            .onChange(of: actionJump) { _, _ in
                proxy.scrollTo("domain-instant-actions", anchor: .top)
            }
            }
            }
        }
    }

    private var domainOverview: some View {
        DossierOverviewStrip(metrics: DossierOverview.metrics(for: domain, state: simulator.state),
                             pressures: dossierConditions(for: domain, simulator: simulator),
                             cashAmount: domain == .cash ? simulator.state.cash : nil,
                             promotionOpportunity: promotionOpportunity,
                             feedback: banner,
                             onCondition: { openSheet(.pressure($0, domain)) })
    }

    private var promotionOpportunity: (() -> Void)? {
        let state = simulator.state
        let career = state.career
        guard domain == .school, !state.flags.attendsSchool, !state.education.college.isEnrolled,
              !state.education.recovery.isActive, career.careerClass == .normal,
              career.level == .entry || career.level == .established,
              simulator.availability(for: .registered(.pursuePromotion)) == .available else { return nil }
        let requirements = CareerCatalog.promotionRequirements(for: career.occupation ?? .officeAdministrator,
                                                               advancingFrom: career.level)
        guard career.performance >= requirements.performance, career.skill >= requirements.skill,
              career.credentialProgress >= requirements.credentialProgress else { return nil }
        return { perform(DomainActionRegistry.action(for: .pursuePromotion)) }
    }

    private static let teamActions: Set<ActionID> = [
        .extraPractice, .filmStudy, .strengthWork, .playForCoach, .protectAthleteBody, .balanceSportsAndSchool
    ]

    @ViewBuilder
    private var highSchoolContent: some View {
        let state = simulator.state
        let actions = simulator.visibleActions(in: .school)
        if schoolPane != .home {
            Button { schoolPane = .home } label: {
                Label("Back to school", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("School home")
        }
        switch schoolPane {
        case .home:
            domainOverview
            Button { schoolPane = .overview } label: {
                GameRow(icon: "graduationcap.fill",
                        title: state.education.schoolYearTitle(for: state.character.age),
                        detail: state.education.commitment?.title ?? "Choose your focus",
                        hint: "Overview")
                    .dossierSurface()
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("School overview")
            .accessibilityHint("Opens school relationships and commitments")

            let choices = actions.filter { !Self.teamActions.contains($0.id) }
            let sharedLock = sharedLockReason(for: choices)
            if let sharedLock {
                Text(sharedLock)
                    .font(DossierTheme.detail)
                    .foregroundStyle(DossierTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("Shared lock reason")
            }
            if state.athlete.isActive {
                Button { schoolPane = .team } label: {
                    DossierActionRow(title: state.athlete.sport?.title ?? "School team",
                        symbol: "figure.run",
                        detail: "\(state.athlete.teamRole.title) · Skill \(state.athlete.skill)",
                        availability: .available, preview: false)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("School team")
                .accessibilityHint("Opens team practice and scouting")
            } else if let chooseSport = actions.first(where: { $0.id == .chooseSchoolSport }) {
                schoolActionRow(chooseSport, sharedLockReason: sharedLock)
            }
            let suggestions = DossierConditions.prioritized(simulator.suggestedActions(in: .school),
                for: dossierConditions(for: .school, simulator: simulator), domain: .school)
            if !suggestions.isEmpty {
                SuggestedActionsRow(suggestions: suggestions, choose: executeSuggestion)
            }
            Text("School actions")
                .font(DossierTheme.heading)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 8) {
                ForEach(actions.filter { !Self.teamActions.contains($0.id) && $0.id != .chooseSchoolSport }) { action in
                    schoolActionRow(action, sharedLockReason: sharedLock)
                }
            }
        case .overview:
            HighSchoolOverview(state: state)
        case .team:
            if state.athlete.isActive {
                AthleteHighSchoolCard(state: state) { openSheet(.athleteProfile) }
                Text("Team actions").font(DossierTheme.heading).accessibilityAddTraits(.isHeader)
                VStack(spacing: 8) {
                    ForEach(actions.filter { Self.teamActions.contains($0.id) }) { action in
                        schoolActionRow(action)
                    }
                }
            }
        }
    }

    private func sharedLockReason(for actions: [DomainAction]) -> String? {
        let reasons = actions.compactMap { simulator.availability(for: .registered($0.id)).reason }
        guard let first = reasons.first, reasons.count >= 2, reasons.allSatisfy({ $0 == first }) else { return nil }
        return first
    }

    private func schoolActionRow(_ action: DomainAction, sharedLockReason: String? = nil) -> some View {
        let availability = simulator.availability(for: .registered(action.id))
        let suppress = sharedLockReason != nil && availability.reason == sharedLockReason
        return InstantActionCard(action: action, availability: availability,
            previewMode: false, activityStatus: AdaptiveActivityCadence.status(for: action.id, in: simulator.state),
            disabled: simulator.state.pendingEvent != nil || simulator.state.isGameOver,
            suppressLockDetail: suppress) {
                if availability == .available { perform(action) } else { showPreview(action) }
            } onLongPress: { showPreview(action) }
    }

    private func perform(_ action: DomainAction) {
        guard canExecute(), executionGate.begin(key: action.id.rawValue) else { return }
        defer { executionGate.end() }
        if action.id == .negotiateRaise || action.id == .pursuePromotion {
            decision = action
            return
        }
        _ = simulator.execute(.registered(action.id, target: target(for: action)))
    }

    private func showPreview(_ action: DomainAction) {
        guard canExecute() else { return }
        previewAction = ActionPreviewRequest(action: action, target: target(for: action))
    }

    private func executeSuggestion(_ suggestion: ActionSuggestion) {
        guard canExecute(), executionGate.begin(key: suggestion.request.key) else { return }
        defer { executionGate.end() }
        _ = simulator.execute(suggestion.request)
    }

    private var pageTitle: String {
        guard fullPage, domain == .school else {
            return domain.displayTitle(attendsSchool: simulator.state.flags.attendsSchool)
        }
        return DossierDestination.schoolTitle(in: simulator.state)
    }

    private func target(for action: DomainAction) -> PersonReference? {
        guard domain == .love || domain == .play else { return nil }
        switch selectedPerson {
        case .some(.partner): return .partner
        case .some(.cast) where action.id == .reachOut || action.id == .seeFriends: return selectedPerson
        case .some(.child) where action.isContextualOnly: return selectedPerson
        default: return nil
        }
    }

    @ViewBuilder private var glance: some View {
        if domain == .health {
            HealthOverview(state: simulator.state, showsMetrics: false)
        } else if domain == .school && !simulator.state.flags.attendsSchool {
            let showsSummary = !fullPage || simulator.state.education.recovery.isActive
            if showsSummary {
                CareerSummary(state: simulator.state, showsMetrics: !fullPage)
            }
            VStack(spacing: 0) {
                Button { openSheet(.work) } label: {
                    GameRow(
                        icon: "briefcase.fill",
                        title: "My job",
                        detail: showsSummary ? nil : "\(MoneyText.exact(EconomyCalculator.projectedPay(simulator.state)))/yr · \(simulator.state.career.tenure) years",
                        hint: simulator.state.career.rankTitle
                    )
                }.accessibilityIdentifier("Work Glance Card")
                Divider().padding(.leading, 56)
                Button { openSheet(.workTrack(.normal)) } label: {
                    GameRow(icon: "magnifyingglass", title: "Find or change jobs")
                }
                Divider().padding(.leading, 56)
                Button { openSheet(.workTrack(.special)) } label: {
                    GameRow(icon: "sparkles", title: "Special careers")
                }
                Divider().padding(.leading, 56)
                Button { openSheet(.workTrack(.diamond)) } label: {
                    GameRow(icon: "crown.fill", title: "Diamond careers")
                }
            }.buttonStyle(.plain).gameSurface()
        } else if domain == .school {
            let state = simulator.state
            HStack(spacing: 12) {
                GameEmblem(symbol: "graduationcap.fill")
                VStack(alignment: .leading, spacing: 5) {
                    Text(state.education.college.isEnrolled ? "College" : state.education.schoolYearTitle(for: state.character.age)).font(.headline)
                    if !fullPage { GameMeter(title: "Smarts", value: state.stats.school) }
                }
            }.padding(14).gameWash()
        } else if domain == .play {
            HStack(spacing: 14) {
                GameEmblem(symbol: "bolt.fill")
                VStack(alignment: .leading, spacing: 6) {
                    Text("Time for yourself").font(.headline)
                    GameMeter(title: "Fun", value: simulator.state.stats.play)
                }
            }.padding(14).gameWash()
        } else if domain == .cash {
            CashGlanceCards(
                state: simulator.state,
                showsOverview: !fullPage,
                openWork: { openSheet(.work) },
                openHousehold: { openSheet(.household) },
                openAssets: { openSheet(.assets) },
                openMove: { openSheet(.relocation) }
            )
        } else if domain == .love, simulator.state.prison.isIncarcerated {
            PrisonContactAccessCard(state: simulator.state) { openSheet(.prison) }
        } else if domain == .love {
            LoveGlanceCards(
                state: simulator.state,
                openPartner: { openSheet(.partner) },
                openFamily: { openSheet(.family) },
                openPeople: { openSheet(.people) }
            )
        }
    }

    @ViewBuilder private var schoolContext: some View {
        if domain == .school, simulator.state.education.college.isEnrolled {
            CollegeFoundationView(state: simulator.state, showsMetrics: !fullPage)
        } else if domain == .school, simulator.state.education.recovery.isActive {
            EducationRecoveryFoundationView(state: simulator.state, showsMetrics: !fullPage)
        } else if domain == .school,
                  simulator.state.lifeStage == .launch,
                  simulator.state.education.hasSchoolLegacy {
            HighSchoolFoundationView(state: simulator.state)
        }
        if domain == .school, simulator.state.athlete.isActive {
            AthleteHighSchoolCard(state: simulator.state) { openSheet(.athleteProfile) }
        }
        if domain == .school, simulator.state.education.phase == .highSchool {
            HighSchoolOverview(state: simulator.state)
        }
    }

}

/// Category navigation is local presentation state. All action requests and
/// previews enter the same simulator and dashboard feedback pipeline as before.
private struct ActivityHubView: View {
    @ObservedObject var simulator: LifeSimulator
    @Binding var selectedPerson: PersonReference?
    let openSheet: (DashboardSheet) -> Void
    @Binding var previewAction: ActionPreviewRequest?
    let canExecute: () -> Bool
    var feedback: CommittedActionFeedback? = nil
    @State private var selectedCategory: ActivityCategory?
    @State private var hobbyPreview: ActivityRoute?
    @Environment(\.dynamicTypeSize) private var type
    @State private var previewMode = false
    @State private var executionGate = InstantExecutionGate()

    var body: some View {
        let pages = ActivityCatalog.pages(in: simulator.state)
        let page = pages.first { $0.category == selectedCategory }
        ScrollView {
            VStack(alignment: .leading, spacing: DossierTheme.spacing) {
                if let page {
                    categoryContent(page)
                } else {
                    DossierOverviewStrip(metrics: DossierOverview.metrics(for: .play, state: simulator.state),
                                         pressures: dossierConditions(for: .play, simulator: simulator),
                                         feedback: feedback,
                                         onCondition: { openSheet(.pressure($0, .play)) })
                    homeContent(pages)
                }
            }
            .padding()
            .padding(.bottom, 16)
        }
        .clearsDossierDock()
        .id(page?.id ?? "activity-home")
        .accessibilityIdentifier("Activities content")
        .alert(item: $hobbyPreview) { route in
            Alert(title: Text(route.title),
                  message: Text(route == .independentMusic ? "Make a home recording and develop experience. No guaranteed income." : "Develop sporting experience with a small physical cost."),
                  primaryButton: .default(Text("Continue")) {
                      if let request = route.request() { execute(request) }
                  }, secondaryButton: .cancel())
        }
        .onChange(of: pages.map(\.id)) { _, ids in
            if let selectedCategory, !ids.contains(selectedCategory.id) {
                self.selectedCategory = nil
                selectedPerson = nil
            }
        }
    }

    @ViewBuilder
    private func homeContent(_ pages: [ActivityCategoryPage]) -> some View {
        opportunityContent()
        let registeredIDs = Set(pages.flatMap(\.routes).compactMap { route -> ActionID? in
            guard case .registered(let id) = route else { return nil }
            return id
        })
        let suggestions = simulator.suggestedActions(in: .play).filter { suggestion in
            guard case .registered(let id, _) = suggestion.request else { return false }
            return registeredIDs.contains(id)
        }
        if pages.isEmpty {
            Text("No activities available in this chapter.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .dossierSurface()
        } else {
            ActivityDirectoryLayout(columns: type.isAccessibilitySize ? 1 : 2, spacing: 10) {
                ForEach(pages) { page in
                    Button {
                        guard canExecute() else { return }
                        selectedPerson = nil
                        previewMode = false
                        if page.category != .crime, page.routes.count == 1,
                           let route = page.routes.first, route.request() == nil {
                            openDetail(route)
                        } else {
                            selectedCategory = page.category
                        }
                    } label: {
                        ActivityCategoryTile(category: page.category)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(page.category.title). \(page.category.blurb)")
                    .accessibilityIdentifier("Activity category \(page.id)")
                    .accessibilityHint("Opens activities in this category")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("Activity category grid")
        }
        if !suggestions.isEmpty {
            SuggestedActionsRow(suggestions: Array(suggestions.prefix(3))) { suggestion in
                execute(suggestion.request)
            }
        }
    }

    @ViewBuilder
    private func opportunityContent() -> some View {
        let state = simulator.state
        if let offer = state.career.activityOpportunities?.pending,
           state.character.age < offer.expiresAge {
            VStack(alignment: .leading, spacing: 8) {
                Text(offer.kind.title).font(.headline)
                Text(offer.kind.detail).font(.subheadline)
                Text("Open until age \(offer.expiresAge)").font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button(offer.kind == .sport ? "Attend tryout" : "Accept invitation") {
                        execute(.domain(.activityOpportunity(offer.id, true)))
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(simulator.availability(for: .domain(.activityOpportunity(offer.id, true))) != .available)
                    Button("Decline") { execute(.domain(.activityOpportunity(offer.id, false))) }
                        .buttonStyle(.bordered)
                        .disabled(simulator.availability(for: .domain(.activityOpportunity(offer.id, false))) != .available)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12).gameWash()
        }
        ForEach([ActivityOpportunityKind.music, .business], id: \.self) { kind in
            if ActivityOpportunitySystem.hasAccess(kind, in: state) {
                let id: ActionID = kind == .music ? .pursuePerformanceCareer : .pursueSpecialCareer
                let request = ActionRequest.registered(id)
                let availability = simulator.availability(for: request)
                Button {
                    preview(DomainActionRegistry.action(for: id), request: request)
                } label: {
                    DossierActionRow(title: kind == .music ? "Enter performance career" : "Start a company",
                                     symbol: "briefcase.fill",
                                     detail: availability.reason ?? "Earned pathway · Changes your current career",
                                     availability: availability, preview: true)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func categoryContent(_ page: ActivityCategoryPage) -> some View {
        HStack(alignment: .center) {
            Button {
                selectedCategory = nil
                selectedPerson = nil
                previewMode = false
            } label: {
                Label("All activities", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("All activities")
            Spacer()
        }
        Text(page.category.title)
            .font(DossierTheme.heading)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("Activity category title")
        if page.category == .crime {
            crimeActions
        } else {
        if page.category == .wellness, simulator.state.athlete.sport != nil, simulator.state.recovery == nil {
            AthleteHighSchoolCard(state: simulator.state) { openSheet(.athleteProfile) }
        }
        if page.category == .income, let record = simulator.state.finance.economy.sideWork {
            VStack(alignment: .leading, spacing: 4) {
                Text("Side work record").font(.headline)
                Text("\(record.commitments) paid \(record.commitments == 1 ? "commitment" : "commitments") · \(record.yearsActive) active \(record.yearsActive == 1 ? "year" : "years")")
                Text("Experience: \(record.proficiency >= 65 ? "Established" : record.proficiency >= 25 ? "Developing" : "Starting out")")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
        }
        if page.category == .creative, let record = simulator.state.career.musicHobby {
            Text("Independent music · \(record.level) · \(record.activeYears) active years")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        if page.category == .wellness, let record = simulator.state.athlete.recreationalRecord {
            Text("Recreational sport · \(record.level) · \(record.activeYears) active years")
                .font(.subheadline).foregroundStyle(.secondary)
            if ActivityOpportunitySystem.hasAccess(.sport, in: simulator.state) {
                Label("Amateur club member", systemImage: "sportscourt.fill").font(.subheadline)
            }
        }
        if page.category == .social {
            PersonFocusPicker(simulator: simulator, selectedPerson: $selectedPerson)
        }
        Toggle(isOn: $previewMode) {
            Label("Preview", systemImage: "eye").font(.subheadline.weight(.semibold))
        }
        .frame(minHeight: 44)
        .accessibilityIdentifier("Preview actions")
        .accessibilityLabel("Preview actions")
        VStack(spacing: 8) {
            ForEach(page.routes) { route in
                if case .registered(let id) = route, let request = route.request(focus: selectedPerson) {
                    let action = DomainActionRegistry.action(for: id)
                    let availability = simulator.availability(for: request)
                    InstantActionCard(action: action, availability: availability,
                                      previewMode: previewMode,
                                      activityStatus: AdaptiveActivityCadence.status(for: action.id, in: simulator.state),
                                      disabled: simulator.state.pendingEvent != nil || simulator.state.isGameOver) {
                        if previewMode || availability != .available || ActivityContentPack.requiresPreview(action) {
                            preview(action, request: request)
                        } else {
                            execute(request)
                        }
                    } onLongPress: {
                        preview(action, request: request)
                    }
                } else if let request = route.request() {
                    let availability = simulator.availability(for: request)
                    Button {
                        if previewMode { hobbyPreview = route } else { execute(request) }
                    } label: {
                        DossierActionRow(title: route.title, symbol: page.category.symbol,
                                         detail: availability.reason ?? (route == .independentMusic ? "Home recording · Experience" : "Sporting experience · Physical effort"),
                                         availability: availability, preview: previewMode)
                    }
                    .buttonStyle(.plain)
                    .disabled(availability != .available)
                    .accessibilityIdentifier(route.title)
                } else {
                    Button { openDetail(route) } label: {
                        DossierActionRow(title: route.title, symbol: page.category.symbol,
                                         detail: "Open details", availability: .available, preview: false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        }
    }

    @ViewBuilder
    private var crimeActions: some View {
        let operations = simulator.availableSoloCrimeOperations()
        let state = simulator.state
        if !state.legal.cases.isEmpty {
            Button { openSheet(.activityLegal) } label: {
                DossierActionRow(title: "Legal cases", symbol: "exclamationmark.shield.fill",
                                 detail: "\(state.legal.cases.count) on record",
                                 availability: .available, preview: false)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("Activity legal cases")
        }
        if operations.isEmpty {
            Text(simulator.criminalCareerSnapshot().blocker ?? "No activities available right now.")
                .font(.subheadline).foregroundStyle(.secondary)
                .dossierSurface()
        } else {
            VStack(spacing: 8) {
                ForEach(operations) { operation in
                    let request = ActionRequest.domain(.soloCrime(operation))
                    let availability = simulator.availability(for: request)
                    let risk = simulator.soloCrimeRisk(operation).total
                    let riskLabel = risk >= 65 ? "High legal risk" : (risk >= 35 ? "Moderate legal risk" : "Lower legal risk")
                    Button { execute(request) } label: {
                        DossierActionRow(title: operation.title, symbol: "exclamationmark.shield",
                                         detail: riskLabel, availability: availability, preview: false)
                    }
                    .buttonStyle(.plain)
                    .disabled(availability != .available || !canExecute())
                    .accessibilityLabel(operation.title)
                    .accessibilityValue(availability.reason ?? riskLabel)
                    .accessibilityIdentifier("Crime activity \(operation.rawValue)")
                    .accessibilityHint(availability == .available ? "Attempts this activity immediately" : "Unavailable")
                }
            }
        }
    }

    private func execute(_ request: ActionRequest) {
        guard canExecute(), simulator.availability(for: request) == .available,
              executionGate.begin(key: request.key) else { return }
        defer { executionGate.end() }
        _ = simulator.execute(request)
    }

    private func preview(_ action: DomainAction, request: ActionRequest) {
        guard canExecute(), case .registered(_, let target) = request else { return }
        previewAction = ActionPreviewRequest(action: action, target: target)
    }

    private func openDetail(_ route: ActivityRoute) {
        guard canExecute() else { return }
        switch route {
        case .criminalDetail: selectedCategory = .crime
        case .creativeDetail: openSheet(.activityCreative)
        case .prisonDetail: openSheet(.prison)
        case .registered, .independentMusic, .recreationalSport: break
        }
    }
}

private struct ActivityCategoryTile: View {
    let category: ActivityCategory

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Image(systemName: category.symbol)
                    .font(.title3.weight(.semibold))
                    .frame(minHeight: 24)
                    .foregroundStyle(DossierTheme.teal)
                    .accessibilityHidden(true)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DossierTheme.muted)
                    .accessibilityHidden(true)
            }
            Text(category.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DossierTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(category.blurb)
                .font(.caption)
                .foregroundStyle(DossierTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 66, maxHeight: .infinity, alignment: .topLeading)
        .dossierSurface()
        .contentShape(Rectangle())
    }
}

private struct SuggestedActionsRow: View {
    let suggestions: [ActionSuggestion]
    let choose: (ActionSuggestion) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Suggested")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            ForEach(suggestions) { suggestion in
                Button { choose(suggestion) } label: {
                    GameRow(icon: "arrow.turn.down.right", title: suggestion.title, detail: suggestion.reason)
                        .dossierSurface()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("Suggested Action \(suggestion.request.key)")
                .accessibilityLabel("Suggested, \(suggestion.title)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Suggested Actions")
    }
}

// MARK: - Essential-life glance and disclosure

private struct ContinuityCard: View {
    let threads: [LifeThread]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("Still shaping this life", systemImage: "arrow.trianglehead.2.clockwise.rotate.90")
                    .font(.headline)
                Spacer()
                Text("\(threads.count) active")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            ForEach(threads.prefix(3)) { thread in
                HStack(alignment: .top, spacing: 9) {
                    Circle()
                        .fill(thread.intensity >= 5 ? Color.red : Color.orange)
                        .frame(width: 8, height: 8)
                        .padding(.top, 5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(thread.headline)
                            .font(.subheadline.weight(.semibold))
                        Text(threadLine(thread))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(12)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Continuity Card")
    }

    private func threadLine(_ thread: LifeThread) -> String {
        let destination = thread.target.map(domainTitle) ?? "Life"
        let status = thread.resolution == .stabilizing ? "stabilizing" : "active"
        return "\(destination) · \(status) · \(thread.yearsRemaining)y window"
    }

    private func domainTitle(_ domain: ConsequenceDomain) -> String {
        switch domain {
        case .education: "Education"
        case .career: "Career"
        case .finance: "Money"
        case .relationships: "Relationships"
        case .family: "Family"
        case .health: "Health"
        case .assets: "Assets"
        case .legal: "Legal"
        case .world: "World"
        case .identity: "Identity"
        }
    }
}

private struct EssentialGlanceCard: View {
    let title: String
    let value: String
    let detail: String
    let symbol: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            GameRow(icon: symbol, title: title, detail: value + (detail.isEmpty ? "" : " · " + detail))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("\(title) Glance Card")
    }
}

private struct PrisonGlanceCard: View {
    let state: LifeState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "lock.square.fill")
                    .font(.title2)
                    .foregroundStyle(.red)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Inside: \(state.prison.security?.title ?? "Prison")")
                        .font(.headline)
                    Text("\(state.prison.sentenceYearsRemaining)y left · \(state.prison.contactAccess)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if state.prison.informantOffered {
                        Text("Federal offer waiting")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("Prison Glance Card")
    }
}

private struct PrisonContactAccessCard: View {
    let state: LifeState
    let openPrison: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Contact is restricted", systemImage: "phone.down.fill")
                .font(.headline)
            Text(state.prison.contactAccess + ". Family, partner, and outside contacts are no longer a normal action surface.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Review prison access", action: openPrison)
                .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("Prison Contact Restriction")
    }
}

private struct PrisonDetailView: View {
    @ObservedObject var simulator: LifeSimulator
    @Environment(\.gameDismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let security = simulator.state.prison.security {
                    Section("Sentence") {
                        LabeledContent("Facility", value: security.title)
                        LabeledContent("Time left", value: "\(simulator.state.prison.sentenceYearsRemaining) years")
                        LabeledContent("Medical access", value: security.medicalAccess.rawValue.capitalized)
                        LabeledContent("Conjugal visits", value: security.canReceiveConjugalVisit ? "Available when approved" : "Not available")
                    }
                }
                Section("Power inside") {
                    LabeledContent("Gang role", value: simulator.state.prison.gangRole.title)
                    LabeledContent("Gang influence", value: "\(simulator.state.prison.gangInfluence)")
                    LabeledContent("Prison influence", value: "\(simulator.state.prison.prisonInfluence)")
                    LabeledContent("Gang loyalty", value: "\(simulator.state.prison.gangLoyalty)")
                    Text(simulator.state.prison.canManageGang
                         ? "Your role still gives you a narrow line to the gang. Every year inside tests that line."
                         : "The institution has cut most of your outside authority.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Inside network") {
                    LabeledContent("Prison notoriety", value: "\(simulator.state.prison.prisonNotoriety)")
                    LabeledContent("Mental strain", value: "\(simulator.state.prison.mentalStrain)")
                    LabeledContent("Medical debt", value: "$\(simulator.state.prison.medicalDebt)")
                    LabeledContent("Prison work", value: simulator.state.prison.prisonJob ?? "None")
                    LabeledContent("Protection", value: simulator.state.prison.protectionYearsRemaining > 0 ? "Active" : "None")
                    if simulator.state.prison.isInformant {
                        LabeledContent("Informant status", value: simulator.state.prison.informantExposed ? "Exposed" : "Hidden")
                    }
                    HStack {
                        Button("Fight") { _ = simulator.execute(.domain(.prison(.fight, nil))) }
                        Button("Pay protection") { _ = simulator.execute(.domain(.prison(.payForProtection, nil))) }
                            .disabled(simulator.state.cash < (simulator.state.prison.prisonGangMember ? 180 : 300))
                    }
                    HStack {
                        Button(simulator.state.prison.prisonJob == nil ? "Take prison job" : "Leave prison job") { _ = simulator.execute(.domain(.prison(.takePrisonJob, nil))) }
                        Button("Medical care") { _ = simulator.execute(.domain(.prison(.requestMedicalCare, nil))) }
                        Button("Call family") { _ = simulator.execute(.domain(.prison(.contactFamily, nil))) }
                    }
                    if simulator.state.prison.security?.canReceiveConjugalVisit == true {
                        Button("Request conjugal visit") { _ = simulator.execute(.domain(.prison(.conjugalVisit, nil))) }
                    }
                    ForEach(simulator.state.prison.inmates) { inmate in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(inmate.name).font(.headline)
                            Text("\(inmate.disposition.rawValue.capitalized) · rapport \(inmate.rapport) · hostility \(inmate.hostility)")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button("Friend") { _ = simulator.execute(.domain(.prison(.buildFriendship, inmate.id))) }
                                Button("Recruit") { _ = simulator.execute(.domain(.prison(.recruit, inmate.id))) }
                                Button("Protect me") { _ = simulator.execute(.domain(.prison(.askForProtection, inmate.id))) }
                            }
                            .font(.caption)
                        }
                    }
                }
                if let path = simulator.state.career.criminalPath, path.isOrganization {
                    Section("Organization continuity") {
                        LabeledContent("Organization", value: path.gangName ?? "Unnamed crew")
                        LabeledContent("Acting leader", value: path.specialists.first(where: { $0.id == path.actingLeaderID })?.name ?? "Being selected")
                        LabeledContent("Outside morale", value: "\(path.organizationMorale)")
                        LabeledContent("Prison orders", value: "\(simulator.state.prison.commandsRemaining)/\(simulator.state.prison.commandCapacity) remaining")
                        LabeledContent("Communication security", value: "\(simulator.state.prison.communicationSecurity)%")
                        Text(path.organizationAbsent
                             ? "The organization is running from saved plans while you are inside. Leadership competence changes cash flow and stability."
                             : "The organization is not currently marked absent.")
                            .font(.caption).foregroundStyle(.secondary)
                        if simulator.state.prison.canManageGang {
                            HStack {
                                Button("Reassure crew") {
                                    _ = simulator.execute(.domain(.prisonCommand(.reassureCrew, nil)))
                                }
                                Button("Fund $500") {
                                    _ = simulator.execute(.domain(.prisonCommand(.fundOrganization, nil)))
                                }
                                .disabled(simulator.state.cash < 500)
                            }
                            ForEach(path.plans) { plan in
                                Button("Authorize \(plan.operation.title)") {
                                _ = simulator.execute(.domain(.prisonCommand(.authorizePlan, plan.id)))
                                }
                            }
                            Button("Send $200 support outside") {
                                _ = simulator.execute(.domain(.prisonSupport))
                            }
                            .disabled(simulator.state.cash < 200)
                            ForEach(path.specialists.filter(\.isAvailable)) { specialist in
                                Button("Appoint \(specialist.name) as acting leader") {
                                    _ = simulator.execute(.domain(.appointActingLeader(specialist.id)))
                                }
                            }
                        }
                    }
                }
                if simulator.state.prison.informantOffered {
                    Section("A dangerous choice") {
                        Text("Federal agents are offering protection and information in exchange for cooperation. Taking it may save you inside, but your gang will see the move as a flip.")
                            .font(.subheadline)
                        Button("Become a federal informant", role: .destructive) {
                            simulator.execute(.domain(.prisonInformant(true)))
                        }
                        Button("Refuse for now") { simulator.execute(.domain(.prisonInformant(false))) }
                    }
                }
            }
            .gameTitle("Prison")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { GameClose() } }
        }
    }
}

private struct CashGlanceCards: View {
    let state: LifeState
    var showsOverview = true
    let openWork: () -> Void
    let openHousehold: () -> Void
    let openAssets: () -> Void
    let openMove: () -> Void
    @Environment(\.dossierStyle) private var dossier
    var body: some View {
        let monthly = EconomyCalculator.forecast(state).detail.expectedNet / 12
        VStack(alignment: .leading, spacing: 12) {
            if showsOverview {
            HStack(spacing: 12) {
                GameEmblem(symbol: "wallet.bifold.fill", size: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Available cash").font(.caption.bold())
                        .accessibilityIdentifier("Overview Cash")
                    CashCountingText(amount: state.cash)
                        .font(.title2.bold())
                        .foregroundStyle(state.cash < 0 ? Color.red : .primary)
                        .accessibilityIdentifier("Money cash balance")
                    Text("Monthly forecast: \(monthly > 0 ? "+" : "")\(MoneyText.exact(monthly))/mo")
                        .font(.subheadline.weight(.medium))
                        .accessibilityIdentifier("Overview Monthly net")
                        .foregroundStyle(monthly < 0 ? (dossier ? DossierTheme.rust : .red) : monthly > 0 ? (dossier ? DossierTheme.teal : .green) : .primary)
                    Text("Debt \(MoneyText.exact(state.totalDebt))")
                        .font(.caption).foregroundStyle(.secondary)
                        .accessibilityIdentifier("Overview Debt")
                }
                Spacer(minLength: 0)
            }.padding(14).gameWash()
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("Domain overview")
            }
            VStack(spacing: 0) { cards }.gameSurface()
        if let shortcut = careerShortcutTitle {
            Button(shortcut, action: openWork)
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("Career Track Shortcut")
        }
        }
    }

    private var careerShortcutTitle: String? {
        if let politics = state.career.politics {
            if politics.active, politics.office == .president { return "Open Diamond career" }
            if politics.active { return "Open \(politics.office.title)" }
            if politics.highestOffice == .president { return "Open Diamond career" }
            return "Open Special career"
        }
        switch state.career.careerClass {
        case .diamond: return "Open Diamond career"
        case .special: return "Open Special career"
        default: return nil
        }
    }

    @ViewBuilder private var cards: some View {
        EssentialGlanceCard(
            title: "Work",
            value: state.career.lawEnforcement.map { LawEnforcementSystem.glanceValue($0) }
                ?? state.career.politics.flatMap { $0.active ? $0.office.title : nil }
                ?? state.career.rankTitle,
            detail: state.career.lawEnforcement.map { LawEnforcementSystem.glanceDetail($0) }
                ?? state.career.politics.map { politics in
                    politics.active
                        ? "Approval \(politics.approval)% · Burnout \(politics.burnout)% · \(MoneyText.exact(EconomyCalculator.projectedPay(state)))/yr"
                        : "Former officeholder · \(MoneyText.exact(EconomyCalculator.projectedPay(state)))/yr"
                }
                ?? "\(state.career.occupation?.title ?? "Choose an occupation") · \(MoneyText.exact(EconomyCalculator.projectedPay(state)))/yr",
            symbol: "briefcase.fill",
            action: openWork
        )
        Divider().padding(.leading, 56)
        EssentialGlanceCard(title: "Household", value: "Income, costs and debt", detail: "", symbol: "house.fill", action: openHousehold)
        Divider().padding(.leading, 56)
        EssentialGlanceCard(title: "Assets", value: "\(MoneyText.exact(state.assets.totalValue)) value", detail: "\(state.assets.ownedCount) owned · \(state.assets.properties.count) properties", symbol: "shippingbox.fill", action: openAssets)
        if state.character.age >= 18 {
            Divider().padding(.leading, 56)
            EssentialGlanceCard(title: "Move city", value: state.world.residence?.summary ?? "Compare cities",
                                detail: "Housing, work and moving costs", symbol: "map.fill", action: openMove)
        }
    }
}

private struct LoveGlanceCards: View {
    let state: LifeState
    let openPartner: () -> Void
    let openFamily: () -> Void
    let openPeople: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var activePeople: [NPCState] {
        state.npcs.all.filter { $0.activity != .dormant }
    }

    private var familySummary: String {
        switch state.family.dependentLoad {
        case 0: "No dependents"
        case 1: "1 dependent"
        default: "\(state.family.dependentLoad) dependents"
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            if let partner = state.partner {
                Button(action: openPartner) {
                    PartnerSummary(partner: partner, age: state.character.age)
                }.buttonStyle(.plain).accessibilityIdentifier("Partner Glance Card")
            }
            VStack(spacing: 0) {
                if state.partner == nil {
                    EssentialGlanceCard(title: "Partner", value: "Single", detail: state.formerRelationships.first.map { "\($0.name) · \($0.yearsTogether)y relationship ended" } ?? "Dating remains available.", symbol: "heart.fill", action: openPartner)
                    Divider().padding(.leading, 56)
                }
                cards
            }.gameSurface()
        }
    }

    @ViewBuilder private var cards: some View {
        EssentialGlanceCard(title: "Family", value: familySummary, detail: "\(state.family.intention.title) · Care load \(state.family.caregivingLoad)%", symbol: "figure.2.and.child.holdinghands", action: openFamily)
        Divider().padding(.leading, 56)
        EssentialGlanceCard(
            title: "People",
            value: activePeople.isEmpty ? "Circle is quiet" : "\(activePeople.count) active",
            detail: activePeople.isEmpty
                ? "Connections can return when life makes them relevant."
                : activePeople.prefix(2).map { "\($0.name) · \($0.relationshipTone.title.lowercased())" }.joined(separator: " · "),
            symbol: "person.2.fill",
            action: openPeople
        )
    }
}

private struct WorkDetailView: View {
    @ObservedObject var simulator: LifeSimulator
    @Environment(\.gameDismiss) private var dismiss
    @Binding var decision: DomainAction?
    @State private var crimeFeedback: String?
    @State private var organizationFeedback: String?
    @State private var lawFeedback: String?
    private let jobsOnly: Bool
    private let activityFocus: ActivityCategory?
    @State private var careerPillID: String
    private var state: LifeState { simulator.state }
    private var careerPill: CareerDomainPill { CareerDomainPill(rawValue: careerPillID) ?? .normal }

    init(simulator: LifeSimulator, initial: CareerDomainPill? = nil, decision: Binding<DomainAction?>, activityFocus: ActivityCategory? = nil) {
        self.activityFocus = activityFocus
        jobsOnly = initial == .normal
        _decision = decision
        _simulator = ObservedObject(wrappedValue: simulator)
        _careerPillID = State(initialValue: initial?.rawValue ?? Self.initialCareerPill(for: simulator.state))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if activityFocus == .crime {
                    List { legalCasesSection }
                } else if activityFocus == .creative {
                    List { creativeProjectsSection }
                } else if jobsOnly {
                    List {
                        normalWorkActions
                    }
                } else {
                DomainPillBar(tabs: DomainPillCatalog.careerTabs, selection: $careerPillID)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                List {
            if let politics = state.career.politics, politicsPill(politics) == careerPill {
                politicsStatus(politics)
            }
            if careerPill == .normal {
            if let situation = state.career.activeSituation {
                Section("Active situation") {
                    SituationStatusView(title: situation.kind.title, stage: situation.stage, stakes: situation.stakes, suggestedAction: situation.suggestedAction)
                }
            }
            Section {
                CareerSummary(state: state, workplace: true).listRowInsets(EdgeInsets())
                ForEach([ActionID.negotiateRaise, .pursuePromotion, .acceptOvertime, .usePaidLeave], id: \.self) { id in
                    let action = DomainActionRegistry.action(for: id)
                    let available = simulator.availability(for: action)
                    Button { decision = action } label: {
                        GameRow(icon: id == .negotiateRaise ? "chart.line.uptrend.xyaxis" : id == .pursuePromotion ? "medal.fill" : id == .usePaidLeave ? "sun.max.fill" : "clock.fill",
                                title: action.name, detail: available.reason, locked: available != .available)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets())
                    .accessibilityIdentifier("Job action \(id.rawValue)")
                }
            }
            DisclosureGroup("Workplace and progress") {
            Section("Track") { LabeledContent("Class", value: state.career.careerClass.title); LabeledContent("Path", value: state.career.track.title); LabeledContent("Occupation", value: state.career.occupation?.title ?? "Choose an occupation"); LabeledContent("Rank", value: state.career.rankTitle); LabeledContent("Tenure", value: "\(state.career.tenure) years") }
            Section("Workplace") { LabeledContent("Employer", value: state.career.workplace.employer.title); LabeledContent("Culture", value: state.career.workplace.culture.title); LabeledContent("Manager relationship", value: "\(state.career.workplace.managerRelationship)"); LabeledContent("Coworker standing", value: "\(state.career.workplace.coworkerStanding)"); LabeledContent("Flexibility", value: "\(state.career.workplace.flexibility)"); LabeledContent("Years here", value: "\(state.career.workplace.yearsAtEmployer)") }
            Section("Progress") { LabeledContent("Performance", value: "\(state.career.performance)"); LabeledContent("Skill", value: "\(state.career.skill)"); LabeledContent("Focus", value: state.career.focus?.title ?? "Undeclared"); LabeledContent("Focus progress", value: "\(state.career.focusProgress)%"); LabeledContent("Credentials", value: "\(state.career.credentialProgress)"); LabeledContent("Promotion", value: "\(state.career.promotionProgress)%"); LabeledContent("Leverage", value: "\(state.career.negotiationLeverage)"); LabeledContent("Career reputation", value: "\(state.career.careerReputation)"); LabeledContent("References", value: "\(state.career.referenceStrength)") }
            Section("Capacity") { LabeledContent("Security", value: "\(state.career.security)"); LabeledContent("Benefits", value: "\(state.career.benefits)"); LabeledContent("Paid leave", value: "\(state.career.paidLeaveDays) days"); LabeledContent("Mentorship", value: "\(state.career.mentorship)"); LabeledContent("Workload", value: "\(state.career.workload)"); LabeledContent("Burnout", value: "\(state.career.burnout)"); LabeledContent("Retirement readiness", value: "\(state.career.retirementReadiness)") }
            Section("Burnout") {
                LabeledContent("Meter", value: "\(state.career.burnout) / 100")
                LabeledContent("Effort multiplier", value: String(format: "%.2f×", BurnoutSystem.effortMultiplier(for: state)))
                let sources = BurnoutSystem.contributions(state: state).sorted { abs($0.points) > abs($1.points) }.prefix(3)
                if sources.isEmpty {
                    Text("No major pressure or relief is active.").font(.caption).foregroundStyle(.secondary)
                } else {
                    ForEach(Array(sources)) { source in
                        LabeledContent(source.source.capitalized, value: "\(source.points > 0 ? "+" : "")\(source.points)")
                    }
                }
                let projected = BurnoutSystem.projectedChange(state: state)
                LabeledContent("Projected yearly change", value: "\(projected > 0 ? "+" : "")\(projected)")
            }
            }
            }
            if careerPill == .special {
            if let city = state.world.residence, let path = city.jobMarket?.special {
                Section(city.summary) {
                    Text("\(path.title) · Up to 10 extra percentage points toward a successful year once you qualify.")
                        .font(.subheadline)
                }
            }
            let specialPage = DomainPillCatalog.careerPage(in: state, selected: .special)
            if let empty = specialPage.emptyState {
                Section {
                    Text(empty).font(.caption).foregroundStyle(.secondary)
                }
            }
            let specialActions = specialPage.entries.filter { $0.actionID != nil }
            ForEach(Array(Set(specialActions.map(\.sectionTitle))).sorted(), id: \.self) { sectionTitle in
                let sectionEntries = specialActions.filter { $0.sectionTitle == sectionTitle }
                Section(sectionTitle) {
                    ForEach(sectionEntries) { entry in
                        if let actionID = entry.actionID {
                            VStack(alignment: .leading, spacing: 2) {
                                Button(entry.title) { _ = simulator.execute(actionID) }
                                    .disabled(!entry.isAvailable || simulator.availability(for: .registered(actionID)) != .available)
                                Text(entry.detail).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            if state.career.careerClass == .special || state.career.politics != nil {
                Section("Special career") {
                    LabeledContent("Path", value: state.career.specialCareerID?.title ?? "Active track")
                    LabeledContent("Career progress", value: "\(state.career.specialMomentum)")
                }
            }
            if let venture = state.career.venture {
                Section("Entrepreneurship") {
                    LabeledContent("Stage", value: venture.stage.rawValue.capitalized)
                    LabeledContent("Company cash", value: "$\(venture.companyCash)")
                    LabeledContent("Funds remaining", value: "\(venture.runwayMonths) months")
                    LabeledContent("Traction", value: "\(venture.traction) · Team trust \(venture.teamTrust)")
                    LabeledContent("Founder burnout", value: "\(state.career.burnout)%")
                    LabeledContent("Value from cash", value: "$\(venture.valuationCashComponent)")
                    LabeledContent("Value from traction", value: "$\(venture.valuationTractionComponent)")
                    LabeledContent("Estimated value", value: "$\(venture.estimatedValue)")
                    if let offer = venture.pendingOffer {
                        Text(offer.headline).font(.headline)
                        Text("$\(offer.amount) · Expires after age \(offer.expiresAtAge)").font(.caption).foregroundStyle(.secondary)
                        Button("Accept offer") { _ = simulator.execute(.domain(.venture(.acceptOffer))) }
                            .disabled(venture.decisionAge == state.character.age && venture.decisionsThisYear >= 2)
                        Button("Decline offer") { _ = simulator.execute(.domain(.venture(.declineOffer))) }
                            .disabled(venture.decisionAge == state.character.age && venture.decisionsThisYear >= 2)
                    }
                    HStack {
                        Button("Pivot") { _ = simulator.execute(.domain(.venture(.pivot))) }
                        Button("Hire advisor · $2,000") { _ = simulator.execute(.domain(.venture(.hireAdvisor))) }
                        Button("Cut burn") { _ = simulator.execute(.domain(.venture(.cutBurn))) }
                    }
                    .disabled(venture.decisionAge == state.character.age && venture.decisionsThisYear >= 2)
                }
            }
            founderSection
            if let law = state.career.lawEnforcement {
                Section("Police") {
                    LabeledContent("Rank", value: law.rank.title)
                    LabeledContent("Case knowledge", value: "\(law.activeCase?.caseKnowledge ?? 0)")
                    LabeledContent("Trauma", value: "\(law.trauma)")
                    LabeledContent("Heat", value: "\(law.internalHeat)")
                    LabeledContent("Public trust", value: "\(law.publicTrust)")
                    ForEach(Array(LawEnforcementSystem.inspectLines(law, drugPressure: state.world.drugPressure).enumerated()), id: \.offset) { _, line in
                        Text(line).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(LawEnforcementSystem.commandOffers(in: state)) { offer in
                        let availability = simulator.availability(for: .domain(.lawEnforcement(offer.command)))
                        Button(offer.title) {
                            if let outcome = simulator.execute(.domain(.lawEnforcement(offer.command))) {
                                lawFeedback = "\(outcome.headline). \(outcome.narrative)"
                            }
                        }
                        .disabled(availability != .available)
                    }
                    if let lawFeedback {
                        Text(lawFeedback).font(.caption)
                    }
                }
            } else if LawEnforcementSystem.canJoin(state) {
                Section("Police") {
                    Button("Join the force") {
                        if let outcome = simulator.execute(.domain(.lawEnforcement(.join))) {
                            lawFeedback = "\(outcome.headline). \(outcome.narrative)"
                        }
                    }
                    Text("Street cases first. A drug case opens after a closure, at the rank on the file. FBI and SWAT open at \(state.career.credentialProgress >= 40 ? "Detective" : "Sergeant").")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            criminalActivitiesSection
            }
            if careerPill == .normal {
                Section("Last transition") { Text(state.career.lastTransition.rawValue.capitalized) }
                normalWorkActions
            }
            if careerPill == .diamond {
                diamondWorkPaths
            }
            creativeProjectsSection
                }
            }
            }
            .gameTitle(activityFocus == .crime ? "Legal cases" : (activityFocus?.title ?? (jobsOnly ? "Find or change jobs" : "My job")))
            .toolbar { GameClose() }
        }
    }

    @ViewBuilder
    private var criminalActivitiesSection: some View {
            if state.character.age >= 14 {
                let criminalSummary = simulator.criminalCareerSnapshot()
                Section("Criminal career") {
                    LabeledContent("Path", value: "\(criminalSummary.pathTitle) · \(criminalSummary.rankTitle)")
                    LabeledContent("Cash flow", value: "$\(criminalSummary.cashFlow)/year")
                    LabeledContent("Heat", value: "\(criminalSummary.heat)")
                    LabeledContent("Notoriety", value: "\(criminalSummary.notoriety)")
                    LabeledContent("Next operation", value: criminalSummary.nextOperationTitle)
                    if let blocker = criminalSummary.blocker {
                        Text(blocker)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Starter operations") {
                    Text("Independent attempts share a yearly window. Success and failure both leave lasting consequences.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(simulator.availableSoloCrimeOperations()) { operation in
                        let risk = simulator.soloCrimeRisk(operation)
                        let availability = simulator.availability(for: .domain(.soloCrime(operation)))
                        Button {
                            if let outcome = simulator.execute(.domain(.soloCrime(operation))) {
                                crimeFeedback = "\(outcome.headline). \(outcome.narrative)"
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(operation.title)
                                    Text("Risk \(risk.total)% · \(risk.lines.prefix(2).joined(separator: " · "))")
                                        .font(.caption)
                                        .foregroundStyle(risk.total >= 65 ? .red : .secondary)
                                    if let reason = availability.reason {
                                        Text(reason).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: "bolt.shield.fill")
                                    .foregroundStyle(risk.total >= 65 ? .red : .orange)
                            }
                        }
                        .disabled(availability != .available)
                    }
                    if let crimeFeedback { Text(crimeFeedback).font(.caption) }
                }
            }
            if state.career.criminalPath != nil {
                criminalKitSection
            }
            criminalOrganizationSection
            legalCasesSection
    }

    @ViewBuilder
    private var legalCasesSection: some View {
            if !state.legal.cases.isEmpty {
                Section("Legal cases") {
                    let availableLawyers = (state.career.criminalPath?.defenseTeam ?? []) + state.legal.personalLawyers
                    HStack {
                        Menu("Hire counsel") {
                            ForEach(LegalLawyerSpecialty.allCases) { specialty in
                                Button("Personal · \(specialty.title) · $\(specialty == .general ? 4_000 : 7_500)") {
                                    _ = simulator.execute(.domain(.hireDefenseLawyer(specialty, false)))
                                }
                            }
                            if state.career.criminalPath?.isOrganization == true {
                                Divider()
                                ForEach(LegalLawyerSpecialty.allCases) { specialty in
                                    Button("Organization · \(specialty.title)") {
                                        _ = simulator.execute(.domain(.hireDefenseLawyer(specialty, true)))
                                    }
                                }
                            }
                        }
                        .disabled(state.cash < 4_000 || (state.legal.personalLawyers.count >= 3 && (state.career.criminalPath?.defenseTeam.count ?? 0) >= 3))
                        Spacer()
                        Text("\(availableLawyers.count)/\(state.career.criminalPath?.isOrganization == true ? 6 : 3) counsel")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(availableLawyers) { lawyer in
                        Text("\(lawyer.name) · \(lawyer.specialty.title) · defense \(lawyer.defenseSkill)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(state.legal.cases) { legalCase in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(legalCase.operation.title + " · " + legalCase.severity.rawValue.capitalized).font(.headline)
                            Text("\(legalCase.status.title) · \(legalCase.agency.title) · evidence \(legalCase.evidenceStrength)%")
                                .font(.caption).foregroundStyle(.secondary)
                            if legalCase.status == .investigation {
                                Text("Visibility \(legalCase.investigationVisibility)% · financial trail \(legalCase.financialTrailStrength)% · warrants \(legalCase.searchWarrantCount) · year \(legalCase.yearsUnderInvestigation)")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            if legalCase.status == .pretrial {
                                Text("\(legalCase.pretrialStatus.title) · bail $\(legalCase.bailAmount) · sentence estimate \(legalCase.sentenceYears)y")
                                    .font(.caption2).foregroundStyle(legalCase.pretrialStatus == .detained ? .red : .orange)
                                if legalCase.travelRestricted || legalCase.noContactRestricted {
                                    Text([legalCase.travelRestricted ? "Travel restricted" : nil, legalCase.noContactRestricted ? "No contact with organization" : nil].compactMap { $0 }.joined(separator: " · "))
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            if legalCase.origin == .enterprise {
                                enterpriseTargetsSection(for: legalCase)
                                cooperationSection(for: legalCase)
                            }
                            HStack {
                                if !availableLawyers.isEmpty {
                                    Menu("Counsel") {
                                        ForEach(availableLawyers) { lawyer in
                                            Button(lawyer.name) { _ = simulator.execute(.domain(.assignDefenseLawyer(lawyer.id, legalCase.id))) }
                                        }
                                    }
                                }
                                if legalCase.status == .pleaOffered { Button("Accept plea") { _ = simulator.execute(.domain(.legalPlea(legalCase.id))) } }
                                if legalCase.status == .pleaOffered { Button("Go to trial") { _ = simulator.execute(.domain(.legalTrial(legalCase.id))) } }
                                if legalCase.status == .pretrial {
                                    if legalCase.pretrialStatus == .detained {
                                        Button("Post bail · $\(legalCase.bailAmount)") { _ = simulator.execute(.domain(.legalBail(legalCase.id))) }
                                            .disabled(state.cash < legalCase.bailAmount)
                                        Button("Seek supervised release") { _ = simulator.execute(.domain(.supervisedRelease(legalCase.id))) }
                                    } else {
                                        Button("Accept detention") { _ = simulator.execute(.domain(.legalDetention(legalCase.id))) }
                                        Button("Report violation") { _ = simulator.execute(.domain(.pretrialViolation(legalCase.id))) }
                                    }
                                    Button("Accept plea") { _ = simulator.execute(.domain(.legalPlea(legalCase.id))) }
                                    Button("Go to trial") { _ = simulator.execute(.domain(.legalTrial(legalCase.id))) }
                                }
                                if legalCase.status == .convicted { Button("Appeal") { _ = simulator.execute(.domain(.legalAppeal(legalCase.id))) } }
                            }.font(.caption)
                        }
                    }
                }
            }
    }

    private static func initialCareerPill(for state: LifeState) -> String {
        if let politics = state.career.politics {
            return politicsPill(for: politics, careerClass: state.career.careerClass).rawValue
        }
        switch state.career.careerClass {
        case .diamond: return CareerDomainPill.diamond.rawValue
        case .special: return CareerDomainPill.special.rawValue
        default: return CareerDomainPill.normal.rawValue
        }
    }

    private static func politicsPill(for politics: PoliticsState, careerClass: CareerClass) -> CareerDomainPill {
        if politics.active {
            return politics.office == .president ? .diamond : .special
        }
        if politics.highestOffice == .president || careerClass == .diamond {
            return .diamond
        }
        return .special
    }

    private func politicsPill(_ politics: PoliticsState) -> CareerDomainPill {
        Self.politicsPill(for: politics, careerClass: state.career.careerClass)
    }

    @ViewBuilder
    private var normalWorkActions: some View {
        let actions = DomainPillCatalog.careerPage(in: state, selected: .normal).entries.filter {
            guard let id = $0.actionID else { return false }
            return ![ActionID.negotiateRaise, .pursuePromotion, .acceptOvertime, .usePaidLeave].contains(id)
        }
        if let city = state.world.residence, let market = city.jobMarket {
            Section(city.summary) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(city.definition.detail).font(.subheadline.weight(.semibold))
                    let roles = ([market.lead] + market.related).map(\.title).joined(separator: ", ")
                    Text("In demand · \(roles)")
                        .font(.caption).foregroundStyle(.secondary)
                        .accessibilityIdentifier("Local Career Demand")
                    if let role = state.career.occupation, state.career.level.isEmployed,
                       state.career.careerClass == .normal || state.career.careerClass == .partTime,
                       market.demand(for: role) != nil {
                        Text("Local demand reduces your layoff risk.").font(.caption)
                    }
                }
            }
        }
        let sections = Array(Set(actions.map(\.sectionTitle))).sorted()
        let priority = [state.career.track.title, "Work actions"].filter { sections.contains($0) }
        ForEach(priority + sections.filter { !priority.contains($0) }, id: \.self) { sectionTitle in
            let sectionEntries = actions.filter { $0.sectionTitle == sectionTitle }
            Section(sectionTitle) {
                ForEach(sectionEntries) { entry in
                    if let actionID = entry.actionID {
                        VStack(alignment: .leading, spacing: 2) {
                            Button(entry.title) { _ = simulator.execute(actionID) }
                                .disabled(!entry.isAvailable)
                            Text(entry.detail).font(.caption).foregroundStyle(.secondary)
                                .accessibilityIdentifier("Career detail \(entry.id)")
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var diamondWorkPaths: some View {
        if state.career.careerClass == .diamond, state.career.politics == nil || state.career.diamondSector != nil {
            Section("Institution") {
                LabeledContent("Legacy leverage", value: "\(state.career.legacyLeverage)")
                if let sector = state.career.diamondSector {
                    LabeledContent("Sector", value: sector.title)
                    LabeledContent("Funds remaining", value: "\(state.career.diamondRunway) years")
                    LabeledContent("Operating heat", value: "\(state.career.diamondHeat)")
                    LabeledContent("Traction", value: "\(state.career.diamondTraction)")
                    if state.career.diamondUndercapitalized {
                        Text("Undercapitalized start").font(.caption).foregroundStyle(.secondary)
                    }
                    if state.career.diamondUnprovenCapital {
                        Text("Unproven capital").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        if ConsumerElectronicsSystem.isElectronicsCompany(state) {
            Section("Product evaluator") {
                Text("Each product needs its own development capital. Estimates use this company's current execution, vision, and competitive position.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(ElectronicsProductKind.allCases) { product in
                    let estimate = ConsumerElectronicsSystem.evaluation(for: product, in: state)
                    let launched = state.career.consumerElectronics?.products.first(where: { $0.kind == product })
                    VStack(alignment: .leading, spacing: 3) {
                        Text(product.title).font(.headline)
                        if let launched {
                            Text("Operating · Year \(launched.yearsActive) · last profit \(launched.lastAnnualProfit >= 0 ? "+" : "")$\(launched.lastAnnualProfit)")
                                .font(.caption).foregroundStyle(launched.lastAnnualProfit >= 0 ? .green : .red)
                        } else {
                            Text("Capital $\(estimate.startupCapital) · demand \(estimate.demand)%")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("Yearly revenue ~$\(estimate.expectedAnnualRevenue) · costs ~$\(estimate.expectedOperatingCost)")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("Profit range $\(estimate.profitLow) to $\(estimate.profitHigh)")
                                .font(.caption).foregroundStyle(estimate.expectedAnnualProfit >= 0 ? .green : .red)
                            Button("Develop \(product.title)") { _ = simulator.execute(electronicsLaunchAction(for: product)) }
                                .disabled(simulator.availability(for: .registered(electronicsLaunchAction(for: product), target: nil)) != .available)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }
        }
        founderSection
        let page = DomainPillCatalog.careerPage(in: state, selected: .diamond)
        if let empty = page.emptyState {
            Section {
                Text(empty)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("Diamond Empty")
            }
        }
        let actions = page.entries.filter { $0.actionID != nil }
        ForEach(Array(Set(actions.map(\.sectionTitle))).sorted(), id: \.self) { sectionTitle in
            let sectionEntries = actions.filter { $0.sectionTitle == sectionTitle }
            Section(sectionTitle) {
                ForEach(sectionEntries) { entry in
                    if let actionID = entry.actionID {
                        VStack(alignment: .leading, spacing: 2) {
                            Button(entry.title) { _ = simulator.execute(actionID) }
                                .accessibilityIdentifier("Diamond Path \(entry.title)")
                            Text(entry.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func politicsStatus(_ politics: PoliticsState) -> some View {
        Section {
            PoliticsSummaryCard(politics: politics)
        }
        if politics.active {
            Section("Office Actions") {
                if politics.office == .president {
                    politicsActions([.pushPresidentialAgenda, .reshuffleCabinet, .addressNation, .resignPoliticalOffice])
                } else {
                    let officeAction: ActionID = switch politics.office {
                    case .cityCouncil: .workPoliticalDistrict
                    case .mayor: .holdCityBriefing
                    case .governor: .statewideMediaTour
                    case .president: .addressNation
                    }
                    politicsAction(officeAction, showsDetail: true)
                }
            }
            Section("Party") {
                politicsAction(.switchPoliticalParty, showsDetail: false)
            }
            if politics.ethics < 50 {
                Section("Corrupt Path") {
                    politicsActions([.buryPoliticalStory, .buildDarkMoneyChest, .takeSyndicateBacking, .tradePoliceCover, .appointLoyalistAttorneyGeneral, .resignAndPleaDeal])
                }
            }
        } else {
            Section("After Office") {
                if politics.highestOffice == .president {
                    politicsActions([.presidentialBookAndSpeaking, .launchPresidentialFoundation, .writeTellAllMemoir])
                } else {
                    if politics.highestOffice == .governor {
                        politicsActions([.runForPresident, .runForPresidentMedia, .runForPresidentDonors])
                    }
                    politicsAction(.politicalConsulting, showsDetail: false)
                }
            }
        }
        Section {
            DisclosureGroup("Details") {
                LabeledContent("Voter mood", value: politics.climate.voterMood.title)
                LabeledContent("Press", value: politics.climate.pressIntensity.title)
                LabeledContent(politics.office == .governor ? "Legislature" : "Coalition", value: "\(politics.coalitionSupport)")
                LabeledContent("National profile", value: "\(politics.nationalProfile)")
                LabeledContent("Highest office", value: politics.highestOffice.title)
                LabeledContent("Policy legacy", value: "\(politics.policyLegacy)")
                if let bills = politics.pendingLegalBills {
                    LabeledContent("Legal bills", value: bills)
                }
                LabeledContent("Ethics", value: "\(politics.ethics)")
                LabeledContent("Burnout", value: "\(politics.burnout)")
                if politics.syndicateBacking {
                    LabeledContent("Syndicate", value: "Backing")
                }
                if politics.kingmakerLegacy {
                    LabeledContent("Legacy", value: "Kingmaker")
                }
                if politics.pleaDeal {
                    LabeledContent("Exit", value: "Plea deal")
                }
                if politics.imprisonedInOffice {
                    LabeledContent("Exit", value: "Federal prison")
                }
                if let presidency = politics.presidency {
                    LabeledContent("Agenda", value: "\(presidency.agenda.title) \(presidency.agendaProgress)%")
                    LabeledContent("Political capital", value: "\(presidency.politicalCapital)")
                    LabeledContent("Congress", value: "\(presidency.congressSupport)")
                    LabeledContent("Legacy score", value: "\(presidency.legacyScore)")
                    LabeledContent("Impeachment pressure", value: "\(presidency.impeachmentPressure)")
                }
            }
        }
    }

    @ViewBuilder
    private func politicsActions(_ actionIDs: [ActionID]) -> some View {
        ForEach(actionIDs, id: \.self) { actionID in
            politicsAction(actionID, showsDetail: false)
        }
    }

    @ViewBuilder
    private func politicsAction(_ actionID: ActionID, showsDetail: Bool) -> some View {
        let action = DomainActionRegistry.action(for: actionID)
        VStack(alignment: .leading, spacing: 2) {
            Button(action.name) { _ = simulator.execute(actionID) }
                .disabled(simulator.availability(for: .registered(actionID)) != .available)
            if let detail = politicsActionDetail(action, showsDetail: showsDetail) {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func politicsActionDetail(_ action: DomainAction, showsDetail: Bool) -> String? {
        guard let politics = state.career.politics else { return nil }
        let postOffice: Set<ActionID> = [.presidentialBookAndSpeaking, .launchPresidentialFoundation, .writeTellAllMemoir, .politicalConsulting]
        if postOffice.contains(action.id), case .locked(let reason) = simulator.availability(for: .registered(action.id)) {
            return reason
        }
        switch action.id {
        case .runForPresident:
            return PoliticsSystem.presidentialPreview(.presidentialGrassroots, state: state)
                ?? PoliticsSystem.presidentialEntryIssue(in: state)
        case .runForPresidentMedia:
            return PoliticsSystem.presidentialPreview(.presidentialMedia, state: state)
        case .runForPresidentDonors:
            return PoliticsSystem.presidentialPreview(.presidentialDonors, state: state)
        case .writeTellAllMemoir:
            return "\(MoneyText.exact(PoliticsSystem.presidentialMemoirPayout)) advance. Lose up to 8 reputation. Legal bills: \(MoneyText.exact(politics.annualLegalBill)) a year for \(PoliticsSystem.presidentialMemoirDrainYears) years."
        case .presidentialBookAndSpeaking:
            return "One-time advance of \(MoneyText.exact(PoliticsSystem.presidentialBookPayout))."
        case .launchPresidentialFoundation:
            return "Gain up to 12 reputation and 6 presidential legacy."
        case .politicalConsulting:
            return "Consulting fee: \(MoneyText.exact(PoliticsSystem.consultingPayout(for: politics)))"
        default:
            return showsDetail ? action.shortDescription : nil
        }
    }

    private func electronicsLaunchAction(for product: ElectronicsProductKind) -> ActionID {
        switch product {
        case .phone: .launchPhoneProduct
        case .computer: .launchComputerProduct
        case .tablet: .launchTabletProduct
        case .console: .launchConsoleProduct
        case .watch: .launchWatchProduct
        case .headset: .launchHeadsetProduct
        case .audio: .launchAudioProduct
        }
    }

    @ViewBuilder
    private var creativeProjectsSection: some View {
        let eligibleKinds = CreativeProjectKind.allCases.filter { CreativeProjectSystem.careerSupports($0, in: state) }
        if !eligibleKinds.isEmpty {
            Section("Productions") {
                Text("Projects advance each year and stay in development until you release them. Each TV season is a separate project.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(eligibleKinds) { kind in
                    let estimate = CreativeProjectSystem.evaluation(for: kind, in: state)
                    let projects = state.career.creativeProjects?.projects.filter { $0.kind == kind } ?? []
                    let active = projects.filter { $0.releasedAge == nil }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(kind.title).font(.headline)
                        if active.isEmpty {
                            Text("Develop for \(estimate.developmentYears) year\(estimate.developmentYears == 1 ? "" : "s") · capital $\(estimate.capital)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text("Audience chance ~\(estimate.audienceChance)% · expected gross $\(estimate.expectedGrossReturn) · expected profit $\(estimate.expectedProfit)")
                            .font(.caption2).foregroundStyle(estimate.expectedProfit >= 0 ? .green : .red)
                        ForEach(active) { project in
                            HStack {
                                Text("\(kind.title) · \(project.yearsInDevelopment)/\(kind.developmentYears) years")
                                    .font(.caption)
                                Spacer()
                                if project.yearsInDevelopment >= kind.developmentYears {
                                    Button("Release") { _ = simulator.execute(releaseAction(for: kind)) }
                                        .disabled(simulator.availability(for: .registered(releaseAction(for: kind))) != .available)
                                } else {
                                    Text("In development").font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        if let latest = projects.last(where: { $0.releasedAge != nil }), let outcome = latest.lastOutcome {
                            Text("Last release: \(outcome) · age \(latest.releasedAge ?? 0)")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        let action = startAction(for: kind)
                        Button("Start \(kind.title)") { _ = simulator.execute(action) }
                            .disabled(simulator.availability(for: .registered(action)) != .available)
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    private func startAction(for kind: CreativeProjectKind) -> ActionID {
        switch kind {
        case .movie: .startMovieProject
        case .tvSeason: .startTVSeasonProject
        case .song: .startSongProject
        case .album: .startAlbumProject
        case .game: .startGameProject
        }
    }

    private func releaseAction(for kind: CreativeProjectKind) -> ActionID {
        switch kind {
        case .movie: .releaseMovieProject
        case .tvSeason: .releaseTVSeasonProject
        case .song: .releaseSongProject
        case .album: .releaseAlbumProject
        case .game: .releaseGameProject
        }
    }

    @ViewBuilder
    private var founderSection: some View {
        if let founder = state.career.founder {
            Section("Founder") {
                LabeledContent("Company stage", value: founder.stage.rawValue.capitalized)
                LabeledContent("Company cash", value: "$\(founder.companyCash)")
                LabeledContent("Execution", value: "\(founder.execution) · Team \(founder.teamHealth)")
                LabeledContent("Culture", value: "\(founder.culture) · Moat \(founder.competitiveMoat)")
                LabeledContent("Mental load", value: "\(founder.mentalLoad) · Legend \(founder.founderLegend)")
                let actions: [ActionID] = [.closeMajorDeal, .aggressiveExpansion, .keyHire, .cultureReset, .mediaSpotlight, .pivotBusiness]
                ForEach(actions, id: \.self) { id in
                    let action = DomainActionRegistry.action(for: id)
                    VStack(alignment: .leading, spacing: 2) {
                        Button(action.name) { _ = simulator.execute(id) }
                            .disabled(simulator.availability(for: .registered(id, target: nil)) != .available)
                        Text(action.shortDescription).font(.caption).foregroundStyle(.secondary)
                    }
                }
                if founder.stage == .failed {
                    Button("Try a smaller restart") { _ = simulator.execute(.recoverFounderCompany) }
                        .disabled(simulator.availability(for: .registered(.recoverFounderCompany, target: nil)) != .available)
                }
                if founder.active {
                    Button("Leave the company") { _ = simulator.execute(.exitFounderCompany) }
                        .disabled(simulator.availability(for: .registered(.exitFounderCompany, target: nil)) != .available)
                }
            }
        }
    }

    @ViewBuilder
    private func enterpriseTargetsSection(for legalCase: LegalCaseState) -> some View {
        let targets = simulator.enterpriseLegalTargets(for: legalCase.id)
        VStack(alignment: .leading, spacing: 4) {
            Text("Enterprise targets")
                .font(.caption.weight(.semibold))
            ForEach(targets) { target in
                HStack(alignment: .top, spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(targetName(target)) · \(target.status.title)")
                            .font(.caption)
                        Text("Evidence \(target.evidenceStrength)% · exposure \(target.exposure)% · cooperation risk \(target.cooperationRisk)%")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    let actions = simulator.enterpriseLegalActions(for: legalCase.id, targetID: target.id)
                    if !actions.isEmpty {
                        Menu("Respond") {
                            ForEach(actions) { action in
                                Button(action.title) {
                                    switch action {
                                    case .protect: _ = simulator.execute(.domain(.enterpriseLegal(legalCase.id, target.id, .protect)))
                                    case .cutLoose: _ = simulator.execute(.domain(.enterpriseLegal(legalCase.id, target.id, .cutLoose)))
                                    case .threaten: _ = simulator.execute(.domain(.threatenEnterpriseSpecialist(legalCase.id, target.id)))
                                    case .provideLegalSupport: _ = simulator.execute(.domain(.enterpriseLegal(legalCase.id, target.id, .provideLegalSupport)))
                                    }
                                }
                            }
                        }
                        .font(.caption2)
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func targetName(_ target: LegalTargetState) -> String {
        switch target.type {
        case .player: "You"
        case .organization: "Organization"
        case .frontBusiness: "Front business"
        case .specialist: target.id.replacingOccurrences(of: "specialist:", with: "Specialist ")
        }
    }

    @ViewBuilder
    private func cooperationSection(for legalCase: LegalCaseState) -> some View {
        if let offer = simulator.cooperationOffer(for: legalCase.id) {
            VStack(alignment: .leading, spacing: 4) {
                Text(offer.headline)
                    .font(.caption.weight(.semibold))
                Text("\(offer.detail) Sentence reduction: \(offer.sentenceReduction)y.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                HStack {
                    Button(offer.targetType == .player ? "Accept cooperation" : "Accept specialist deal") {
                        _ = simulator.execute(.domain(.legalCooperation(legalCase.id, true)))
                    }
                    Button("Decline") {
                        _ = simulator.execute(.domain(.legalCooperation(legalCase.id, false)))
                    }
                }
                .font(.caption)
            }
            .padding(.vertical, 2)
        } else if legalCase.cooperationStatus == .accepted {
            Text(legalCase.playerCooperated ? "Cooperation record: you testified" : "Cooperation record: specialist testified")
                .font(.caption2)
                .foregroundStyle(.orange)
        }
    }

    @ViewBuilder
    private var criminalOrganizationSection: some View {
        if let path = state.career.criminalPath, path.isOrganization {
            Section("Criminal organization") {
                LabeledContent("Organization", value: path.gangName ?? "Unnamed crew")
                LabeledContent("Rank", value: path.rank.title)
                LabeledContent("Notoriety", value: "\(path.notoriety)")
                LabeledContent("Heat", value: "\(path.heat)")
                LabeledContent("Cash flow", value: "$\(path.cashFlow)/year")
                LabeledContent("Specialists", value: "\(path.specialists.count)/6")
                if path.mode == .gangMember {
                    if let specialty = path.gangSpecialty {
                        LabeledContent("Assigned specialty", value: "\(specialty.title) · skill \(path.gangSpecialtySkill)")
                        Text(specialty.detail)
                            .font(.caption).foregroundStyle(.secondary)
                        Button("Work your specialty") {
                            if let outcome = simulator.execute(.domain(.workGangSpecialty)) {
                                organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(path.lastSpecialtyWorkAge == state.character.age)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Choose your assigned specialty")
                                .font(.headline)
                            Text("The gang appoints your rank. This choice defines your street-level work and its risks.")
                                .font(.caption).foregroundStyle(.secondary)
                            ForEach(CriminalSpecialty.allCases) { specialty in
                                Button {
                                    if simulator.execute(.domain(.chooseGangSpecialty(specialty))) != nil {
                                        organizationFeedback = "You were assigned as a \(specialty.title.lowercased())."
                                    }
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(specialty.title)
                                            Text(specialty.detail).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                    }
                                }
                            }
                        }
                    }
                }
                if let organizationFeedback { Text(organizationFeedback).font(.caption) }
            }
            if path.canManageDrugEnterprise {
                Section("Syndicate drug enterprise") {
                    if let enterprise = path.drugEnterprise, enterprise.active {
                        LabeledContent("Product quality", value: "\(enterprise.productQuality)")
                        LabeledContent("Demand", value: "\(enterprise.demand)")
                        LabeledContent("Supply reliability", value: "\(enterprise.supplyReliability)")
                        LabeledContent("Network coverage", value: "\(enterprise.networkCoverage)")
                        LabeledContent("Network roles", value: "\(enterprise.mules) mules · \(enterprise.runners) runners · \(enterprise.supplyRetrievers) retrievers")
                        LabeledContent("Total revenue", value: "$\(enterprise.totalRevenue)")
                        Button("Manage enterprise") {
                            if let outcome = simulator.execute(.domain(.manageDrugEnterprise)) {
                                organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(enterprise.lastManagedAge == state.character.age)
                        Button("Improve formula ($500)") {
                            if simulator.execute(.domain(.improveDrugFormula)) != nil { organizationFeedback = "The formula improved, but visibility rose." }
                        }
                        .disabled(state.cash < 500 || enterprise.productQuality >= 100
                            || CrimeSystem.organizationActionUsed("formula", state: state))
                        ForEach(DrugEnterpriseRole.allCases) { role in
                            Button("Recruit \(role.title.lowercased()) ($\(role.cost))") {
                                if simulator.execute(.domain(.recruitDrugEnterpriseRole(role))) != nil { organizationFeedback = "The network gained \(role.title.lowercased())." }
                            }
                            .disabled(state.cash < role.cost)
                        }
                    } else {
                        Text("Optional organization branch. Syndicate leadership manages the network; street careers perform assigned jobs.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button("Open drug enterprise ($3,000)") {
                            if simulator.execute(.domain(.startDrugEnterprise)) != nil { organizationFeedback = "The optional drug enterprise is open." }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(state.cash < 3_000)
                    }
                }
            }
            Section("Saved operation plans") {
                Text("Plans preserve your crew, equipment, preparation, mastery, and exposure. Edit them as the organization changes.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(CrimeSystem.starterOperations + [.robbery, .extortion, .territoryAttack]) { operation in
                    Button("Save \(operation.title) plan") {
                        _ = simulator.execute(.domain(.saveCrimePlan(operation)))
                        organizationFeedback = "\(operation.title) plan saved with individual tasks assigned."
                    }
                }
                ForEach(path.plans) { plan in
                    let definition = CrimeOperationDefinition.definition(for: plan.operation)
                    let risk = simulator.crimePlanRisk(plan)
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(plan.operation.title)
                        Text("\(plan.approach.title) · Risk \(risk.total)% · Prep \(plan.preparation)/20 · Mastery \(plan.mastery)")
                                .font(.caption).foregroundStyle(risk.total >= 65 ? .red : .secondary)
                            Text("Best: \(definition.preferredApproaches.map(\.title).joined(separator: ", ")) · \(definition.detail)")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Menu("Approach") {
                            ForEach(CrimeApproach.allCases) { approach in
                                Button("\(approach.title) (risk \(approach.riskAdjustment >= 0 ? "+" : "")\(approach.riskAdjustment))") {
                                    _ = simulator.execute(.domain(.setCrimePlanApproach(plan.id, approach)))
                                }
                            }
                        }
                        Button("Prepare $\(250 + plan.preparation * 50)") {
                            if let outcome = simulator.execute(.domain(.prepareCrimePlan(plan.id))) {
                                organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                            }
                        }
                        .disabled(plan.preparation >= 20 || state.cash < 250 + plan.preparation * 50)
                        Menu("Kit") {
                            Button("No custom kit") { _ = simulator.execute(.domain(.assignCriminalKit(plan.id, nil))) }
                            ForEach(path.customKits) { kit in
                                Button(kit.name) { _ = simulator.execute(.domain(.assignCriminalKit(plan.id, kit.id))) }
                            }
                        }
                        Button("Execute") {
                            if let outcome = simulator.execute(.domain(.executeCrimePlan(plan.id))) {
                                organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            Section("Specialists") {
                ForEach(path.specialists) { specialist in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(specialist.name)
                            Spacer()
                            Text(specialist.role.title)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text("Competence \(specialist.knownFacts.contains("competence") ? String(specialist.competence) : "Unknown") · Loyalty \(specialist.knownFacts.contains("loyalty") ? String(specialist.loyalty) : "Unknown") · Relationship \(specialist.relationship)")
                            .font(.caption).foregroundStyle(.secondary)
                        if !specialist.knownFacts.isEmpty {
                            Text("Known: \(specialist.knownFacts.sorted().joined(separator: ", "))")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        HStack {
                            Button("Build relationship") {
                                if let outcome = simulator.execute(.domain(.buildSpecialistRelationship(specialist.id))) {
                                    organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                                }
                            }
                            .disabled(CrimeSystem.organizationActionUsed("relationship.\(specialist.id)", state: state))
                            Button("Reward $500") {
                                if let outcome = simulator.execute(.domain(.rewardSpecialist(specialist.id))) {
                                    organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                                }
                            }
                            .disabled(state.cash < 500 || CrimeSystem.organizationActionUsed("reward.\(specialist.id)", state: state))
                        }
                        Menu("Delegate work to \(specialist.name)") {
                            ForEach(CrimeSystem.starterOperations + [.robbery]) { operation in
                                Button(operation.title) {
                                    if let outcome = simulator.execute(.domain(.delegateCrime(specialist.id, operation))) {
                                        organizationFeedback = "\(outcome.headline). \(outcome.narrative)"
                                    }
                                }
                            }
                        }
                        .disabled(!specialist.isAvailable)
                    }
                }
            }
            if !path.rivals.isEmpty {
                Section("Rivals and territory") {
                    LabeledContent("Territory", value: "\(path.territory)")
                    ForEach(path.rivals) { rival in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(rival.name)
                                Spacer()
                                Text("Strength \(rival.strength)").font(.caption).foregroundStyle(.secondary)
                            }
                            Text("Relationship \(rival.relationship) · Hatred \(rival.hatred) · Territory \(rival.territory)")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button("Negotiate") { _ = simulator.execute(.domain(.negotiateRival(rival.id))) }
                                    .disabled(CrimeSystem.organizationActionUsed("negotiate.\(rival.id)", state: state))
                                Button("Attack", role: .destructive) { _ = simulator.execute(.domain(.attackRival(rival.id))) }
                                    .disabled(CrimeSystem.organizationActionUsed("attack.\(rival.id)", state: state))
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
            Section("Infrastructure") {
                LabeledContent("Equipment", value: "\(path.equipment.effectiveness)% effective")
                LabeledContent("Equipment condition", value: "\(path.equipment.condition)%")
                LabeledContent("Safehouses", value: "\(path.safehouses.count)")
                LabeledContent("Front business", value: path.frontBusiness?.name ?? "None")
                Button("Invest $1,000 in equipment") {
                    simulator.execute(.domain(.investCriminalEquipment))
                }
                .disabled(state.cash < 1_000)
                Button(path.safehouses.isEmpty ? "Acquire safehouse" : "Add safehouse") {
                    simulator.execute(.domain(.acquireCriminalSafehouse))
                }
                if !path.safehouses.isEmpty {
                    Button("Upgrade latest safehouse ($750)") {
                        _ = simulator.execute(.domain(.upgradeCriminalSafehouse))
                    }
                    .disabled(state.cash < 750)
                }
                if path.frontBusiness == nil {
                    Button("Start optional front business") {
                        simulator.execute(.domain(.acquireCriminalFrontBusiness))
                    }
                }
            }
        } else if state.character.age >= 14 {
            Section("Criminal path") {
                Text("Solo crime can become a gang career. Joining is cheaper and gives you infrastructure; starting an organization takes more capital and notoriety but gives you control.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Join an existing gang") {
                    if let outcome = simulator.execute(.domain(.joinGang)) { organizationFeedback = outcome.narrative }
                }
                .disabled(state.cash < CrimeSystem.gangStartupCost || (state.career.criminalPath?.notoriety ?? 0) < 5)
                Button("Start an independent organization") {
                    if let outcome = simulator.execute(.domain(.startOrganization)) { organizationFeedback = outcome.narrative }
                }
                .disabled(state.character.age < 18 || state.cash < CrimeSystem.organizationStartupCost || (state.career.criminalPath?.notoriety ?? 0) < 20)
                if let organizationFeedback { Text(organizationFeedback).font(.caption) }
            }
        }
    }

    @ViewBuilder
    private var criminalKitSection: some View {
        let path = state.career.criminalPath ?? CriminalPathState()
        let eligible = state.assets.movableAssets.filter { $0.firearm != nil || $0.vehicle != nil }
        let stolen = path.stolenAssets
        Section("Custom operation kits") {
            Text("Personal and recovered items can support solo or gang plans. Personal ownership stays in Assets; recovered items remain criminal inventory.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Create personal kit") {
                _ = simulator.execute(.domain(.createCriminalKit("")))
            }
            Menu("Solo operation kit: \(path.customKits.first(where: { $0.id == path.soloKitID })?.name ?? "None")") {
                Button("No custom kit") { _ = simulator.execute(.domain(.setSoloCriminalKit(nil))) }
                ForEach(path.customKits) { kit in
                    Button(kit.name) { _ = simulator.execute(.domain(.setSoloCriminalKit(kit.id))) }
                }
            }
            ForEach(path.customKits) { kit in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(kit.name).font(.headline)
                        Spacer()
                        Text("\(kit.assetCount) items").font(.caption).foregroundStyle(.secondary)
                    }
                    Text(kit.personalAssetIDs.compactMap { id in state.assets.movableAssets.first(where: { $0.id == id })?.displayName }.joined(separator: ", ").isEmpty ? "No personal items assigned" : kit.personalAssetIDs.compactMap { id in state.assets.movableAssets.first(where: { $0.id == id })?.displayName }.joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    let stolenNames = kit.stolenAssetIDs.compactMap { id in stolen.first(where: { $0.id == id })?.name }.joined(separator: ", ")
                    if !stolenNames.isEmpty {
                        Text("Recovered: \(stolenNames)").font(.caption).foregroundStyle(.orange)
                    }
                    let readiness = simulator.crimePlanRisk(CrimePlan(id: "kit-preview-\(kit.id)", operation: .vehicleTheft, kitID: kit.id))
                    Text("Supplies $\(kit.purchasedEquipment) · Vehicle-theft risk \(readiness.total)%")
                        .font(.caption2).foregroundStyle(readiness.total >= 65 ? .red : .secondary)
                    HStack {
                        Button("Buy $1,000 supplies") { _ = simulator.execute(.domain(.purchaseKitEquipment(kit.id, 1_000))) }
                            .buttonStyle(.bordered)
                            .disabled(state.cash < 1_000)
                        Menu("Recover") {
                            ForEach(stolen.filter { kit.stolenAssetIDs.contains($0.id) }) { item in
                                Button("Fence \(item.name)") { _ = simulator.execute(.domain(.convertStolenAsset(item.id, .fence))) }
                                if path.isOrganization, path.frontBusiness != nil {
                                    Button("Front business: \(item.name)") { _ = simulator.execute(.domain(.convertStolenAsset(item.id, .frontBusiness))) }
                                }
                            }
                        }
                        .disabled(stolen.filter { kit.stolenAssetIDs.contains($0.id) }.isEmpty)
                    }
                    Button(kit.personalAssetIDs.count == eligible.count ? "Refresh personal items" : "Use eligible personal items") {
                        _ = simulator.execute(.domain(.setCriminalKitAssets(kit.id, eligible.map(\.id), stolen.map(\.id))))
                    }
                    .buttonStyle(.bordered)
                }
            }
            if !stolen.isEmpty {
                ForEach(stolen) { item in
                    HStack {
                        Text(item.name)
                        Spacer()
                        Text("$\(item.estimatedValue * item.condition / 100)").font(.caption).foregroundStyle(.secondary)
                        Button("Move value") { _ = simulator.execute(.domain(.recoverStolenAsset(item.id))) }
                            .buttonStyle(.bordered)
                    }
                }
            }
        }
    }
}

private enum PendingAssetShopTransaction: Identifiable {
    case purchase(AssetListing)
    case upgrade(OwnedAsset, FirearmUpgradeDefinition)
    case saleAsset(OwnedAsset)
    case saleProperty(OwnedProperty)

    var id: String {
        switch self {
        case .purchase(let listing): "purchase-\(listing.id)"
        case .upgrade(let owned, let upgrade): "upgrade-\(owned.id)-\(upgrade.id.rawValue)"
        case .saleAsset(let owned): "sale-\(owned.id)"
        case .saleProperty(let owned): "sale-property-\(owned.id)"
        }
    }

    var title: String {
        switch self {
        case .purchase(let listing): "Buy \(listing.name)?"
        case .upgrade(_, let upgrade): "Add \(upgrade.name)?"
        case .saleAsset(let owned): "Sell \(owned.displayName)?"
        case .saleProperty(let owned): "Sell \(owned.name)?"
        }
    }

    var confirmationLabel: String {
        switch self {
        case .purchase: "Confirm purchase"
        case .upgrade: "Confirm upgrade"
        case .saleAsset, .saleProperty: "Confirm sale"
        }
    }

    func message(in state: LifeState) -> String {
        switch self {
        case .purchase(let listing):
            switch AssetSystem.purchaseTerms(for: listing, state: state) {
            case .cash(let price): "Pay $\(price) now. Immediate resale would return $\(price * 65 / 100)."
            case .mortgage(let value, let down, let annual, _): "Pay $\(down) now for a $\(value) property, with a $\(value - down) mortgage. Annual mortgage payments $\(EconomyPolicy.monthlyMortgage(value - down) * 12), plus $\(annual) operating costs."
            }
        case .upgrade(_, let upgrade):
            upgrade.market == .illicit
                ? "Pay $\(upgrade.price). This prohibited modification adds \(upgrade.heat) heat."
                : "Pay $\(upgrade.price). This lawful accessory adds no heat."
        case .saleAsset(let owned):
            "The sale returns $\(owned.resaleValue)."
        case .saleProperty(let owned):
            "The improved value is $\(owned.currentValue). After the $\(owned.mortgageBalance) mortgage and $\(owned.closingCost) closing cost, the sale returns $\(owned.saleProceeds)."
        }
    }
}

private enum AssetShopSheet: Identifiable {
    case manageProperty(UInt64)
    case manageVehicle(UInt64)
    case manageFirearm(UInt64)
    case renameVehicle(UInt64)
    case gift(UInt64)
    case liquidation

    var id: String {
        switch self {
        case .manageProperty(let id): "manage-property-\(id)"
        case .manageVehicle(let id): "manage-vehicle-\(id)"
        case .manageFirearm(let id): "manage-firearm-\(id)"
        case .renameVehicle(let id): "rename-vehicle-\(id)"
        case .gift(let id): "gift-\(id)"
        case .liquidation: "liquidation"
        }
    }
}

private struct AssetShopView: View {
    @ObservedObject var simulator: LifeSimulator
    @Environment(\.gameDismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var assetPillID = AssetDomainPill.overview.rawValue
    @State private var firearmMarket: FirearmMarket = .legal
    @State private var vehicleKind: VehicleKind = .car
    @State private var carGroup: CarCatalogGroup = .everyday
    @State private var pending: PendingAssetShopTransaction?
    @State private var presentedSheet: AssetShopSheet?
    @State private var transactionMessage: String?
    /// The last purchase reports inside its own shop row instead of a banner.
    @State private var purchaseReceipt: (listingID: String, message: String)?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                DomainPillBar(tabs: DomainPillCatalog.assetTabs, selection: $assetPillID)
                    .padding(.horizontal)
                    .padding(.vertical, 8)

                List {
                Section {
                    HStack(spacing: 12) {
                        GameEmblem(symbol: "shippingbox.fill", size: 50)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Asset equity").font(.caption.bold()).foregroundStyle(.secondary)
                            Text(MoneyText.exact(simulator.state.assets.totalValue)).font(.title2.bold())
                            Text("\(simulator.state.assets.ownedCount) owned").font(.subheadline).foregroundStyle(.secondary)
                            HStack(spacing: 4) {
                                Text("Cash")
                                CashCountingText(amount: simulator.state.cash)
                            }.font(.subheadline).foregroundStyle(.secondary)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).gameWash().listRowInsets(EdgeInsets())
                    if assetPill == .overview {
                        LabeledContent("Annual commitments", value: MoneyText.exact(portfolio.annualCommitments))
                        LabeledContent("Est. gross rent / year", value: MoneyText.exact(portfolio.projectedGrossRent))
                            .foregroundStyle(portfolio.projectedGrossRent > 0 ? Color.green : Color.secondary)
                        if portfolio.delinquentProperties > 0 {
                            Label("\(portfolio.delinquentProperties) delinquent properties", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                        }
                        if portfolio.vacantRentals > 0 {
                            Label("\(portfolio.vacantRentals) vacant rentals", systemImage: "house")
                                .foregroundStyle(.secondary)
                        }
                        if portfolio.annualVehicleUpkeep > 0 {
                            LabeledContent("Vehicle upkeep / year", value: MoneyText.exact(portfolio.annualVehicleUpkeep))
                        }
                        if simulator.state.character.age >= 18,
                           simulator.state.cash + EconomyCalculator.forecast(simulator.state).detail.expectedNet < 0 {
                            Label("Next year may leave unpaid bills", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption.bold()).foregroundStyle(.red)
                        }
                        Text("Commitments include property costs, mortgages and vehicle upkeep. Rent is estimated before costs.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    DisclosureGroup("Portfolio details") {
                    LabeledContent("Resale value", value: "$\(simulator.state.assets.currentResaleValue)")
                    LabeledContent("Gifts made", value: "\(simulator.state.assets.movableAssetsGifted)")
                    LabeledContent("Assets lost", value: "\(simulator.state.assets.movableAssetsLost)")
                    LabeledContent("Notoriety", value: "\(simulator.state.assets.notoriety.score)")
                    }
                    if !simulator.state.assets.recoveryCases.isEmpty {
                        Section("Open recovery cases") {
                            ForEach(simulator.state.assets.recoveryCases) { recoveryCase in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(recoveryCase.assetName)
                                        Text("Evidence \(recoveryCase.evidence)% · estimated value $\(recoveryCase.estimatedValue)")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("Investigate") { _ = simulator.execute(.domain(.investigateAssetLoss(recoveryCase.id))) }
                                        .buttonStyle(.bordered)
                                        .disabled(simulator.state.cash < max(250, recoveryCase.estimatedValue * 10 / 100))
                                }
                            }
                        }
                    }
                    Button("Emergency liquidation") { presentedSheet = .liquidation }
                        .disabled(simulator.state.assets.movableAssets.isEmpty || simulator.state.pendingEvent != nil)
                    if assetPill == .overview {
                        Text("Choose a category to buy or manage what you own.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                    LabeledContent("\(category.title) value", value: "$\(categoryValue)")
                    LabeledContent("Mortgage debt", value: "$\(simulator.state.assets.totalMortgageDebt)")
                    if category == .houses {
                        LabeledContent("Market value", value: "$\(simulator.state.assets.propertyMarketValue)")
                        LabeledContent("Rentals", value: "\(simulator.state.assets.occupiedRentalCount) occupied · \(simulator.state.assets.vacantRentalCount) vacant")
                        LabeledContent("Last rent", value: "$\(simulator.state.assets.lastRentalIncome)")
                    }
                    }
                    if assetPill != .overview, category == .guns {
                        LabeledContent("Legal status", value: simulator.state.legal.record.rawValue.capitalized)
                        LabeledContent("Firearm heat", value: "\(simulator.state.legal.firearmHeat)")
                        if simulator.state.legal.isUnderSupervision {
                            LabeledContent("Supervision", value: "\(simulator.state.legal.supervisionYearsRemaining)y remaining")
                        }
                    }
                }

                if assetPill == .overview {
                    portfolioHoldings
                }

                if assetPill != .overview, category == .guns {
                    Section("Firearm market") {
                        Picker("Market", selection: $firearmMarket) {
                            ForEach(FirearmMarket.allCases) { market in Text(market.title).tag(market) }
                        }
                        .pickerStyle(.segmented)
                        if firearmMarket == .illicit {
                            Text("Illegal purchases and prohibited upgrades create persistent heat, confiscation risk, and felony exposure.")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                }

                if assetPill == .vehicles {
                    Section("Vehicle class") {
                        Menu {
                            ForEach(VehicleKind.allCases) { kind in
                                Button {
                                    vehicleKind = kind
                                } label: {
                                    Label(kind.title, systemImage: kind.symbol)
                                }
                            }
                        } label: {
                            LabeledContent("Vehicle class", value: vehicleKind.title)
                        }
                        .accessibilityIdentifier("Vehicle Class Menu")
                        if vehicleKind == .car {
                            if dynamicTypeSize.isAccessibilitySize {
                                Menu {
                                    ForEach(CarCatalogGroup.allCases) { group in
                                        Button(group.title) { carGroup = group }
                                            .accessibilityIdentifier("Car Group Choice \(group.title)")
                                    }
                                } label: {
                                    LabeledContent("Car group", value: carGroup.title)
                                }
                                .accessibilityIdentifier("Car Group Menu")
                            } else {
                                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                    ForEach(CarCatalogGroup.allCases) { group in
                                        Button(group.title) { carGroup = group }
                                            .buttonStyle(.bordered)
                                            .tint(carGroup == group ? .accentColor : .secondary)
                                            .frame(maxWidth: .infinity)
                                            .accessibilityIdentifier("Car Group \(group.title)")
                                            .accessibilityAddTraits(carGroup == group ? .isSelected : [])
                                    }
                                }
                            }
                        }
                        Text("Vehicle ownership adds annual upkeep. Repairs are handled separately when needed.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if assetPill != .overview {
                Section("Shop") {
                    // Keep the result visible if the bought listing left the shop.
                    if let receipt = purchaseReceipt, !visibleListings.contains(where: { $0.id == receipt.listingID }) {
                        purchaseResult(receipt.message)
                    }
                    ForEach(visibleListings) { listing in
                        shopRow(listing)
                    }
                }

                Section("Owned · \(ownedCount)") {
                    if category == .houses {
                        if simulator.state.assets.properties.isEmpty {
                            Text("No houses owned.").foregroundStyle(.secondary)
                        } else {
                            ForEach(simulator.state.assets.properties) { property in propertyRow(property) }
                        }
                    } else {
                        let owned = simulator.state.assets.movableAssets.filter {
                            $0.category == category && (category != .cars || $0.vehicle?.kind == vehicleKind)
                        }
                        if owned.isEmpty {
                            Text("Nothing owned in this category.").foregroundStyle(.secondary)
                        } else {
                            ForEach(owned) { item in assetRow(item) }
                        }
                    }
                }

                if category == .houses, !simulator.state.assets.propertyHistory.isEmpty {
                    Section("Property history") {
                        ForEach(simulator.state.assets.propertyHistory) { record in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(record.name).font(.headline)
                                Text("\(record.reason.reviewText.capitalized) at age \(record.exitAge) · cash returned $\(record.cashRecovered)")
                                    .font(.caption)
                                    .foregroundStyle(record.reason == .foreclosed ? .red : .secondary)
                            }
                        }
                    }
                }
                }

                }
                .id("\(assetPillID)-\(firearmMarket.rawValue)-\(vehicleKind.rawValue)")
            }
            .safeAreaInset(edge: .bottom) {
                if let transactionMessage {
                    HStack {
                        Text(transactionMessage).font(.footnote.bold())
                            .accessibilityIdentifier("Asset Transaction Feedback")
                        Spacer()
                        Button { self.transactionMessage = nil } label: {
                            Image(systemName: "xmark").frame(width: 44, height: 44)
                        }.accessibilityLabel("Dismiss transaction")
                    }.padding(.horizontal).padding(.vertical, 6).background(GamePalette.surface)
                }
            }
            .gameTitle("Assets")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { GameClose() }
            }
        }
        .gameDecision(
            pending?.title ?? "Confirm transaction",
            // Purchases confirm inside the shop row; other transactions still ask here.
            isPresented: Binding(
                get: {
                    if case .purchase = pending { return false }
                    return pending != nil
                },
                set: { if !$0 { pending = nil } }
            )
        ) {
            Button(pending?.confirmationLabel ?? "Confirm") { commitPendingTransaction() }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            if case .purchase(let listing) = pending,
               let preview = AssetSystem.purchasePreview(for: listing, state: simulator.state) {
                VStack(spacing: 8) {
                    LabeledContent("Due now", value: MoneyText.exact(preview.cashDue))
                    LabeledContent("Cash after purchase", value: MoneyText.exact(preview.cashAfter))
                        .foregroundStyle(preview.cashAfter < 0 ? Color.red : Color.secondary)
                    if let depreciation = preview.estimatedFirstYearDepreciation {
                        LabeledContent("Est. first-year value loss", value: MoneyText.exact(depreciation))
                        Text("Depreciation reduces resale value and does not charge cash.")
                            .font(.caption)
                    }
                    if preview.estimatedAnnualVehicleUpkeep > 0 {
                        LabeledContent("Est. upkeep / year", value: MoneyText.exact(preview.estimatedAnnualVehicleUpkeep))
                    }
                    if preview.mortgageBalance > 0 {
                        Divider()
                        LabeledContent("Mortgage balance", value: MoneyText.exact(preview.mortgageBalance))
                        LabeledContent("Mortgage payments / year", value: MoneyText.exact(preview.annualMortgagePayments))
                        LabeledContent("Est. property costs / year", value: MoneyText.exact(preview.estimatedAnnualPropertyCosts))
                        Text("Property costs can change with market conditions.")
                            .font(.caption)
                    }
                }
            } else {
                Text(pending?.message(in: simulator.state) ?? "")
            }
        }
        .gamePanel(item: $presentedSheet) { destination in
            switch destination {
            case .manageProperty(let propertyID):
                PropertyManagerView(simulator: simulator, propertyID: propertyID)
            case .manageVehicle(let ownershipID):
                VehicleManagerView(simulator: simulator, ownershipID: ownershipID)
            case .manageFirearm(let ownershipID):
                FirearmManagerView(simulator: simulator, ownershipID: ownershipID)
            case .renameVehicle(let ownershipID):
                VehicleRenameView(simulator: simulator, ownershipID: ownershipID)
            case .gift(let ownershipID):
                GiftAssetView(simulator: simulator, ownershipID: ownershipID)
            case .liquidation:
                AssetLiquidationView(simulator: simulator)
            }
        }
    }

    private var portfolio: AssetPortfolioSummary {
        AssetSystem.portfolioSummary(assets: simulator.state.assets, world: WorldSystem.modifiers(for: simulator.state.world))
    }

    @ViewBuilder private var portfolioHoldings: some View {
        let properties = simulator.state.assets.properties
        let vehicles = simulator.state.assets.movableAssets.filter { $0.vehicle != nil }
        let jewelry = simulator.state.assets.movableAssets.filter { $0.category == .jewelry }
        let propertiesNeedingAttention = properties.filter { $0.delinquentYears >= 2 || $0.condition < 50 || $0.use == .vacant }
        let vehiclesNeedingAttention = vehicles.filter { $0.vehicle?.repairState != .healthy }
        if !propertiesNeedingAttention.isEmpty || !vehiclesNeedingAttention.isEmpty {
            Section("Needs attention") {
                ForEach(propertiesNeedingAttention) { property in
                    Button { presentedSheet = .manageProperty(property.id) } label: {
                        assetAttentionRow(property.name, symbol: "house.fill",
                                          reason: property.delinquentYears >= 2 ? "Mortgage delinquent"
                                            : property.condition < 50 ? "Major repairs needed" : "Vacant")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Review property warning \(property.id)")
                }
                ForEach(vehiclesNeedingAttention) { owned in
                    Button { presentedSheet = .manageVehicle(owned.id) } label: {
                        assetAttentionRow(owned.displayName, symbol: owned.vehicle?.kind.symbol ?? "car.fill",
                                          reason: owned.vehicle?.repairState == .totaled ? "Totaled" : "Repair needed")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Review vehicle warning \(owned.id)")
                }
            }
        }
        if !properties.isEmpty || !vehicles.isEmpty || !jewelry.isEmpty {
            Section("Holdings") {
                ForEach(properties) { property in
                    let warning = property.delinquentYears >= 2 ? "Mortgage delinquent"
                        : property.condition < 50 ? "Major repairs needed"
                        : property.use == .vacant ? "Vacant" : nil
                    Button { presentedSheet = .manageProperty(property.id) } label: {
                        holdingSummary(
                            property.name, symbol: "house.fill", value: property.equity,
                            detail: "\(property.locationLabel) · condition \(property.condition)%",
                            warning: warning
                        )
                    }.buttonStyle(.plain)
                }
                ForEach(vehicles) { owned in
                    if let vehicle = owned.vehicle {
                        Button { presentedSheet = .manageVehicle(owned.id) } label: {
                            holdingSummary(
                                owned.displayName, symbol: vehicle.kind.symbol, value: owned.resaleValue,
                                detail: "\(vehicle.kind.title) · condition \(vehicle.condition)%",
                                warning: vehicle.repairState == .needsRepair ? "Repair needed" : nil
                            )
                        }.buttonStyle(.plain)
                    }
                }
                ForEach(jewelry) { owned in
                    Button { assetPillID = AssetDomainPill.jewelry.rawValue } label: {
                        holdingSummary(
                            owned.displayName, symbol: "diamond.fill", value: owned.resaleValue,
                            detail: owned.jewelry.map { "Condition \($0.condition)%" } ?? "Jewelry",
                            warning: nil
                        )
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func assetAttentionRow(_ title: String, symbol: String, reason: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).frame(width: 28).foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(reason).font(.caption.bold()).foregroundStyle(.red)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44, alignment: .center)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens management options")
    }

    private func holdingSummary(_ title: String, symbol: String, value: Int, detail: String, warning: String?) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return layout {
            Image(systemName: symbol).frame(width: 28).foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(.secondary)
                if let warning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption.bold()).foregroundStyle(.red)
                }
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 4) }
            Text(MoneyText.exact(value)).font(.subheadline.bold().monospacedDigit())
            if !dynamicTypeSize.isAccessibilitySize {
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var assetPill: AssetDomainPill { AssetDomainPill(rawValue: assetPillID) ?? .overview }

    private var category: AssetCategory { assetPill.assetCategory ?? .cars }

    @ViewBuilder
    private func shopRow(_ listing: AssetListing) -> some View {
        let availability = simulator.assetAvailability(for: listing)
        VStack(alignment: .leading, spacing: 8) {
            Label(listing.name, systemImage: symbolName(for: listing)).font(.headline)
            Text(listing.detail).font(.caption).foregroundStyle(.secondary)
            if let firearm = listing.firearm {
                Text("\(firearm.rarity.rawValue.capitalized) · \(firearm.market.title)\(firearm.heat > 0 ? " · heat +\(firearm.heat)" : " · no heat")")
                    .font(.caption.bold())
                    .foregroundStyle(firearm.heat > 0 ? .orange : .secondary)
            }
            if let property = listing.property {
                Text("\(property.tier.rawValue.capitalized) \(property.type.rawValue.capitalized)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            if let vehicle = listing.vehicle {
                Text(vehicle.bodyStyle.map { "\(vehicle.carGroup?.title ?? vehicle.kind.title) · \($0.title)" } ?? vehicle.kind.title)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            Text(termsText(AssetSystem.purchaseTerms(for: listing, state: simulator.state))).font(.subheadline)
            if listing.category == .guns {
                Text("Ownership only · secure storage required")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if case .locked(let reason) = availability {
                Text(reason).font(.caption.bold()).foregroundStyle(.red)
            }
            if case .purchase(let chosen) = pending, chosen.id == listing.id {
                purchaseConfirmation(listing)
            } else {
                Button("Buy") {
                    purchaseReceipt = nil
                    pending = .purchase(listing)
                }
                .buttonStyle(.borderedProminent)
                .disabled(availability != .available)
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
                .accessibilityIdentifier("Buy \(listing.name)")
            }
            if let receipt = purchaseReceipt, receipt.listingID == listing.id {
                purchaseResult(receipt.message)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func purchaseConfirmation(_ listing: AssetListing) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let preview = AssetSystem.purchasePreview(for: listing, state: simulator.state) {
                LabeledContent("Due now", value: MoneyText.exact(preview.cashDue))
                LabeledContent("Cash after purchase", value: MoneyText.exact(preview.cashAfter))
                    .foregroundStyle(preview.cashAfter < 0 ? Color.red : Color.secondary)
                if let depreciation = preview.estimatedFirstYearDepreciation {
                    LabeledContent("Est. first-year value loss", value: MoneyText.exact(depreciation))
                    Text("Depreciation reduces resale value and does not charge cash.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if preview.estimatedAnnualVehicleUpkeep > 0 {
                    LabeledContent("Est. upkeep / year", value: MoneyText.exact(preview.estimatedAnnualVehicleUpkeep))
                }
                if preview.mortgageBalance > 0 {
                    Divider()
                    LabeledContent("Mortgage balance", value: MoneyText.exact(preview.mortgageBalance))
                    LabeledContent("Mortgage payments / year", value: MoneyText.exact(preview.annualMortgagePayments))
                    LabeledContent("Est. property costs / year", value: MoneyText.exact(preview.estimatedAnnualPropertyCosts))
                    Text("Property costs can change with market conditions.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                Button("Confirm purchase") { commitPendingTransaction() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("Confirm purchase")
                Button("Cancel") { pending = nil }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("Cancel")
            }
        }
        .font(.subheadline)
    }

    private func purchaseResult(_ message: String) -> some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.footnote.bold())
            .foregroundStyle(.green)
            .accessibilityIdentifier("Asset Transaction Feedback")
    }

    @ViewBuilder
    private func assetRow(_ owned: OwnedAsset) -> some View {
        let committedToKit = AssetSystem.committedCriminalAssetIDs(state: simulator.state).contains(owned.id)
        VStack(alignment: .leading, spacing: 7) {
            Label(owned.displayName, systemImage: symbolName(for: owned)).font(.headline)
            if owned.vehicle?.customName != nil {
                Text("Originally \(owned.name)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text("Bought age \(owned.purchaseAge) · paid $\(owned.purchasePrice)").font(.caption).foregroundStyle(.secondary)
            if let firearm = owned.firearm {
                Text("\(firearm.rarity.rawValue.capitalized) · \(firearm.market.title) · exposure \(firearm.totalHeat + firearm.storageRisk + firearm.conditionRisk)")
                    .font(.caption.bold())
                    .foregroundStyle(firearm.totalHeat + firearm.storageRisk + firearm.conditionRisk > 0 ? Color.orange : Color.secondary)
                Text("Condition \(firearm.condition)% · \(firearm.secureStorage ? "secure storage" : "unsecured storage")")
                    .font(.caption2)
                    .foregroundStyle(firearm.secureStorage ? Color.secondary : Color.orange)
                Button("Manage Firearm") { presentedSheet = .manageFirearm(owned.id) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("Manage Firearm \(owned.id)")
                if !firearm.upgrades.isEmpty {
                    Text("Upgrades: \(firearm.upgrades.map { FirearmUpgradeCatalog.definition(for: $0).name }.joined(separator: ", "))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ForEach(FirearmUpgradeCatalog.all.filter { !firearm.upgrades.contains($0.id) }) { upgrade in
                    let availability = simulator.firearmUpgradeAvailability(upgrade, ownershipID: owned.id)
                    VStack(alignment: .leading, spacing: 3) {
                        Button("Add \(upgrade.name) · $\(upgrade.price)") { pending = .upgrade(owned, upgrade) }
                            .buttonStyle(.bordered)
                            .disabled(availability != .available)
                            .accessibilityIdentifier("Upgrade \(owned.id) \(upgrade.id.rawValue)")
                        if case .locked(let reason) = availability {
                            Text(reason).font(.caption2).foregroundStyle(.red)
                        }
                    }
                }
            }
            if let vehicle = owned.vehicle {
                Text(vehicle.kind.singularTitle)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Text("Condition \(vehicle.condition)% · value $\(vehicle.currentValue) · reliability \(vehicle.reliability)%")
                    .font(.caption2)
                    .foregroundStyle(vehicle.repairState == .healthy ? Color.secondary : Color.orange)
                if vehicle.repairState == .needsRepair {
                    Text("Breakdown repair needed").font(.caption.bold()).foregroundStyle(.orange)
                } else if vehicle.repairState == .totaled {
                    Text("Totaled").font(.caption.bold()).foregroundStyle(.red)
                }
                Button("Manage Vehicle") { presentedSheet = .manageVehicle(owned.id) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("Manage Vehicle \(owned.id)")
                Button("Rename") { presentedSheet = .renameVehicle(owned.id) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("Rename Vehicle \(owned.id)")
            }
            if let jewelry = owned.jewelry {
                Text("Market value $\(jewelry.marketValue) · condition \(jewelry.condition)%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text("Sale value $\(owned.resaleValue)").font(.subheadline.bold()).foregroundStyle(.primary)
            if committedToKit {
                Text("Committed to an active criminal kit").font(.caption.bold()).foregroundStyle(.orange)
            }
            Button("Gift") { presentedSheet = .gift(owned.id) }
                .buttonStyle(.bordered)
                .disabled(committedToKit || simulator.state.finance.economy.workoutYearsRemaining > 0 || simulator.state.partner == nil && simulator.state.family.contacts.isEmpty && simulator.state.npcs.all.isEmpty)
            Button("Sell") { pending = .saleAsset(owned) }
                .buttonStyle(.bordered)
                .disabled(committedToKit)
                .accessibilityIdentifier("Sell \(owned.displayName) \(owned.id)")
        }
        .padding(.vertical, 3)
    }

    @ViewBuilder
    private func propertyRow(_ owned: OwnedProperty) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(owned.name).font(.headline)
                Text(owned.locationLabel).font(.caption.bold()).foregroundStyle(.secondary)
            }
            if let type = owned.propertyType, let tier = owned.propertyTier {
                Text("\(tier.rawValue.capitalized) \(type.rawValue.capitalized)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            Text("Value $\(owned.currentValue) · equity $\(owned.equity) · mortgage $\(owned.mortgageBalance)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("$\(owned.totalAnnualCost)/yr · \(owned.amenities.count) amenit\(owned.amenities.count == 1 ? "y" : "ies")")
                .font(.caption)
                .foregroundStyle(.secondary)
            if owned.use == .rental || owned.use == .vacant {
                let flow = AssetSystem.propertyCashFlow(owned, world: WorldSystem.modifiers(for: simulator.state.world))
                LabeledContent("Est. cash flow / year", value: MoneyText.exact(flow.netBeforeTax))
                    .font(.caption.bold())
                    .foregroundStyle(flow.netBeforeTax < 0 ? Color.red : flow.netBeforeTax > 0 ? Color.green : Color.secondary)
                Text("Rent \(MoneyText.exact(flow.grossRent)) · mortgage \(MoneyText.exact(flow.mortgagePayments)) · costs \(MoneyText.exact(flow.operatingCosts))")
                    .font(.caption2).foregroundStyle(.secondary)
            }
            if owned.improvementValue > 0 {
                Text("Improvement value +$\(owned.improvementValue) · upkeep $\(owned.amenityUpkeep)/yr")
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
            }
            if owned.delinquentYears >= 2 {
                Text("Mortgage delinquent").font(.caption.bold()).foregroundStyle(.red)
            }
            Text("Condition \(owned.condition)% · \(owned.conditionBand.title)")
                .font(.caption.bold())
                .foregroundStyle(owned.condition < 40 ? Color.red : Color.secondary)
            if owned.use == .rental {
                Text("Expected rent $\(owned.expectedMarketRent)/yr · \(owned.rental?.tenant?.name ?? "searching")")
                    .font(.caption)
                    .foregroundStyle(owned.rental?.tenant == nil ? Color.secondary : Color.primary)
            }
            Button("Manage Property") { presentedSheet = .manageProperty(owned.id) }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("Manage Property \(owned.id)")
            Text("Sale proceeds $\(owned.saleProceeds)").font(.subheadline.bold()).foregroundStyle(.primary)
            Button("Sell") { pending = .saleProperty(owned) }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("Sell \(owned.name) \(owned.id)")
        }
        .padding(.vertical, 3)
    }

    private func termsText(_ terms: AssetPurchaseTerms) -> String {
        switch terms {
        case .cash(let price): "$\(price) cash · sells for $\(price * 65 / 100)"
        case .mortgage(let value, let down, let annual, _): "$\(value) value · $\(down) down · $\(annual)/yr"
        }
    }

    private var categoryValue: Int {
        if category == .houses { return simulator.state.assets.propertyEquity }
        if category == .cars { return simulator.state.assets.vehicleValue(of: vehicleKind) }
        return simulator.state.assets.movableAssets
            .filter { $0.category == category }
            .reduce(0) { $0 + $1.resaleValue }
    }

    private var visibleListings: [AssetListing] {
        if category == .guns { return AssetCatalog.firearmListings(in: firearmMarket) }
        if category == .cars {
            return vehicleKind == .car
                ? AssetCatalog.carListings(in: carGroup)
                : AssetCatalog.vehicleListings(of: vehicleKind)
        }
        return AssetCatalog.listings(in: category)
    }

    private func symbolName(for listing: AssetListing) -> String {
        let candidate = listing.vehicle?.symbolName ?? listing.category.symbol
        return UIImage(systemName: candidate) == nil ? "car.fill" : candidate
    }

    private func symbolName(for owned: OwnedAsset) -> String {
        let candidate = AssetCatalog.listing(for: owned.listingID)?.vehicle?.symbolName
            ?? owned.vehicle?.kind.symbol
            ?? owned.category.symbol
        return UIImage(systemName: candidate) == nil ? "car.fill" : candidate
    }

    private var ownedCount: Int {
        category == .cars
            ? simulator.state.assets.vehicleCount(of: vehicleKind)
            : simulator.state.assets.count(in: category)
    }

    private func commitPendingTransaction() {
        guard let pending else { return }
        let outcome: ActionOutcome?
        switch pending {
        case .purchase(let listing):
            outcome = simulator.execute(.domain(.purchaseAsset(listing.id)))
        case .upgrade(let owned, let upgrade):
            outcome = simulator.execute(.domain(.upgradeFirearm(owned.id, upgrade.id)))
        case .saleAsset(let owned):
            outcome = simulator.execute(.domain(.sellAsset(owned.id)))
        case .saleProperty(let owned):
            outcome = simulator.execute(.domain(.sellAsset(owned.id)))
        }
        let message = outcome.map { "\($0.headline). \($0.narrative)" }
        if case .purchase(let listing) = pending {
            purchaseReceipt = message.map { (listing.id, $0) }
            transactionMessage = nil
        } else {
            purchaseReceipt = nil
            transactionMessage = message
        }
        self.pending = nil
    }
}

private struct GiftAssetView: View {
    @ObservedObject var simulator: LifeSimulator
    let ownershipID: UInt64
    @Environment(\.gameDismiss) private var dismiss
    @State private var pendingRecipient: AssetGiftRecipient?

    private var recipients: [(AssetGiftRecipient, String)] {
        var result: [(AssetGiftRecipient, String)] = []
        if let partner = simulator.state.partner { result.append((.partner, "Partner · \(partner.name)")) }
        result += simulator.state.family.contacts.map { (.family(contactID: $0.id), "Family · \($0.name)") }
        result += simulator.state.npcs.all.map { (.cast(memberID: $0.memberID), "\($0.name) · \($0.role.title)") }
        return result
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Give this asset") {
                    Text(simulator.state.assets.movableAssets.first(where: { $0.id == ownershipID })?.displayName ?? "Asset unavailable")
                        .font(.headline)
                    Text("The asset leaves your portfolio. The recipient relationship improves based on its current resale value.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Recipient") {
                    ForEach(recipients, id: \.0.id) { recipient, label in
                        Button(label) {
                            pendingRecipient = recipient
                        }
                    }
                }
            }
            .gameTitle("Gift Asset")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .gameDecision(
            "Confirm gift",
            isPresented: Binding(get: { pendingRecipient != nil }, set: { if !$0 { pendingRecipient = nil } })
        ) {
            Button("Confirm gift") {
                if let recipient = pendingRecipient {
                    _ = simulator.execute(.domain(.giftAsset(ownershipID, recipient)))
                }
                dismiss()
            }
            Button("Cancel", role: .cancel) { pendingRecipient = nil }
        } message: {
            if let recipient = pendingRecipient,
               let preview = AssetSystem.giftPreview(ownershipID: ownershipID, recipient: recipient, state: simulator.state) {
                Text("Give \(preview.assetName) (resale $\(preview.resaleValue)) to \(preview.recipientName). Bond/rapport +\(preview.relationshipDelta); future support $\(preview.reciprocityValue). The asset leaves your portfolio and the gift is cash-neutral.")
            }
        }
    }
}

private struct AssetLiquidationView: View {
    @ObservedObject var simulator: LifeSimulator
    @Environment(\.gameDismiss) private var dismiss
    @State private var selectedIDs: Set<UInt64> = []

    private var assets: [OwnedAsset] { AssetSystem.selectableLiquidationAssets(state: simulator.state) }
    private var proceeds: Int { assets.filter { selectedIDs.contains($0.id) }.reduce(0) { $0 + $1.resaleValue } }

    var body: some View {
        NavigationStack {
            List {
                Section("Select movable assets") {
                    ForEach(assets) { asset in
                        Button {
                            if selectedIDs.contains(asset.id) { selectedIDs.remove(asset.id) } else { selectedIDs.insert(asset.id) }
                        } label: {
                            HStack {
                                Image(systemName: selectedIDs.contains(asset.id) ? "checkmark.circle.fill" : "circle")
                                VStack(alignment: .leading) {
                                    Text(asset.displayName)
                                    Text("Resale $\(asset.resaleValue)").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                Section("Release cash") {
                    LabeledContent("Selected proceeds", value: "$\(proceeds)")
                    Button("Sell selected assets") {
                        _ = simulator.execute(.domain(.liquidateAssets(Array(selectedIDs))))
                        dismiss()
                    }
                    .disabled(selectedIDs.isEmpty)
                }
            }
            .gameTitle("Emergency Liquidation")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

private struct FirearmManagerView: View {
    @ObservedObject var simulator: LifeSimulator
    let ownershipID: UInt64
    @Environment(\.gameDismiss) private var dismiss
    @State private var feedback: String?

    private var owned: OwnedAsset? {
        simulator.state.assets.movableAssets.first(where: { $0.id == ownershipID && $0.firearm != nil })
    }

    var body: some View {
        NavigationStack {
            List {
                if let firearm = owned?.firearm {
                    Section("Firearm") {
                        LabeledContent("Market", value: firearm.market.title)
                        LabeledContent("Rarity", value: firearm.rarity.rawValue.capitalized)
                        LabeledContent("Condition", value: "\(firearm.condition)%")
                        LabeledContent("Legal exposure", value: "\(firearm.totalHeat + firearm.storageRisk + firearm.conditionRisk)")
                        LabeledContent("Storage", value: firearm.secureStorage ? "Secure" : "Unsecured")
                        Text("Ownership effects are limited to legal exposure and storage status; no operational use is simulated.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Section("Management") {
                        ForEach(FirearmManagementAction.allCases) { action in
                            let availability = simulator.firearmManagementAvailability(action, ownershipID: ownershipID)
                            Button {
                                if let outcome = simulator.execute(.domain(.manageFirearm(ownershipID, action))) {
                                    feedback = "\(outcome.headline). \(outcome.narrative)"
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(action.title) · $\(action.price)")
                                    if case .locked(let reason) = availability {
                                        Text(reason).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .disabled(availability != .available)
                        }
                    }
                    if let feedback {
                        Section("Latest") { Text(feedback) }
                    }
                } else {
                    ContentUnavailableView("Firearm unavailable", systemImage: "scope")
                }
            }
            .gameTitle(owned?.displayName ?? "Firearm")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { GameClose() }
            }
        }
    }
}

private enum VehicleDecision: Identifiable {
    case maintenance(VehicleMaintenanceKind), sell

    var id: String {
        switch self {
        case .maintenance(let kind): kind.rawValue
        case .sell: "sell"
        }
    }
}

private struct OwnershipSaleSummary: View {
    let proceeds: Int
    let annualCosts: Int

    var body: some View {
        LabeledContent("Sale proceeds now", value: MoneyText.exact(proceeds))
        LabeledContent("Annual costs if kept", value: MoneyText.exact(annualCosts))
        Text("Selling ends ownership and future costs. Repair keeps the asset.")
            .font(.caption).foregroundStyle(.secondary)
    }
}

private struct VehicleManagerView: View {
    @ObservedObject var simulator: LifeSimulator
    let ownershipID: UInt64
    @Environment(\.gameDismiss) private var dismiss
    @State private var feedback: String?
    @State private var pending: VehicleDecision?

    private var owned: OwnedAsset? {
        simulator.state.assets.movableAssets.first(where: { $0.id == ownershipID && $0.vehicle != nil })
    }

    var body: some View {
        NavigationStack {
            List {
                if let owned, let vehicle = owned.vehicle {
                    Section("Vehicle") {
                        LabeledContent("Type", value: vehicle.kind.singularTitle)
                        LabeledContent("Age", value: "\(max(0, simulator.state.character.age - owned.purchaseAge)) years")
                        LabeledContent("Condition", value: "\(vehicle.condition)%")
                        LabeledContent("Reliability", value: "\(vehicle.reliability)%")
                        LabeledContent("Current value", value: "$\(vehicle.currentValue)")
                        LabeledContent("Estimated resale", value: "$\(owned.resaleValue)")
                        LabeledContent("Est. upkeep / year", value: MoneyText.exact(AssetSystem.vehicleUpkeep(
                            purchasePrice: owned.purchasePrice, kind: vehicle.kind,
                            world: WorldSystem.modifiers(for: simulator.state.world)
                        )))
                        if vehicle.repairState == .needsRepair {
                            Text("This vehicle needs a breakdown repair.").foregroundStyle(.orange)
                        }
                        if !vehicle.upgrades.isEmpty {
                            Text("Modifications: \(vehicle.upgrades.map { VehicleUpgradeCatalog.definition(for: $0).name }.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            LabeledContent("Performance", value: "+\(vehicle.performance)")
                            LabeledContent("Protection", value: "+\(vehicle.protection)")
                        }
                    }

                    Section("Management") {
                        ForEach(VehicleMaintenanceKind.allCases) { kind in
                            let availability = simulator.vehicleMaintenanceAvailability(kind, ownershipID: ownershipID)
                            Button { pending = .maintenance(kind) } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(kind.title)
                                    Text("\(MoneyText.exact(AssetSystem.maintenanceCost(kind, vehicle: vehicle))) · condition +\(kind.conditionGain)")
                                        .font(.caption).foregroundStyle(.secondary)
                                    if case .locked(let reason) = availability {
                                        Text(reason).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .disabled(availability != .available)
                        }
                    }
                    Section("Keep or sell") {
                        OwnershipSaleSummary(proceeds: owned.resaleValue, annualCosts: AssetSystem.vehicleUpkeep(
                            purchasePrice: owned.purchasePrice, kind: vehicle.kind,
                            world: WorldSystem.modifiers(for: simulator.state.world)
                        ))
                        Button("Sell vehicle", role: .destructive) { pending = .sell }
                            .disabled(simulator.state.pendingEvent != nil ||
                                      AssetSystem.committedCriminalAssetIDs(state: simulator.state).contains(ownershipID))
                            .accessibilityIdentifier("Sell managed vehicle")
                    }
                    Section("Vehicle modifications") {
                        ForEach(VehicleUpgradeCatalog.all) { upgrade in
                            let availability = simulator.vehicleUpgradeAvailability(upgrade, ownershipID: ownershipID)
                            Button {
                                _ = simulator.execute(.domain(.upgradeVehicle(ownershipID, upgrade.id)))
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(upgrade.name) · $\(upgrade.price)")
                                    Text("Performance +\(upgrade.performance) · protection +\(upgrade.protection)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if case .locked(let reason) = availability {
                                        Text(reason).font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .disabled(availability != .available)
                        }
                    }
                    Section("Replacement") {
                        if simulator.state.assets.vehicleReplacementBudget > 0 {
                            let replacement = simulator.state.assets.vehicleReplacementBudget
                            Text("Replacement budget available: $\(replacement). Visit the vehicle shop to replace the totaled vehicle.")
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                    }

                    if let feedback {
                        Section("Latest") { Text(feedback) }
                    }
                } else {
                    ContentUnavailableView("Vehicle unavailable", systemImage: "car.slash")
                }
            }
            .gameTitle(owned?.displayName ?? "Vehicle")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { GameClose() }
            }
        }
        .gameDecision("Confirm vehicle decision", isPresented: Binding(
            get: { pending != nil }, set: { if !$0 { pending = nil } }
        )) {
            Button("Confirm") { commitDecision() }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            Text(decisionMessage)
        }
    }

    private var decisionMessage: String {
        guard let pending, let owned, let vehicle = owned.vehicle else { return "" }
        switch pending {
        case .maintenance(let kind):
            return "Pay \(MoneyText.exact(AssetSystem.maintenanceCost(kind, vehicle: vehicle))) to bring condition to \(min(100, vehicle.condition + kind.conditionGain))%."
        case .sell:
            return "Sell \(owned.displayName) for \(MoneyText.exact(owned.resaleValue))? You will stop paying its upkeep."
        }
    }

    private func commitDecision() {
        guard let pending else { return }
        switch pending {
        case .maintenance(let kind):
            if let outcome = simulator.execute(.domain(.maintainVehicle(ownershipID, kind))) {
                feedback = "\(outcome.headline). \(outcome.narrative)"
            }
        case .sell:
            if simulator.execute(.domain(.sellAsset(ownershipID))) != nil { dismiss() }
        }
        self.pending = nil
    }
}

private struct VehicleRenameView: View {
    @ObservedObject var simulator: LifeSimulator
    let ownershipID: UInt64
    @Environment(\.gameDismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var draft: String
    @State private var errorMessage: String?

    init(simulator: LifeSimulator, ownershipID: UInt64) {
        self.simulator = simulator
        self.ownershipID = ownershipID
        let currentName = simulator.state.assets.movableAssets
            .first(where: { $0.id == ownershipID })?
            .vehicle?.customName ?? ""
        _draft = State(initialValue: currentName)
    }

    private var owned: OwnedAsset? {
        simulator.state.assets.movableAssets.first(where: { $0.id == ownershipID && $0.vehicle != nil })
    }

    private var validationMessage: String? {
        if case .invalid(let message) = PlayerAssignedNamePolicy.validate(draft) { return message }
        return nil
    }

    private var symbolName: String {
        let candidate = owned.flatMap { AssetCatalog.listing(for: $0.listingID)?.vehicle?.symbolName }
            ?? owned?.vehicle?.kind.symbol
            ?? "car.fill"
        return UIImage(systemName: candidate) == nil ? "car.fill" : candidate
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Vehicle") {
                    Label(owned?.name ?? "Vehicle unavailable", systemImage: symbolName)
                    if let customName = owned?.vehicle?.customName {
                        LabeledContent("Current name", value: customName)
                    }
                }

                Section("Custom name") {
                    TextField("Vehicle name", text: $draft)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("Vehicle Name Field")
                    HStack {
                        Text("Private and stored only with this life.")
                        Spacer()
                        Text("\(draft.count)/\(PlayerAssignedNamePolicy.maximumLength)")
                            .foregroundStyle(draft.count > PlayerAssignedNamePolicy.maximumLength ? .red : .secondary)
                    }
                    .font(.caption)
                    if let message = errorMessage ?? validationMessage {
                        Text(message).font(.caption.bold()).foregroundStyle(.red)
                    }
                }

                Section {
                    Button("Reset to Default") { reset() }
                        .foregroundStyle(.red)
                        .disabled(owned?.vehicle?.customName == nil)
                        .accessibilityIdentifier("Reset Vehicle Name")
                }
            }
            .gameTitle("Rename Vehicle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(owned == nil || validationMessage != nil)
                        .accessibilityIdentifier("Save Vehicle Name")
                }
            }
        }
    }

    private func save() {
        if simulator.execute(.domain(.renameVehicle(ownershipID, draft))) != nil {
            dismiss()
        } else {
            errorMessage = "That vehicle could not be renamed."
        }
    }

    private func reset() {
        guard simulator.execute(.domain(.clearVehicleName(ownershipID))) != nil else {
            errorMessage = "That vehicle is no longer owned."
            return
        }
        dismiss()
    }
}

private enum PendingPropertyManagement: Identifiable {
    case list(RentalStrategy), change(RentalStrategy), withdraw, repair(PropertyRepairKind)
    case payDownMortgage, inspectTenant, hostHouseEvent, flauntWealth
    case sell

    var id: String {
        switch self {
        case .list(let strategy): "list-\(strategy.rawValue)"
        case .change(let strategy): "change-\(strategy.rawValue)"
        case .withdraw: "withdraw"
        case .repair(let kind): "repair-\(kind.rawValue)"
        case .payDownMortgage: "pay-down-mortgage"
        case .inspectTenant: "inspect-tenant"
        case .hostHouseEvent: "host-house-event"
        case .flauntWealth: "flaunt-wealth"
        case .sell: "sell"
        }
    }
}

private struct PropertyManagerView: View {
    @ObservedObject var simulator: LifeSimulator
    let propertyID: UInt64
    @Environment(\.gameDismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedStrategy = RentalStrategy.market
    @State private var pending: PendingPropertyManagement?
    @State private var feedback: String?

    private var property: OwnedProperty? {
        simulator.state.assets.properties.first(where: { $0.id == propertyID })
    }

    private var hasEligiblePropertyAction: Bool {
        AssetSystem.mortgagePaydownAvailability(propertyID: propertyID, state: simulator.state) == .available
            || AssetSystem.tenantInspectionAvailability(propertyID: propertyID, state: simulator.state) == .available
            || AssetSystem.houseEventAvailability(propertyID: propertyID, state: simulator.state) == .available
            || AssetSystem.flauntWealthAvailability(propertyID: propertyID, state: simulator.state) == .available
    }

    var body: some View {
        NavigationStack {
            List {
                if let property {
                    Section("Glance") {
                        LabeledContent("Use", value: property.locationLabel)
                        LabeledContent("Annual mortgage payment", value: MoneyText.exact(property.mortgageMonthlyPayment * 12))
                        LabeledContent("Operating arrears", value: MoneyText.exact(property.operatingArrears))
                        if property.use == .rental || property.use == .vacant {
                            let flow = AssetSystem.propertyCashFlow(property, world: WorldSystem.modifiers(for: simulator.state.world))
                            LabeledContent("Est. cash flow before tax", value: MoneyText.exact(flow.netBeforeTax))
                                .foregroundStyle(flow.netBeforeTax < 0 ? Color.red : Color.green)
                        }
                        if property.use == .rental {
                            LabeledContent("Restricted deposit", value: MoneyText.exact(property.rental?.restrictedDeposit ?? 0))
                        }
                        LabeledContent("Condition", value: "\(property.condition)% · \(property.conditionBand.title)")
                            .foregroundStyle(property.condition < 40 ? Color.red : Color.primary)
                        LabeledContent("Current value", value: "$\(property.currentValue)")
                            .foregroundStyle(.primary)
                        LabeledContent("Equity", value: "$\(property.equity)")
                        LabeledContent("Mortgage", value: "$\(property.mortgageBalance)")
                        LabeledContent("Yearly cost", value: "$\(property.totalAnnualCost)")
                    }

                    if hasEligiblePropertyAction {
                        Section("Property Actions") {
                            let paydown = AssetSystem.mortgagePaydownAvailability(propertyID: propertyID, state: simulator.state)
                            if paydown == .available {
                                Button("Pay Down Mortgage · $\(AssetSystem.mortgagePaydownAmount(for: property))") {
                                    pending = .payDownMortgage
                                }
                                .accessibilityIdentifier("Pay Down Property Mortgage")
                            }

                            let inspection = AssetSystem.tenantInspectionAvailability(propertyID: propertyID, state: simulator.state)
                            if inspection == .available {
                                Button("Inspect Tenant") { pending = .inspectTenant }
                                    .accessibilityIdentifier("Inspect Property Tenant")
                            }

                            let event = AssetSystem.houseEventAvailability(propertyID: propertyID, state: simulator.state)
                            if event == .available {
                                Button("Host a House Event · $\(AssetSystem.houseEventCost(for: property))") {
                                    pending = .hostHouseEvent
                                }
                                .accessibilityIdentifier("Host Property Event")
                            }

                            let flaunt = AssetSystem.flauntWealthAvailability(propertyID: propertyID, state: simulator.state)
                            if flaunt == .available {
                                Button("Flaunt Wealth · $\(AssetSystem.flauntWealthCost(for: property))") {
                                    pending = .flauntWealth
                                }
                                .accessibilityIdentifier("Flaunt Property Wealth")
                            }
                        }
                    }

                    Section("Rental") {
                        if property.isPrimaryResidence {
                            Text("The primary residence cannot be listed. Buy another property to build a rental portfolio.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if property.use == .vacant {
                            if dynamicTypeSize.isAccessibilitySize {
                                Picker("Rent strategy", selection: $selectedStrategy) {
                                    ForEach(RentalStrategy.allCases) { strategy in Text(strategy.title).tag(strategy) }
                                }
                                .pickerStyle(.menu)
                            } else {
                                Picker("Rent strategy", selection: $selectedStrategy) {
                                    ForEach(RentalStrategy.allCases) { strategy in Text(strategy.title).tag(strategy) }
                                }
                                .pickerStyle(.segmented)
                            }
                            LabeledContent("Projected rent", value: "$\(projectedRent(property, strategy: selectedStrategy))/yr")
                            Button("List for Rent") { pending = .list(selectedStrategy) }
                                .buttonStyle(.borderedProminent)
                                .disabled(simulator.rentalAvailability(propertyID: propertyID) != .available)
                                .accessibilityIdentifier("List Property for Rent")
                        } else if let rental = property.rental {
                            LabeledContent("Strategy", value: rental.strategy.title)
                            LabeledContent("Expected rent", value: "$\(property.expectedMarketRent)/yr")
                                .foregroundStyle(.primary)
                            if let tenant = rental.tenant {
                                tenantDetails(tenant)
                            } else {
                                LabeledContent("Status", value: "Searching · \(rental.vacancyYears)y vacant")
                                    .foregroundStyle(.secondary)
                            }
                            if dynamicTypeSize.isAccessibilitySize {
                                Picker("New strategy", selection: $selectedStrategy) {
                                    ForEach(RentalStrategy.allCases) { strategy in Text(strategy.title).tag(strategy) }
                                }
                                .pickerStyle(.menu)
                            } else {
                                Picker("New strategy", selection: $selectedStrategy) {
                                    ForEach(RentalStrategy.allCases) { strategy in Text(strategy.title).tag(strategy) }
                                }
                                .pickerStyle(.segmented)
                            }
                            Button("Change Strategy") { pending = .change(selectedStrategy) }
                                .buttonStyle(.bordered)
                                .disabled(property.lastRentStrategyAge == simulator.state.character.age || selectedStrategy == rental.strategy)
                                .accessibilityIdentifier("Change Rental Strategy")
                            if rental.tenant == nil {
                                Button("Withdraw Listing") { pending = .withdraw }
                                    .buttonStyle(.bordered)
                                    .accessibilityIdentifier("Withdraw Rental Listing")
                            }
                        }
                    }

                    Section("Repairs") {
                        ForEach(PropertyRepairKind.allCases) { kind in
                            let availability = simulator.propertyRepairAvailability(kind, propertyID: propertyID)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(kind.title).font(.headline)
                                Text("$\(AssetSystem.repairCost(kind, property: property)) · condition +\(kind.conditionGain)")
                                    .font(.caption)
                                if case .locked(let reason) = availability {
                                    Text(reason).font(.caption2).foregroundStyle(.red)
                                }
                                Button("Start \(kind.title)") { pending = .repair(kind) }
                                    .buttonStyle(.bordered)
                                    .disabled(availability != .available)
                                    .accessibilityIdentifier("Repair Property \(kind.rawValue)")
                            }
                        }
                    }

                    Section("Keep or sell") {
                        let flow = AssetSystem.propertyCashFlow(property, world: WorldSystem.modifiers(for: simulator.state.world))
                        OwnershipSaleSummary(proceeds: property.saleProceeds,
                                             annualCosts: flow.operatingCosts + flow.mortgagePayments)
                        if property.isPrimaryResidence {
                            Text("Selling your primary residence brings household rent back into the budget.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Button("Sell property", role: .destructive) { pending = .sell }
                            .disabled(simulator.state.pendingEvent != nil)
                            .accessibilityIdentifier("Sell managed property")
                    }

                    Section("Upgrades") {
                        NavigationLink("Manage Amenities") {
                            PropertyAmenityView(simulator: simulator, propertyID: propertyID)
                        }
                        .accessibilityIdentifier("Manage Amenities \(propertyID)")
                    }

                    if let feedback {
                        Section("Latest") { Text(feedback).accessibilityIdentifier("Property Management Feedback") }
                    }
                } else {
                    ContentUnavailableView("Property unavailable", systemImage: "house.slash")
                }
            }
            .gameTitle(property?.name ?? "Property")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { GameClose() } }
            .onAppear { selectedStrategy = property?.rental?.strategy ?? .market }
        }
        .gameDecision(
            "Confirm property decision",
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })
        ) {
            Button("Confirm") { commit() }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            Text(confirmationMessage)
        }
    }

    private func projectedRent(_ property: OwnedProperty, strategy: RentalStrategy) -> Int {
        AssetSystem.projectedAnnualRent(for: property, strategy: strategy)
    }

    @ViewBuilder
    private func tenantDetails(_ tenant: RentalTenantProfile) -> some View {
        LabeledContent("Tenant", value: tenant.name)
        LabeledContent("Household", value: tenant.householdType.title)
        LabeledContent("Reliability", value: String(tenant.reliability))
        LabeledContent("Property care", value: String(tenant.care))
        LabeledContent("Lease", value: "\(tenant.leaseYearsRemaining)y")
    }

    private var confirmationMessage: String {
        guard let pending, let property else { return "" }
        return switch pending {
        case .list(let strategy): "List at about $\(projectedRent(property, strategy: strategy)) per year using the \(strategy.title.lowercased()) strategy."
        case .change(let strategy): "Change future rent and tenant odds to the \(strategy.title.lowercased()) strategy."
        case .withdraw: "Stop searching for a tenant and leave the property vacant."
        case .repair(let kind): "Pay $\(AssetSystem.repairCost(kind, property: property)) for +\(kind.conditionGain) condition."
        case .payDownMortgage: "Pay $\(AssetSystem.mortgagePaydownAmount(for: property)) directly to mortgage principal."
        case .inspectTenant: "Review the current tenant's reliability and care without changing the lease."
        case .hostHouseEvent: "Spend $\(AssetSystem.houseEventCost(for: property)) to host people at the property and build a positive impression."
        case .flauntWealth: "Spend $\(AssetSystem.flauntWealthCost(for: property)) on a public display tied to this property."
        case .sell: "Sell \(property.name) for net proceeds of \(MoneyText.exact(property.saleProceeds)) after the mortgage and closing costs."
        }
    }

    private func commit() {
        guard let pending else { return }
        let outcome: ActionOutcome? = switch pending {
        case .list(let strategy): simulator.execute(.domain(.rentProperty(propertyID, strategy)))
        case .change(let strategy): simulator.execute(.domain(.changeRentalStrategy(propertyID, strategy)))
        case .withdraw: simulator.execute(.domain(.withdrawRental(propertyID)))
        case .repair(let kind): simulator.execute(.domain(.repairProperty(propertyID, kind)))
        case .payDownMortgage: simulator.execute(.domain(.payDownMortgage(propertyID)))
        case .inspectTenant: simulator.execute(.domain(.inspectTenant(propertyID)))
        case .hostHouseEvent: simulator.execute(.domain(.hostHouseEvent(propertyID)))
        case .flauntWealth: simulator.execute(.domain(.flauntPropertyWealth(propertyID)))
        case .sell: simulator.execute(.domain(.sellAsset(propertyID)))
        }
        if case .sell = pending, outcome != nil { dismiss() }
        feedback = outcome.map { "\($0.headline). \($0.narrative)" } ?? "The property decision could not be completed."
        self.pending = nil
    }
}

private struct PropertyAmenityView: View {
    @ObservedObject var simulator: LifeSimulator
    let propertyID: UInt64
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var pendingAmenity: PropertyAmenityDefinition?
    @State private var transactionMessage: String?

    private var property: OwnedProperty? {
        simulator.state.assets.properties.first(where: { $0.id == propertyID })
    }

    var body: some View {
        List {
                if let property {
                    Section("Property") {
                        LabeledContent("Cash", value: "$\(simulator.state.cash)")
                        LabeledContent("Tier", value: (property.propertyTier ?? .standard).rawValue.capitalized)
                        LabeledContent("Current value", value: "$\(property.currentValue)")
                        LabeledContent("Improvement value", value: "+$\(property.improvementValue)")
                            .foregroundStyle(property.improvementValue > 0 ? .green : .secondary)
                            .accessibilityIdentifier("Property Amenity Improvement Value")
                        LabeledContent("Total yearly cost", value: "$\(property.totalAnnualCost)")
                        LabeledContent("Amenity upkeep", value: "$\(property.amenityUpkeep)")
                            .accessibilityIdentifier("Property Amenity Upkeep")
                    }

                    Section("Installed · \(property.amenities.count)") {
                        if property.amenities.isEmpty {
                            Text("No amenities installed.").foregroundStyle(.secondary)
                        } else {
                            ForEach(property.amenities) { installed in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(PropertyAmenityCatalog.definition(for: installed.amenityID)?.name ?? installed.amenityID.rawValue)
                                        .font(.headline)
                                    Text("Installed age \(installed.installedAge) · value +$\(installed.valueContribution) · $\(installed.annualUpkeep)/yr")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    Section("Available upgrades") {
                        ForEach(PropertyAmenityCatalog.all) { amenity in
                            amenityRow(amenity)
                        }
                    }

                    if let transactionMessage {
                        Section("Latest upgrade") {
                            Text(transactionMessage)
                                .accessibilityIdentifier("Property Amenity Feedback")
                        }
                    }
                } else {
                    ContentUnavailableView("Property unavailable", systemImage: "house.slash")
                }
            }
            .gameTitle("Amenities")
            .gameDecision(
                pendingAmenity.map { "Add \($0.name)?" } ?? "Confirm upgrade",
                isPresented: Binding(
                    get: { pendingAmenity != nil },
                    set: { if !$0 { pendingAmenity = nil } }
                )
            ) {
                Button("Confirm amenity") { installPendingAmenity() }
                Button("Cancel", role: .cancel) { pendingAmenity = nil }
            } message: {
                if let amenity = pendingAmenity {
                    Text("Pay $\(amenity.installationPrice) now. Property value rises $\(amenity.valueContribution), with $\(amenity.annualUpkeep) in yearly upkeep.")
                }
            }
    }

    @ViewBuilder
    private func amenityRow(_ amenity: PropertyAmenityDefinition) -> some View {
        let availability = simulator.propertyAmenityAvailability(amenity, propertyID: propertyID)
        VStack(alignment: .leading, spacing: 7) {
            Label(amenity.name, systemImage: amenitySymbol(amenity.id)).font(.headline)
            Text(amenity.detail).font(.caption).foregroundStyle(.secondary)
            Text("\(amenity.minimumTier.rawValue.capitalized) tier · $\(amenity.installationPrice) cash")
                .font(.caption.bold())
            Text("Value +$\(amenity.valueContribution) · upkeep $\(amenity.annualUpkeep)/yr")
                .font(.caption)
                .foregroundStyle(.primary)
            if case .locked(let reason) = availability {
                Text(reason).font(.caption.bold()).foregroundStyle(.red)
            }
            Button("Install \(amenity.name)") { pendingAmenity = amenity }
                .buttonStyle(.borderedProminent)
                .disabled(availability != .available)
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
                .accessibilityIdentifier("Install \(amenity.id.rawValue)")
        }
        .padding(.vertical, 3)
    }

    private func installPendingAmenity() {
        guard let amenity = pendingAmenity else { return }
        let outcome = simulator.execute(.domain(.installAmenity(propertyID, amenity.id)))
        transactionMessage = outcome.map { "\($0.headline). \($0.narrative)" }
        pendingAmenity = nil
    }

    private func amenitySymbol(_ id: PropertyAmenityID) -> String {
        switch id {
        case .homeGym: "dumbbell.fill"
        case .basketballCourt: "basketball.fill"
        case .sauna: "humidity.fill"
        case .hotTub: "drop.fill"
        case .swimmingPool: "figure.pool.swim"
        case .tennisCourt: "tennis.racket"
        case .landscaping: "leaf.fill"
        case .bioluminescentLandscaping: "sparkles"
        }
    }
}

private struct PartnerDetailView: View {
    let state: LifeState
    @Environment(\.gameDismiss) private var dismiss
    var body: some View { NavigationStack { List {
        if let situation = state.partner?.activeSituation {
            Section("Active situation") {
                SituationStatusView(title: situation.kind.title, stage: situation.stage, stakes: situation.stakes, suggestedAction: situation.suggestedAction)
            }
        }
        if let partner = state.partner {
            Section {
                PartnerSummary(partner: partner, age: state.character.age).listRowInsets(EdgeInsets())
                PersonalityProfileSummaryView(profile: partner.personality)
            }
        }
        else { ContentUnavailableView("No current partner", systemImage: "heart", description: Text(state.formerRelationships.isEmpty ? "Use relationship actions to let a connection develop." : "An ended relationship still belongs to this life.")) }
        if !state.formerRelationships.isEmpty {
            Section("Past relationships") {
                ForEach(state.formerRelationships) { former in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(former.name).font(.subheadline.bold())
                        Text("\(former.yearsTogether) years · \(former.finalStage.rawValue.capitalized)")
                        Text(former.reason.reviewText.capitalized).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }.gameTitle("Partner").toolbar { GameClose() } }
    }
}

private struct IdentityProfileView: View {
    let state: LifeState
    @Environment(\.gameDismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LifeLogHeader(state: state).padding(14).foregroundStyle(.white)
                        .background(GamePalette.header, in: RoundedRectangle(cornerRadius: 18))
                        .listRowInsets(EdgeInsets())
                }
                if let place = state.world.birthplace {
                    Section("Origins") {
                        if let scenario = state.startingScenario {
                            LabeledContent("Starting scenario", value: scenario.title)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Starting scenario")
                                .accessibilityValue(scenario.title)
                                .accessibilityIdentifier("Identity Starting Scenario")
                        }
                        LabeledContent("Birthplace", value: place.summary)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Birthplace")
                            .accessibilityValue(place.summary)
                            .accessibilityIdentifier("Identity Birthplace")
                    }
                }
                if let home = state.world.residence {
                    Section("Current residence") {
                        LabeledContent("Home", value: home.summary)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Current residence")
                            .accessibilityValue(home.summary)
                            .accessibilityIdentifier("Identity Residence")
                        LabeledContent("Community", value: home.settlement.title)
                        if home.definition.jurisdiction != nil {
                            LabeledContent("Local industries", value: home.definition.detail)
                        }
                        Text(home.tradeoffs).font(.caption).foregroundStyle(.secondary)
                    }
                }
                if let appearance = state.character.appearance {
                    Section("Appearance") {
                        AppearanceTraitSummary(appearance: appearance)
                        LabeledContent("Hair style", value: appearance.style.hair.title)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Hair style")
                            .accessibilityValue(appearance.style.hair.title)
                            .accessibilityIdentifier("Identity Hair Style")
                        LabeledContent("Hair color", value: appearance.composition(age: state.character.age).hairColor.title)
                        LabeledContent("Glasses", value: appearance.style.glasses.title)
                    }
                }
                Section("Your personality") {
                    PersonalityProfileSummaryView(profile: state.personality)
                    LabeledContent("Core trait", value: state.personality.definingTrait.title)
                    LabeledContent("Special talent", value: state.personality.talent?.title ?? "None")
                }
                Section("How it plays") {
                    ForEach(Array((state.personality.salientFlags.isEmpty ? [state.personality.definingTrait] : state.personality.salientFlags).prefix(2))) { flag in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(flag.title).font(.subheadline.bold())
                            Text("Helps: \(flag.strategicHelp)").font(.caption)
                            Text("Strains: \(flag.strategicStrain)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if !state.personality.development.isEmpty {
                    Section("Development") {
                        ForEach(state.personality.development) { change in
                            VStack(alignment: .leading) {
                                HStack {
                                    Text("Age \(change.age) · \(change.axis.title)").font(.subheadline.bold())
                                    Spacer()
                                    if change.amount != 0 {
                                        Text("\(change.amount > 0 ? "+" : "")\(change.amount)")
                                            .font(.caption.monospacedDigit().bold())
                                            .foregroundStyle(change.amount > 0 ? .green : .orange)
                                    }
                                }
                                Text(change.note).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section("People") {
                    ForEach(state.npcs.all) { npc in
                        NPCIdentitySummaryView(npc: npc)
                    }
                }
            }
            .gameTitle("Identity")
            .toolbar { GameClose() }
        }
    }
}

private struct NPCIdentitySummaryView: View {
    let npc: NPCState

    private var observations: [String] {
        npc.discoveredTraits.map(\.title) + npc.discoveredTags.map(\.title)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                DossierBondPortrait(person: DossierPersonVisual(npc: npc), diameter: 44)
                Text(npc.name).font(.headline)
                Spacer()
                Text(npc.role.title).font(.caption).foregroundStyle(.secondary)
            }
            Text("\(npc.relationshipTone.title) now · bond \(npc.bond)%")
                .font(.caption.bold()).foregroundStyle(DossierPersonVisual(npc: npc).tone.color)
            Text(npc.independentLife.currentNote)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let circumstance = npc.currentCircumstance {
                Label(circumstance.kind.title, systemImage: "waveform.path.ecg")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if observations.isEmpty {
                Text("You do not know them well enough yet.")
                    .font(.caption)
                    .italic()
                    .foregroundStyle(.secondary)
            } else {
                Text("Observed: \(observations.joined(separator: " · "))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(npc.name), \(npc.role.title). \(npc.relationshipTone.title) relationship, bond \(npc.bond). \(npc.independentLife.currentNote)")
    }
}

private struct PersonalityProfileSummaryView: View {
    let profile: PersonalityProfile
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 7) {
            Text(profile.identitySignature.title)
                .font(compact ? .caption.bold() : .subheadline.bold())
                .accessibilityIdentifier(compact ? "Compact Identity Signature" : "Identity Signature")
            if !compact {
                Text(profile.identitySignature.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(profile.salientFlags.isEmpty ? "No strong current tendency" : profile.salientFlags.map(\.title).joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(PersonalityAxis.allCases) { axis in
                PersonalityAxisRow(profile: profile, axis: axis, compact: compact)
            }
        }
    }
}

private struct PersonalityAxisRow: View {
    let profile: PersonalityProfile
    let axis: PersonalityAxis
    let compact: Bool

    private var delta: Int { profile.current[axis] - profile.baseline[axis] }

    var body: some View {
        HStack(spacing: 8) {
            Text(axis.title).font(.caption2).frame(width: compact ? 72 : 88, alignment: .leading)
            ProgressView(value: Double(profile.current[axis]), total: 100)
                .tint(profile.activeFlags.contains(where: { $0.axis == axis }) ? .accentColor : .secondary)
            Text("\(profile.current[axis])").font(.caption2.monospacedDigit()).frame(width: 24, alignment: .trailing)
            if !compact, delta != 0 {
                Image(systemName: delta > 0 ? "arrow.up.right" : "arrow.down.right")
                    .font(.caption2.bold())
                    .foregroundStyle(delta > 0 ? .green : .orange)
                    .frame(width: 12)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(axis.title) \(profile.current[axis]) out of 100, \(delta == 0 ? "unchanged" : "\(abs(delta)) points \(delta > 0 ? "higher" : "lower") than the start")")
    }
}

private struct FamilyDetailView: View {
    let state: LifeState
    @Environment(\.gameDismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        GameEmblem(symbol: "figure.2.and.child.holdinghands", size: 50)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Intention").font(.caption.bold()).foregroundStyle(.secondary)
                            Text(state.family.intention.title).font(.headline)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).gameWash().listRowInsets(EdgeInsets())
                    LabeledContent("Dependent load", value: "\(state.family.dependentLoad)")
                    LabeledContent("Caregiving load", value: "\(state.family.caregivingLoad)")
                    if let kind = state.family.startingHousehold {
                        LabeledContent("Starting household", value: kind.title)
                        LabeledContent("Siblings at start", value: "\(state.family.startingSiblingCount + state.departed.filter(\.wasStartingSibling).count)")
                    }
                }
                Section("Children") {
                    if state.family.children.isEmpty {
                        Text(state.family.intention == .childfree ? "Childfree by choice" : "No children").foregroundStyle(.secondary)
                    }
                    ForEach(state.family.children) { child in
                        HStack(spacing: 12) {
                            DossierBondPortrait(person: DossierPersonVisual(child: child), diameter: 48)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("\(child.name), \(child.age)").font(.headline)
                                Text(child.temperament.rawValue.capitalized + (child.dependent ? " · dependent" : child.adultOutcome.map { " · \($0.rawValue)" } ?? ""))
                                    .font(.caption).foregroundStyle(.secondary)
                                GameMeter(title: "Bond", value: child.bond)
                                if let grandchildren = child.grandchildren, !grandchildren.isEmpty {
                                    Text("Their children: " + grandchildren.map { "\($0.name), \($0.age(playerAge: state.character.age))" }.joined(separator: " · "))
                                        .font(.caption)
                                    Text(GrandchildAccess(bond: child.bond).title)
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                if !state.family.contacts.isEmpty {
                    Section("Care circle") {
                        ForEach(state.family.contacts) { contact in
                            let person = DossierPersonVisual(contact: contact, currentAge: state.character.age)
                            HStack(spacing: 12) {
                                DossierBondPortrait(person: person, diameter: 48)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(person.name).font(.headline)
                                    Text("\(person.role), \(LossSystem.age(of: contact, playerAge: state.character.age, runSeed: state.runSeed)) · \(person.status)").font(.caption).foregroundStyle(person.tone.color)
                                    Text("Bond \(person.bond)%").font(.caption)
                                    if let member = contact.startingMember {
                                        Text("At 14: age \(member.ageAtStart) · \(member.livedAtHome ? "lived with you" : "lived elsewhere")")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(person.accessibilitySummary + ", age \(LossSystem.age(of: contact, playerAge: state.character.age, runSeed: state.runSeed))" + (contact.startingMember.map { ", at your start: age \($0.ageAtStart), \($0.livedAtHome ? "lived with you" : "lived elsewhere")" } ?? ""))
                        }
                    }
                }
                if !state.departed.isEmpty {
                    Section("Remembered") {
                        ForEach(state.departed) { person in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(person.name).font(.headline)
                                Text("\(person.relation) · died at \(person.age), when you were \(person.playerAge)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }.gameTitle("Family").toolbar { GameClose() }
        }
    }
}

private struct PeopleDetailView: View {
    let state: LifeState
    @Environment(\.gameDismiss) private var dismiss

    private var people: [NPCState] { state.npcs.all }
    private var currentPeople: [NPCState] { people.filter { $0.activity != .dormant } }
    private var offstagePeople: [NPCState] { people.filter { $0.activity == .dormant } }

    var body: some View {
        NavigationStack {
            List {
                if people.isEmpty {
                    ContentUnavailableView(
                        "Your circle is still forming",
                        systemImage: "person.2",
                        description: Text("School, work, and social choices introduce people without creating a relationship chore list.")
                    )
                } else {
                    Section {
                        if currentPeople.isEmpty {
                            Text("No one is actively shaping this chapter right now.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(currentPeople.prefix(3)) { person in
                                NavigationLink {
                                    CastMemberDetailView(person: person).environment(\.gameBack, nil)
                                } label: {
                                    NPCIdentitySummaryView(npc: person)
                                }
                            }
                        }
                    } header: {
                        Text("Current connections")
                    } footer: {
                        Text("Only the people most relevant to this chapter stay active.")
                    }

                    if currentPeople.count > 3 || !offstagePeople.isEmpty {
                        Section("Wider circle") {
                            ForEach(Array(currentPeople.dropFirst(3)) + offstagePeople) { person in
                                NavigationLink {
                                    CastMemberDetailView(person: person).environment(\.gameBack, nil)
                                } label: {
                                    HStack {
                                        DossierBondPortrait(person: DossierPersonVisual(npc: person), diameter: 44)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(person.name)
                                            Text("\(person.role.title) · \(activityTitle(person.activity))")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text(person.relationshipTone.title).font(.caption.bold())
                                                .foregroundStyle(DossierPersonVisual(npc: person).tone.color)
                                            Text("Bond \(person.bond)%").font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .gameTitle("People")
            .accessibilityIdentifier("People Detail")
            .toolbar { GameClose() }
        }
    }

    private func activityTitle(_ activity: CastActivity) -> String {
        switch activity {
        case .active: "Active"
        case .dormant: "Offstage"
        case .pivotal: "Pivotal"
        case .hostile: "In conflict"
        }
    }

}

private struct CastMemberDetailView: View {
    let person: NPCState

    var body: some View {
        List {
            Section("Now") {
                HStack(spacing: 14) {
                    DossierBondPortrait(person: DossierPersonVisual(npc: person), diameter: 64)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(person.role.title).font(.headline)
                        Text(person.relationshipTone.title).font(.subheadline)
                            .foregroundStyle(DossierPersonVisual(npc: person).tone.color)
                        GameMeter(title: "Bond", value: person.bond)
                    }
                }.padding(14).gameWash().listRowInsets(EdgeInsets())
                LabeledContent("Their chapter", value: person.independentLife.chapter.title)
                Text(person.independentLife.currentNote)
                    .foregroundStyle(.secondary)
                if let circumstance = person.currentCircumstance {
                    Label(circumstance.kind.title, systemImage: "waveform.path.ecg")
                        .foregroundStyle(.orange)
                }
            }

            Section("What you know") {
                if person.discoveredTraits.isEmpty && person.discoveredTags.isEmpty {
                    Text("More of who they are will become visible through meaningful interaction.")
                        .foregroundStyle(.secondary)
                } else {
                    if !person.discoveredTraits.isEmpty {
                        LabeledContent("Observed", value: person.discoveredTraits.map(\.title).joined(separator: " · "))
                    }
                    if !person.discoveredTags.isEmpty {
                        LabeledContent("Recognized", value: person.discoveredTags.map(\.title).joined(separator: " · "))
                    }
                }
            }

            Section("Remembered moments") {
                if person.memories.isEmpty {
                    Text("No defining moment yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(person.memories) { memory in
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Age \(memory.age)")
                                .font(.caption.bold())
                            Text(memory.note)
                                .font(.subheadline)
                        }
                    }
                }
            }

            if !person.connections.isEmpty {
                Section("How your lives connect") {
                    ForEach(person.connections) { connection in
                        LabeledContent(
                            connection.kind.title,
                            value: connection.endedAge.map { "Ages \(connection.startedAge)–\($0)" }
                                ?? "Since age \(connection.startedAge)"
                        )
                    }
                }
            }
        }
        .gameTitle(person.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Stat Island (Glance Rule)

private struct StatIsland: View {
    let state: LifeState
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your character").font(.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 115))]) {
                AttributeCard(title: "Happiness", value: state.stats.happy, symbol: "face.smiling")
                AttributeCard(title: "Smarts", value: state.stats.school, symbol: "brain")
                AttributeCard(title: "Looks", value: state.stats.looks, symbol: "person")
                AttributeCard(title: "Reputation", value: state.stats.rep, symbol: "star")
            }
            if let partner = state.partner {
                Text("\(partner.name) · \(partner.mood.title)").font(.subheadline)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Stat Island")
    }
}

private struct StageContextStrip: View {
    let state: LifeState
    var body: some View {
        let vibe = NarrativeVibeResolver.resolve(state)
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 10) {
                stageContext
                Spacer()
                vibeLabel(vibe)
            }
            VStack(alignment: .leading, spacing: 8) {
                stageContext
                vibeLabel(vibe)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityIdentifier("Stage Strip")
    }

    @ViewBuilder private var stageContext: some View {
        Image(systemName: "chart.line.uptrend.xyaxis")
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
            Text("\(state.lifeStage.title) · \(state.lifeStage.ageBand)")
                .font(.caption.bold())
            Text(state.lifeStage.focusLine)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func vibeLabel(_ vibe: NarrativeVibe) -> some View {
        Label(vibe.title, systemImage: vibe.symbol)
            .font(.caption2.bold())
            .foregroundStyle(vibeColor(vibe))
            .accessibilityLabel("Life vibe: \(vibe.title)")
    }

    private func vibeColor(_ vibe: NarrativeVibe) -> Color {
        switch vibe {
        case .grounded: .secondary
        case .driven: .blue
        case .connected: .pink
        case .strained: .orange
        case .crisis: .red
        }
    }
}

private struct CurrentLifeNarrativeCard: View {
    let narrative: CurrentLifeNarrative

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: narrative.symbol)
                .font(.headline)
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.13), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("CURRENT CHAPTER")
                    .font(.caption2.bold())
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                Text(narrative.chapter)
                    .font(.subheadline.bold())
                Text(narrative.context)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Current chapter: \(narrative.chapter). \(narrative.context)")
        .accessibilityIdentifier("Current Life Narrative")
    }

    private var color: Color {
        switch narrative.vibe {
        case .grounded: .secondary
        case .driven: .blue
        case .connected: .pink
        case .strained: .orange
        case .crisis: .red
        }
    }
}

private struct LifeContextCard: View {
    let signals: [LifeContextSignal]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("LIFE RIGHT NOW")
                .font(.caption2.bold())
                .tracking(0.8)
                .foregroundStyle(.secondary)
            ForEach(signals) { signal in
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: signal.domain.symbol)
                        .foregroundStyle(color(for: signal))
                        .frame(width: 20)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(signal.headline).font(.caption.bold())
                        Text(signal.detail).font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("Life Right Now")
    }

    private func color(for signal: LifeContextSignal) -> Color {
        if signal.urgency >= 80 { return .red }
        if signal.urgency >= 60 { return .orange }
        return .secondary
    }
}

private struct WhatMattersCard: View {
    let items: [WhatMattersItem]
    var onSelect: (WhatMattersItem) -> Void
    @Environment(\.dossierStyle) private var dossier

    var body: some View {
        if dossier && !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("What needs attention").font(DossierTheme.heading)
                    .foregroundStyle(DossierTheme.rust).accessibilityAddTraits(.isHeader)
                ForEach(items) { item in
                    Button { onSelect(item) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.domain.symbol)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(item.id == "mort" || item.id == "rec-h" || item.id == "rec-f" ? DossierTheme.rust : DossierTheme.muted)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.pressureLabel).font(DossierTheme.heading)
                                Text(item.actionName).font(DossierTheme.detail).foregroundStyle(DossierTheme.teal)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(DossierTheme.muted)
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    .accessibilityLabel("\(item.pressureLabel), \(item.actionName)")
                    .accessibilityIdentifier("What Matters \(item.id)")
                    .accessibilityHint("\(item.reason) Review before acting.")
                    if item.id != items.last?.id { Divider() }
                }
            }
            .dossierSurface()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("What Matters")
        } else if !items.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("What needs attention").font(.caption.bold()).foregroundStyle(GamePalette.ocean).padding(.vertical, 6)
                ForEach(items) { item in
                    Button { onSelect(item) } label: {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) {
                                Image(systemName: item.domain.symbol)
                                    .foregroundStyle(item.id == "mort" ? Color.red : .secondary)
                                Text(item.pressureLabel).fontWeight(.medium)
                                Spacer(minLength: 4)
                                Text(item.actionName).foregroundStyle(Color.accentColor)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.pressureLabel).fontWeight(.medium)
                                    .foregroundStyle(item.id == "mort" ? Color.red : .primary)
                                Text(item.actionName).foregroundStyle(Color.accentColor)
                            }
                            .padding(.vertical, 6)
                        }
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(item.pressureLabel), \(item.actionName)")
                    .accessibilityIdentifier("What Matters \(item.id)")
                    .accessibilityHint("\(item.reason) Review before acting.")
                    if item.id != items.last?.id { Divider() }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 4)
            .gameWash()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("What Matters")
        }
    }
}

// MARK: - Momentum / life-shape strip

private struct MomentumStrip: View {
    let momentum: MomentumState
    let ledger: PlayerInfluenceLedger

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "wind")
                .foregroundStyle(shapeColor)
            VStack(alignment: .leading, spacing: 2) {
                Text("Your pace · \(momentum.shape.title) · \(momentum.stance.shortLabel)")
                    .font(.caption.bold())
                if !ledger.current.isEmpty {
                    Text("This year so far: \(ledger.current.dominantLabel)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if momentum.intensity > 0 {
                Text(String(repeating: "●", count: momentum.intensity))
                    .font(.caption2)
                    .foregroundStyle(shapeColor)
            }
        }
        .padding(10)
        .background(shapeColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityIdentifier("Momentum Strip")
    }

    private var shapeColor: Color { .secondary }
}

// MARK: - Hints

private struct FirstTimeHints: View {
    let flags: LifeFlags

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !flags.seenInstantHint {
                HintChip(
                    icon: "bolt.fill",
                    text: "Tap an action to do it now. Hold to see its effects."
                )
            }
            if !flags.seenAgeUpHint {
                HintChip(
                    icon: "calendar",
                    text: "Age Up advances one year. Collect your pay, cover expenses and see what changed."
                )
            }
        }
    }
}

private struct HintChip: View {
    let icon: String
    let text: String
    var body: some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityIdentifier("Hint Chip")
    }
}

// MARK: - Pressures

private struct PressureDetailView: View {
    let pressure: DomainPressure
    let domain: Domain
    @ObservedObject var simulator: LifeSimulator
    let completed: () -> Void
    @State private var executionGate = InstantExecutionGate()

    private var current: DomainPressure? {
        dossierConditions(for: domain, simulator: simulator).first { $0.id == pressure.id }
    }

    private func responses(to condition: DomainPressure) -> [ActionSuggestion] {
        let suggestions = simulator.suggestedActions(in: domain)
            .filter { DossierConditions.matches($0, pressure: condition, domain: domain) }
        let related = DossierConditions.responseIDs(for: condition, in: domain).compactMap { id -> ActionSuggestion? in
            let action = DomainActionRegistry.action(for: id)
            let request = ActionRequest.registered(id)
            guard simulator.visibleActions(in: action.domain).contains(where: { $0.id == id }),
                  simulator.availability(for: request) == .available else { return nil }
            return ActionSuggestion(request: request, title: action.name, reason: action.shortDescription, score: 0)
        }
        var seen = Set<String>()
        return Array((suggestions + related)
            .filter { simulator.availability(for: $0.request) == .available && seen.insert($0.request.key).inserted }.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DossierTheme.spacing) {
                    if let current {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: current.symbol)
                                .font(.title2)
                                .foregroundStyle(current.level == .high ? DossierTheme.rust : DossierTheme.attention)
                                .frame(width: 36, height: 36)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(current.level.title) concern").font(DossierTheme.heading)
                                Text(current.detail).font(DossierTheme.body).foregroundStyle(DossierTheme.muted)
                            }
                            Spacer(minLength: 0)
                        }
                        .dossierSurface()
                        let choices = responses(to: current)
                        if choices.isEmpty {
                            Text("No relevant action is available right now.")
                                .font(DossierTheme.detail).foregroundStyle(DossierTheme.muted)
                                .dossierSurface()
                        } else {
                            Text("Ways to respond").font(DossierTheme.heading).accessibilityAddTraits(.isHeader)
                            ForEach(choices) { suggestion in
                                Button {
                                    guard simulator.availability(for: suggestion.request) == .available,
                                          executionGate.begin(key: suggestion.request.key) else { return }
                                    defer { executionGate.end() }
                                    _ = simulator.execute(suggestion.request)
                                    completed()
                                } label: {
                                    GameRow(icon: "arrow.turn.down.right", title: suggestion.title, detail: suggestion.reason)
                                        .dossierSurface()
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("Pressure Action \(suggestion.title)")
                            }
                        }
                    } else {
                        Label("Under control", systemImage: "checkmark.circle")
                            .font(DossierTheme.heading).foregroundStyle(DossierTheme.teal)
                            .dossierSurface()
                    }
                }
                .padding()
            }
            .gameTitle(current?.label ?? pressure.label)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { GameClose() }
            }
        }
        .accessibilityIdentifier("Pressure Detail")
    }
}

// MARK: - Instant action grid

private struct InstantActionGrid: View {
    let domain: Domain
    @ObservedObject var simulator: LifeSimulator
    let availabilityFor: (DomainAction) -> Availability
    let onTap: (DomainAction) -> Void
    let onLongPress: (DomainAction) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dossierStyle) private var dossier
    @State private var selectedCategory: ActionCategory?
    @State private var previewMode = false

    var body: some View {
        let actions = simulator.visibleActions(in: domain)
        let categories = ActionCategory.allCases.filter { category in actions.contains { $0.category == category } }
        let active = selectedCategory.flatMap { categories.contains($0) ? $0 : nil }
            ?? (categories.contains(defaultCategory) ? defaultCategory : categories.first ?? defaultCategory)
        VStack(alignment: .leading, spacing: 8) {
            if !actions.isEmpty {
                previewSwitch
            }
            if categories.count > 1 {
                let chips = HStack(spacing: 8) {
                    ForEach(categories) { category in
                        Button { selectedCategory = category } label: {
                            Label(category.title, systemImage: category.symbol)
                                .font(.caption.bold())
                                .lineLimit(1)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .frame(minHeight: 36)
                                .foregroundStyle(active == category ? DossierTheme.teal : DossierTheme.muted)
                                .background(active == category ? DossierTheme.tealWash : Color.clear, in: Capsule())
                                .overlay(Capsule().strokeBorder(active == category ? DossierTheme.teal : DossierTheme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(active == category ? .isSelected : [])
                    }
                }
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 6) { chips }
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) { chips }
                    }
                }
                .accessibilityIdentifier("Action Categories")
            }
            VStack(spacing: dossier ? 8 : 0) {
                let visible = actions.filter { $0.category == active }
                ForEach(visible) { action in
                    if !dossier && action.id != visible.first?.id { Divider().padding(.leading, 56) }
                    let availability = availabilityFor(action)
                    InstantActionCard(
                        action: action,
                        availability: availability,
                        previewMode: previewMode,
                        activityStatus: AdaptiveActivityCadence.status(for: action.id, in: simulator.state),
                        disabled: simulator.state.pendingEvent != nil || simulator.state.isGameOver
                    ) {
                        if !previewMode && availability == .available {
                            onTap(action)
                        } else {
                            onLongPress(action)
                        }
                    } onLongPress: {
                        onLongPress(action)
                    }
                }
            }
            .background(dossier ? Color.clear : GamePalette.surface, in: RoundedRectangle(cornerRadius: 17))
        }
        .onChange(of: domain) { _, _ in selectedCategory = nil }
    }

    private var previewSwitch: some View {
        Toggle(isOn: $previewMode) {
            Label("Preview", systemImage: "eye").font(.subheadline.weight(.semibold))
        }
        .tint(DossierTheme.teal)
        .frame(minHeight: 44)
        .accessibilityIdentifier("Preview actions")
        .accessibilityLabel("Preview actions")
    }

    private var defaultCategory: ActionCategory {
        switch domain {
        case .school: simulator.state.lifeStage == .adolescence ? .education : .career
        case .cash: .money
        case .love: .relationship
        case .play: .leisure
        case .health: .health
        }
    }
}

private struct HighSchoolOverview: View {
    let state: LifeState

    var body: some View {
        ThisYearAtSchoolCard(state: state)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("High School Overview")
    }
}

private struct ThisYearAtSchoolCard: View {
    let state: LifeState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("This Year at School", systemImage: "building.2.fill")
                    .font(.caption.bold())
                Spacer()
                Text(state.education.schoolEnvironment.title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            schoolLine("Year", "\(state.education.schoolYearTitle(for: state.character.age)) · \(state.education.commitment?.title ?? "Focus not chosen")")
            schoolLine("Person", EducationSystem.primarySchoolRelationship(for: state))
            schoolLine("Pressure", EducationSystem.currentSchoolPressure(for: state))
            schoolLine("Activity", activityLine)
            HStack(spacing: 8) {
                AttributeCard(title: "Grades", value: state.education.academicStanding, symbol: "text.book.closed.fill")
                AttributeCard(title: "Belonging", value: state.education.schoolBelonging, symbol: "person.2.fill")
                AttributeCard(title: "Future", value: state.education.futureReadiness, symbol: "arrow.up.right.circle.fill")
            }
        }
        .padding(12)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("This Year at School")
    }

    private var activityLine: String {
        guard state.education.activity != .none else { return "No activity yet" }
        return "\(state.education.activity.title) · \(state.education.activityStage.title)"
    }

    private func schoolLine(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label.uppercased())
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .leading)
            Text(value)
                .font(.caption)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }
}

private struct HighSchoolFoundationView: View {
    let state: LifeState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("School / Skills", systemImage: "building.columns.fill")
                    .font(.caption.bold())
                Spacer()
                Text(influenceLine)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(state.education.postSchoolPath.title)
                .font(.headline)
            if let commitment = state.education.dominantCommitment {
                Text("Foundation · \(commitment.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let memory = state.education.definingHighSchoolMemory {
                Text(memory)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("High School Foundation")
    }

    private var influenceLine: String {
        let years = state.education.launchInfluenceYearsRemaining
        return years > 0 ? "Early influence · \(years)y" : "History only"
    }
}

private struct AthleteHighSchoolCard: View {
    let state: LifeState
    let inspect: () -> Void

    var body: some View {
        let athlete = state.athlete
        Button(action: inspect) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("\(athlete.sport?.title ?? "Sports")", systemImage: "figure.run")
                        .font(.caption.bold())
                    Spacer()
                    Text(athlete.phase == .graduated ? "School record" : athlete.collegeInterest.title)
                        .font(.caption2.bold())
                        .foregroundStyle(athlete.collegeInterest == .none ? .secondary : .primary)
                }
                HStack(spacing: 12) {
                    Label(athlete.teamRole.title, systemImage: "person.3.fill")
                    Label("Skill \(athlete.skill)", systemImage: "chart.line.uptrend.xyaxis")
                    if athlete.isActive {
                        Text("Form \(athlete.currentForm)")
                            .foregroundStyle(trendColor)
                    }
                }
                .font(.caption)
                if athlete.isActive {
                    Text(AthleteSystem.coachNote(for: athlete, state: state))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Label(athlete.isActive ? "Scouting report" : "Sports record", systemImage: "magnifyingglass")
                    .font(.caption2.bold())
                    .foregroundStyle(.tint)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens qualitative scouting details. Raw potential stays hidden.")
        .accessibilityIdentifier("High School Athlete Profile")
    }

    private var formTrend: String {
        let change = state.athlete.currentForm - state.athlete.previousForm
        if change >= 3 { return "Trending up" }
        if change <= -3 { return "Trending down" }
        return "Holding steady"
    }

    private var trendColor: Color {
        let change = state.athlete.currentForm - state.athlete.previousForm
        if change >= 3 { return .green }
        if change <= -3 { return .red }
        return .secondary
    }
}

private struct AthleteProfileSheet: View {
    let state: LifeState
    @Environment(\.gameDismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Athlete") {
                    LabeledContent("Sport", value: state.athlete.sport?.title ?? "Not selected")
                    LabeledContent("Team role", value: state.athlete.teamRole.title)
                    LabeledContent("Sport skill", value: "\(state.athlete.skill)")
                        .accessibilityIdentifier("Athlete sport skill")
                    LabeledContent(state.athlete.isActive ? "Current form" : "Final form", value: state.athlete.isActive ? "\(state.athlete.currentForm) · \(formTrend)" : "\(state.athlete.currentForm)")
                    LabeledContent("Practice consistency", value: consistencyDescription)
                    if !state.athlete.isActive {
                        LabeledContent("Seasons played", value: "\(state.athlete.seasonsPlayed)")
                    }
                }
                Section("Scouting") {
                    LabeledContent("Ceiling impression", value: AthleteSystem.ceilingDescription(for: state.athlete))
                    LabeledContent("College interest", value: state.athlete.collegeInterest.title)
                    if state.athlete.isActive {
                        Text(AthleteSystem.coachNote(for: state.athlete, state: state))
                            .font(.subheadline)
                    }
                }
                Section("Watch") {
                    if state.athlete.isActive {
                        LabeledContent("Body risk", value: riskDescription)
                    }
                    if !state.athlete.accolades.isEmpty {
                        LabeledContent("Recognition", value: state.athlete.accolades.map(\.title).joined(separator: ", "))
                    }
                }
                Section {
                    Text(state.athlete.isActive
                        ? "Coach and scout impressions are incomplete. They can change as you work, recover, and play."
                        : "Your school sports record is preserved. Scouting interest is not a career offer.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .gameTitle(state.athlete.isActive ? "Scouting Report" : "Sports Record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    GameClose()
                }
            }
        }
        .accessibilityIdentifier("Athlete Scouting Report")
    }

    private var formTrend: String {
        let change = state.athlete.currentForm - state.athlete.previousForm
        if change >= 3 { return "trending up" }
        if change <= -3 { return "trending down" }
        return "steady"
    }

    private var consistencyDescription: String {
        switch state.athlete.practiceConsistency {
        case 70...: "Consistent"
        case 40..<70: "Uneven"
        default: "Needs routine"
        }
    }

    private var riskDescription: String {
        switch state.athlete.injuryRisk {
        case 65...: "High · recovery matters"
        case 35..<65: "Rising · manage the load"
        default: "Lower · keep protecting it"
        }
    }
}

private struct CollegeFoundationView: View {
    let state: LifeState
    var showsMetrics = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("College foundation", systemImage: "graduationcap.fill")
                    .font(.caption.bold())
                Spacer()
                Text("\(MoneyText.exact(state.education.college.institution?.annualDebt ?? 0))/yr debt")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("College annual debt")
            }
            .accessibilityElement(children: .contain)
            Text(state.education.college.institution?.title ?? "College")
                .font(.headline)
            Text(state.education.college.field?.title ?? "Choose a field")
                .font(.caption)
                .foregroundStyle(.secondary)
            if showsMetrics {
            HStack(spacing: 8) {
                CollegeStatusValue(
                    title: "Credits",
                    value: "\(state.education.college.credits)/\(state.education.college.creditTarget)",
                    symbol: "checkmark.seal.fill"
                )
                CollegeStatusValue(
                    title: "Standing",
                    value: "\(state.education.college.academicStanding)",
                    symbol: "chart.line.uptrend.xyaxis"
                )
                CollegeStatusValue(
                    title: "Belonging",
                    value: "\(state.education.college.campusBelonging)",
                    symbol: "person.2.fill"
                )
            }
            }
            if state.education.launchInfluenceYearsRemaining > 0 {
                Text("School influence · \(state.education.launchInfluenceYearsRemaining)y remaining")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("College Foundation")
    }
}

private struct CollegeStatusValue: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(title, systemImage: symbol)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct EducationRecoveryFoundationView: View {
    let state: LifeState
    var showsMetrics = true

    var body: some View {
        let recovery = state.education.recovery
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Education recovery", systemImage: "arrow.uturn.up.circle.fill")
                    .font(.caption.bold())
                Spacer()
                Text("$\(recovery.kind?.annualDebt ?? 0)/yr debt")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(recovery.kind?.title ?? "Second-chance education")
                .font(.headline)
            HStack {
                if showsMetrics {
                    CollegeStatusValue(
                        title: "Progress",
                        value: "\(recovery.progress)/\(recovery.target)",
                        symbol: "checkmark.seal.fill"
                    )
                }
                CollegeStatusValue(
                    title: "Started",
                    value: recovery.startedAge.map(String.init) ?? "—",
                    symbol: "calendar"
                )
            }
            Text("Study or attend class advances this single track.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(GamePalette.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Education Recovery Foundation")
    }
}

private struct AttributeCard: View {
    let title: String
    let value: Int
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("\(value)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(tone)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(tone.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(value)")
    }

    private var tone: Color {
        if value < 30 { return .red }
        if value < 45 { return .orange }
        return .primary
    }
}

private struct InstantActionCard: View {
    let action: DomainAction
    let availability: Availability
    let previewMode: Bool
    let activityStatus: ActivityCadenceStatus?
    let disabled: Bool
    var suppressLockDetail = false
    let onTap: () -> Void
    let onLongPress: () -> Void
    @Environment(\.dossierStyle) private var dossier

    var body: some View {
        Button(action: onTap) {
            if dossier {
                DossierActionRow(title: action.name, symbol: DossierActionVisual.symbol(for: action, fallback: action.category.symbol),
                    detail: activityDetail ?? DossierActionVisual.preview(for: action),
                    availability: availability, preview: previewMode, showsReason: !suppressLockDetail)
            } else {
                GameRow(icon: action.category.symbol, title: action.name,
                        detail: availability.reason ?? activityDetail ?? action.displayEffectPreviewLines.first,
                        hint: previewMode && availability == .available ? "Preview" : nil,
                        locked: availability != .available)
            }
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity({
            if case .locked = availability { return dossier ? 1 : 0.85 }
            return disabled ? 0.5 : 1
        }())
        .highPriorityGesture(
            LongPressGesture(minimumDuration: 0.45).onEnded { _ in onLongPress() }
        )
        .accessibilityLabel(action.name)
        .accessibilityValue(accessibilityValue)
        .accessibilityIdentifier(action.name)
        .accessibilityHint(accessibilityHint)
        .accessibilityAction(named: "Show preview") { onLongPress() }
    }

    private var activityDetail: String? {
        let parts = [activityStatus?.rawValue, ActivityContentPack.priceLabel(for: action)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var accessibilityValue: String {
        let effects = (action.displayEffectPreviewLines + [ActivityContentPack.priceLabel(for: action)].compactMap { $0 }).joined(separator: ", ")
        if case .locked(let reason) = availability {
            return effects.isEmpty ? "Locked. \(reason)" : "Locked. \(reason). \(effects)"
        }
        return (["Available", activityStatus?.rawValue, effects.isEmpty ? nil : effects].compactMap { $0 }).joined(separator: ". ")
    }

    private var accessibilityHint: String {
        if previewMode || ActivityContentPack.requiresPreview(action) { return "Shows the effects without taking this action" }
        if case .locked = availability {
            return "Opens requirements and effects"
        }
        return "Activates immediately. Use the Show preview action for details"
    }
}

private extension ActionCategory {
    var symbol: String {
        switch self {
        case .education: "graduationcap.fill"
        case .career: "briefcase.fill"
        case .money: "banknote.fill"
        case .housing: "house.fill"
        case .relationship: "heart.fill"
        case .family: "person.3.fill"
        case .leisure: "sparkles"
        case .health: "heart.text.square.fill"
        }
    }
}

private struct ActionPreviewSheet: View {
    let action: DomainAction
    let availability: Availability
    @ObservedObject var simulator: LifeSimulator
    var target: PersonReference? = nil
    var confirm: (() -> Void)? = nil
    @Environment(\.gameDismiss) private var dismiss

    var body: some View {
        let resolved = SocialReactivitySystem().preview(action: action, target: target, state: simulator.state)
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        GameEmblem(symbol: DossierActionVisual.symbol(for: action, fallback: action.category.symbol), size: 48)
                        Text(action.shortDescription).font(.headline)
                    }
                    if !action.microBeat.isEmpty {
                        Text(action.microBeat).foregroundStyle(.secondary)
                    }
                }
                if case .locked(let reason) = availability {
                    Section("Locked") {
                        Label(reason, systemImage: "lock.fill")
                            .foregroundStyle(DossierTheme.rust)
                            .accessibilityIdentifier("Locked action reason")
                    }
                }
                Section("Estimated effects") {
                    Text("Estimates, not outcomes. Actual results may vary.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    if let status = AdaptiveActivityCadence.status(for: action.id, in: simulator.state) {
                        Text(status.rawValue).font(.subheadline.bold())
                        Text("Benefits vary with your readiness and earlier activities this year.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    let talentEffects = TalentSystem.modifiedEffects(for: action, state: simulator.state)
                    let estimatedEffects = AthleteSystem.isPractice(action.id)
                        ? AthleteSystem.practiceEffects(talentEffects, action: action.id, state: simulator.state)
                        : talentEffects
                    if AthleteSystem.isPractice(action.id) {
                        Text("Sport skill may improve. All sports training shares one annual practice window.")
                    }
                    ForEach(estimatedEffects.directionalPreviewLines, id: \.self) { Text($0) }
                    if action.effectPreviewLines.isEmpty {
                        Text("This choice can change what happens later.")
                    }
                }
                Section("Identity") {
                    Text(simulator.state.personality.identitySignature.title).font(.headline)
                    Text(simulator.state.personality.identitySignature.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(simulator.state.personality.salientFlags.isEmpty
                        ? "No strong current tendency"
                        : simulator.state.personality.salientFlags.map(\.title).joined(separator: " · "))
                    if (target == nil || target == .partner), let partnerFlag = simulator.state.partner?.personality.salientFlags.first {
                        Text("\(partnerFlag.title) partner")
                    }
                    if let talentContext = TalentSystem.context(for: action, state: simulator.state) {
                        Text(talentContext).foregroundStyle(.primary)
                    }
                }
                if !resolved.npcEffect.previewLines.isEmpty {
                    Section("Identity effect") {
                    ForEach(resolved.npcEffect.directionalPreviewLines, id: \.self) { Text($0) }
                        if let cause = resolved.personalityContext { Text("Because: \(cause)").font(.caption).foregroundStyle(.secondary) }
                    }
                }
                if !resolved.partnerEffect.previewLines.isEmpty {
                    Section("Relationship") {
                    ForEach(resolved.partnerEffect.directionalPreviewLines, id: \.self) { Text($0) }
                    }
                }
                if let hint = resolved.previewHint {
                    Section("How this may land") {
                        Text(hint)
                    }
                }
                let worldLines = simulator.worldPreviewLines(for: action)
                if !worldLines.isEmpty {
                    Section("Current world") {
                        ForEach(worldLines, id: \.self) { Text($0) }
                    }
                }
                if let npc = resolved.npc {
                    Section("Active contact") {
                        Text("\(npc.name) · \(npc.role.title)")
                        Text(npc.personality.salientFlags.map(\.title).joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Section("What could change") {
                    Text(action.rippleHint)
                    if !action.previewTags.isEmpty {
                        Text(action.previewTags.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let confirm {
                    if availability == .available {
                        Button(action.name, action: confirm)
                            .buttonStyle(GamePrimary())
                            .accessibilityIdentifier("Confirm suggested action")
                            .padding()
                    } else if let reason = availability.reason {
                        Text(reason).font(.subheadline.bold()).padding().background(GamePalette.surface)
                    }
                }
            }
            .gameTitle(action.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    GameClose()
                }
            }
        }
    }
}

// MARK: - Life feed
private struct LifeFeedOpeningCard: View {
    let chapter: DossierOpeningChapter

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label(chapter.headline, systemImage: "book.closed")
                .font(DossierTheme.heading)
                .foregroundStyle(DossierTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text(chapter.background)
                .font(DossierTheme.detail)
                .foregroundStyle(DossierTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text(chapter.identity)
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            if let friend = chapter.friend {
                Label("Friend: \(friend)", systemImage: "person.2.fill")
                    .font(.subheadline)
                    .foregroundStyle(DossierTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let guidance = chapter.guidance {
                Divider()
                Text(guidance)
                    .font(.caption)
                    .foregroundStyle(DossierTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("Opening guidance")
            }
        }
        .dossierSurface()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Life feed opening")
    }
}

private struct LifeFeedYearCard: View {
    let summary: YearSummary
    let headlineRepeated: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label(summary.wasQuiet ? "Quiet year" : "Year highlights",
                  systemImage: summary.wasQuiet ? "moon.stars.fill" : "calendar.badge.checkmark")
                .font(.caption.weight(.semibold))
                .foregroundStyle(summary.mortalityWarning != nil || summary.worldNews?.severity == .danger ? DossierTheme.rust : DossierTheme.teal)
            if !headlineRepeated {
                Text(summary.headline).font(DossierTheme.heading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(DossierStorySelector.highlights(summary), id: \.self) { highlight in
                Text(highlight).font(DossierTheme.detail)
                    .foregroundStyle(DossierTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

        }
        .dossierSurface(emphasized: true)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Year Summary \(summary.age)")
    }
}

private struct LifeFeedBeatCard: View {
    let beat: LifeFeedBeat
    let historicalCutoff: UInt64?
    @Environment(\.dynamicTypeSize) private var type

    private var symbol: String {
        if beat.authored { return "bookmark.fill" }
        if LifeTimelineResolver.isMilestone(beat.entry) { return "flag.fill" }
        if beat.cause != nil { return "arrow.turn.down.right" }
        if beat.count > 1 { return "repeat" }
        return "circle.fill"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(beat.authored ? DossierTheme.rust : DossierTheme.teal)
                    .accessibilityHidden(true)
                Text(beat.entry.headline).font(DossierTheme.heading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if beat.count > 1 {
                    Text("×\(beat.count)").font(.caption.weight(.semibold))
                        .foregroundStyle(DossierTheme.teal)
                        .accessibilityLabel("\(beat.count) times")
                        .accessibilityIdentifier("Life feed repeat count")
                }
            }
            if let cause = beat.cause {
                Text(cause).font(.caption.weight(.semibold))
                    .foregroundStyle(DossierTheme.teal)
            }
            Text(beat.entry.reactionNote ?? beat.entry.detail)
                .font(DossierTheme.detail).foregroundStyle(DossierTheme.muted)
                .lineLimit(type.isAccessibilitySize ? nil : 2)
            if let cutoff = historicalCutoff, beat.entry.id <= cutoff {
                Text("Before economy update").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .dossierSurface()
        .overlay {
            if beat.authored {
                RoundedRectangle(cornerRadius: DossierTheme.radius)
                    .strokeBorder(DossierTheme.rust.opacity(0.32), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
        .shadow(color: beat.authored ? DossierTheme.rust.opacity(0.16) : .clear, radius: 6)
        .accessibilityElement(children: .combine)
        .accessibilityHint(beat.authored ? "Authored event" : "")
        .accessibilityIdentifier("Life feed beat \(beat.id)")
    }
}

// MARK: - Feedback / recovery

private struct PoliticsSummaryCard: View {
    let politics: PoliticsState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(politics.active ? politics.office.title : "Former \(politics.highestOffice.title)")
                .font(.headline)
            LabeledContent("Term", value: politics.active ? "\(politics.term) · year \(politics.yearsInTerm)/4" : "Career ended")
            LabeledContent("Party", value: politics.affiliation.title)
            PoliticsMeter(title: "Approval", value: "\(politics.approval)%", fraction: Double(politics.approval) / 100, tint: .accentColor)
            PoliticsMeter(
                title: "Party Standing",
                value: politics.affiliation == .independent ? "No caucus" : "\(politics.partyStanding)",
                fraction: politics.affiliation == .independent ? 0 : Double(politics.partyStanding) / 100,
                tint: .blue
            )
            PoliticsMeter(title: "Scandal Heat", value: "\(politics.scandalHeat)", fraction: Double(politics.scandalHeat) / 100, tint: .red)
            PoliticsMeter(
                title: "Campaign Fund",
                value: MoneyText.compact(politics.campaignFund),
                fraction: min(1, Double(politics.campaignFund) / Double(PoliticsSystem.campaignFundCap)),
                tint: .orange
            )
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Politics Summary")
    }
}

private struct PoliticsMeter: View {
    let title: String
    let value: String
    let fraction: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption)
                Spacer()
                Text(value)
                    .font(.caption.bold().monospacedDigit())
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(tint.opacity(0.16))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(4, geometry.size.width * min(1, max(0, fraction))))
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value)")
    }
}

private struct AdaptiveDeltaRow: View {
    let deltas: [SemanticDelta]
    var animate = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { deltaLabels }
            VStack(alignment: .leading, spacing: 4) { deltaLabels }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var deltaLabels: some View {
        ForEach(deltas) { delta in
            StatChangeMark(delta: delta, animate: animate)
        }
    }
}

private struct RecoveryCard: View {
    let recovery: RecoveryWindow
    var onStabilize: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(
                "\(recovery.kind.rawValue.capitalized) recovery required",
                systemImage: "exclamationmark.triangle.fill"
            )
            .font(.subheadline.bold())
            .foregroundStyle(.red)
            Text(
                recovery.kind == .financial
                    ? "Work extra hours or cut spending to get through the crisis."
                    : "Rest or seek care before advancing another year."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            Button(recovery.kind == .financial ? "Work extra hours" : "Rest now") {
                onStabilize()
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .accessibilityIdentifier("Recovery Stabilize")
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Recovery Card")
    }
}

// MARK: - Bottom thumb zone

private struct BottomControls: View {
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let presentedDomain: Domain?
    let openHealth: () -> Void
    let openLedger: () -> Void
    let openJournal: () -> Void
    @ObservedObject var simulator: LifeSimulator
    let selectDomain: (Domain) -> Void
    let ageUp: () -> Void
    var dossier = false
    var openLife: () -> Void = {}
    var schoolTitle: String? = nil
    var skippingYear = false
    var feedback: CommittedActionFeedback? = nil
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        if dossier {
            VStack(spacing: 6) {
                if !type.isAccessibilitySize || verticalSizeClass != .compact {
                    VitalityBar(state: simulator.state, openHealth: openHealth, openLedger: openLedger, openJournal: openJournal, feedback: feedback)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            Button("Net worth: \(MoneyText.compact(simulator.state.netWorth))", action: openLedger)
                                .frame(minHeight: 44).accessibilityIdentifier("Net worth")
                            Button("Health: \(simulator.state.stats.health)%", action: openHealth)
                                .frame(minHeight: 44).accessibilityIdentifier("Health actions")
                            Button("Age: \(simulator.state.character.age)", action: openJournal)
                                .frame(minHeight: 44).accessibilityIdentifier("Age")
                        }.buttonStyle(.bordered).controlSize(.large)
                    }
                }
                if verticalSizeClass == .compact {
                    HStack(spacing: 8) {
                        domainTabs
                        yearButton.frame(maxWidth: 240)
                    }
                } else {
                    domainTabs
                    yearButton
                }
            }
            // Persistent bars cap text growth so page content keeps most of the screen.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        } else {
        VStack(spacing: 4) {
            VitalityBar(state: simulator.state, openHealth: openHealth, openLedger: openLedger, openJournal: openJournal)
            Divider()
            if verticalSizeClass == .compact {
                HStack(spacing: 12) {
                    domainTabs
                    yearButton.frame(maxWidth: 260)
                }
            } else {
                domainTabs
                yearButton
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }

    @ViewBuilder private var domainTabs: some View {
        if dossier {
            DossierDock(selected: presentedDomain, enrolled: simulator.state.flags.attendsSchool,
                        home: openLife, choose: selectDomain, schoolTitle: schoolTitle,
                        attentionDomains: Set(Domain.primaryTabs.filter { domain in
                            dossierConditions(for: domain, simulator: simulator).contains { $0.level == .high }
                        }))
        } else {
            GameTabs(selected: presentedDomain, inSchool: simulator.state.flags.attendsSchool, choose: selectDomain)
        }
    }

    private var yearButton: some View {
        Button(action: ageUp) {
            ViewThatFits(in: .horizontal) {
            HStack(spacing: 9) {
                Label(skippingYear ? "Skip animation" : "Age up", systemImage: skippingYear ? "forward.fill" : "arrow.up.circle.fill")
                Text(ageUpContext)
                    .font(.caption2.weight(.medium))
                    .opacity(0.86)
            }
            VStack(spacing: 2) {
                Label(skippingYear ? "Skip animation" : "Age up", systemImage: skippingYear ? "forward.fill" : "arrow.up.circle.fill")
                Text(ageUpContext).font(.caption).multilineTextAlignment(.center)
            }
            }
        }
            .buttonStyle(AgeUpButtonStyle(dossier: dossier))
            .frame(maxWidth: .infinity, minHeight: 56)
            .disabled(ageUpDisabled)
            .accessibilityIdentifier("Age Up")
            .accessibilityLabel(skippingYear ? "Skip year animation" : "Age Up")
            .accessibilityValue(ageUpContext)
    }

    private var ageUpDisabled: Bool {
        simulator.state.pendingEvent != nil
            || simulator.state.isGameOver
            || simulator.state.recovery != nil
    }

    private var ageUpContext: String {
        if skippingYear { return "Age \(simulator.state.character.age)" }
        if simulator.state.isGameOver { return "Life complete" }
        if simulator.state.pendingEvent != nil { return "Resolve the current moment first" }
        if simulator.state.recovery != nil { return "Stabilize this crisis first" }
        let repairs = AssetSystem.repairAttentionCount(assets: simulator.state.assets)
        if repairs > 0 { return repairs == 1 ? "1 asset needs attention" : "\(repairs) assets need attention" }
        return "Age \(simulator.state.character.age) → \(simulator.state.character.age + 1)"
    }
}

private struct AgeUpButtonStyle: ButtonStyle {
    var dossier = false
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.uiTestReduceMotion) private var uiTestReduceMotion
    @Environment(\.isEnabled) private var isEnabled
    private var reduceMotion: Bool { accessibilityReduceMotion || uiTestReduceMotion }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.bold())
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.7))
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                isEnabled
                    ? (configuration.isPressed ? (dossier ? DossierTheme.ageUp : GamePalette.button).opacity(0.75) : (dossier ? DossierTheme.ageUp : GamePalette.button))
                    : Color.secondary.opacity(0.35),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .scaleEffect(configuration.isPressed && isEnabled && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Event / health / journal / review

struct DecisionMomentView: View {
    let event: PresentedEvent
    let availability: (EventChoice) -> Availability
    var cue: DossierEventCue? = nil
    let choose: (EventChoiceID) -> Void
    @Environment(\.dossierStyle) private var dossier
    private var scene: LifeMomentSceneStyle {
        LifeMomentSceneStyle(style: LifeMomentPresentationStyle.resolve(for: event))
    }

    var body: some View {
        GameDialog {
            if dossier {
                Text(event.headline)
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Label(scene.contextTitle, systemImage: scene.symbol)
                    .font(.caption.bold())
                    .foregroundStyle(scene.accent)
                    .accessibilityIdentifier("Life Moment Scene Header")
            } else {
                GameEmblem(symbol: scene.symbol, size: 68)
                    .environment(\.gameColor, scene.accent)
                Text(scene.contextTitle)
                    .font(.caption.bold()).tracking(1.2).foregroundStyle(scene.accent)
                    .accessibilityIdentifier("Life Moment Scene Header")
                Text(event.headline).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
            }
            if dossier, let cue {
                Label(cue.title, systemImage: cue.isStatic ? "bookmark.fill" : "arrow.turn.down.right")
                    .font(.subheadline.weight(.semibold))
                    .padding(8)
                    .background(cue.isStatic ? DossierTheme.rust.opacity(0.12) : DossierTheme.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                    .shadow(color: cue.isStatic ? DossierTheme.rust.opacity(0.18) : .clear, radius: 7)
                    .accessibilityIdentifier("Event provenance")
            }
            Text(event.detail).font(.subheadline).foregroundStyle(.secondary)
            let changes = YearSummarySystem.rankedImpacts(event.yearDeltas, limit: 3)
            if event.kind == .yearly || !changes.isEmpty {
                VStack(spacing: 5) {
                    Text(event.kind == .yearly ? "THIS YEAR" : "RIGHT NOW").font(.caption.bold())
                    if !changes.isEmpty { AdaptiveDeltaRow(deltas: changes) }
                }.padding(10).frame(maxWidth: .infinity).gameWash()
            }
            VStack(spacing: 9) {
                ForEach(event.choices.prefix(4)) { choice in
                    let status = availability(choice)
                    let primary = status == .available && choice.id == event.choices.first?.id
                    Button { choose(choice.id) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(choice.title).font(.headline)
                                Text(status.reason ?? choice.detail).font(.caption)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: status == .available ? "chevron.right" : "lock.fill").font(.caption.bold())
                        }
                        .multilineTextAlignment(.leading)
                        .padding(13).frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(primary ? .white : GamePalette.ink)
                        .background(primary ? GamePalette.button : scene.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("Event Choice \(choice.id.rawValue)")
                    .accessibilityLabel("\(choice.title). \(status.reason ?? choice.detail)")
                    .disabled(status != .available)
                }
            }
        }
    }
}

private struct LifeMomentSceneStyle {
    let style: LifeMomentPresentationStyle

    var contextTitle: String {
        switch style {
        case .relationship: "RELATIONSHIP"
        case .finance: "FINANCIAL PRESSURE"
        case .recovery: "RECOVERY"
        case .school: "SCHOOL MOMENT"
        case .play: "SOCIAL MOMENT"
        case .yearly: "YEARLY DECISION"
        case .general: "LIFE MOMENT"
        }
    }

    var symbol: String {
        switch style {
        case .relationship: "heart.fill"
        case .finance: "banknote.fill"
        case .recovery: "cross.case.fill"
        case .school: "book.closed.fill"
        case .play: "sparkles"
        case .yearly: "clock.arrow.circlepath"
        case .general: "arrow.triangle.branch"
        }
    }

    var accent: Color {
        switch style {
        case .relationship: GamePalette.people
        case .finance: GamePalette.money
        case .recovery: .orange
        case .school: .blue
        case .play: GamePalette.activities
        case .yearly: .accentColor
        case .general: GamePalette.ocean
        }
    }

}

private struct HealthOverview: View {
    let state: LifeState
    var showsMetrics = true

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsMetrics {
            GameMeter(title: "Overall health", value: state.stats.health)
            LabeledContent("Physical health", value: "\(state.health.physicalWellbeing)%")
            LabeledContent("Mental health", value: "\(state.health.mentalWellbeing)%")
            }
            Text("Physical strain \(state.health.bodyLoad) · Care access \(state.health.careAccess.rawValue)")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(state.health.conditions) { condition in
                Text("\(condition.kind.title) · \(condition.status.title) · severity \(condition.severity) · managed \(condition.management)")
                    .font(.caption)
            }
        }
        .padding(12)
        .gameWash()
    }
}

private struct JournalView: View {
    let state: LifeState
    @Environment(\.gameDismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                let timeline = LifeTimelineResolver.milestones(for: state)
                if !timeline.isEmpty {
                    Section("Life timeline") {
                        ForEach(timeline) { entry in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(entry.age)")
                                    .font(.caption.bold().monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: 26, alignment: .leading)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.headline).font(.subheadline.bold())
                                    Text(entry.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("Age \(entry.age). \(entry.headline). \(entry.detail)")
                        }
                    }
                }
                if let summary = state.lastYearSummary {
                    Section("Latest year") {
                        ForEach(summary.bullets, id: \.self) { Text($0) }
                        if let silence = summary.silenceNote {
                            Text(silence).font(.caption).italic().foregroundStyle(.secondary)
                        }
                        if let focus = summary.focusNote {
                            Text(focus).font(.caption).foregroundStyle(.orange)
                        }
                    }
                }
                if state.finance.economy.conversionAge != nil { Text("Entries before the economy update keep their original money amounts.").font(.caption) }
                Section("Full history") {
                    if state.history.isEmpty && state.historyArchive.isEmpty {
                        Text("No recorded events yet. Actions and yearly changes will appear here.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("Journal empty")
                    }
                    ForEach(state.fullHistory) { entry in
                        JournalHistoryRow(entry: entry, historicalCutoff: state.finance.economy.historicalSequence)
                            .accessibilityIdentifier("journal-history-\(entry.id)")
                        if let summary = entry.yearSummary {
                            DisclosureGroup("Year details") {
                                ForEach(summary.developments) { Text($0.text).font(.subheadline) }
                                if let note = summary.silenceNote { Text(note).font(.subheadline) }
                                if let news = summary.worldNews {
                                    Text(news.headline).font(.headline)
                                    Text(news.detail).font(.subheadline)
                                    ForEach(news.impactLines, id: \.self) { Text($0).font(.subheadline) }
                                }
                                if let warning = summary.mortalityWarning { Text(warning).font(.subheadline) }
                            }
                        }
                    }
                }
            }
            .gameTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    GameClose()
                }
            }
        }
    }
}

private struct LifeReviewView: View {
    let review: LifeReviewModel
    let state: LifeState
    let playtestExportURLs: [URL]
    let playtestOutcomeAssessment: PlaytestOutcomeAssessment?
    var onAssessPlaytestOutcome: (String, Bool) -> Void
    var onNewLife: () -> Void
    @Environment(\.gameDismiss) private var dismiss
    @State private var outcomeExplanation: String
    @State private var reviewAgrees: Bool
    @State private var assessmentSaved: Bool
    @FocusState private var outcomeExplanationFocused: Bool

    init(
        review: LifeReviewModel,
        state: LifeState,
        playtestExportURLs: [URL],
        playtestOutcomeAssessment: PlaytestOutcomeAssessment?,
        onAssessPlaytestOutcome: @escaping (String, Bool) -> Void,
        onNewLife: @escaping () -> Void
    ) {
        self.review = review
        self.state = state
        self.playtestExportURLs = playtestExportURLs
        self.playtestOutcomeAssessment = playtestOutcomeAssessment
        self.onAssessPlaytestOutcome = onAssessPlaytestOutcome
        self.onNewLife = onNewLife
        _outcomeExplanation = State(initialValue: playtestOutcomeAssessment?.explanation ?? "")
        _reviewAgrees = State(initialValue: playtestOutcomeAssessment?.reviewAgrees ?? true)
        _assessmentSaved = State(initialValue: playtestOutcomeAssessment != nil)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        PortraitPlaceholder(appearance: state.character.appearance, age: state.character.age)
                        Text(review.legacyHeadline).font(.title3.bold())
                    }.padding(.vertical, 6)
                    Text(review.legacySummary).font(.subheadline)
                }
                Section("End") {
                    Text("Age \(review.age)")
                    Text(review.endReason.title)
                    Text(state.history.first?.detail ?? "Your life reached its end.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Shape & stance") {
                    Text(review.lifeShape.title)
                    Text("Dominant stance: \(review.dominantStance.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Personality & world") {
                    Text(review.personalityLine)
                    Text(review.talentLine)
                    Text(review.worldLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Trajectory") {
                    Text(review.educationLine)
                    Text(review.workLine)
                    Text(review.financialLine)
                    Text(review.relationshipLine)
                    Text(review.healthLine)
                    Text(review.housingLine)
                    Text(review.legalLine)
                    Text(review.continuityLine)
                }
                Section("Final vitals") {
                    Text(
                        "Happy \(state.stats.happy) · Health \(state.stats.health) · Smart \(state.stats.school) · Looks \(state.stats.looks) · Rep \(state.stats.rep) · Cash $\(state.cash)"
                    )
                    Text("Lifetime net $\(state.lifetimeNet) · peak cash $\(state.aggregates.peakCash)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("Pivotal moments") {
                    ForEach(review.pivotal) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Age \(entry.age) · \(entry.headline)").font(.subheadline.bold())
                            Text(entry.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                }
                if !review.personalityPivotal.isEmpty {
                    Section("Identity turning points") {
                        ForEach(review.personalityPivotal) { entry in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Age \(entry.age) · \(entry.headline)").font(.subheadline.bold())
                                Text(entry.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                    }
                }
                #if DEBUG
                if PlaytestEnvironment.isEnabled {
                    Section("Playtest") {
                        Text("What most shaped this outcome?")
                            .font(.caption.bold())
                        TextField("Explain the ending in your own words", text: $outcomeExplanation, axis: .vertical)
                            .lineLimit(2...5)
                            .focused($outcomeExplanationFocused)
                            .accessibilityIdentifier("Outcome Explanation")
                        Toggle("Life Review matches my explanation", isOn: $reviewAgrees)
                        Button(assessmentSaved ? "Outcome check saved" : "Save outcome check") {
                            onAssessPlaytestOutcome(outcomeExplanation, reviewAgrees)
                            assessmentSaved = true
                            outcomeExplanationFocused = false
                        }
                        .disabled(outcomeExplanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("Save Outcome Check")
                        if !playtestExportURLs.isEmpty {
                            ShareLink(items: playtestExportURLs) {
                                Label("Export Playtest Report", systemImage: "square.and.arrow.up")
                            }
                            .accessibilityIdentifier("Export Terminal Playtest Report")
                        }
                    }
                    .onChange(of: outcomeExplanation) { _, _ in assessmentSaved = false }
                    .onChange(of: reviewAgrees) { _, _ in assessmentSaved = false }
                }
                #endif
            }
            .gameTitle("Your Life")
            .safeAreaInset(edge: .bottom) {
                Button("New Life") {
                    dismiss()
                    onNewLife()
                }
                .buttonStyle(GamePrimary())
                .accessibilityIdentifier("New Life")
                .padding(.horizontal).padding(.vertical, 10)
                .background(GamePalette.surface)
            }
        }
    }
}

// DomainAction Identifiable for sheet
extension DomainAction: Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
