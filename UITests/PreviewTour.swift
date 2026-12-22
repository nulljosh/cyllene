import XCTest

/// Drives the App Store preview video: the app list, one app's versions and builds, then Status. It only looks, it
/// never writes. Run it through `scripts/store-shots.sh ... preview`, which passes the key, the app to open and the
/// path of a mark file. The mark exists while the tour is worth recording.
final class PreviewTour: XCTestCase {
    func testTour() throws {
        continueAfterFailure = false
        let env = ProcessInfo.processInfo.environment
        let name = try XCTUnwrap(env["HERMES_OPEN_APP"]), mark = try XCTUnwrap(env["CYLLENE_MARK"])
        let app = XCUIApplication()
        app.launchArguments = ["-onboarded", "1"]
        app.launchEnvironment = ["HERMES_HIDE_SALES": "1", "HERMES_ANY_VERSION": "1"]
        for k in ["HERMES_KEY_ID", "HERMES_ISSUER_ID", "HERMES_KEY_PEM_B64"] { app.launchEnvironment[k] = try XCTUnwrap(env[k]) }
        app.launch()

        // Off camera: wait until the versions are in, then give the icons a moment.
        let version = app.staticTexts.matching(NSPredicate(format: "label MATCHES '[0-9.]+ on .+'")).firstMatch
        XCTAssertTrue(version.waitForExistence(timeout: 120))
        pause(4)
        XCTAssertTrue(FileManager.default.createFile(atPath: mark, contents: nil))
        pause(4)   // the recorder takes a second or two to start

        // The app list, scrolled down to the app.
        let row = app.staticTexts[name].firstMatch
        app.swipeUp(velocity: .slow)
        for _ in 0..<10 where !(row.exists && row.isHittable) { app.swipeUp() }
        pause(1)
        row.tap()
        pause(4)

        // Its versions, then its builds.
        app.swipeUp(velocity: .slow)
        pause(1)
        app.swipeDown(velocity: .slow)
        app.buttons["Builds"].firstMatch.tap()
        pause(3)

        // Every app by where it stands.
        app.tabBars.buttons["Status"].tap()
        pause(2)
        app.swipeUp(velocity: .slow)
        pause(2)
        try FileManager.default.removeItem(atPath: mark)
        pause(3)   // keep the app up until the recorder stops
    }

    private func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }
}
