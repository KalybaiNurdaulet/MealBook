import XCTest

/// End-to-end cooking flows (helpers in UITestHelpers.swift).
final class CookingFlowUITests: XCTestCase {
    private let teriyakiRow = XCUIApplication.teriyakiRow

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(reset: Bool = true, extraArguments: [String] = []) -> XCUIApplication {
        XCUIApplication.launchMealBook(reset: reset, extraArguments: extraArguments)
    }

    private func openTeriyaki(in app: XCUIApplication) {
        app.openTeriyaki()
    }

    private func stepLabel(_ app: XCUIApplication) -> String {
        app.staticTexts["cooking.stepLabel"].label
    }

    // MARK: - Tests

    /// Catalog → recipe → full-screen cooking → all five steps → Done → back on the recipe.
    func testCookingFlowThroughAllStepsReturnsToRecipe() {
        let app = launchApp()
        openTeriyaki(in: app)
        app.buttons["detail.startCooking"].tap()

        let back = app.buttons["cooking.back"]
        let next = app.buttons["cooking.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertEqual(stepLabel(app), "Step 1 of 5")
        XCTAssertFalse(back.isEnabled, "Back must be disabled on the first step")
        XCTAssertFalse(app.buttons["cooking.done"].exists)

        next.tap()
        XCTAssertEqual(stepLabel(app), "Step 2 of 5")
        XCTAssertTrue(back.isEnabled)
        XCTAssertEqual(
            app.staticTexts["cooking.stepText"].label,
            "Pour the sauce over the chicken and bake for 25 minutes until cooked through."
        )

        back.tap()
        XCTAssertEqual(stepLabel(app), "Step 1 of 5")

        for expected in 2...5 {
            next.tap()
            XCTAssertEqual(stepLabel(app), "Step \(expected) of 5")
        }

        let done = app.buttons["cooking.done"]
        XCTAssertTrue(done.exists, "Done replaces Next on the last step")
        XCTAssertFalse(next.exists)

        done.tap()
        XCTAssertTrue(app.buttons["detail.startCooking"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["detail.rate"].exists)
    }

    /// Close returns to the recipe from a middle step, and the next session restarts at step 1.
    func testCloseFromMiddleStepAndRestartBeginsAtFirstStep() {
        let app = launchApp()
        openTeriyaki(in: app)

        app.buttons["detail.startCooking"].tap()
        let next = app.buttons["cooking.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        next.tap()
        XCTAssertEqual(stepLabel(app), "Step 3 of 5")

        app.buttons["cooking.close"].tap()
        XCTAssertTrue(app.buttons["detail.startCooking"].waitForExistence(timeout: 5))

        app.buttons["detail.startCooking"].tap()
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertEqual(stepLabel(app), "Step 1 of 5")
    }

    /// Rating is offered only on the last step; Done marks the dish cooked with that rating.
    /// Close does not mark it cooked.
    func testDoneOnLastStepRatesAndAddsToCookedDishes() {
        let app = launchApp()
        openTeriyaki(in: app)

        // Close from the middle: not cooked.
        app.buttons["detail.startCooking"].tap()
        let next = app.buttons["cooking.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["cooking.star.4"].exists, "Rating appears only on the last step")
        next.tap()
        app.buttons["cooking.close"].tap()
        XCTAssertTrue(app.buttons["detail.startCooking"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["detail.cookedChip"].exists)

        // Go to the last step, rate 4 stars, Done.
        app.buttons["detail.startCooking"].tap()
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        for _ in 1..<5 { next.tap() }
        let fourthStar = app.buttons["cooking.star.4"]
        XCTAssertTrue(fourthStar.exists)
        fourthStar.tap()
        XCTAssertTrue(fourthStar.isSelected)
        app.buttons["cooking.done"].tap()

        XCTAssertTrue(app.staticTexts["detail.cookedChip"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["detail.ratingChip"].label, "Rated 4 of 5 stars")

        // The dish is in Cooked dishes.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["recipes.profile"].tap()
        let viewCooked = app.buttons["profile.view.cooked"]
        XCTAssertTrue(viewCooked.waitForExistence(timeout: 5))
        viewCooked.tap()
        XCTAssertTrue(app.cells["collections.recipe.52772"].waitForExistence(timeout: 5))
    }

    /// Favorite, cooked mark, rating and note survive a relaunch.
    func testFavoriteAndReviewPersistAcrossRelaunch() {
        var app = launchApp()
        openTeriyaki(in: app)

        app.buttons["detail.startCooking"].tap()
        let next = app.buttons["cooking.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        for _ in 1..<5 { next.tap() }
        app.buttons["cooking.star.5"].tap()
        app.buttons["cooking.done"].tap()
        XCTAssertTrue(app.staticTexts["detail.cookedChip"].waitForExistence(timeout: 5))

        let favorite = app.buttons["detail.favorite"]
        favorite.tap()
        XCTAssertEqual(favorite.label, "Remove from favorites")

        // The rating sheet opens with the cooked mark already on; add a note.
        app.buttons["detail.rate"].tap()
        XCTAssertTrue(app.buttons["review.save"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.switches["review.cooked"].value as? String, "1")
        let note = app.textFields["review.note"]
        note.tap()
        note.typeText("Less sugar next time\n")
        app.buttons["review.save"].tap()
        XCTAssertTrue(app.buttons["detail.startCooking"].waitForExistence(timeout: 5))

        app.terminate()
        app = launchApp(reset: false)
        openTeriyaki(in: app)
        XCTAssertEqual(app.buttons["detail.favorite"].label, "Remove from favorites")
        XCTAssertTrue(app.staticTexts["detail.cookedChip"].exists)
        XCTAssertEqual(app.staticTexts["detail.ratingChip"].label, "Rated 5 of 5 stars")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["recipes.profile"].tap()
        let viewCooked = app.buttons["profile.view.cooked"]
        XCTAssertTrue(viewCooked.waitForExistence(timeout: 5))
        viewCooked.tap()
        XCTAssertTrue(app.staticTexts["Less sugar next time"].waitForExistence(timeout: 5))
    }

    /// The error state's "Try again" button recovers and shows the list.
    func testErrorStateRetryLoadsList() {
        let app = launchApp(extraArguments: ["-ui-testing-fail-first-load"])
        let retry = app.buttons["recipes.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Couldn't load recipes"].exists)

        retry.tap()
        XCTAssertTrue(app.cells[teriyakiRow].waitForExistence(timeout: 10))
    }
}
