#if DEBUG

import Foundation
import UIKit

// **FIXED**: This import is ESSENTIAL for the test target to see the protocols
// and types defined in the main application module.
@testable import SwedishParkingSignReader

// MARK: - Mock OCR Service
class MockOCRService: OCRServiceProtocol {
    var recognizeTextResult: Result<String, Error> = .success("")

    func recognizeText(from image: UIImage) async throws -> String {
        switch recognizeTextResult {
        case .success(let text):
            return text
        case .failure(let error):
            throw error
        }
    }
}

// MARK: - Mock Location Service
class MockLocationService: LocationServiceProtocol {
    var timeZoneToReturn: TimeZone = TimeZone(secondsFromGMT: 0)!

    func getTimeZone() async -> TimeZone {
        return timeZoneToReturn
    }

    func requestAuthorization() {}
}

// MARK: - Test Error
enum TestError: LocalizedError {
    case ocrIsBroken
    
    var errorDescription: String? {
        switch self {
        case .ocrIsBroken:
            return "OCR is configured to fail for this test."
        }
    }
}

#endif
