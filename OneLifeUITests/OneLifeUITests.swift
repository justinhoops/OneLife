import XCTest

final class OneLifeUITests: XCTestCase {
    private func startCustomLife(
        _ app: XCUIApplication,
        name: String = "Avery",
        origin: String? = nil
    ) {
        let custom = app.buttons["Creation Mode Custom"]
        XCTAssertTrue(custom.waitForExistence(timeout: 3))
        for _ in 0..<3 where !custom.isHittable { app.swipeUp() }
        custom.tap()
        let nameField = app.textFields["Your name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3))
        if nameField.frame.midY > app.frame.height * 0.55 {
            app.swipeUp()
        }
        nameField.tap()
        let focused = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "hasKeyboardFocus == true"),
            object: nameField
        )
        if XCTWaiter.wait(for: [focused], timeout: 1) != .completed {
            nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        nameField.typeText(name)
        if let origin { app.buttons["Origin \(origin)"].tap() }
        let start = app.buttons["Start Custom Life"]
        for _ in 0..<4 where !start.isHittable { app.swipeUp() }
        XCTAssertTrue(start.isHittable)
        start.tap()
    }

    private func resolvePendingEventIfPresent(_ app: XCUIApplication) {
        let choice = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "Event Choice ")
        ).firstMatch
        for _ in 0..<3 {
            guard choice.waitForExistence(timeout: 1) else { break }
            choice.tap()
        }
    }

    private func assertYearInFeed(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let summary = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "Year Summary ")).firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 4), file: file, line: line)
        XCTAssertFalse(app.buttons["Year Recap Continue"].exists, file: file, line: line)
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists, file: file, line: line)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3), file: file, line: line)
    }

    private func swipePresentedContentUp(_ app: XCUIApplication) {
        let lists = app.collectionViews
        if lists.count > 0 {
            let presentedList = lists.element(boundBy: lists.count - 1)
            presentedList.swipeUp()
        } else {
            app.swipeUp()
        }
    }

    private func openAssetPill(_ app: XCUIApplication, _ title: String) {
        let pill = app.buttons["Pill \(title)"]
        for _ in 0..<4 where !pill.isHittable { app.swipeDown() }
        XCTAssertTrue(pill.waitForExistence(timeout: 3))
        pill.tap()
    }

    private func swipePresentedContentDown(_ app: XCUIApplication) {
        let lists = app.collectionViews
        if lists.count > 0 {
            let presentedList = lists.element(boundBy: lists.count - 1)
            presentedList.swipeDown()
        } else {
            app.swipeDown()
        }
    }

    func testActivitiesCategoriesOpenFocusedCrimeAndSchoolRoutes() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion"]
        app.launch()
        app.buttons["Domain Play"].tap()
        XCTAssertTrue(app.buttons["Activity category leisure"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Activity category creative"].exists)
        let crime = app.buttons["Activity category crime"]
        for _ in 0..<6 where !crime.isHittable { app.swipeUp() }
        XCTAssertTrue(crime.isHittable)
        crime.tap()
        XCTAssertTrue(app.navigationBars["Crime & trouble"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Criminal career"].exists)
        XCTAssertFalse(app.staticTexts["Special career"].exists)
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Activity category leisure"].waitForExistence(timeout: 4))
        let wellness = app.buttons["Activity category wellness"]
        for _ in 0..<6 where !wellness.isHittable { app.swipeUp() }
        wellness.tap()
        XCTAssertTrue(app.buttons["Exercise"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testSideIncomeShowsRecordAndSharedExhaustion() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain Play"].waitForExistence(timeout: 5))
        app.buttons["Domain Play"].tap()
        let income = app.buttons["Activity category income"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !income.isHittable || income.frame.midY > app.frame.height - 110 { scroll.swipeUp() }
        XCTAssertTrue(income.isHittable)
        income.tap()
        let hustle = app.buttons["Side hustle"]
        XCTAssertTrue(hustle.waitForExistence(timeout: 4))
        for _ in 0..<6 where !hustle.isHittable || hustle.frame.midY > app.frame.height - 110 { scroll.swipeUp() }
        XCTAssertTrue((hustle.value as? String)?.contains("Fresh") == true)
        hustle.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        XCTAssertTrue(app.staticTexts["Side work record"].waitForExistence(timeout: 4))
        for _ in 0..<6 where !hustle.isHittable || hustle.frame.midY > app.frame.height - 110 { scroll.swipeUp() }
        XCTAssertTrue((hustle.value as? String)?.contains("Productive") == true)
        hustle.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        XCTAssertTrue((hustle.value as? String)?.contains("Enough") == true)
        XCTAssertTrue(app.staticTexts["2 paid commitments · 1 active year"].exists)
    }

    func testAthletePracticeUpdatesSharedSkillAndStatus() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAthletePractice", "-uiTestReduceMotion"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain Play"].waitForExistence(timeout: 5))
        app.buttons["Domain Play"].tap()
        let wellness = app.buttons["Activity category wellness"]
        for _ in 0..<6 where !wellness.isHittable { app.swipeUp() }
        wellness.tap()
        let card = app.buttons["High School Athlete Profile"]
        XCTAssertTrue(card.waitForExistence(timeout: 4))
        XCTAssertTrue(card.label.contains("Skill 40"))
        let practice = app.buttons["Extra practice"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !practice.isHittable || practice.frame.midY > app.frame.height - 100 { scroll.swipeUp() }
        XCTAssertTrue((practice.value as? String)?.contains("Fresh") == true)
        practice.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        for _ in 0..<8 where !card.isHittable { scroll.swipeDown() }
        XCTAssertTrue(card.waitForExistence(timeout: 4))
        XCTAssertFalse(card.label.contains("Skill 40"))
        XCTAssertTrue(card.label.contains("Skill"))
        let allActivities = app.buttons["All activities"]
        for _ in 0..<6 where !allActivities.isHittable { scroll.swipeDown() }
        allActivities.tap()
        let learning = app.buttons["Activity category learning"]
        XCTAssertTrue(learning.waitForExistence(timeout: 4))
        for _ in 0..<6 where !learning.isHittable || learning.frame.midY > app.frame.height - 110 { scroll.swipeUp() }
        XCTAssertTrue(learning.isHittable)
        learning.tap()
        let film = app.buttons["Study the film"]
        for _ in 0..<6 where !film.isHittable { scroll.swipeUp() }
        XCTAssertTrue(film.waitForExistence(timeout: 4))
        XCTAssertFalse((film.value as? String)?.contains("Fresh") == true)
    }

    func testReactivePilotPreviewThenOutcomeReturnsToActivities() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain Play"].waitForExistence(timeout: 5))
        let age = app.buttons["Age"].value as? String
        XCTAssertEqual(age, "26")
        app.buttons["Domain Play"].tap()
        let meter = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Fun, ")).firstMatch
        XCTAssertTrue(meter.waitForExistence(timeout: 4))
        let before = meter.label
        let social = app.buttons["Activity category social"]
        XCTAssertTrue(social.waitForExistence(timeout: 4))
        for _ in 0..<6 where !social.isHittable { app.swipeUp() }
        social.tap()
        let action = app.buttons["See friends"]
        let preview = app.switches["Preview actions"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<6 where !preview.isHittable { scroll.swipeUp() }
        preview.tap()
        for _ in 0..<6 where !action.isHittable || action.frame.midY > app.frame.height - 100 { scroll.swipeUp() }
        action.tap()
        XCTAssertTrue(app.navigationBars["See friends"].waitForExistence(timeout: 4))
        app.navigationBars["See friends"].buttons["Done"].tap()
        XCTAssertTrue(meter.waitForExistence(timeout: 4))
        XCTAssertEqual(meter.label, before)
        for _ in 0..<6 where !preview.isHittable { scroll.swipeDown() }
        preview.tap()
        for _ in 0..<6 where !action.isHittable || action.frame.midY > app.frame.height - 100 { scroll.swipeUp() }
        action.doubleTap()
        let feedback = app.descendants(matching: .any)["Feedback Banner"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Committed feedback narrative"].exists)
        XCTAssertTrue(app.staticTexts["Domain title"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        XCTAssertNotEqual(meter.label, before)
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        let afterFriends = meter.label
        let allActivities = app.buttons["All activities"]
        for _ in 0..<6 where !allActivities.isHittable { app.swipeDown() }
        allActivities.tap()
        let leisure = app.buttons["Activity category leisure"]
        for _ in 0..<6 where !leisure.isHittable { app.swipeUp() }
        leisure.tap()
        let hobby = app.buttons["Pursue a hobby"]
        for _ in 0..<6 where !hobby.isHittable || hobby.frame.midY > app.frame.height - 100 { scroll.swipeUp() }
        XCTAssertTrue((hobby.value as? String)?.contains("Fresh") == true)
        hobby.tap()
        XCTAssertTrue(feedback.waitForExistence(timeout: 4))
        XCTAssertFalse((hobby.value as? String)?.contains("Fresh") == true)
        XCTAssertTrue(app.staticTexts["Committed feedback narrative"].label.lowercased().contains("hobby"))
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        XCTAssertTrue(meter.waitForExistence(timeout: 4))
        XCTAssertNotEqual(meter.label, afterFriends)
        app.buttons["Domain Life"].tap()
        XCTAssertEqual(app.buttons["Age"].value as? String, age)
        app.buttons["Age"].tap()
        XCTAssertTrue(app.navigationBars["Journal"].waitForExistence(timeout: 4))
        let friendRecord = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Age 26. Time with friends.")).firstMatch
        let hobbyRecord = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Age 26. Time for a hobby.")).firstMatch
        XCTAssertTrue(friendRecord.exists)
        XCTAssertTrue(hobbyRecord.exists)
        // The Life feed remains mounted behind the journal. Count only distinct
        // persisted journal entries, not duplicate accessible views of a record.
        let journalRecords = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label BEGINSWITH %@", "journal-history-", "Age 26. Time with friends."))
        XCTAssertEqual(Set(journalRecords.allElementsBoundByIndex.map(\.identifier)).count, 1)
    }

    // Phase 1 shell regressions (new dashboard is the default).
    func testPhaseOneAllPagesSharePersistentDockAndAgeUp() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestReduceMotion"]
        app.launch()

        let ageUp = app.buttons["Age Up"]
        XCTAssertTrue(ageUp.waitForExistence(timeout: 5))
        let originalAge = app.buttons["Age"].value as? String
        XCTAssertFalse((ageUp.value as? String ?? "").contains("forecast"))
        XCTAssertTrue(app.buttons["Character profile"].label.contains("Character design coming soon"))
        let pages = [("Domain School", "Career"), ("Domain Cash", "Money"),
                     ("Domain Love", "People"), ("Domain Play", "Activities")]
        for (identifier, title) in pages {
            let tab = app.buttons[identifier]
            XCTAssertTrue(tab.isHittable)
            tab.tap()
            XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 3))
            XCTAssertEqual(app.staticTexts["Domain title"].label, title)
            XCTAssertTrue(tab.isSelected)
            XCTAssertTrue(ageUp.isHittable)
            XCTAssertEqual(app.buttons["Age"].value as? String, originalAge)
            XCTAssertFalse(app.buttons["Done"].exists)
        }
        app.buttons["Domain Cash"].tap()
        XCTAssertEqual(app.staticTexts["Money cash balance"].label, "$5,000")
        app.buttons["Household Glance Card"].tap()
        XCTAssertTrue(app.navigationBars["Household Ledger"].waitForExistence(timeout: 3))
        XCTAssertFalse(ageUp.isHittable)
        app.buttons["Done"].tap()
        XCTAssertEqual(app.staticTexts["Domain title"].label, "Money")
        XCTAssertTrue(ageUp.isHittable)
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(app.buttons["Character profile"].waitForExistence(timeout: 3))
    }

    func testDossierShowsDistinctPriorityDomains() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestLateLifeDensity"]
        app.launch()
        XCTAssertTrue(app.buttons["What Matters mort"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["What Matters cash"].exists)
        XCTAssertFalse(app.buttons["What Matters health"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        XCTAssertTrue(app.buttons["Health actions"].isHittable)
    }

    func testDossierDomainOverviewPrecedesActions() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestLateLifeDensity"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["At a glance"].exists)
        for title in ["Cash", "Monthly net", "Debt"] {
            XCTAssertTrue(app.descendants(matching: .any)["Overview \(title)"].exists)
        }
        app.buttons["Domain Love"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Overview Connection"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["Overview Care load"].exists)
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPhaseFourPeoplePortraitsShowRealBondAndMoodAndSelectFocus() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestVisualPeople", "-uiTestReduceMotion"]
        app.launch()
        app.buttons["Domain Love"].tap()
        let partner = app.buttons["Person focus partner"]
        XCTAssertTrue(partner.waitForExistence(timeout: 4))
        XCTAssertTrue(partner.label.contains("Fractured"))
        XCTAssertTrue(partner.label.contains("bond 85 percent"))
        let friend = app.buttons["Person focus cast-friend"]
        XCTAssertTrue(friend.waitForExistence(timeout: 3))
        XCTAssertTrue(friend.label.contains("Strained"))
        XCTAssertTrue(friend.label.contains("bond 74 percent"))
        partner.tap()
        XCTAssertTrue(partner.isSelected)
        XCTAssertEqual(app.buttons["Person Focus"].value as? String, "Morgan")
        friend.tap()
        XCTAssertTrue(friend.isSelected)
        XCTAssertFalse(partner.isSelected)
        XCTAssertEqual(app.buttons["Person Focus"].value as? String, "Jamie")
        friend.tap()
        XCTAssertFalse(friend.isSelected)
        XCTAssertEqual(app.buttons["Person Focus"].value as? String, "General")
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testDossierSchoolNavigationAndLockedPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestHighSchoolIdentity"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain School"].waitForExistence(timeout: 5))
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["Domain title"].label, "School")
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        let locked = app.buttons["Find your people"]
        let scroll = app.scrollViews.firstMatch
        let dockTop = app.buttons["Age Up"].frame.minY
        for _ in 0..<8 where !locked.exists || locked.frame.maxY > dockTop { scroll.swipeUp() }
        XCTAssertTrue(locked.exists)
        XCTAssertLessThan(locked.frame.maxY, dockTop)
        XCTAssertTrue((locked.value as? String ?? "").contains("Locked"))
        locked.tap()
        XCTAssertTrue(app.navigationBars["Find your people"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["Locked action reason"].exists)
        XCTAssertTrue(app.staticTexts["Estimated effects"].exists || app.staticTexts["Estimated effects".uppercased()].exists)
        app.buttons["Done"].firstMatch.tap()
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(app.buttons["Character profile"].waitForExistence(timeout: 3))
        app.buttons["Domain Cash"].tap()
        XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 3))
    }

    func testDossierPostSchoolUsesRealSkillsAndAgeUp() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion"]
        app.launch()
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.staticTexts["Domain title"].label, "Career")
        let network = app.buttons["Network"]
        for _ in 0..<12 where !network.isHittable { app.swipeUp() }
        XCTAssertTrue(network.isHittable)
        XCTAssertFalse(app.buttons["Study"].exists)
        network.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Feedback Banner"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        let age = app.buttons["Age Up"]
        XCTAssertTrue(age.isHittable)
        age.tap()
        resolvePendingEventIfPresent(app)
        XCTAssertTrue(age.waitForExistence(timeout: 5))
        XCTAssertTrue((age.value as? String ?? "").contains("28"))
    }

    func testPhaseTwoCashFeedbackUsesExactCommittedBalanceAndDoesNotBlock() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestReduceMotion"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        let balance = app.staticTexts["Money cash balance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 3))
        XCTAssertEqual(balance.label, "$5,000")
        // Work extra hours schedules yearly income, rather than paying immediately.
        // Networking incurs an immediate cost in this fixture.
        app.buttons["Domain School"].tap()
        let action = app.buttons["Network"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !action.isHittable || action.frame.midY > app.frame.height - 220 {
            scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
                .press(forDuration: 0.05, thenDragTo: scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)))
        }
        XCTAssertTrue(action.isHittable)
        action.tap()
        let cue = app.descendants(matching: .any)["Committed cash change"]
        guard cue.waitForExistence(timeout: 3) else { XCTFail("Missing immediate cash cue"); return }
        let committedCue = cue.label
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        app.buttons["Domain Cash"].tap()
        XCTAssertNotEqual(balance.label, "$5,000")
        XCTAssertTrue(committedCue.contains(balance.label))
        app.buttons["Domain Play"].tap()
        XCTAssertEqual(app.staticTexts["Domain title"].label, "Activities")
    }

    func testDossierCharacterDesignReadOnlyPlaceholder() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-editorialSlice"]
        app.launch()
        let placeholder = app.buttons["Character Design Coming Soon"]
        for _ in 0..<10 where !placeholder.isHittable { app.swipeUp() }
        XCTAssertTrue(placeholder.isHittable)
        placeholder.tap()
        XCTAssertTrue(app.navigationBars["Character Design"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Coming soon"].exists)
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Start This Life"].waitForExistence(timeout: 4))
    }

    func testRandomPreviewRerollStartAndIdentityJourney() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()

        let start = app.descendants(matching: .any)["Start This Life"]
        XCTAssertTrue(start.waitForExistence(timeout: 4))
        let firstSeed = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Seed ")).firstMatch.label
        app.buttons["Reroll Life"].tap()
        let seedChanged = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label != %@", firstSeed),
            object: app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Seed ")).firstMatch
        )
        XCTAssertEqual(XCTWaiter.wait(for: [seedChanged], timeout: 3), .completed)
        if app.buttons["Age Up"].exists == false {
            start.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.buttons["Menu"].tap()
        app.buttons["Identity"].tap()
        XCTAssertTrue(app.navigationBars["Identity"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Your personality"].exists)
        XCTAssertTrue(app.staticTexts["Identity Signature"].exists)
        XCTAssertTrue(app.staticTexts["Drive"].exists)
        let people = app.staticTexts["People"]
        for _ in 0..<3 where !people.exists { app.swipeUp() }
        XCTAssertTrue(people.exists)
    }

    func testCommittedRandomLifeSurvivesRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Start This Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        let committedName = app.buttons["Character profile"].label

        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.buttons["Character profile"].label, committedName)
    }

    func testDashboardShowsCurrentLifeNarrative() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()

        XCTAssertTrue(app.buttons["Start This Life"].waitForExistence(timeout: 4))
        app.buttons["Start This Life"].tap()

        let narrative = app.descendants(matching: .any)["Current Life Narrative"]
        if !narrative.waitForExistence(timeout: 1) {
            app.buttons["Status"].tap()
        }
        XCTAssertTrue(narrative.waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPersonalityConditionAppearsInActionPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPartnerConfrontation"]
        app.launch()
        app.buttons["Domain Play"].tap()
        let social = app.buttons["Activity category social"]
        XCTAssertTrue(social.waitForExistence(timeout: 3))
        for _ in 0..<6 where !social.isHittable { app.swipeUp() }
        social.tap()
        let party = app.buttons["Party"]
        XCTAssertTrue(party.waitForExistence(timeout: 3))
        party.press(forDuration: 0.7)
        XCTAssertTrue(app.navigationBars["Party"].waitForExistence(timeout: 3))
        let cause = app.staticTexts["Cautious partner"]
        for _ in 0..<3 where !cause.exists { app.swipeUp() }
        XCTAssertTrue(cause.waitForExistence(timeout: 3))
    }

    func testEconomyForecastAndWorkoutReview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestWorkout"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        app.buttons["Household Glance Card"].tap()
        XCTAssertTrue(app.staticTexts["Monthly surplus / shortfall"].waitForExistence(timeout: 3))
        let negotiate = app.buttons["Economy recovery negotiateDebt"]
        for _ in 0..<8 where !negotiate.isHittable { swipePresentedContentUp(app) }
        XCTAssertTrue(negotiate.isHittable)
        negotiate.tap()
        let accept = app.buttons["Event Choice accept"]
        XCTAssertTrue(accept.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Initial debt payment:")).firstMatch.exists)
        app.buttons["Event Choice decline"].tap()
        XCTAssertTrue(app.buttons["Domain Cash"].waitForExistence(timeout: 3))
    }

    func testEconomyConversionExplainsNewTerms() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestConversion"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Economy Updated"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Expected annual balance"].exists)
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.buttons["Domain Cash"].waitForExistence(timeout: 3))
        app.buttons["Domain Cash"].tap()
        app.buttons["Household Glance Card"].tap()
        XCTAssertTrue(app.navigationBars["Household Ledger"].waitForExistence(timeout: 3))
    }

    func testEssentialGlanceCardsAndDeepLedger() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        startCustomLife(app)
        app.buttons["Domain Cash"].tap()
        XCTAssertTrue(app.buttons["Work Glance Card"].waitForExistence(timeout: 3))
        let household = app.buttons["Household Glance Card"]
        XCTAssertTrue(household.exists)
        household.tap()
        XCTAssertTrue(app.navigationBars["Household Ledger"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Annual surplus / shortfall"].exists)
        app.buttons["Done"].tap()
        app.buttons["Domain Love"].tap()
        XCTAssertTrue(app.buttons["Partner Glance Card"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Family Glance Card"].exists)
        let people = app.buttons["People Glance Card"]
        XCTAssertTrue(people.exists)
        people.tap()
        XCTAssertTrue(app.navigationBars["People"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["People Detail"].exists)
    }

    func testContinuityCardKeepsPersistentPressureAtAGlance() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestContinuity"]
        app.launch()

        if !app.descendants(matching: .any)["Continuity Card"].exists {
            app.buttons["Status"].tap()
        }
        let card = app.descendants(matching: .any)["Continuity Card"]
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Still shaping this life"].exists)
        XCTAssertTrue(app.staticTexts["The layoff still shapes your choices"].exists)
        XCTAssertTrue(app.staticTexts["Money · active · 3y window"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPlaytestModeRecordsAnnotationAndOffersExport() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-playtest", "-uiTestEmptyPlaytestCohort"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["Playtest Cohort Target"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Balanced · Grind"].exists)
        XCTAssertTrue(app.buttons["Start Custom Life"].exists)
        startCustomLife(app)
        resolvePendingEventIfPresent(app)
        if !app.buttons["Chase grades"].waitForExistence(timeout: 1) {
            app.buttons["Domain School"].tap()
        }
        XCTAssertTrue(app.buttons["Chase grades"].waitForExistence(timeout: 3))
        app.buttons["Chase grades"].tap()
        resolvePendingEventIfPresent(app)
        if app.buttons["Done"].waitForExistence(timeout: 1) { app.buttons["Done"].tap() }

        app.buttons["Menu"].tap()
        let notes = app.buttons["Playtest Notes Menu Item"]
        XCTAssertTrue(notes.waitForExistence(timeout: 3))
        notes.tap()
        XCTAssertTrue(app.navigationBars["Playtest Notes"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["Recorded Playtest Moments"].exists)
        let recordedStyle = app.descendants(matching: .any)["Recorded Playtest Style Value"]
        XCTAssertTrue(recordedStyle.exists)
        XCTAssertTrue(recordedStyle.label.contains("Grind"))
        let saveObservation = app.buttons["Save Playtest Observation"]
        for _ in 0..<2 where !saveObservation.isHittable { swipePresentedContentUp(app) }
        for _ in 0..<3 where !saveObservation.isHittable { swipePresentedContentDown(app) }
        XCTAssertTrue(saveObservation.isHittable)
        saveObservation.tap()
        if app.buttons["Prepare report"].waitForExistence(timeout: 1) {
            app.buttons["Prepare report"].tap()
        }
        let export = app.descendants(matching: .any)["Export Playtest Report"]
        for _ in 0..<6 where !export.exists { swipePresentedContentUp(app) }
        XCTAssertTrue(export.waitForExistence(timeout: 3))
    }

    func testAccessibilityTextKeepsCoreControlsReachable() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestReset",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()

        startCustomLife(app)

        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        // At accessibility sizes the pill scrolls horizontally instead of
        // shrinking labels. Every tab must remain reachable and usable.
        let navigation = app.scrollViews["Primary navigation scroll"]
        for (id, title) in [("Domain Cash", "Money"), ("Domain Love", "People"), ("Domain Play", "Activities")] {
            let tab = app.buttons[id]
            for _ in 0..<4 where !tab.isHittable {
                XCTAssertTrue(navigation.exists)
                navigation.swipeLeft()
            }
            XCTAssertTrue(tab.isHittable)
            tab.tap()
            XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 3))
            XCTAssertEqual(app.staticTexts["Domain title"].label, title)
            XCTAssertTrue(app.buttons["Age Up"].isHittable)
        }
    }

    func testReduceMotionSuppressesFloatingDeltasOnSmallScreen() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestReset",
            "-uiTestPostSchool",
            "-uiTestReduceMotion",
            "-uiTestMotionDiagnostics"
        ]
        app.launch()

        let diagnostics = app.descendants(matching: .any)["Motion Diagnostics"]
        XCTAssertTrue(diagnostics.waitForExistence(timeout: 3))
        XCTAssertEqual(diagnostics.value as? String, "Reduced motion")
        let floatingLayer = app.descendants(matching: .any)["Floating Delta Layer"]
        XCTAssertTrue(floatingLayer.waitForExistence(timeout: 3))
        XCTAssertEqual(floatingLayer.value as? String, "0")

        app.buttons["Domain School"].tap()
        let action = app.buttons["Network"]
        XCTAssertTrue(action.waitForExistence(timeout: 3))
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !action.isHittable || action.frame.midY > app.frame.height - 220 {
            scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
                .press(forDuration: 0.05, thenDragTo: scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)))
        }
        XCTAssertTrue(action.isHittable)
        action.tap()
        if app.buttons["Done"].waitForExistence(timeout: 1) { app.buttons["Done"].tap() }

        XCTAssertEqual(app.descendants(matching: .any)["Floating Delta Layer"].value as? String, "0")
    }

    func testLateLifePressureKeepsGlanceSummaryAndControlsVisibleOnSmallScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-classicDashboard", "-uiTestLateLifeDensity"]
        app.launch()

        XCTAssertTrue(app.buttons["Age"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["Age"].value as? String, "72")
        XCTAssertTrue(app.buttons["Net worth"].isHittable)
        XCTAssertTrue(app.buttons["Health actions"].isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["Vitality bar"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["What Matters"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        for id in ["mort", "cash", "health"] {
            XCTAssertTrue(app.buttons["What Matters \(id)"].isHittable)
        }
        XCTAssertFalse(app.descendants(matching: .any)["Stat Island"].exists)
        app.buttons["Status"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Stage Strip"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["Stat Island"].exists)
        app.swipeUp()
        XCTAssertTrue(app.buttons["Net worth"].isHittable)
        XCTAssertTrue(app.buttons["Health actions"].isHittable)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testVitalityAndPressurePreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-classicDashboard", "-uiTestLateLifeDensity"]
        app.launch()
        let health = app.buttons["Health actions"]
        XCTAssertTrue(health.waitForExistence(timeout: 4))
        XCTAssertTrue((health.value as? String)?.contains("38") == true)
        XCTAssertEqual(app.buttons["Domain School"].label, "Career")
        XCTAssertEqual(app.buttons["Domain Cash"].label, "Money")
        XCTAssertEqual(app.buttons["Domain Love"].label, "People")
        XCTAssertEqual(app.buttons["Domain Play"].label, "Activities")
        app.buttons["What Matters health"].tap()
        XCTAssertTrue(app.navigationBars["Rest"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        XCTAssertTrue((health.value as? String)?.contains("38") == true)
        app.buttons["Net worth"].tap()
        XCTAssertTrue(app.navigationBars["Household Ledger"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        health.tap()
        XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.switches["Preview actions"].exists)
    }

    func testConfirmedPriorityUpdatesVitalsAndStory() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-classicDashboard", "-uiTestLateLifeDensity"]
        app.launch()
        let health = app.buttons["Health actions"]
        XCTAssertTrue(health.waitForExistence(timeout: 4))
        let before = health.value as? String
        XCTAssertTrue(app.buttons["What Matters cash"].label.contains("Reduce spending"))
        app.buttons["What Matters health"].tap()
        let confirm = app.buttons["Confirm suggested action"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
        XCTAssertNotEqual(before, health.value as? String)
        XCTAssertFalse(app.staticTexts["Your first choice starts your story."].exists)
        app.buttons["Age"].tap()
        XCTAssertTrue(app.navigationBars["Journal"].waitForExistence(timeout: 3))
    }

    func testPanelNavigationAndCareerDecision() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy"]
        app.launch()
        let age = app.buttons["Age Up"]
        XCTAssertTrue(age.waitForExistence(timeout: 5))
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.buttons["Work Glance Card"].waitForExistence(timeout: 3))
        app.buttons["Work Glance Card"].tap()
        let raise = app.buttons["Job action negotiateRaise"]
        XCTAssertTrue(raise.waitForExistence(timeout: 3))
        raise.tap()
        XCTAssertTrue(app.staticTexts["Ask for a raise?"].waitForExistence(timeout: 3))
        app.buttons["Confirm job action"].tap()
        let result = app.buttons["Outcome Continue"]
        XCTAssertTrue(result.waitForExistence(timeout: 3))
        result.tap()
        XCTAssertTrue(raise.waitForExistence(timeout: 3))
        app.buttons["Back"].tap()
        XCTAssertTrue(app.buttons["Work Glance Card"].waitForExistence(timeout: 3))
        app.buttons.matching(NSPredicate(format: "identifier == %@", "Domain Love")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Family Glance Card"].waitForExistence(timeout: 3))
        app.buttons.matching(NSPredicate(format: "identifier == %@", "Domain Play")).firstMatch.tap()
        let leisure = app.buttons["Activity category leisure"]
        XCTAssertTrue(leisure.waitForExistence(timeout: 3))
        for _ in 0..<6 where !leisure.isHittable { app.swipeUp() }
        leisure.tap()
        XCTAssertTrue(app.switches["Preview actions"].waitForExistence(timeout: 3))
        app.buttons.matching(NSPredicate(format: "identifier == %@", "Domain Cash")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Household Glance Card"].waitForExistence(timeout: 3))
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(age.waitForExistence(timeout: 3))
    }

    func testPromotionReflectsCareerProgression() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestReadyForPromotion"]
        app.launch()
        let school = app.buttons.matching(NSPredicate(format: "identifier == %@", "Domain School")).firstMatch
        XCTAssertTrue(school.waitForExistence(timeout: 5))
        school.tap()
        let job = app.buttons["Work Glance Card"]
        XCTAssertTrue(job.waitForExistence(timeout: 5))
        for _ in 0..<4 where !job.isHittable { app.swipeUp() }
        job.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).tap()
        let promotion = app.buttons["Job action pursuePromotion"]
        XCTAssertTrue(promotion.waitForExistence(timeout: 5))
        guard promotion.exists else { return }
        promotion.tap()
        app.buttons["Confirm job action"].tap()
        XCTAssertTrue(app.staticTexts["You Earned The Next Title"].waitForExistence(timeout: 4))
        app.buttons["Outcome Continue"].tap()
        XCTAssertTrue(promotion.waitForExistence(timeout: 3))
    }

    func testAssetConfirmationCanCancelAndCommit() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        openAssetPill(app, "Vehicles")
        let buy = app.buttons["Buy Older hatchback"]
        for _ in 0..<4 where !buy.isHittable { app.swipeUp() }
        buy.tap()
        let confirm = app.buttons["Confirm purchase"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 3))
        buy.tap()
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["Asset Transaction Feedback"].waitForExistence(timeout: 3))
    }

    func testCareerAndPreviewMode() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool"]
        app.launch()
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.buttons["Work Glance Card"].waitForExistence(timeout: 3))
        let preview = app.switches["Preview actions"]
        XCTAssertTrue(preview.waitForExistence(timeout: 3))
        preview.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
        app.buttons["Network"].tap()
        XCTAssertTrue(app.navigationBars["Network"].waitForExistence(timeout: 3))
        app.navigationBars["Network"].buttons["Done"].tap()
        XCTAssertFalse(app.descendants(matching: .any)["Feedback Banner"].exists)
    }

    func testLandscapeKeepsLateLifeGlanceAndThumbControlsReachable() {
        let device = XCUIDevice.shared
        device.orientation = .landscapeLeft
        addTeardownBlock { device.orientation = .portrait }

        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-classicDashboard", "-uiTestLateLifeDensity"]
        app.launch()

        XCTAssertTrue(app.buttons["Age"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["Age"].value as? String, "72")
        XCTAssertTrue(app.buttons["Net worth"].isHittable)
        XCTAssertTrue(app.buttons["Health actions"].isHittable)
        XCTAssertGreaterThan(app.frame.width, app.frame.height)
        XCTAssertTrue(app.descendants(matching: .any)["Vitality bar"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["What Matters"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        XCTAssertTrue(app.buttons["Domain School"].isHittable)
        XCTAssertTrue(app.buttons["Domain Cash"].isHittable)
        XCTAssertTrue(app.buttons["Domain Love"].isHittable)
        XCTAssertTrue(app.buttons["Domain Play"].isHittable)

        app.buttons["Domain Cash"].tap()
        XCTAssertTrue(app.buttons["Work Glance Card"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testLockedActionDisclosesRequirement() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestHighSchoolIdentity"]
        app.launch()
        app.buttons["Domain School"].tap()
        let people = app.buttons["Find your people"]
        XCTAssertTrue(people.waitForExistence(timeout: 3))
        let locked = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value CONTAINS %@ AND value CONTAINS %@", "Locked", "focus is already set"),
            object: people
        )
        XCTAssertEqual(XCTWaiter.wait(for: [locked], timeout: 3), .completed)
    }

    func testStartLifeTakeActionAndAgeUp() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        startCustomLife(app)
        XCTAssertTrue(app.buttons["Domain Cash"].exists)
        XCTAssertTrue(app.buttons["Domain Love"].exists)
        XCTAssertTrue(app.buttons["Domain Play"].exists)
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["High School Overview"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Chase grades"].exists)
        app.buttons["Chase grades"].tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        if app.buttons["Done"].waitForExistence(timeout: 1) { app.buttons["Done"].tap() }
        app.buttons["Age Up"].tap()
    }

    func testHighSchoolIdentityCardStaysCompact() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestHighSchoolIdentity"]
        app.launch()

        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["This Year at School"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Junior · Committing to an activity"].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Friend ·'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Service group · Committed"].exists)
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testAcademicPresetStartsDashboard() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        startCustomLife(app, origin: "Academic")
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.buttons["Chase grades"].waitForExistence(timeout: 3))
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPartnerConfrontationIsMajorAndResolvesBackToPlay() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPartnerConfrontation"]
        app.launch()

        XCTAssertTrue(app.buttons["Domain Love"].waitForExistence(timeout: 3))
        app.buttons["Domain Love"].tap()
        XCTAssertTrue(app.buttons["Partner Glance Card"].waitForExistence(timeout: 3))
        app.buttons["Domain Life"].tap()

        app.buttons["Domain Cash"].tap()
        XCTAssertTrue(app.buttons["Work extra hours"].waitForExistence(timeout: 3))
        app.buttons["Work extra hours"].tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        if app.buttons["Done"].waitForExistence(timeout: 1) { app.buttons["Domain Life"].tap() }
        app.buttons["Age Up"].tap()

        XCTAssertTrue(app.staticTexts["Your Partner Needs You Present"].waitForExistence(timeout: 4))
        let dismiss = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Dismiss it")).firstMatch
        XCTAssertTrue(dismiss.waitForExistence(timeout: 3))
        dismiss.tap()
        // A year can contain a second required decision before returning to Life Story.
        for _ in 0..<2 {
            let choice = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Event Choice ")).firstMatch
            if choice.waitForExistence(timeout: 1), choice.isHittable { choice.tap() }
        }

        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Age Up"].isEnabled)
    }

    /// Post-school Skills tab offers chapter actions (Codex progressive disclosure).
    func testPostSchoolSkillsTabShowsChapterActions() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool"]
        app.launch()

        XCTAssertTrue(app.buttons["Domain School"].waitForExistence(timeout: 3))
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.buttons["Network"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Side hustle"].exists)
        XCTAssertFalse(app.buttons["Study"].exists)
        app.buttons["Network"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Feedback Banner"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        XCTAssertTrue(app.buttons["Network"].exists)
    }

    func testLaunchSchoolFoundationStaysCompactBeforeBuild() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestSchoolLegacy"]
        app.launch()

        XCTAssertTrue(app.buttons["Domain School"].waitForExistence(timeout: 3))
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["High School Foundation"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Practical training"].exists)
        XCTAssertTrue(app.staticTexts["Early influence · 1y"].exists)
        XCTAssertFalse(app.navigationBars["School Ledger"].exists)
    }

    func testGraduationOfferEnrollmentAndFieldJourney() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestCollegeOffers"]
        app.launch()

        XCTAssertTrue(app.staticTexts["High School Is Behind You"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["Life Moment Popup"].exists)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Take the scholarship")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Choose What You Will Study"].waitForExistence(timeout: 3))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Applied & technical")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Domain School"].waitForExistence(timeout: 3))
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["College Foundation"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Scholarship university"].exists)
        XCTAssertTrue(app.staticTexts["2/12"].exists)
    }

    func testCollegeFoundationAndTransferJourney() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestCollege"]
        app.launch()
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["College Foundation"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["$4500/yr debt"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["High School Foundation"].exists)

        app.terminate()
        app.launchArguments = ["-uiTestReset", "-uiTestCollegeTransfer"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Your Associate Degree Is Complete"].waitForExistence(timeout: 4))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Transfer every credit")).firstMatch.tap()
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["College Foundation"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Public university"].exists)
        XCTAssertTrue(app.staticTexts["8/12"].exists)
    }

    func testAdultEducationRecoveryStaysCompact() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEducationRecovery"]
        app.launch()

        XCTAssertTrue(app.buttons["Domain School"].waitForExistence(timeout: 3))
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.buttons["Return to education"].waitForExistence(timeout: 3))
        app.buttons["Return to education"].tap()
        XCTAssertTrue(app.staticTexts["Your Education Record Opens Again"].waitForExistence(timeout: 3))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Earn a technical certificate")).firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Education Recovery Foundation"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Technical certificate"].exists)
        XCTAssertTrue(app.staticTexts["0/6"].exists)
        XCTAssertFalse(app.navigationBars["School Ledger"].exists)
    }

    func testWorldHeadlineAppearsOnlyInYearSummary() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestWorldNews"]
        app.launch()

        let headline = app.staticTexts["Price Pressure Finally Begins Easing"]
        for _ in 0..<3 where !headline.exists { app.swipeUp() }
        XCTAssertTrue(headline.waitForExistence(timeout: 3))
        XCTAssertFalse(app.navigationBars["Price Pressure Finally Begins Easing"].exists)
        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPhaseThreeGroupsArchivedRoutineActionsAndKeepsAuthoredChoice() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestLifeFeed", "-uiTestReduceMotion"]
        app.launch()
        let group = app.descendants(matching: .any)["Life feed beat 45"]
        XCTAssertTrue(group.waitForExistence(timeout: 4))
        XCTAssertTrue(group.label.contains("44"))
        let authored = app.descendants(matching: .any)["Life feed beat 1"]
        XCTAssertTrue(authored.waitForExistence(timeout: 3))
        XCTAssertTrue(authored.label.contains("Negotiate the rota"))
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPhaseFiveAgeUpDoubleTapSkipsWithoutAdvancingTwice() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAgeTurn"]
        app.launch()
        let age = app.buttons["Age"]
        XCTAssertTrue(age.waitForExistence(timeout: 4))
        XCTAssertEqual(age.value as? String, "30")
        app.buttons["Domain Cash"].tap()
        app.buttons["Age Up"].doubleTap()
        XCTAssertTrue(age.waitForExistence(timeout: 4))
        XCTAssertEqual(age.value as? String, "31")
        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        XCTAssertTrue((app.buttons["Age Up"].value as? String ?? "").contains("32"))
    }

    func testPhaseFiveReducedMotionShowsFinalYearAndExactCash() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAgeTurn", "-uiTestReduceMotion"]
        app.launch()
        let age = app.buttons["Age"]
        XCTAssertTrue(age.waitForExistence(timeout: 4))
        app.buttons["Age Up"].tap()
        XCTAssertEqual(age.value as? String, "31")
        let transition = app.descendants(matching: .any)["Year transition"]
        XCTAssertTrue(transition.waitForExistence(timeout: 3))
        let finalLabel = transition.label
        XCTAssertTrue(finalLabel.contains("31"))
        XCTAssertFalse(app.buttons["Skip year animation"].exists)
        assertYearInFeed(app)
        app.buttons["Domain Cash"].tap()
        let balance = app.staticTexts["Money cash balance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 3))
        XCTAssertTrue(finalLabel.contains(balance.label))
    }

    func testQuietYearUsesInlineHighlightsAndReturnsToDashboard() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestQuietRecap"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Another Year"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Quiet year"].exists)
        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testYearlyDecisionCannotDismissAndReturnsToFeed() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestYearlyDecisionFlow"]
        app.launch()

        let popup = app.descendants(matching: .any)["Life Moment Popup"]
        XCTAssertTrue(popup.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["THIS YEAR"].exists)
        app.swipeDown()
        XCTAssertTrue(popup.exists)

        app.buttons["Event Choice accept"].tap()
        assertYearInFeed(app)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@", "Chose: Keep carrying it")).firstMatch.exists)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
    }

    func testTwoYearlyChoicesResolveInOneCenteredSequence() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestTwoYearlyChoices"]
        app.launch()

        let popup = app.descendants(matching: .any)["Life Moment Popup"]
        XCTAssertTrue(popup.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Work Asked For Another Sacrifice"].exists)
        app.buttons["Event Choice accept"].tap()
        XCTAssertTrue(app.staticTexts["A Friend Offered Another Way"].waitForExistence(timeout: 3))
        XCTAssertTrue(popup.exists)
        app.buttons["Event Choice accept"].tap()
        assertYearInFeed(app)
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@", "A Friend Offered Another Way")).firstMatch.exists)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
    }

    func testSelectedPartnerSuggestionUsesCenteredOutcomeAndAccessibleControls() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestReset", "-uiTestPartnerConfrontation",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()

        app.buttons["Domain Love"].tap()
        let focus = app.buttons["Person Focus"]
        XCTAssertTrue(focus.waitForExistence(timeout: 3))
        focus.tap()
        app.buttons["Morgan"].tap()
        let suggestion = app.buttons["Suggested Action context:makeAmends"]
        XCTAssertTrue(suggestion.waitForExistence(timeout: 3))
        XCTAssertTrue(suggestion.isHittable)
        suggestion.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Feedback Banner"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        if app.buttons["Done"].waitForExistence(timeout: 1) { app.buttons["Done"].tap() }
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
    }

    func testWorldHeadlineRemainsReachableAtAccessibilitySize() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestReset",
            "-uiTestWorldNews",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()

        let headline = app.staticTexts["Price Pressure Finally Begins Easing"]
        for _ in 0..<5 where !headline.exists { app.swipeUp() }
        XCTAssertTrue(headline.waitForExistence(timeout: 3))
        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testPublicHealthHeadlineAndAdjustedCarePreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPublicHealth"]
        app.launch()

        let headline = app.staticTexts["A Public-Health Outbreak Escalates"]
        for _ in 0..<3 where !headline.exists { app.swipeUp() }
        XCTAssertTrue(headline.waitForExistence(timeout: 3))
        assertYearInFeed(app)

        app.buttons["Health actions"].tap()
        let care = app.buttons["Seek care"]
        XCTAssertTrue(care.waitForExistence(timeout: 3))
        care.press(forDuration: 1.0)
        XCTAssertTrue(app.navigationBars["Seek care"].waitForExistence(timeout: 3))
        let projected = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Projected care cost")).firstMatch
        let world = app.staticTexts["Current world"]
        for _ in 0..<4 where !projected.exists || !world.exists { app.swipeUp() }
        XCTAssertTrue(projected.exists)
        XCTAssertTrue(world.exists)
    }

    func testPublicHealthCarePreviewAtAccessibilitySize() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestReset", "-uiTestPublicHealth",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()

        assertYearInFeed(app)
        app.buttons["Health actions"].tap()
        let care = app.buttons["Seek care"]
        for _ in 0..<8 where !care.exists || !care.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(care.waitForExistence(timeout: 3))
        care.press(forDuration: 1.0)
        let projected = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Projected care cost")).firstMatch
        let previewList = app.collectionViews.element(boundBy: max(0, app.collectionViews.count - 1))
        for _ in 0..<12 where !projected.exists { previewList.swipeUp() }
        XCTAssertTrue(projected.waitForExistence(timeout: 3))
        XCTAssertTrue(app.navigationBars["Seek care"].buttons["Done"].isHittable)
    }

    func testAssetShopSupportsDuplicatesHousesSalesAndGunLock() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets"]
        app.launch()

        app.buttons["Domain Cash"].tap()
        let assets = app.buttons["Assets Glance Card"]
        XCTAssertTrue(assets.waitForExistence(timeout: 3))
        assets.tap()
        XCTAssertTrue(app.navigationBars["Assets"].waitForExistence(timeout: 3))
        openAssetPill(app, "Vehicles")

        let buyCompact = app.buttons["Buy Older hatchback"]
        for _ in 0..<3 where !buyCompact.isHittable { app.swipeUp() }
        XCTAssertTrue(buyCompact.waitForExistence(timeout: 3))
        buyCompact.tap()
        XCTAssertTrue(app.buttons["Confirm purchase"].waitForExistence(timeout: 2))
        app.buttons["Confirm purchase"].tap()
        buyCompact.tap()
        app.buttons["Confirm purchase"].tap()
        let ownedTwo = app.staticTexts["Owned · 2"]
        for _ in 0..<4 where !ownedTwo.exists { app.swipeUp() }
        XCTAssertTrue(ownedTwo.waitForExistence(timeout: 3))

        openAssetPill(app, "Property")
        let starter = app.buttons["Buy Cedar Court Condo"]
        XCTAssertTrue(starter.waitForExistence(timeout: 3))
        starter.tap()
        app.buttons["Confirm purchase"].tap()
        let primary = app.staticTexts["Primary"]
        for _ in 0..<5 where !primary.exists { app.swipeUp() }
        XCTAssertTrue(primary.waitForExistence(timeout: 3))

        openAssetPill(app, "Other")
        let ageLock = app.staticTexts["Available at age 21"]
        for _ in 0..<3 where !ageLock.exists { app.swipeUp() }
        XCTAssertTrue(ageLock.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Buy Sporting handgun"].isEnabled)

        openAssetPill(app, "Vehicles")
        let sale = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Sell Older hatchback")).firstMatch
        for _ in 0..<6 where !sale.isHittable { app.swipeUp() }
        XCTAssertTrue(sale.waitForExistence(timeout: 3))
        sale.tap()
        app.buttons["Confirm sale"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Asset Transaction Feedback"].waitForExistence(timeout: 3))
    }

    func testAssetShopRemainsUsableAtAccessibilitySize() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestReset", "-uiTestAssets",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ]
        app.launch()

        app.buttons["Domain Cash"].tap()
        let assets = app.buttons["Assets Glance Card"]
        for _ in 0..<3 where !assets.isHittable { app.swipeUp() }
        XCTAssertTrue(assets.isHittable)
        assets.tap()
        openAssetPill(app, "Vehicles")
        let vehicleMenu = app.buttons["Vehicle Class Menu"]
        for _ in 0..<3 where !vehicleMenu.isHittable { app.swipeUp() }
        XCTAssertTrue(vehicleMenu.isHittable)
        vehicleMenu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let boatsChoice = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Boats & Yachts"))
            .firstMatch
        if !boatsChoice.waitForExistence(timeout: 2) {
            vehicleMenu.tap()
        }
        XCTAssertTrue(boatsChoice.waitForExistence(timeout: 3))
        boatsChoice.tap()
        let buyCabinCruiser = app.buttons["Buy Cabin cruiser"]
        for _ in 0..<4 where !buyCabinCruiser.isHittable { swipePresentedContentUp(app) }
        for _ in 0..<4 where !buyCabinCruiser.isHittable { swipePresentedContentDown(app) }
        XCTAssertTrue(buyCabinCruiser.isHittable)
        buyCabinCruiser.tap()
        app.buttons["Confirm purchase"].tap()
        XCTAssertTrue(app.buttons["Confirm purchase"].waitForNonExistence(timeout: 3))
        let renameBoat = app.buttons["Rename Vehicle 1"]
        for _ in 0..<14 where !renameBoat.isHittable { swipePresentedContentUp(app) }
        XCTAssertTrue(renameBoat.isHittable)
        renameBoat.tap()
        let boatName = app.textFields["Vehicle Name Field"]
        XCTAssertTrue(boatName.waitForExistence(timeout: 3))
        boatName.tap()
        boatName.typeText("Sea Star")
        app.buttons["Save Vehicle Name"].tap()
        XCTAssertTrue(app.staticTexts["Sea Star"].waitForExistence(timeout: 3))
        openAssetPill(app, "Jewelry")
        let buy = app.buttons["Buy Gold watch"]
        for _ in 0..<4 where !buy.isHittable { swipePresentedContentUp(app) }
        for _ in 0..<4 where !buy.isHittable { swipePresentedContentDown(app) }
        XCTAssertTrue(buy.isHittable)
        buy.tap()
        XCTAssertTrue(app.buttons["Confirm purchase"].waitForExistence(timeout: 2))
        app.buttons["Confirm purchase"].tap()
        XCTAssertTrue(app.navigationBars["Assets"].exists)

        openAssetPill(app, "Property")
        let buyHouse = app.buttons["Buy Maple Street House"]
        for _ in 0..<5 where !buyHouse.isHittable { swipePresentedContentUp(app) }
        for _ in 0..<4 where !buyHouse.isHittable { swipePresentedContentDown(app) }
        XCTAssertTrue(buyHouse.isHittable)
        buyHouse.tap()
        app.buttons["Confirm purchase"].tap()
        let manage = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Manage Property")).firstMatch
        for _ in 0..<12 where !manage.isHittable { swipePresentedContentUp(app) }
        XCTAssertTrue(manage.isHittable)
        manage.tap()
        let amenities = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Manage Amenities")).firstMatch
        for _ in 0..<8 where !amenities.isHittable { swipePresentedContentUp(app) }
        XCTAssertTrue(amenities.isHittable)
        amenities.tap()
        let installAmenity = app.buttons["Install swimmingPool"]
        for _ in 0..<5 where !installAmenity.isHittable { swipePresentedContentUp(app) }
        for _ in 0..<4 where !installAmenity.isHittable { swipePresentedContentDown(app) }
        XCTAssertTrue(installAmenity.isHittable)
        installAmenity.tap()
        XCTAssertTrue(app.buttons["Confirm amenity"].waitForExistence(timeout: 2))
        app.buttons["Confirm amenity"].tap()
        let installed = app.staticTexts["Installed · 1"]
        for _ in 0..<6 where !installed.exists { swipePresentedContentDown(app) }
        XCTAssertTrue(installed.waitForExistence(timeout: 3))
        let amenitiesBar = app.navigationBars["Amenities"]
        XCTAssertTrue(amenitiesBar.exists)
        XCTAssertTrue(amenitiesBar.buttons.firstMatch.isHittable)
    }

    func testPropertyAmenitiesUpdateValueUpkeepAndPersistInOwnedProperty() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets"]
        app.launch()

        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        openAssetPill(app, "Property")
        let buyHouse = app.buttons["Buy Maple Street House"]
        for _ in 0..<4 where !buyHouse.isHittable { app.swipeUp() }
        XCTAssertTrue(buyHouse.isHittable)
        buyHouse.tap()
        app.buttons["Confirm purchase"].tap()

        let manage = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Manage Property")).firstMatch
        for _ in 0..<8 where !manage.isHittable { app.swipeUp() }
        XCTAssertTrue(manage.isHittable)
        manage.tap()
        XCTAssertTrue(app.navigationBars["Maple Street House"].waitForExistence(timeout: 3))
        let amenities = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Manage Amenities")).firstMatch
        for _ in 0..<8 where !amenities.isHittable { app.swipeUp() }
        XCTAssertTrue(amenities.isHittable)
        amenities.tap()
        let installGym = app.buttons["Install homeGym"]
        for _ in 0..<4 where !installGym.isHittable { app.swipeUp() }
        XCTAssertTrue(installGym.isHittable)
        installGym.tap()
        app.buttons["Confirm amenity"].tap()

        let installed = app.staticTexts["Installed · 1"]
        for _ in 0..<5 where !installed.exists { app.swipeDown() }
        XCTAssertTrue(installed.waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["Property Amenity Improvement Value"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Property Amenity Upkeep"].exists)
        XCTAssertFalse(app.buttons["Install homeGym"].isEnabled)
    }

    func testRealEstatePortfolioListsSecondaryPropertyAndShowsManagement() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets"]
        app.launch()

        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        openAssetPill(app, "Property")
        for name in ["Juniper Row Townhome", "Maple Street House"] {
            let buy = app.buttons["Buy \(name)"]
            for _ in 0..<8 where !buy.isHittable { swipePresentedContentDown(app) }
            for _ in 0..<8 where !buy.isHittable { swipePresentedContentUp(app) }
            XCTAssertTrue(buy.isHittable)
            buy.tap()
            XCTAssertTrue(app.buttons["Confirm purchase"].waitForExistence(timeout: 2))
            app.buttons["Confirm purchase"].tap()
        }

        let manage = app.buttons["Manage Property 2"]
        for _ in 0..<12 where !manage.isHittable { app.swipeUp() }
        XCTAssertTrue(manage.isHittable)
        manage.tap()
        XCTAssertTrue(app.navigationBars["Maple Street House"].waitForExistence(timeout: 3))
        let list = app.buttons["List Property for Rent"]
        for _ in 0..<5 where !list.isHittable { app.swipeUp() }
        XCTAssertTrue(list.isHittable)
        list.tap()
        app.buttons["Confirm"].tap()
        XCTAssertTrue(app.staticTexts["Rental"].waitForExistence(timeout: 3))
        let withdraw = app.buttons["Withdraw Rental Listing"]
        for _ in 0..<5 where !withdraw.isHittable { app.swipeUp() }
        XCTAssertTrue(withdraw.isHittable)
        let amenities = app.buttons["Manage Amenities 2"]
        for _ in 0..<8 where !amenities.isHittable { app.swipeUp() }
        XCTAssertTrue(amenities.isHittable)
    }

    func testVehicleStoreBrowsesAircraftAndBoatsWithOwnershipAndSale() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets", "-uiTestVehicles"]
        app.launch()

        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        openAssetPill(app, "Vehicles")
        let classMenu = app.buttons["Vehicle Class Menu"]
        XCTAssertTrue(classMenu.waitForExistence(timeout: 3))

        classMenu.tap()
        app.buttons["Helicopters"].tap()
        let buyHelicopter = app.buttons["Buy Utility helicopter"]
        XCTAssertTrue(buyHelicopter.waitForExistence(timeout: 3))
        buyHelicopter.tap()
        app.buttons["Confirm purchase"].tap()

        classMenu.tap()
        app.buttons["Planes"].tap()
        let buyPlane = app.buttons["Buy Light sport aircraft"]
        XCTAssertTrue(buyPlane.waitForExistence(timeout: 3))
        buyPlane.tap()
        app.buttons["Confirm purchase"].tap()

        classMenu.tap()
        app.buttons["Boats & Yachts"].tap()
        let buyBoat = app.buttons["Buy Fishing boat"]
        XCTAssertTrue(buyBoat.waitForExistence(timeout: 3))
        buyBoat.tap()
        app.buttons["Confirm purchase"].tap()
        XCTAssertTrue(app.buttons["Confirm purchase"].waitForNonExistence(timeout: 3))
        let owned = app.staticTexts["Owned · 1"]
        for _ in 0..<6 where !owned.exists { app.swipeUp() }
        XCTAssertTrue(owned.waitForExistence(timeout: 3))
        let rename = app.buttons["Rename Vehicle 3"]
        for _ in 0..<4 where !rename.isHittable { app.swipeUp() }
        XCTAssertTrue(rename.isHittable)
        rename.tap()
        let nameField = app.textFields["Vehicle Name Field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3))
        nameField.tap()
        nameField.typeText("Sea Star")
        app.buttons["Save Vehicle Name"].tap()
        XCTAssertTrue(app.staticTexts["Sea Star"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Originally Fishing boat"].exists)
        let sell = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Sell Sea Star")).firstMatch
        for _ in 0..<4 where !sell.isHittable { app.swipeUp() }
        XCTAssertTrue(sell.isHittable)
        sell.tap()
        app.buttons["Confirm sale"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Asset Transaction Feedback"].waitForExistence(timeout: 3))
    }

    func testCarGroupsSupportManufacturerFreePurchaseRenameAndReset() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets", "-uiTestVehicles"]
        app.launch()

        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        openAssetPill(app, "Vehicles")
        let everydayCar = app.buttons["Buy Older hatchback"]
        for _ in 0..<3 where !everydayCar.isHittable { app.swipeUp() }
        XCTAssertTrue(everydayCar.waitForExistence(timeout: 3))
        let performance = app.buttons["Car Group Performance"]
        for _ in 0..<3 where !performance.isHittable { app.swipeDown() }
        XCTAssertTrue(performance.isHittable)
        performance.tap()

        let roadster = app.buttons["Buy Used roadster"]
        for _ in 0..<3 where !roadster.isHittable { app.swipeUp() }
        XCTAssertTrue(roadster.waitForExistence(timeout: 3))
        roadster.tap()
        app.buttons["Confirm purchase"].tap()
        XCTAssertTrue(app.buttons["Confirm purchase"].waitForNonExistence(timeout: 3))
        let rename = app.buttons["Rename Vehicle 1"]
        for _ in 0..<6 where !rename.isHittable { app.swipeUp() }
        XCTAssertTrue(rename.waitForExistence(timeout: 3))
        rename.tap()

        let field = app.textFields["Vehicle Name Field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Bluebird")
        app.buttons["Save Vehicle Name"].tap()
        XCTAssertTrue(app.staticTexts["Bluebird"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Originally Used roadster"].exists)

        app.buttons["Rename Vehicle 1"].tap()
        XCTAssertTrue(app.buttons["Reset Vehicle Name"].waitForExistence(timeout: 3))
        app.buttons["Reset Vehicle Name"].tap()
        XCTAssertTrue(app.staticTexts["Used roadster"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Originally Used roadster"].exists)
    }

    func testIllegalGunMarketAddsHeatAndSupportsAbstractUpgrades() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets", "-uiTestAssetGuns"]
        app.launch()

        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        openAssetPill(app, "Other")
        app.buttons["Illegal market"].tap()
        let riskLine = app.staticTexts["Uncommon · Illegal market · heat +8"]
        for _ in 0..<3 where !riskLine.exists { app.swipeUp() }
        XCTAssertTrue(riskLine.waitForExistence(timeout: 3))

        let buyIllegal = app.buttons["Buy Unregistered handgun"]
        for _ in 0..<2 where !buyIllegal.isHittable { app.swipeUp() }
        XCTAssertTrue(buyIllegal.isHittable)
        buyIllegal.tap()
        app.buttons["Confirm purchase"].tap()

        let switchUpgrade = app.buttons.matching(NSPredicate(format: "identifier CONTAINS %@", "conversionSwitch")).firstMatch
        for _ in 0..<8 where !switchUpgrade.isHittable { app.swipeUp() }
        XCTAssertTrue(switchUpgrade.isHittable)
        switchUpgrade.tap()
        app.buttons["Confirm upgrade"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Conversion switch")).firstMatch.waitForExistence(timeout: 3))
    }

    /// Death → life review → New Life returns to creation (full ending loop).
    func testDeathReviewAndNewLife() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestForceEnding", "-playtest"]
        app.launch()

        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 3))
        app.buttons["Age Up"].tap()

        // Stage/milestone sheets may appear; clear one choice if present.
        let faceChapter = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Face this chapter")).firstMatch
        if faceChapter.waitForExistence(timeout: 2) {
            faceChapter.tap()
        }
        let continueBtn = app.buttons["Continue"]
        if continueBtn.waitForExistence(timeout: 1) {
            continueBtn.tap()
        }

        // If still alive, age up again toward hard max / mortality.
        if app.buttons["Age Up"].waitForExistence(timeout: 2), app.buttons["Age Up"].isEnabled {
            app.buttons["Age Up"].tap()
            if faceChapter.waitForExistence(timeout: 1) { faceChapter.tap() }
            if continueBtn.waitForExistence(timeout: 1) { continueBtn.tap() }
        }

        let newLife = app.buttons["New Life"]
        XCTAssertTrue(newLife.waitForExistence(timeout: 6))
        let identitySection = app.staticTexts["Personality & world"]
        let identityLine = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Started ")).firstMatch
        for _ in 0..<5 where !identitySection.exists || !identityLine.exists { app.swipeUp() }
        XCTAssertTrue(identitySection.exists)
        XCTAssertTrue(identityLine.exists)

        let explanation = app.textFields["Outcome Explanation"]
        for _ in 0..<8 where !explanation.isHittable || explanation.frame.maxY > app.frame.height * 0.85 {
            swipePresentedContentUp(app)
        }
        XCTAssertTrue(explanation.isHittable)
        explanation.tap()
        explanation.typeText("Health pressure shaped the ending.")
        let keyboardDone = app.keyboards.buttons["Done"]
        if keyboardDone.waitForExistence(timeout: 2) {
            keyboardDone.tap()
        } else if app.keyboards.buttons["Return"].exists {
            app.keyboards.buttons["Return"].tap()
        }
        let saveOutcome = app.buttons["Save Outcome Check"]
        for _ in 0..<10 where !saveOutcome.isHittable { swipePresentedContentUp(app) }
        XCTAssertTrue(saveOutcome.waitForExistence(timeout: 3))
        if saveOutcome.isHittable == false {
            saveOutcome.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else {
            saveOutcome.tap()
        }
        XCTAssertTrue(app.buttons["Save Outcome Check"].exists)
        newLife.tap()

        XCTAssertTrue(app.buttons["Start Custom Life"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["Playtest Cohort Target"].exists)
        XCTAssertTrue(app.buttons["Custom"].exists)
    }
    func testDomainPackEventUsesLifeMomentAndReturnsToPlay() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestDomainEvent"]
        app.launch()
        XCTAssertTrue(app.staticTexts["The Rota Changes Without Warning"].waitForExistence(timeout: 5))
        for id in ["accept", "compromise", "decline"] {
            XCTAssertTrue(app.buttons["Event Choice \(id)"].exists)
        }
        app.buttons["Event Choice compromise"].tap()
        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 5))
    }

    func testPromotionCareStoryShowsThreeChoicesAndReturnsToPlay() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestStoryArc"]
        app.launch()

        XCTAssertTrue(app.staticTexts["A Promotion Competes With Care"].waitForExistence(timeout: 5))
        for id in ["accept", "compromise", "decline"] {
            XCTAssertTrue(app.buttons["Event Choice \(id)"].exists)
        }
        app.buttons["Event Choice compromise"].tap()
        assertYearInFeed(app)
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 5))
    }

}
