import XCTest

final class FilmJourneyTests: XCTestCase {
    @MainActor func testCompleteParticipatoryFilmJourney() throws {
        continueAfterFailure=false
        XCUIDevice.shared.orientation = .landscapeLeft
        let app=XCUIApplication();app.launchArguments=["--ui-test-fast"];app.launch()
        func tap(_ identifier:String) {
            let button=app.buttons[identifier].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout:15),identifier)
            for _ in 0..<5 {if button.isHittable{break};app.swipeUp()}
            XCTAssertTrue(button.isEnabled,identifier+" must be enabled")
            button.tap()
        }
        func shot(_ name:String) {
            let attachment=XCTAttachment(screenshot:XCUIScreen.main.screenshot());attachment.name=name;attachment.lifetime = .keepAlways;add(attachment)
        }
        tap("newRoll")
        for _ in 0..<7 {tap("primaryAction")}
        XCTAssertTrue(app.buttons["systemShutter"].exists)
        shot("01-camera-loaded")
        tap("practiceCapture")
        XCTAssertTrue(app.buttons["startRewind"].waitForExistence(timeout:20))
        app.buttons["关闭提示"].firstMatch.tapIfAvailable()
        tap("startRewind");tap("confirmRewind");tap("primaryAction")
        for _ in 0..<5 {tap("rewindWheel")}
        tap("primaryAction");tap("primaryAction")
        // Dark bag, canister and leader; no hidden jumps.
        for _ in 0..<3 {tap("primaryAction")}
        for _ in 0..<4 {tap("spoolWheel")}
        tap("primaryAction");tap("primaryAction")
        let slider=app.sliders["temperatureSlider"]
        XCTAssertTrue(slider.waitForExistence(timeout:5))
        slider.adjust(toNormalizedSliderPosition:20.0/22.0)
        tap("primaryAction")
        shot("02-darkroom")
        for bath in 0..<6 {
            tap("chooseBottle");tap("pour")
            for _ in 0..<(bath == 2 ? 2 : bath == 5 ? 1 : 3) {tap("invert")}
            tap("finishBath");tap("drain")
        }
        tap("primaryAction");tap("primaryAction")
        tap("primaryAction") // align scan holder
        for _ in 0..<3 {tap("wipe")}
        tap("scan")
        XCTAssertTrue(app.staticTexts["scanSaved"].waitForExistence(timeout:30))
        XCTAssertTrue(app.buttons["shareScan"].exists)
        app.buttons["关闭提示"].firstMatch.tapIfAvailable()
        shot("03-scan-finished")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["shareScan"].exists)
        shot("04-portrait-scan")
    }
}
private extension XCUIElement {func tapIfAvailable(){if exists && isHittable{tap()}}}
