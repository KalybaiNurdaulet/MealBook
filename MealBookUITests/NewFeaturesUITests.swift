import XCTest

/// Timer, time/difficulty, ingredient checklist + shopping list, profile editing, recommendations.
final class NewFeaturesUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// The step that mentions "25 minutes" has a timer; it keeps running between steps.
    func testStepTimerCountsDownAndSurvivesStepChange() {
        let app = XCUIApplication.launchMealBook()
        app.openTeriyaki()
        app.buttons["detail.startCooking"].tap()

        let next = app.buttons["cooking.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        let time = app.staticTexts["cooking.timerTime"]
        XCTAssertFalse(time.exists, "Step 1 has no time in its text, so no timer")

        next.tap()
        XCTAssertTrue(time.waitForExistence(timeout: 2))
        XCTAssertEqual(time.label, "25:00")

        let start = app.buttons["cooking.timerStart"]
        start.tap()
        XCTAssertEqual(start.label, "Pause")
        sleep(2)
        XCTAssertNotEqual(time.label, "25:00")

        next.tap()
        app.buttons["cooking.back"].tap()
        XCTAssertEqual(start.label, "Pause", "Timer is still running after leaving the step")

        app.buttons["cooking.timerReset"].tap()
        XCTAssertEqual(time.label, "25:00")
        XCTAssertEqual(start.label, "Start")
    }

    /// Estimated time and difficulty are shown on the meal screen.
    func testMealShowsTimeAndDifficulty() {
        let app = XCUIApplication.launchMealBook()
        app.openTeriyaki()
        XCTAssertEqual(app.staticTexts["detail.time"].label, "Estimated time ~55 min")
        XCTAssertEqual(app.staticTexts["detail.difficulty"].label, "Difficulty: Medium")
    }

    /// Cross out what you have, add the rest to the shopping list, buy and clear.
    func testIngredientChecklistAndShoppingList() {
        let app = XCUIApplication.launchMealBook()
        app.openTeriyaki()

        let soySauce = app.element("ingredient.Soy sauce")
        XCTAssertTrue(soySauce.waitForExistence(timeout: 5))
        XCTAssertEqual(soySauce.value as? String, "Needed")
        soySauce.tap()
        XCTAssertEqual(app.element("ingredient.Soy sauce").value as? String, "Have it")

        let addToCart = app.buttons["detail.addToCart"]
        app.scrollTo(addToCart)
        XCTAssertEqual(addToCart.label, "Add 8 missing to shopping list")
        addToCart.tap()
        XCTAssertEqual(addToCart.label, "8 items on your shopping list")
        XCTAssertFalse(addToCart.isEnabled)

        app.goBack()
        app.buttons["recipes.cart"].tap()
        let water = app.cells["shopping.item.Water"]
        XCTAssertTrue(water.waitForExistence(timeout: 5))
        XCTAssertFalse(app.cells["shopping.item.Soy sauce"].exists, "Crossed-out ingredients aren't added")
        XCTAssertEqual(water.value as? String, "To buy")

        water.tap()
        XCTAssertEqual(app.cells["shopping.item.Water"].value as? String, "Bought")
        app.buttons["shopping.clear"].tap()
        XCTAssertFalse(app.cells["shopping.item.Water"].waitForExistence(timeout: 1))
        XCTAssertTrue(app.cells["shopping.item.Brown rice"].exists)
    }

    /// Profile edits are validated, sent back with a delegate and survive a relaunch.
    func testEditProfilePersists() {
        var app = XCUIApplication.launchMealBook()
        app.buttons["recipes.profile"].tap()
        app.buttons["profile.edit"].tap()

        let name = app.textFields["editProfile.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        app.buttons["Clear text"].tap()
        XCTAssertFalse(app.buttons["editProfile.save"].isEnabled, "Empty name can't be saved")
        name.typeText("Nurdaulet")
        app.segmentedControls["editProfile.favorite"].buttons["Seafood"].tap()
        app.buttons["editProfile.save"].tap()

        XCTAssertTrue(app.staticTexts["profile.name"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["profile.name"].label, "Nurdaulet")
        XCTAssertEqual(app.staticTexts["profile.favorite"].label, "Favorite: Seafood")

        app.terminate()
        app = XCUIApplication.launchMealBook(reset: false)
        app.buttons["recipes.profile"].tap()
        XCTAssertTrue(app.staticTexts["profile.name"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["profile.name"].label, "Nurdaulet")
    }

    /// "You may also like" lists other meals and opens them.
    func testRecommendationsOpenAnotherMeal() {
        let app = XCUIApplication.launchMealBook()
        app.openTeriyaki()

        let recommendation = app.cells["recommendation.53085"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 10))
        XCTAssertFalse(app.cells["recommendation.52772"].exists, "The open meal isn't recommended")
        app.scrollTo(recommendation)
        recommendation.tap()

        XCTAssertTrue(app.staticTexts["15-minute chicken & halloumi burgers"].waitForExistence(timeout: 10))
    }
}
