import XCTest

/// Shared helpers for UI tests. The app runs with `-ui-testing`, so meals come from
/// bundled TheMealDB responses and the tests don't depend on the network.
extension XCUIApplication {
    static let teriyakiRow = "recipe.row.52772"

    static func launchMealBook(reset: Bool = true, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + (reset ? ["-ui-testing-reset"] : []) + extraArguments
        app.launch()
        return app
    }

    func openTeriyaki(file: StaticString = #filePath, line: UInt = #line) {
        let row = cells[Self.teriyakiRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), file: file, line: line)
        row.tap()
        XCTAssertTrue(buttons["detail.startCooking"].waitForExistence(timeout: 10), file: file, line: line)
    }

    /// Any element by accessibility identifier, whatever its type.
    func element(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier]
    }

    /// Scrolls up until the element is on screen (or gives up after a few swipes).
    func scrollTo(_ element: XCUIElement, maxSwipes: Int = 8) {
        var swipes = 0
        while !(element.exists && element.isHittable), swipes < maxSwipes {
            swipeUp()
            swipes += 1
        }
    }

    func goBack() {
        navigationBars.buttons.element(boundBy: 0).tap()
    }
}
