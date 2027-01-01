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
        if let origin {
            let background = app.buttons["Custom Life Section Background"]
            for _ in 0..<5 where !background.isHittable { app.swipeUp() }
            XCTAssertTrue(background.isHittable)
            background.tap()
            let choice = app.buttons["Origin \(origin)"]
            for _ in 0..<5 where !choice.isHittable { app.swipeUp() }
            XCTAssertTrue(choice.isHittable)
            choice.tap()
            app.buttons["Apply Custom Life Edit"].tap()
        }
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
        XCTAssertTrue(pill.waitForExistence(timeout: 3))
        for _ in 0..<4 where !pill.isHittable { app.swipeDown() }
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
        let leisure = app.buttons["Activity category leisure"]
        let social = app.buttons["Activity category social"]
        XCTAssertTrue(leisure.waitForExistence(timeout: 4))
        XCTAssertTrue(social.isHittable)
        XCTAssertEqual(leisure.frame.minY, social.frame.minY, accuracy: 1)
        XCTAssertEqual(leisure.frame.height, social.frame.height, accuracy: 1)
        XCTAssertEqual(leisure.frame.width, social.frame.width, accuracy: 1)
        XCTAssertLessThan(leisure.frame.midX, social.frame.midX)
        let crime = app.buttons["Activity category crime"]
        let fitness = app.buttons["Activity category wellness"]
        XCTAssertTrue(crime.isHittable)
        XCTAssertEqual(crime.frame.minY, fitness.frame.minY, accuracy: 1)
        XCTAssertEqual(crime.frame.height, leisure.frame.height, accuracy: 1)
        XCTAssertEqual(fitness.frame.height, leisure.frame.height, accuracy: 1)
        crime.tap()
        XCTAssertEqual(app.staticTexts["Activity category title"].label, "Crime & trouble")
        XCTAssertFalse(app.staticTexts["Criminal career"].exists)
        XCTAssertFalse(app.staticTexts["Special career"].exists)
        XCTAssertFalse(app.buttons["Activity legal cases"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        let crimeAction = app.buttons["Crime activity mischief"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<6 where !crimeAction.isHittable || crimeAction.frame.maxY > app.buttons["Age Up"].frame.minY { scroll.swipeUp() }
        XCTAssertTrue(crimeAction.isHittable)
        XCTAssertTrue((crimeAction.value as? String)?.contains("risk") == true)
        XCTAssertFalse((crimeAction.value as? String)?.contains("%") == true)
        crimeAction.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        if app.descendants(matching: .any)["Life Moment Popup"].exists { resolvePendingEventIfPresent(app) }
        XCTAssertTrue(app.buttons["All activities"].waitForExistence(timeout: 4))
        XCTAssertTrue((crimeAction.value as? String)?.contains("Already attempted") == true || !crimeAction.isEnabled)
        for _ in 0..<6 where !app.buttons["All activities"].isHittable { scroll.swipeDown() }
        app.buttons["All activities"].tap()
        XCTAssertTrue(leisure.waitForExistence(timeout: 4))
        let wellness = app.buttons["Activity category wellness"]
        for _ in 0..<6 where !wellness.isHittable { app.swipeUp() }
        wellness.tap()
        XCTAssertTrue(app.buttons["Exercise"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testCrimeLegalCasesStaySeparateFromCareer() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestActivityLegalCase", "-uiTestReduceMotion"]
        app.launch()
        app.buttons["Domain Play"].tap()
        app.buttons["Activity category crime"].tap()
        let cases = app.buttons["Activity legal cases"]
        XCTAssertTrue(cases.waitForExistence(timeout: 4))
        cases.tap()
        XCTAssertTrue(app.navigationBars["Legal cases"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Mischief · Petty"].exists)
        XCTAssertFalse(app.staticTexts["Criminal career"].exists)
        app.buttons["Back"].tap()
        XCTAssertTrue(cases.waitForExistence(timeout: 4))
    }

    func testSchoolSportEnrollmentSurfacesTeamWithoutScrolling() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestSchoolEnrollment", "-uiTestReduceMotion"]
        app.launch()
        app.buttons["Domain School"].tap()
        XCTAssertTrue(app.buttons["School overview"].waitForExistence(timeout: 4))
        let sport = app.buttons["Choose a sport"]
        XCTAssertTrue(sport.isHittable)
        sport.tap()
        XCTAssertTrue(app.staticTexts["Choose Your Sport"].waitForExistence(timeout: 4))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Basketball")).firstMatch.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        let team = app.buttons["School team"]
        XCTAssertTrue(team.waitForExistence(timeout: 4))
        XCTAssertTrue(team.isHittable)
        XCTAssertTrue(team.label.contains("Basketball"))
        XCTAssertFalse(app.buttons["Choose a sport"].exists)
        team.tap()
        XCTAssertTrue(app.buttons["High School Athlete Profile"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Extra practice"].exists)
        XCTAssertTrue(app.buttons["School home"].isHittable)
        app.buttons["School home"].tap()
        XCTAssertTrue(team.waitForExistence(timeout: 4))
    }

    func testActivityOpportunityAcceptDoesNotImmediatelyEnterCareer() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestActivityOpportunity", "-uiTestReduceMotion"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain Play"].waitForExistence(timeout: 5))
        app.buttons["Domain Play"].tap()
        XCTAssertTrue(app.staticTexts["Label development invitation"].waitForExistence(timeout: 4))
        app.buttons["Accept invitation"].tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        XCTAssertTrue(app.buttons.containing(.staticText, identifier: "Enter performance career").firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Accept invitation"].exists)
    }

    func testExpandedOutingCategoryShowsPriceAndSharedLimit() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain Play"].waitForExistence(timeout: 5))
        app.buttons["Domain Play"].tap()
        let outings = app.buttons["Activity category outings"]
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<8 where !outings.isHittable || outings.frame.midY > app.frame.height - 110 { scroll.swipeUp() }
        XCTAssertTrue(outings.isHittable)
        outings.tap()
        let movie = app.buttons["Go to the cinema"]
        XCTAssertTrue(movie.waitForExistence(timeout: 4))
        XCTAssertTrue((movie.value as? String)?.contains("$15") == true)
        XCTAssertTrue((movie.value as? String)?.contains("Fresh") == true)
        movie.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) { app.buttons["Outcome Continue"].tap() }
        let museum = app.buttons["Visit a museum"]
        XCTAssertTrue(museum.waitForExistence(timeout: 4))
        XCTAssertTrue((museum.value as? String)?.contains("Enough") == true)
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

    func testReactivePilotPreviewThenOutcomeReturnsToActivities() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion"]
        app.launch()
        XCTAssertTrue(app.buttons["Domain Play"].waitForExistence(timeout: 5))
        let age = app.buttons["Age"].value as? String
        XCTAssertEqual(age, "26")
        app.buttons["Domain Play"].tap()
        let meter = app.descendants(matching: .any)["Overview Fun"]
        let happiness = app.descendants(matching: .any)["Overview Happiness"]
        let scroll = app.scrollViews["Activities content"]
        let allActivities = app.buttons["All activities"]
        let feedback = app.descendants(matching: .any)["Feedback Banner"]

        // The directory owns the overview. Read the actual percentage rather
        // than comparing labels that may also contain a recent-change receipt.
        func statValue(_ element: XCUIElement) throws -> Int {
            XCTAssertTrue(element.waitForExistence(timeout: 4))
            let label = element.label
            let range = try XCTUnwrap(label.range(of: #"\d+%"#, options: .regularExpression),
                                      "Missing stat percentage in \(label)")
            return try XCTUnwrap(Int(label[range].dropLast()))
        }

        func returnToDirectory() {
            for _ in 0..<6 where !allActivities.isHittable { scroll.swipeDown() }
            XCTAssertTrue(allActivities.isHittable)
            allActivities.tap()
            XCTAssertTrue(meter.waitForExistence(timeout: 4))
        }

        let before = try statValue(meter)
        let happinessBefore = try statValue(happiness)
        let social = app.buttons["Activity category social"]
        XCTAssertTrue(social.waitForExistence(timeout: 4))
        for _ in 0..<6 where !social.isHittable { app.swipeUp() }
        social.tap()
        let action = app.buttons["See friends"]
        let preview = app.switches["Preview actions"]
        XCTAssertTrue(allActivities.waitForExistence(timeout: 4))
        XCTAssertFalse(meter.exists)
        for _ in 0..<6 where !preview.isHittable { scroll.swipeUp() }
        preview.tap()
        for _ in 0..<6 where !action.isHittable || action.frame.midY > app.frame.height - 100 { scroll.swipeUp() }
        action.tap()
        XCTAssertTrue(app.navigationBars["See friends"].waitForExistence(timeout: 4))
        app.navigationBars["See friends"].buttons["Done"].tap()
        XCTAssertTrue(allActivities.waitForExistence(timeout: 4))
        XCTAssertFalse(feedback.exists)
        returnToDirectory()
        XCTAssertEqual(try statValue(meter), before)
        XCTAssertEqual(try statValue(happiness), happinessBefore)

        // Re-entering a category resets preview mode to instant actions.
        XCTAssertTrue(social.waitForExistence(timeout: 4))
        for _ in 0..<6 where !social.isHittable { scroll.swipeUp() }
        social.tap()
        XCTAssertTrue(preview.waitForExistence(timeout: 4))
        XCTAssertEqual(preview.value as? String, "0")
        for _ in 0..<6 where !action.isHittable || action.frame.midY > app.frame.height - 100 { scroll.swipeUp() }
        action.doubleTap()
        XCTAssertTrue(feedback.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Committed feedback narrative"].exists)
        XCTAssertTrue(app.staticTexts["Domain title"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        XCTAssertFalse(app.descendants(matching: .any)["Life Moment Popup"].exists)
        returnToDirectory()
        let afterFriends = try statValue(meter)
        XCTAssertGreaterThan(afterFriends, before)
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
        returnToDirectory()
        XCTAssertGreaterThan(try statValue(meter), afterFriends)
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
        let positions = ["Domain Cash", "Domain School", "Domain Life", "Domain Love", "Domain Play"].map { app.buttons[$0].frame.midX }
        XCTAssertEqual(positions, positions.sorted())
        XCTAssertEqual(positions[2], (positions[0] + positions[4]) / 2, accuracy: 26)
        XCTAssertFalse((ageUp.value as? String ?? "").contains("forecast"))
        let profile = app.buttons["Character profile"]
        XCTAssertTrue(profile.label.contains("age 30"))
        XCTAssertTrue(profile.label.contains("View identity profile"))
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

    func testP4DarkModeNavigationAndSheetReturn() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestDarkAppearance", "-uiTestReduceMotion"]
        app.launch()
        let ageUp = app.buttons["Age Up"]
        XCTAssertTrue(ageUp.waitForExistence(timeout: 4))
        let age = app.buttons["Age"].value as? String
        let pages = [("Domain Cash", "Money"), ("Domain School", "Career"),
                     ("Domain Love", "People"), ("Domain Play", "Activities")]
        for (tab, title) in pages {
            app.buttons[tab].tap()
            XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 3))
            XCTAssertEqual(app.staticTexts["Domain title"].label, title)
            XCTAssertTrue(ageUp.isHittable)
            XCTAssertEqual(app.buttons["Age"].value as? String, age)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "Dark mode – \(title)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        app.buttons["Domain Cash"].tap()
        app.buttons["Household Glance Card"].tap()
        XCTAssertTrue(app.navigationBars["Household Ledger"].waitForExistence(timeout: 3))
        XCTAssertFalse(ageUp.isHittable)
        app.buttons["Done"].tap()
        XCTAssertEqual(app.staticTexts["Domain title"].label, "Money")
        XCTAssertTrue(ageUp.isHittable)
        app.buttons["Domain Life"].tap()
        XCTAssertTrue(app.buttons["Status"].isHittable)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Dark mode – Life"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testP4IncarcerationKeepsSentenceAndDockReachable() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestP4Prison", "-uiTestDarkAppearance", "-uiTestReduceMotion"]
        app.launch()
        let prison = app.buttons["Prison Glance Card"]
        let ageUp = app.buttons["Age Up"]
        XCTAssertTrue(prison.waitForExistence(timeout: 4))
        XCTAssertTrue(prison.isHittable)
        XCTAssertTrue(ageUp.isHittable)
        XCTAssertTrue(ageUp.isEnabled)
        let age = app.buttons["Age"].value as? String
        prison.tap()
        XCTAssertTrue(app.staticTexts["Sentence"].waitForExistence(timeout: 4))
        XCTAssertFalse(ageUp.isHittable)
        app.buttons["Done"].tap()
        XCTAssertTrue(prison.isHittable)
        XCTAssertTrue(ageUp.isHittable)
        XCTAssertEqual(app.buttons["Age"].value as? String, age)
    }

    func testP4RecoveryPrioritizesStabilizationOverAging() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestP4Recovery", "-uiTestDarkAppearance", "-uiTestReduceMotion"]
        app.launch()
        let stabilize = app.buttons["Recovery Stabilize"]
        XCTAssertTrue(stabilize.waitForExistence(timeout: 4))
        XCTAssertTrue(stabilize.isHittable)
        let ageUp = app.buttons["Age Up"]
        XCTAssertTrue(ageUp.exists)
        XCTAssertFalse(ageUp.isEnabled)
        XCTAssertTrue((app.buttons["Health actions"].value as? String ?? "").contains("Recovery required"))
        let age = app.buttons["Age"].value as? String
        stabilize.tap()
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) {
            app.buttons["Outcome Continue"].tap()
        }
        XCTAssertEqual(app.buttons["Age"].value as? String, age)
        XCTAssertTrue(app.buttons["Age Up"].exists)
        if !app.buttons["Age Up"].isEnabled {
            XCTAssertTrue(stabilize.exists)
        }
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

    func testDossierCurrentConditionsAndNavigationAttention() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestLateLifeDensity", "-uiTestReduceMotion"]
        app.launch()
        let money = app.buttons["Domain Cash"]
        XCTAssertTrue(money.waitForExistence(timeout: 5))
        XCTAssertEqual(money.value as? String, "Needs attention")
        money.tap()
        let overview = app.descendants(matching: .any)["Domain overview"]
        XCTAssertTrue(overview.waitForExistence(timeout: 4))
        let condition = overview.buttons["Pressure debt-stress"]
        XCTAssertTrue(condition.exists)
        XCTAssertTrue(condition.isHittable)
        XCTAssertTrue(condition.label.contains("Financial pressure"))
        condition.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Pressure Detail"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.navigationBars["Financial pressure"].exists)
        XCTAssertFalse(app.buttons["Pressure Action Pursue promotion"].exists)
    }

    func testDossierCompactConditionsAndScrollEndpoints() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestHighSchoolIdentity", "-uiTestReduceMotion", "-uiTestScrollDiagnostics"]
        app.launch()
        app.buttons["Domain School"].tap()
        let overview = app.descendants(matching: .any)["Domain overview"]
        XCTAssertTrue(overview.waitForExistence(timeout: 4))
        let focus = overview.buttons["Pressure focus"]
        let energy = overview.buttons["Pressure energy"]
        let expand = overview.buttons["Condition expansion"]
        XCTAssertTrue(focus.isHittable)
        XCTAssertTrue(focus.label.contains("Academic pressure"))
        XCTAssertFalse(energy.exists)
        XCTAssertTrue(expand.isHittable)
        expand.tap()
        XCTAssertTrue(energy.waitForExistence(timeout: 4))
        XCTAssertTrue(energy.label.contains("Recovery needs"))
        XCTAssertEqual(expand.value as? String, "Expanded")
        expand.tap()
        XCTAssertTrue(energy.waitForNonExistence(timeout: 4))
        XCTAssertEqual(expand.value as? String, "Collapsed")

        let scroll = app.scrollViews["School content"]
        let progress = app.descendants(matching: .any)["Scroll progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 4))
        XCTAssertEqual(progress.value as? String, "0")
        for _ in 0..<6 where progress.value as? String != "100" { scroll.swipeUp() }
        XCTAssertEqual(progress.value as? String, "100")
        let lastAction = app.buttons["Help at home"]
        XCTAssertTrue(lastAction.isHittable)
        XCTAssertLessThan(lastAction.frame.maxY, app.buttons["Net worth"].frame.minY)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
        for _ in 0..<6 where progress.value as? String != "0" { scroll.swipeDown() }
        XCTAssertEqual(progress.value as? String, "0")
    }

    func testActivityDirectoryUsesSingleColumnAtAccessibilitySize() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestPostSchool", "-uiTestReduceMotion",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let activities = app.buttons["Domain Play"]
        let navigation = app.scrollViews["Primary navigation scroll"]
        XCTAssertTrue(activities.waitForExistence(timeout: 4))
        for _ in 0..<6 where !activities.isHittable { navigation.swipeLeft() }
        activities.tap()
        let leisure = app.buttons["Activity category leisure"]
        let social = app.buttons["Activity category social"]
        XCTAssertTrue(leisure.waitForExistence(timeout: 4))
        XCTAssertTrue(social.exists)
        XCTAssertEqual(leisure.frame.midX, social.frame.midX, accuracy: 1)
        XCTAssertEqual(leisure.frame.width, social.frame.width, accuracy: 1)
        XCTAssertGreaterThanOrEqual(social.frame.minY, leisure.frame.maxY)
        XCTAssertGreaterThan(leisure.frame.width, app.frame.width * 0.7)
        let scroll = app.scrollViews["Activities content"]
        // At extreme Dynamic Type a full inertial swipe can skip an entire
        // card. Make short, reversible drags toward the target instead.
        for _ in 0..<6 where !social.isHittable {
            let below = social.frame.midY > scroll.frame.midY
            let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: below ? 0.72 : 0.28))
            let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: below ? 0.28 : 0.72))
            start.press(forDuration: 0.1, thenDragTo: end)
        }
        // XCTest scrolls the element into view for the tap when needed. The
        // resulting category page verifies that the card is genuinely reachable.
        social.tap()
        XCTAssertTrue(app.staticTexts["Activity category title"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.staticTexts["Activity category title"].label, "Social life")
        XCTAssertTrue(app.buttons["Age Up"].isHittable)
    }

    func testDossierDomainOverviewPrecedesActions() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestLateLifeDensity"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        XCTAssertTrue(app.staticTexts["Domain title"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["Domain overview"].exists)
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
        let jump = app.buttons["Jump to domain actions"]
        XCTAssertTrue(jump.isHittable)
        jump.tap()
        let network = app.buttons["Network"]
        for _ in 0..<4 where !network.isHittable { app.swipeUp() }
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
        XCTAssertFalse(app.descendants(matching: .any)["Feedback Banner"].exists)
        app.buttons["Domain Play"].tap()
        XCTAssertEqual(app.staticTexts["Domain title"].label, "Activities")
    }

    func testScenarioSelectionCommitsAndSurvivesRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-editorialSlice"]
        app.launch()
        app.buttons["Creation Mode Scenario"].tap()
        let begin = app.buttons["Start Scenario Life"]
        XCTAssertTrue(begin.waitForExistence(timeout: 4))
        XCTAssertFalse(begin.isEnabled)
        let family = app.buttons["Scenario familyFirst"]
        for _ in 0..<8 where !family.isHittable || family.frame.midY > app.frame.height - 100 { app.swipeUp() }
        XCTAssertTrue(family.isHittable)
        family.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Selected Scenario"].firstMatch.waitForExistence(timeout: 4))
        XCTAssertTrue(begin.isEnabled)
        XCTAssertTrue(app.buttons["Reroll Life"].isHittable, "The selected scenario should show reroll without scrolling")
        app.buttons["Change Scenario"].tap()
        XCTAssertFalse(begin.isEnabled)
        let newcomer = app.buttons["Scenario newKid"]
        for _ in 0..<8 where !newcomer.isHittable || newcomer.frame.midY > app.frame.height - 100 { app.swipeUp() }
        XCTAssertTrue(newcomer.isHittable)
        newcomer.tap()
        XCTAssertTrue(begin.isEnabled)
        begin.tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Nobody knows you at this school"].waitForExistence(timeout: 4))
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Nobody knows you at this school"].waitForExistence(timeout: 4))
        app.buttons["Character profile"].tap()
        let origin = app.descendants(matching: .any)["Identity Starting Scenario"].firstMatch
        // This is a read-only accessibility row; wait for the sheet instead
        // of attempting to make the row tappable or scrolling it out of view.
        XCTAssertTrue(origin.waitForExistence(timeout: 4))
        XCTAssertEqual(origin.value as? String, "New Kid")
    }

    func testCharacterDesignStylesCommitAndSurviveRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-editorialSlice"]
        app.launch()
        let editor = app.buttons["Character Design"]
        app.swipeUp()
        for _ in 0..<10 where !editor.isHittable || editor.frame.midY > app.frame.height - 100 { app.swipeUp() }
        XCTAssertTrue(editor.isHittable)
        editor.tap()
        XCTAssertTrue(app.navigationBars["Character Design"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["Inherited Features"].firstMatch.exists)
        let hair = app.descendants(matching: .any)["Appearance Hair Style"].firstMatch
        for _ in 0..<6 where !hair.isHittable { app.swipeUp() }
        XCTAssertTrue(hair.isHittable)
        hair.tap()
        app.buttons["Coils"].tap()
        app.buttons["Apply Appearance"].tap()
        XCTAssertTrue(app.buttons["Start This Life"].waitForExistence(timeout: 4))
        app.buttons["Start This Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.buttons["Character profile"].tap()
        let style = app.descendants(matching: .any)["Identity Hair Style"].firstMatch
        for _ in 0..<8 where !style.isHittable { app.swipeUp() }
        XCTAssertTrue(style.exists)
        XCTAssertEqual(style.value as? String, "Coils")
    }

    func testRandomPreviewRerollStartAndIdentityJourney() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()

        let start = app.descendants(matching: .any)["Start This Life"]
        XCTAssertTrue(start.waitForExistence(timeout: 4))
        XCTAssertTrue(start.isHittable)
        let seed = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Seed ")).firstMatch
        XCTAssertFalse(seed.exists, "Technical details should be collapsed on arrival")
        XCTAssertTrue(app.staticTexts["Life Preview Name"].exists)
        let reroll = app.buttons["Reroll Life"]
        XCTAssertTrue(reroll.isHittable, "Reroll should be reachable directly below the profile")
        let details = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", "Life Preview Details", "Life details")).firstMatch
        // SwiftUI can report an element as hittable even when its center is
        // underneath the fixed Begin Life dock; scroll it into the content.
        for _ in 0..<4 where !details.isHittable || details.frame.maxY > start.frame.minY { app.swipeUp() }
        XCTAssertTrue(details.isHittable)
        XCTAssertLessThanOrEqual(details.frame.maxY, start.frame.minY)
        details.tap()
        for _ in 0..<5 where !seed.exists { app.swipeUp() }
        XCTAssertTrue(seed.exists)
        let firstSeed = seed.label
        for _ in 0..<6 where !reroll.isHittable || reroll.frame.minY < 60 { app.swipeDown() }
        XCTAssertTrue(reroll.isHittable)
        reroll.tap()
        let seedChanged = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label != %@", firstSeed),
            object: seed
        )
        XCTAssertEqual(XCTWaiter.wait(for: [seedChanged], timeout: 3), .completed)
        if app.buttons["Age Up"].exists == false {
            start.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.buttons["Menu"].tap()
        app.buttons["Identity"].tap()
        XCTAssertTrue(app.navigationBars["Identity"].waitForExistence(timeout: 3))
        // Origins and appearance now precede personality in the lazy list.
        let personality = app.staticTexts["Your personality"]
        let signature = app.staticTexts["Identity Signature"]
        let drive = app.descendants(matching: .any).matching(
            NSPredicate(format: "label BEGINSWITH %@", "Drive ")
        ).firstMatch
        for _ in 0..<5 where !personality.exists { app.swipeUp() }
        XCTAssertTrue(personality.exists)
        for _ in 0..<4 where !signature.exists || !drive.exists { app.swipeUp() }
        XCTAssertTrue(signature.exists)
        XCTAssertTrue(drive.exists)
        let people = app.staticTexts["People"]
        for _ in 0..<3 where !people.exists { app.swipeUp() }
        XCTAssertTrue(people.exists)
    }

    func testDossierCustomLifeRequiresNameAndShowsMatchingPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Creation Mode Custom"].tap()
        let start = app.buttons["Start Custom Life"]
        XCTAssertTrue(start.waitForExistence(timeout: 4))
        XCTAssertFalse(start.isEnabled)
        let name = app.textFields["Your name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.typeText("Jordan")
        XCTAssertTrue(start.isEnabled)
        let preview = app.staticTexts["Life Preview Name"]
        for _ in 0..<6 where !preview.isHittable { app.swipeUp() }
        XCTAssertTrue(preview.exists)
        XCTAssertTrue(preview.label.hasPrefix("Jordan "))
        XCTAssertTrue(start.isHittable)
        start.tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
    }

    func testCustomLifeSectionEditsPreviewApplyCancelAndRetainDraft() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Creation Mode Custom"].tap()
        let name = app.textFields["Your name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        name.tap()
        name.typeText("Jordan\n")

        let background = app.buttons["Custom Life Section Background"]
        for _ in 0..<5 where !background.isHittable { app.swipeUp() }
        XCTAssertTrue(background.isHittable)
        let original = background.value as? String
        background.tap()
        let context = app.buttons["Context Precarious"]
        XCTAssertTrue(context.waitForExistence(timeout: 4))
        context.tap()
        XCTAssertTrue(context.isSelected)
        // The stat cards sit on the creation page; edits reach them only on Apply.
        let cash = app.descendants(matching: .any)["Custom Life Preview Cash"].firstMatch
        XCTAssertTrue(cash.exists)
        app.buttons["Cancel Custom Life Edit"].tap()
        XCTAssertTrue(background.waitForExistence(timeout: 4))
        XCTAssertEqual(background.value as? String, original)

        background.tap()
        app.buttons["Context Precarious"].tap()
        app.buttons["Apply Custom Life Edit"].tap()
        XCTAssertTrue(background.waitForExistence(timeout: 4))
        XCTAssertEqual(background.value as? String, "Precarious · Balanced")
        XCTAssertEqual(cash.value as? String, "$100")

        let talent = app.buttons["Custom Life Section Natural talent"]
        for _ in 0..<4 where !talent.isHittable { app.swipeUp() }
        app.swipeUp() // Clear the pinned Begin life bar.
        talent.tap()
        XCTAssertTrue(app.buttons["Talent Athletic"].waitForExistence(timeout: 4))
        app.buttons["Talent Athletic"].tap()
        app.buttons["Apply Custom Life Edit"].tap()
        XCTAssertEqual(talent.value as? String, "Athletic")

        let review = app.buttons["Review Custom Life"]
        for _ in 0..<4 where !review.isHittable { app.swipeUp() }
        review.tap()
        XCTAssertTrue(app.navigationBars["Life details"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts.matching(identifier: "Life Preview Name").firstMatch.label.hasPrefix("Jordan "))
        app.buttons["Close Life Review"].tap()
        let random = app.buttons["Creation Mode Random"]
        for _ in 0..<6 where !random.isHittable { app.swipeDown() }
        random.tap()
        app.buttons["Creation Mode Custom"].tap()
        XCTAssertEqual(name.value as? String, "Jordan")
        XCTAssertEqual(background.value as? String, "Precarious · Balanced")
        XCTAssertEqual(talent.value as? String, "Athletic")
        XCTAssertTrue(app.buttons["Start Custom Life"].isEnabled)
    }

    func testCustomIdentityAndHouseholdReachTheCommittedPeoplePage() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Creation Mode Custom"].tap()
        let name = app.textFields["Your name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        name.tap()
        name.typeText("Jordan\n")
        let identity = app.buttons["Custom Life Section Surname & gender"]
        for _ in 0..<5 where !identity.isHittable { app.swipeUp() }
        identity.tap()
        let surname = app.textFields["Custom Life Surname"]
        XCTAssertTrue(surname.waitForExistence(timeout: 4))
        surname.tap()
        surname.typeText("Reed")
        let gender = app.buttons["Gender Nonbinary"]
        for _ in 0..<5 where !gender.isHittable { app.swipeUp() }
        gender.tap()
        app.buttons["Apply Custom Life Edit"].tap()
        XCTAssertEqual(identity.value as? String, "Reed · Nonbinary")
        let household = app.buttons["Custom Life Section Household"]
        for _ in 0..<5 where !household.isHittable { app.swipeUp() }
        household.tap()
        let guardian = app.buttons["Household relativeGuardian"]
        for _ in 0..<4 where !guardian.isHittable { app.swipeUp() }
        guardian.tap()
        app.buttons["Apply Custom Life Edit"].tap()
        XCTAssertEqual(household.value as? String, "Relative guardian")
        app.buttons["Start Custom Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Character profile"].label.contains("Jordan Reed"))
        app.buttons["Domain Love"].tap()
        let guardianTile = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "guardian")).firstMatch
        for _ in 0..<5 where !guardianTile.isHittable { app.swipeUp() }
        XCTAssertTrue(guardianTile.exists)
    }

    func testBlendedHouseholdReachesPeoplePage() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Creation Mode Custom"].tap()
        let name = app.textFields["Your name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        name.tap()
        name.typeText("Jordan\n")
        app.swipeUp()
        let household = app.buttons["Custom Life Section Household"]
        for _ in 0..<5 where !household.isHittable { app.swipeUp() }
        XCTAssertTrue(household.isHittable)
        household.tap()
        XCTAssertTrue(app.navigationBars["Household"].waitForExistence(timeout: 4))
        let blended = app.buttons["Household blendedFamily"]
        for _ in 0..<4 where !blended.isHittable { app.swipeUp() }
        XCTAssertTrue(blended.isHittable)
        blended.tap()
        app.buttons["Apply Custom Life Edit"].tap()
        XCTAssertTrue(household.waitForExistence(timeout: 4))
        XCTAssertEqual(household.value as? String, "Blended family")
        app.buttons["Start Custom Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.buttons["Domain Love"].tap()
        let stepparent = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "stepparent")).firstMatch
        for _ in 0..<5 where !stepparent.isHittable { app.swipeUp() }
        XCTAssertTrue(stepparent.exists)
    }

    func testBirthplaceSelectionSurvivesCommitAndRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Creation Mode Custom"].tap()
        let name = app.textFields["Your name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        name.tap()
        name.typeText("Jordan\n")
        let birthplace = app.buttons["Custom Life Section Birthplace"]
        // Move the row clear of the persistent start dock before tapping.
        app.swipeUp()
        for _ in 0..<5 where !birthplace.isHittable { app.swipeUp() }
        XCTAssertTrue(birthplace.isHittable)
        let original = birthplace.value as? String
        birthplace.tap()
        XCTAssertTrue(app.navigationBars["Birthplace"].waitForExistence(timeout: 4))
        let search = app.textFields["City Search"]
        XCTAssertTrue(search.waitForExistence(timeout: 4))
        search.tap()
        search.typeText("California\n")
        let metro = app.buttons["Birthplace us.ca.los-angeles"]
        XCTAssertTrue(metro.waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["Birthplace us.tx.dallas"].exists)
        for _ in 0..<5 where !metro.isHittable { app.swipeUp() }
        XCTAssertTrue(metro.isHittable)
        metro.tap()
        let preview = app.staticTexts["Regional Cost Preview"]
        XCTAssertTrue(preview.waitForExistence(timeout: 3))
        XCTAssertTrue(preview.label.contains(1_980.formatted(.currency(code: "USD").precision(.fractionLength(0)))))
        XCTAssertTrue(preview.label.contains("6%"))
        XCTAssertTrue(app.staticTexts["Birthplace Career Demand"].label.contains("Actor (Freelance)"))
        app.buttons["Cancel Custom Life Edit"].tap()
        XCTAssertTrue(birthplace.waitForExistence(timeout: 4))
        XCTAssertEqual(birthplace.value as? String, original)
        birthplace.tap()
        XCTAssertTrue(app.navigationBars["Birthplace"].waitForExistence(timeout: 4))
        search.tap()
        search.typeText("los angeles\n")
        for _ in 0..<5 where !metro.isHittable { app.swipeUp() }
        XCTAssertTrue(metro.isHittable)
        metro.tap()
        app.buttons["Apply Custom Life Edit"].tap()
        XCTAssertEqual(birthplace.value as? String, "Los Angeles, CA")
        app.buttons["Start Custom Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        app.buttons["Character profile"].tap()
        let location = app.descendants(matching: .any)["Identity Birthplace"].firstMatch
        XCTAssertTrue(location.waitForExistence(timeout: 4))
        XCTAssertEqual(location.value as? String, "Los Angeles, CA")
        let home = app.descendants(matching: .any)["Identity Residence"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 4))
        XCTAssertEqual(home.value as? String, "Los Angeles, CA")
    }

    func testCommittedRandomLifeSurvivesRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.buttons["Start This Life"].tap()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        let committedName = app.buttons["Character profile"].label
        let opening = app.descendants(matching: .any)["Life feed opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: 4))

        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Age Up"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.buttons["Character profile"].label, committedName)
        XCTAssertTrue(opening.waitForExistence(timeout: 4))
    }

    func testDossierOpeningChapterBecomesRecordedStory() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestReduceMotion"]
        app.launch()
        startCustomLife(app)
        let opening = app.descendants(matching: .any)["Life feed opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts["Your story begins in high school"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Opening guidance"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["Life feed empty"].exists)
        XCTAssertTrue(app.buttons["Age Up"].isHittable)

        app.buttons["Journal"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Journal empty"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "journal-history-")).count, 0)
        app.buttons["Done"].tap()
        app.buttons["Age Up"].tap()
        resolvePendingEventIfPresent(app)
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 1) {
            app.buttons["Outcome Continue"].tap()
        }
        XCTAssertTrue(opening.waitForNonExistence(timeout: 5))
        assertYearInFeed(app)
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

    func testRegionalEconomyLedgerShowsLocalPayRentAndTax() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestRegionalEconomy"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        app.buttons["Household Glance Card"].tap()
        XCTAssertTrue(app.staticTexts["Monthly surplus / shortfall"].waitForExistence(timeout: 4))
        for (identifier, amount) in [("Regional Pay", 52_500), ("Regional Rent", 1_980), ("Regional Tax", 2_190)] {
            let row = app.descendants(matching: .any)[identifier].firstMatch
            for _ in 0..<3 where !row.exists { swipePresentedContentUp(app) }
            XCTAssertTrue(row.exists)
            XCTAssertEqual(row.value as? String, amount.formatted(.currency(code: "USD").precision(.fractionLength(0))), identifier)
        }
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

        app.buttons["Domain Life"].tap()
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

    func testMoveCityCancelConfirmAndReload() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestRegionalEconomy"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        let move = app.buttons["Move city Glance Card"]
        XCTAssertTrue(move.waitForExistence(timeout: 5))
        for _ in 0..<3 where !move.isHittable { app.swipeUp() }
        move.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 4))
        search.tap()
        search.typeText("Dallas\n")
        let dallas = app.descendants(matching: .any)["Move destination us.tx.dallas"].firstMatch
        XCTAssertTrue(dallas.waitForExistence(timeout: 4))
        dallas.tap()
        let review = app.buttons["Review move"]
        XCTAssertTrue(review.waitForExistence(timeout: 5))
        XCTAssertTrue(review.label.contains("2,400"))
        XCTAssertTrue(app.descendants(matching: .any)["Move first year"].firstMatch.exists)
        review.tap()
        XCTAssertTrue(app.alerts.buttons["Cancel"].waitForExistence(timeout: 4))
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(review.isEnabled)
        review.tap()
        app.alerts.buttons["Confirm move"].tap()
        XCTAssertTrue(review.waitForNonExistence(timeout: 5))
        if app.buttons["Outcome Continue"].waitForExistence(timeout: 2) { app.buttons["Outcome Continue"].tap() }
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Character profile"].waitForExistence(timeout: 5))
        app.buttons["Character profile"].tap()
        let home = app.descendants(matching: .any)["Identity Residence"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 4))
        XCTAssertEqual(home.value as? String, "Dallas, TX")
        XCTAssertEqual(app.descendants(matching: .any)["Identity Birthplace"].firstMatch.value as? String, "Los Angeles, CA")
    }

    func testLocalCareerDemandAndHiringPreview() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestEconomy", "-uiTestRegionalEconomy", "-uiTestJobSearch"]
        app.launch()
        app.buttons["Domain School"].tap()
        let jobs = app.buttons.containing(.staticText, identifier: "Find or change jobs").firstMatch
        XCTAssertTrue(jobs.waitForExistence(timeout: 4))
        jobs.tap()
        let local = app.staticTexts["Local Career Demand"]
        XCTAssertTrue(local.waitForExistence(timeout: 4))
        XCTAssertTrue(local.label.contains("Actor"))
        let actor = app.staticTexts["Career detail chooseActor"]
        XCTAssertTrue(actor.waitForExistence(timeout: 4))
        XCTAssertTrue(actor.label.contains("In demand"))
        let search = app.staticTexts["Career detail jobSearch"]
        for _ in 0..<4 where !search.exists { swipePresentedContentUp(app) }
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        XCTAssertTrue(search.label.contains("Actor"))
        XCTAssertTrue(search.label.contains("+14 points"))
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
        XCTAssertTrue(app.buttons["School overview"].waitForExistence(timeout: 3))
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
        let overview = app.buttons["School overview"]
        XCTAssertTrue(overview.waitForExistence(timeout: 3))
        XCTAssertTrue(overview.isHittable)
        overview.tap()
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
        let debt = app.descendants(matching: .any)["College annual debt"]
        XCTAssertTrue(debt.waitForExistence(timeout: 3))
        XCTAssertTrue(debt.label.contains("$4,500"))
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
        let lifeLog = app.descendants(matching: .any)["Life Log"]
        XCTAssertTrue(lifeLog.descendants(matching: .any)["Year transition"].exists)
        let status = app.buttons["Status"]
        XCTAssertTrue(status.isHittable)
        XCTAssertGreaterThanOrEqual(transition.frame.minY, status.frame.maxY)
        XCTAssertLessThan(transition.frame.minY, app.buttons["Age Up"].frame.minY)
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
        for _ in 0..<3 where !suggestion.isHittable { app.swipeUp() }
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
        for _ in 0..<14 where !installAmenity.isHittable { swipePresentedContentUp(app) }
        for _ in 0..<14 where !installAmenity.isHittable { swipePresentedContentDown(app) }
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

    func testAssetWarningsAtAccessibilityTextSize() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets", "-uiTestAssetAttention",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()
        let warning = app.buttons["Review vehicle warning 1"]
        for _ in 0..<6 where !warning.isHittable { app.swipeUp() }
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        XCTAssertTrue(warning.isHittable)
        warning.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
    }

    func testAssetWarningsOpenManagementAndSaleCanBeCancelled() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestAssets", "-uiTestAssetAttention"]
        app.launch()
        app.buttons["Domain Cash"].tap()
        app.buttons["Assets Glance Card"].tap()

        let vehicleWarning = app.buttons["Review vehicle warning 1"]
        for _ in 0..<6 where !vehicleWarning.isHittable { app.swipeUp() }
        XCTAssertTrue(vehicleWarning.waitForExistence(timeout: 5))
        vehicleWarning.tap()
        let sell = app.buttons["Sell managed vehicle"]
        for _ in 0..<5 where !sell.isHittable { app.swipeUp() }
        XCTAssertTrue(sell.isHittable)
        sell.tap()
        XCTAssertTrue(app.buttons["Confirm"].waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Done"].exists)
        app.buttons["Done"].tap()

        let propertyWarning = app.buttons["Review property warning 2"]
        for _ in 0..<4 where !propertyWarning.isHittable { app.swipeDown() }
        XCTAssertTrue(propertyWarning.waitForExistence(timeout: 3))
        propertyWarning.tap()
        XCTAssertTrue(app.navigationBars["Test home"].waitForExistence(timeout: 3))
        let propertySell = app.buttons["Sell managed property"]
        for _ in 0..<8 where !propertySell.isHittable { app.swipeUp() }
        XCTAssertTrue(propertySell.isHittable)
        propertySell.tap()
        XCTAssertTrue(app.buttons["Confirm"].waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Done"].exists)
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
        XCTAssertTrue(app.buttons["Creation Mode Custom"].exists)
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
