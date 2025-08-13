#if DEBUG
import Foundation

// This import is ESSENTIAL for this file to find and extend
// the AnalysisViewModel class from the main application.
@testable import SwedishParkingSignReader

/// This extension provides a special initializer for UI Testing.
/// It only exists in the Test target and only for DEBUG builds,
/// completely isolating it from production code.
extension AnalysisViewModel {
    
    convenience init(forUITesting: Bool) {
        if forUITesting {
            // If we are in a UI test, create and configure mock services.
            let mockOCR = MockOCRService()
            // Configure the mock to return a known, predictable string for our test.
            mockOCR.recognizeTextResult = .success("Avgift\n8-17 Mån-Fre")
            
            let mockLocation = MockLocationService()
            mockLocation.timeZoneToReturn = TimeZone(identifier: "Europe/Stockholm")!
            
            // Use the real interpreter with the mock OCR service.
            let analysisService = SignAnalysisService(ocrService: mockOCR, interpretationService: SwedishSignInterpretationService())
            
            // Initialize with the fully mocked pipeline.
            self.init(analysisService: analysisService, locationService: mockLocation)
            
            Logger.ui.info("ViewModel initialized for UI Testing with mock services.")
        } else {
            // If not UI testing, use the standard production initializer.
            self.init()
        }
    }
}
#endif
