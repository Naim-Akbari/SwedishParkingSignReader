//
//  AnalysisService.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import Foundation
import UIKit
import os.log

// MARK: - Protocol
/// Defines the contract for a high-level service that analyzes a parking sign image.
/// This acts as a facade, coordinating the OCR and Interpretation services.
protocol AnalysisServiceProtocol {
    /// Analyzes an image of a parking sign and returns a complete parking result.
    func analyze(image: UIImage, at date: Date, in timeZone: TimeZone) async throws -> ParkingResult
}

// MARK: - Implementation
/// The concrete implementation of the analysis service.
class SignAnalysisService: AnalysisServiceProtocol {
    
    // Dependencies are injected via the initializer, promoting testability (Dependency Injection).
    private let ocrService: OCRServiceProtocol
    private let interpretationService: InterpretationServiceProtocol
    
    init(ocrService: OCRServiceProtocol, interpretationService: InterpretationServiceProtocol) {
        self.ocrService = ocrService
        self.interpretationService = interpretationService
    }
    
    func analyze(image: UIImage, at date: Date, in timeZone: TimeZone) async throws -> ParkingResult {
        Logger.ui.info("Analysis service started.")
        
        // 1. Perform OCR to get raw text
        let rawText = try await ocrService.recognizeText(from: image)
        
        guard !rawText.isEmpty else {
            // If OCR returns nothing, it's a conditional failure.
            Logger.ui.info("OCR returned no text. Returning conditional failure.")
            let emptyRule = ParsedParkingRule()
            return ParkingResult(status: .conditional,
                                 message: "⚠️ Could Not Read Sign",
                                 detailedReasoning: "The sign was too blurry or unclear. Please try again.",
                                 parsedRule: emptyRule)
        }
        
        // 2. Parse the raw text into a structured rule
        let parsedRule = interpretationService.parse(text: rawText)
        
        // 3. Validate the rule against the current time to produce the final result
        let finalResult = interpretationService.validate(rule: parsedRule, at: date, in: timeZone)
        
        Logger.ui.info("Analysis service finished successfully.")
        return finalResult
    }
}
