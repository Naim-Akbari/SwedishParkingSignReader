//
//  AnalysisViewModel.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import SwiftUI

// MARK: - View State
enum ViewState: Equatable {
    case idle
    case processing
    case success(ParkingResult)
    case failure(String)
}

// MARK: - ViewModel
@MainActor
class AnalysisViewModel: ObservableObject {
    
    // MARK: - Published Properties
    @Published var capturedImage: UIImage?
    @Published private(set) var viewState: ViewState = .idle
    
    // MARK: - Dependencies
    private let analysisService: AnalysisServiceProtocol
    private let locationService: LocationServiceProtocol
    
    // MARK: - Initializers
    
    convenience init() {
        let ocrService = VisionOCRService()
        let interpretationService = SwedishSignInterpretationService()
        let analysisService = SignAnalysisService(ocrService: ocrService, interpretationService: interpretationService)
        let locationService = CLLocationService()
        self.init(analysisService: analysisService, locationService: locationService)
    }
    
    init(analysisService: AnalysisServiceProtocol, locationService: LocationServiceProtocol) {
        self.analysisService = analysisService
        self.locationService = locationService
    }
    
    // MARK: - Public Methods
    
    func onAppear() {
        locationService.requestAuthorization()
    }
    
    func didCapture(image: UIImage) {
        self.capturedImage = image
        processImage()
    }
    
    func clearAndRescan() {
        withAnimation {
            // **FIXED**: Corrected typo from 'capturedimage' to 'capturedImage'.
            capturedImage = nil
            viewState = .idle
        }
    }
    
    // MARK: - Private Logic
    
    private func processImage() {
        guard let image = capturedImage else {
            Logger.ui.error("processImage called but capturedImage is nil.")
            return
        }
        
        withAnimation { viewState = .processing }
        
        Task {
            do {
                let timeZone = await locationService.getTimeZone()
                let result = try await analysisService.analyze(image: image, at: Date(), in: timeZone)
                
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                    viewState = .success(result)
                }
            } catch {
                let errorMessage = "An unexpected error occurred during analysis: \(error.localizedDescription)"
                Logger.ui.error(errorMessage)
                withAnimation {
                    viewState = .failure(errorMessage)
                }
            }
        }
    }
}
