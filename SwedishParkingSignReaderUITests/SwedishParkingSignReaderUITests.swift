import XCTest

/// This UI test case verifies the end-to-end flow of the application,
/// from launching to seeing a result, using mock services.
final class SwedishParkingSignReaderUITests: XCTestCase {

    func testHappyPath_ScanAndGetResultCard() throws {
        let app = XCUIApplication()
        
        // This launch argument tells our app to use the mock services.
        app.launchArguments = ["-ui_testing"]
        app.launch()

        // 1. Find our special UI testing button and tap it.
        let mockCaptureButton = app.buttons["mock_capture_button"]
        XCTAssertTrue(mockCaptureButton.waitForExistence(timeout: 5), "The 'Mock Capture' button for UI testing should exist.")
        mockCaptureButton.tap()
        
        // 2. The most important verification: did the result card appear?
        //    We verify this by looking for the unique identifier we placed
        //    on the detailed reasoning text field. If this exists, we know
        //    the app successfully processed the data and updated the UI to a success state.
        let detailedReasoning = app.staticTexts["detailed_reasoning_text"]
        XCTAssertTrue(detailedReasoning.waitForExistence(timeout: 5), "The result card's detailed reasoning text should appear after a successful analysis.")

        // 3. (Optional but good) As a final check, we can verify that the original
        //    placeholder view is now gone.
        let placeholder = app.staticTexts["placeholder_image_accessibility_label"]
        XCTAssertFalse(placeholder.exists, "The initial placeholder view should no longer exist after a result is shown.")
    }
}
