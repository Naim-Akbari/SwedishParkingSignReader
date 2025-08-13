//
//  OCRService.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import Vision
import UIKit
import os.log

// MARK: - Protocol
/// Defines the contract for an OCR service.
/// This allows for mocking in tests, decoupling the app from the live Vision framework.
protocol OCRServiceProtocol {
    /// Asynchronously recognizes text from a given UIImage.
    /// - Parameter image: The image to perform OCR on.
    /// - Returns: The recognized text as a single string.
    /// - Throws: An error if the image processing or recognition fails.
    func recognizeText(from image: UIImage) async throws -> String
}


// MARK: - Implementation
/// A concrete implementation of `OCRServiceProtocol` using Apple's Vision framework.
class VisionOCRService: OCRServiceProtocol {

    func recognizeText(from image: UIImage) async throws -> String {
        guard let downscaledImage = image.preparingForVision(maxDimension: 1024),
              let cgImage = downscaledImage.cgImage else {
            let error = NSError(domain: "OCRServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create CGImage for OCR."])
            Logger.ocr.error("Image processing failed: \(error.localizedDescription)")
            throw error
        }

        let processedImage = preprocessForOCR(cgImage)
        Logger.ocr.info("Starting text recognition.")

        return try await withCheckedThrowingContinuation { continuation in
            // The OCR process is intensive and should not block the main thread.
            DispatchQueue.global(qos: .userInitiated).async {
                // **FIXED**: Create the non-Sendable request and handler *inside* the background
                // thread's closure. This ensures they are not passed across concurrency boundaries,
                // resolving all Sendable-related warnings.
                
                let request = VNRecognizeTextRequest { request, error in
                    if let error = error {
                        Logger.ocr.error("Vision request failed: \(error.localizedDescription)")
                        continuation.resume(throwing: error)
                        return
                    }
                    guard let observations = request.results as? [VNRecognizedTextObservation] else {
                        Logger.ocr.info("Vision request returned no observations.")
                        continuation.resume(returning: "")
                        return
                    }
                    let recognizedStrings = observations.compactMap { $0.topCandidates(1).first?.string }
                    Logger.ocr.info("Successfully recognized \(recognizedStrings.count) text blocks.")
                    continuation.resume(returning: recognizedStrings.joined(separator: "\n"))
                }
                
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["sv-SE"]
                request.usesLanguageCorrection = true
                
                let requestHandler = VNImageRequestHandler(cgImage: processedImage, options: [:])
                
                do {
                    try requestHandler.perform([request])
                } catch {
                    Logger.ocr.error("Vision request handler failed to perform: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Applies Core Image filters to enhance the image for better text recognition.
    private func preprocessForOCR(_ cgImage: CGImage) -> CGImage {
         let ciImage = CIImage(cgImage: cgImage)
         
         guard let filter = CIFilter(name: "CIColorControls", parameters: [kCIInputImageKey: ciImage, kCIInputContrastKey: 1.5]),
               let sharpenedImage = filter.outputImage,
               let sharpenFilter = CIFilter(name: "CISharpenLuminance", parameters: [kCIInputImageKey: sharpenedImage, kCIInputSharpnessKey: 0.7]) else {
            return cgImage
         }
         
         let context = CIContext()
         if let outputImage = sharpenFilter.outputImage,
            let processedCgImage = context.createCGImage(outputImage, from: outputImage.extent) {
             return processedCgImage
         }
         return cgImage // Return original if filtering fails
     }
}

// MARK: - Image Extension for Performance
private extension UIImage {
    /// Downscales the image to a maximum dimension, preserving aspect ratio.
    func preparingForVision(maxDimension: CGFloat) -> UIImage? {
        let size = self.size
        guard size.width > maxDimension || size.height > maxDimension else {
            return self
        }

        let aspectRatio = size.width / size.height
        var newSize: CGSize
        if aspectRatio > 1 {
            newSize = CGSize(width: maxDimension, height: maxDimension / aspectRatio)
        } else {
            newSize = CGSize(width: maxDimension * aspectRatio, height: maxDimension)
        }

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
