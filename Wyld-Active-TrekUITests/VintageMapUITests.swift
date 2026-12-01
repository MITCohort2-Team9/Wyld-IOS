import XCTest

/// Captures the vintage atlas map for visual review: overview, zoomed in,
/// a selected place, and the active-trek state.
final class VintageMapUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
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

    func testVintageMapLook() throws {
        XCTAssertTrue(app.staticTexts["Adventures"].waitForExistence(timeout: 10))
        app.staticTexts["Visapur Fort"].tap()
        app.buttons.containing(NSPredicate(format: "label CONTAINS[c] %@", "Open trail map")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Start Trek"].waitForExistence(timeout: 8))
        sleep(8) // tiles, relief and contours
        snap("V1-overview")

        // The place pin must still be tappable on the new map.
        let overlook = app.buttons["Viewpoint, Lohagad overlook"].firstMatch
        if overlook.waitForExistence(timeout: 3) {
            overlook.tap()
            sleep(1)
            snap("V2-place-selected")
            app.buttons["Close"].firstMatch.tap()
            sleep(1)
        } else {
            XCTFail("Place pin not found on the vintage map")
        }

        app.pinch(withScale: 2.6, velocity: 2)
        sleep(5)
        snap("V3-zoomed-in")

        app.buttons["Map style"].tap()
        sleep(3)
        snap("V4-style-sheet")
        app.buttons["Close"].firstMatch.tap()
        sleep(1)

        app.buttons["Start Trek"].tap()
        sleep(2)
        if app.buttons["Continue"].exists {
            app.buttons["Continue"].tap()
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
            if allow.waitForExistence(timeout: 5) { allow.tap() }
        }
        sleep(8)
        snap("V5-active-trek")
    }
}
