import XCTest

/// Finishes a trek and walks the after-trek flow: TN/01 review → RV tear the
/// stub → revealed Adventure Card. Screenshots are kept for visual review.
final class AfterTrekUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTestReset", "-uiTestNoCamera"]
        app.launch()
    }

    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testReviewAndTicketReveal() throws {
        XCTAssertTrue(app.staticTexts["Adventures"].waitForExistence(timeout: 10))
        app.staticTexts["Visapur Fort"].tap()
        app.buttons.containing(NSPredicate(format: "label CONTAINS[c] %@", "Open trail map")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Start Trek"].waitForExistence(timeout: 8))
        app.buttons["Start Trek"].tap()
        if app.buttons["Continue"].waitForExistence(timeout: 3) {
            app.buttons["Continue"].tap()
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
            if allow.waitForExistence(timeout: 5) { allow.tap() }
        }
        sleep(4)
        app.buttons["Pause"].firstMatch.tap()
        app.buttons["End trek"].tap()
        let complete = app.buttons["I finished — mark complete"].exists
            ? app.buttons["I finished — mark complete"] : app.buttons["Finish trek"]
        complete.tap()

        // TN/01
        XCTAssertTrue(app.staticTexts["How was Visapur?"].waitForExistence(timeout: 5))
        sleep(1)
        snap("A1-review-empty")
        app.buttons["Great"].tap()
        app.buttons["Ledge facing Lohagad"].firstMatch.tap()
        snap("A2-review-filled")
        app.buttons["Continue"].tap()

        // RV/01
        XCTAssertTrue(app.staticTexts["Trek complete"].waitForExistence(timeout: 5))
        sleep(2)
        snap("A3-pass-sealed")

        let stub = app.buttons["Boarding pass stub, sealed rarity window"]
        XCTAssertTrue(stub.exists)
        let start = stub.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 160, dy: 30)))
        usleep(900_000)
        snap("A4-card-rising")

        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        sleep(2)
        snap("A5-card-revealed")

        app.buttons["How rarity works"].tap()
        sleep(1)
        snap("A6-rarity-sheet")
        app.navigationBars["How rarity works"].buttons["Done"].tap()
        sleep(1)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Adventures"].waitForExistence(timeout: 5))
    }
}
