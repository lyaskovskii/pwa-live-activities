import XCTest

final class PushTests: XCTestCase {
    func testControl() {
        check(XCUIApplication(), name: "control")
    }

    func testTimerClip() {
        check(XCUIApplication(bundleIdentifier: "dev.pwalive.bridge.Clip"), name: "clip")
    }

    private func check(_ app: XCUIApplication, name: String) {
        app.launch()
        defer { app.terminate() }
        let complete = app.staticTexts["complete"]
        guard complete.waitForExistence(timeout: 80) else {
            XCTFail("Probe did not complete for \(name)")
            return
        }
        let report = app.staticTexts["report"].label
        print("PUSH_RESULT \(name) \(report)")
        XCTAssertTrue(report.contains("pushToStart=received"), "\(name): \(report)")
    }
}
