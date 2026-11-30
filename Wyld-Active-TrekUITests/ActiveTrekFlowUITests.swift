import XCTest

/// Walks the Active Trek flow end to end and attaches a screenshot at each step.
/// GPS is driven externally (e.g. `xcrun simctl location … start`) so the
/// app's real Core Location pipeline is exercised.
final class ActiveTrekFlowUITests: XCTestCase {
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

    private func button(containing text: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    func testActiveTrekFlow() throws {
        XCTAssertTrue(app.staticTexts["Adventures"].waitForExistence(timeout: 10))
        snap("01-adventures")

        // SC/10.7 planned adventure
        app.staticTexts["Visapur Fort"].tap()
        XCTAssertTrue(app.staticTexts["Visapur Fort Trail"].waitForExistence(timeout: 5))
        snap("02-planned")
        app.buttons["Download"].tap()
        sleep(1)
        snap("03-planned-downloaded")

        // DI/5.1 directions
        button(containing: "Directions to the trailhead").tap()
        sleep(3)
        snap("04-directions")
        app.buttons["Open directions"].tap()
        sleep(1)
        snap("05-directions-choose-app")
        // iOS 27 shows the dialog as a popover without Cancel — tap outside it.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        sleep(1)
        app.swipeDown(velocity: .fast)
        sleep(1)

        // TM/01 trail map
        button(containing: "Open trail map").tap()
        XCTAssertTrue(app.buttons["Start Trek"].waitForExistence(timeout: 5))
        sleep(3)
        snap("06-trail-map")
        app.buttons["Show trail details"].tap()
        sleep(1)
        snap("07-trail-card-expanded")

        app.buttons["Map style"].tap()
        sleep(2)
        snap("08-map-style")
        button(containing: "Satellite").tap()
        sleep(1)
        app.buttons["Close"].firstMatch.tap()
        sleep(6) // let imagery tiles load
        snap("09-satellite")
        app.buttons["Map style"].tap()
        sleep(1)
        button(containing: "Standard").tap()
        app.buttons["Close"].firstMatch.tap()
        sleep(1)

        app.buttons["Map layers"].tap()
        sleep(1)
        snap("10-layers")
        app.buttons["Done"].tap()
        sleep(1)

        app.buttons["Discoveries"].tap()
        sleep(2)
        snap("11-discoveries")
        app.buttons["Trail"].tap()
        sleep(1)

        // TM/04 special place preview
        let overlook = app.buttons["Viewpoint, Lohagad overlook"].firstMatch
        if overlook.waitForExistence(timeout: 3) {
            overlook.tap()
            sleep(1)
            snap("12-special-place")
            app.buttons["Close"].firstMatch.tap()
        }

        // A/01 → Start Trek
        app.buttons["Start Trek"].tap()
        sleep(2)
        if app.buttons["Continue"].exists {
            snap("13-permission-sheet")
            app.buttons["Continue"].tap()
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            let allow = springboard.buttons["Allow While Using App"]
            if allow.waitForExistence(timeout: 5) { allow.tap() }
        }
        sleep(15)
        snap("14-active-trek")

        // A/11 quests expanded → A/12 detail
        button(containing: "Quests,").tap()
        sleep(1)
        snap("15-quests-expanded")
        button(containing: "Document an overlook").tap()
        sleep(2)
        snap("16-quest-detail")
        app.buttons["Back"].firstMatch.tap()
        sleep(1)
        button(containing: "Quests,").tap()

        // Let GPS walk the route: checkpoints, quest unlock, off-route.
        for i in 0..<6 {
            sleep(10)
            snap(String(format: "17-walking-%02d", i))
        }

        // C/01 camera (Simulator has no camera → Photos fallback) → C/03 confirm
        app.buttons["Camera"].firstMatch.tap()
        sleep(2)
        snap("18-capture")
        // Launched with -uiTestNoCamera, so the app offers its Photos path.
        if app.buttons["Choose from Photos"].exists {
            app.buttons["Choose from Photos"].tap()
            sleep(3)
            let firstPhoto = app.images.firstMatch
            if firstPhoto.waitForExistence(timeout: 5) {
                firstPhoto.tap()
                sleep(3)
                snap("19-finding-confirm")
                if app.buttons["Submit Finding"].exists {
                    app.buttons["Submit Finding"].tap()
                    sleep(2)
                    snap("20-finding-submitted")
                }
            } else {
                snap("19-photos-picker")
                app.buttons["Cancel"].firstMatch.tap()
                app.buttons["Close"].firstMatch.tap()
            }
        }

        // A/09 paused → A/10 end → A/10p partial
        sleep(5)
        app.buttons["Pause"].firstMatch.tap()
        sleep(1)
        snap("21-paused")
        app.buttons["End trek"].tap()
        sleep(1)
        snap("22-end-dialog")
        app.buttons["End as partial"].tap()
        sleep(2)
        snap("23-partial-saved")
        button(containing: "Back to My Journey").tap()
        sleep(1)
        app.buttons["Completed"].tap()
        sleep(1)
        snap("24-completed-list")
    }
}
