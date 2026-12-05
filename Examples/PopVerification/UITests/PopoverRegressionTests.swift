import XCTest

@MainActor
final class PopoverRegressionTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testSavedActionFollowsTheCurrentBindingAndStopsAfterRemoval() {
        let app = launch()
        let first = app.staticTexts["first-selection"]
        let second = app.staticTexts["second-selection"]
        let selectedRoute = app.staticTexts["selected-route"]

        app.buttons["save-action"].tap()
        app.buttons["change-binding"].tap()
        app.buttons["invoke-saved-action"].tap()
        XCTAssertTrue(selectedRoute.waitForExistence(timeout: 4))
        XCTAssertEqual(selectedRoute.label, "Saved route")
        XCTAssertEqual(first.label, "Empty")
        XCTAssertEqual(second.label, "Saved route")

        app.buttons["native-close"].tap()
        XCTAssertTrue(selectedRoute.waitForNonExistence(timeout: 4))
        XCTAssertEqual(second.label, "Empty")

        app.buttons["toggle-host"].tap()
        XCTAssertTrue(app.buttons["save-action"].waitForNonExistence(timeout: 4))
        app.buttons["invoke-saved-action"].tap()
        XCTAssertEqual(second.label, "Empty")

        app.buttons["toggle-host"].tap()
        XCTAssertTrue(app.buttons["save-action"].waitForExistence(timeout: 4))
        app.buttons["invoke-saved-action"].tap()
        XCTAssertEqual(second.label, "Empty")
    }

    func testRestoringAnchorPresentsRetainedSelectionUntilItIsCleared() {
        let app = launch("--anchor-removal")
        let content = app.staticTexts["details-content"]
        let selection = app.staticTexts["selection"]

        app.buttons["select-details"].tap()
        XCTAssertTrue(content.waitForExistence(timeout: 4))
        app.buttons["remove-anchor"].tap()
        XCTAssertTrue(content.waitForNonExistence(timeout: 4))
        XCTAssertEqual(selection.label, "Details")

        app.buttons["restore-anchor"].tap()
        XCTAssertTrue(content.waitForExistence(timeout: 4))
        app.buttons["remove-anchor"].tap()
        XCTAssertTrue(content.waitForNonExistence(timeout: 4))
        app.buttons["clear-selection"].tap()
        app.buttons["restore-anchor"].tap()
        XCTAssertEqual(selection.label, "Empty")
        XCTAssertFalse(content.exists)
    }

    func testBoundContentReadsLatestValueBeforeAndDuringPresentation() {
        let app = launch("--live-content")
        let count = app.staticTexts["count"]

        app.buttons["increment-before-opening"].tap()
        app.buttons["open-counter"].tap()
        XCTAssertTrue(count.waitForExistence(timeout: 4))
        XCTAssertEqual(count.label, "1")
        app.buttons["increment-in-popover"].tap()
        XCTAssertEqual(count.label, "2")
    }

    private func launch(_ argument: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = argument.map { [$0] } ?? []
        app.launch()
        return app
    }
}
