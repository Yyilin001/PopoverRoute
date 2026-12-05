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

    func testCentralContentPresentsAtEachMatchingAnchor() {
        let app = launch("--separate-anchors")
        let content = app.staticTexts["central-profile"]
        let locale = app.staticTexts["anchor-locale"]
        let detail = app.staticTexts["central-detail"]
        let taylor = app.staticTexts["taylor-anchor"]
        let jordan = app.staticTexts["jordan-anchor"]

        app.buttons["show-taylor"].tap()
        waitForLabel("Taylor", on: content)
        XCTAssertEqual(locale.label, "de_DE")
        let anchorMidpoint = (taylor.frame.midX + jordan.frame.midX) / 2
        XCTAssertLessThan(content.frame.midX, anchorMidpoint)
        XCTAssertGreaterThan(content.frame.minY, taylor.frame.maxY)
        XCTAssertEqual(detail.label, "Initial detail")
        app.buttons["update-central-detail"].tap()
        waitForLabel("Updated detail", on: detail)

        app.buttons["switch-to-jordan"].tap()
        waitForLabel("Jordan", on: content)
        XCTAssertEqual(locale.label, "fr_FR")
        XCTAssertGreaterThan(content.frame.midX, anchorMidpoint)
        XCTAssertGreaterThan(content.frame.minY, jordan.frame.maxY)

        app.buttons["remove-jordan-anchor"].tap()
        XCTAssertTrue(content.waitForNonExistence(timeout: 4))
        XCTAssertEqual(app.staticTexts["profile-selection"].label, "Jordan")
        app.buttons["restore-jordan-anchor"].tap()
        waitForLabel("Jordan", on: content)
        app.buttons["native-close"].tap()
        XCTAssertTrue(content.waitForNonExistence(timeout: 4))
        XCTAssertEqual(app.staticTexts["profile-selection"].label, "Empty")
    }

    func testStackedDestinationsChooseExactValuesAndTheFirstDuplicate() {
        let app = launch("--multiple-destinations")
        let content = app.staticTexts["matched-destination"]
        let cases = [
            ("select-jordan", "Jordan-specific"),
            ("select-morgan", "Morgan-specific"),
            ("select-taylor", "Profile: Taylor"),
            ("select-number", "Number: 42"),
        ]

        for (trigger, label) in cases {
            XCTContext.runActivity(named: label) { _ in
                app.buttons[trigger].tap()
                waitForLabel(label, on: content)
                app.buttons["native-close"].tap()
                XCTAssertTrue(content.waitForNonExistence(timeout: 4))
            }
        }
    }

    private func waitForLabel(_ label: String, on element: XCUIElement, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 4), .completed, line: line)
    }

    private func launch(_ argument: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = argument.map { [$0] } ?? []
        app.launch()
        return app
    }
}
