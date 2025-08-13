//
//  AnalysisViewModelTests.swift
//  SwedishParkingSignReaderTests
//
//  Created by Naim Akbary on 2025-08-13.
//

import XCTest
import UIKit
@testable import SwedishParkingSignReader

@MainActor
class AnalysisViewModelTests: XCTestCase {

    private var viewModel: AnalysisViewModel!
    private var mockOCRService: MockOCRService!
    private var mockLocationService: MockLocationService!
    private var realInterpretationService: InterpretationServiceProtocol!
    private var analysisService: AnalysisServiceProtocol!

    override func setUp() {
        super.setUp()
        mockOCRService = MockOCRService()
        mockLocationService = MockLocationService()
        realInterpretationService = SwedishSignInterpretationService()
        analysisService = SignAnalysisService(ocrService: mockOCRService, interpretationService: realInterpretationService)
        viewModel = AnalysisViewModel(analysisService: analysisService, locationService: mockLocationService)
    }

    func test_didCaptureImage_successPath() async {
        let inputText = "8-17 Mån-Fre"
        mockOCRService.recognizeTextResult = .success(inputText)
        mockLocationService.timeZoneToReturn = TimeZone(identifier: "Europe/Stockholm")!
        let dummyImage = UIImage()

        viewModel.didCapture(image: dummyImage)

        let expectation = XCTestExpectation(description: "Wait for viewState to become .success")
        
        let cancellable = viewModel.$viewState.dropFirst().sink { state in
            if case .success = state {
                expectation.fulfill()
            }
        }

        await fulfillment(of: [expectation], timeout: 1.0)
        cancellable.cancel()

        guard case .success(let result) = viewModel.viewState else {
            XCTFail("ViewModel state should be .success, but it is \(viewModel.viewState)")
            return
        }
        XCTAssertEqual(result.parsedRule.restrictions.count, 1)
    }
    
    func test_didCaptureImage_ocrFails() async {
        // GIVEN: We configure our mock OCR service to throw our new, clean error.
        mockOCRService.recognizeTextResult = .failure(TestError.ocrIsBroken)
        let dummyImage = UIImage()

        // WHEN: An image is captured.
        viewModel.didCapture(image: dummyImage)
        
        // THEN: The state should become .failure.
        let expectation = XCTestExpectation(description: "Wait for viewState to become .failure")
        
        let cancellable = viewModel.$viewState.dropFirst().sink { state in
            if case .failure = state {
                expectation.fulfill()
            }
        }

        await fulfillment(of: [expectation], timeout: 1.0)
        cancellable.cancel()
        
        guard case .failure(let errorMessage) = viewModel.viewState else {
            XCTFail("ViewModel state should be .failure, but it is \(viewModel.viewState)")
            return
        }
        
        // **FIXED**: We now check for the clean, predictable error description.
        let expectedMessage = "OCR is configured to fail for this test."
        XCTAssertTrue(errorMessage.contains(expectedMessage), "Error message should contain our specific test error description.")
    }
}
