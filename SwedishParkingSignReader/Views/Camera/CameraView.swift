//
//  CameraView.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-11.
//

import SwiftUI
import UIKit

/// A SwiftUI View that wraps the `CameraViewController`.
/// It uses a Coordinator to bridge the imperative delegate pattern of UIKit with SwiftUI.
struct CameraView: UIViewControllerRepresentable {
    
    /// A closure that the Coordinator calls when an image is captured.
    /// This is the modern, decoupled way to communicate from UIKit back to SwiftUI.
    var didCaptureImage: (UIImage) -> Void
    
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> CameraViewController {
        let cameraViewController = CameraViewController()
        cameraViewController.delegate = context.coordinator // The Coordinator handles all communication.
        return cameraViewController
    }

    func updateUIViewController(_ uiViewController: CameraViewController, context: Context) {
        // No updates needed from SwiftUI state changes for this simple view controller.
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Coordinator
    /// The Coordinator acts as the delegate for the `CameraViewController`.
    class Coordinator: NSObject, CameraViewControllerDelegate {
        let parent: CameraView

        init(_ parent: CameraView) {
            self.parent = parent
        }

        func cameraViewController(_ controller: CameraViewController, didCapture image: UIImage) {
            parent.didCaptureImage(image)
            parent.dismiss()
        }
        
        func cameraViewControllerDidCancel(_ controller: CameraViewController) {
            parent.dismiss()
        }
    }
}
