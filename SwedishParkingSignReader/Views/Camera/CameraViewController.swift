//
//  CameraViewController.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-11.
//

import UIKit
import AVFoundation

// MARK: - Delegate Protocol
/// A delegate protocol to notify when an image has been captured or the process was cancelled.
/// This decouples the view controller from any specific ViewModel or data flow.
protocol CameraViewControllerDelegate: AnyObject {
    func cameraViewController(_ controller: CameraViewController, didCapture image: UIImage)
    func cameraViewControllerDidCancel(_ controller: CameraViewController)
}

// MARK: - View Controller
/// A UIViewController responsible for one thing: managing the camera and capturing a single photo.
class CameraViewController: UIViewController {
    
    // MARK: - Properties
    weak var delegate: CameraViewControllerDelegate?
    
    private let captureSession = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    // MARK: - UI Elements
    private let captureButton: UIButton = {
        let button = UIButton(type: .system)
        let imageConfig = UIImage.SymbolConfiguration(pointSize: 32, weight: .bold)
        let image = UIImage(systemName: "camera.circle.fill", withConfiguration: imageConfig)
        button.setImage(image, for: .normal)
        button.tintColor = .white
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let cancelButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Cancel", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        button.tintColor = .white
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let mockImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.backgroundColor = .black
        imageView.image = UIImage(named: "mock_sample")
        return imageView
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupUI()
        checkCameraPermissions()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession.startRunning()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        captureSession.stopRunning()
    }
    
    // MARK: - Setup
    private func setupUI() {
        view.addSubview(captureButton)
        view.addSubview(cancelButton)
        
        captureButton.addTarget(self, action: #selector(capturePhotoTapped), for: .touchUpInside)
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        
        NSLayoutConstraint.activate([
            captureButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            captureButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            
            cancelButton.centerYAnchor.constraint(equalTo: captureButton.centerYAnchor),
            cancelButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 30)
        ])
    }
    
    private func checkCameraPermissions() {
        #if targetEnvironment(simulator)
        setupForSimulator()
        #else
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: setupCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async { granted ? self?.setupCamera() : self?.handlePermissionError() }
            }
        default: handlePermissionError()
        }
        #endif
    }
    
    private func setupCamera() {
        guard let captureDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else { return }
        do {
            let input = try AVCaptureDeviceInput(device: captureDevice)
            captureSession.beginConfiguration()
            captureSession.sessionPreset = .photo
            if captureSession.canAddInput(input) { captureSession.addInput(input) }
            if captureSession.canAddOutput(photoOutput) { captureSession.addOutput(photoOutput) }
            captureSession.commitConfiguration()
            
            previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
            previewLayer!.videoGravity = .resizeAspectFill
            view.layer.insertSublayer(previewLayer!, at: 0)
        } catch {
            handlePermissionError()
        }
    }
    
    private func setupForSimulator() {
        view.addSubview(mockImageView)
        view.sendSubviewToBack(mockImageView)
        NSLayoutConstraint.activate([
            mockImageView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            mockImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mockImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mockImageView.bottomAnchor.constraint(equalTo: captureButton.topAnchor, constant: -20)
        ])
    }

    // MARK: - Actions
    @objc private func capturePhotoTapped() {
        #if targetEnvironment(simulator)
        if let image = UIImage(named: "mock_sample") { delegate?.cameraViewController(self, didCapture: image) }
        else { delegate?.cameraViewControllerDidCancel(self) }
        #else
        photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        #endif
    }
    
    @objc private func cancelTapped() {
        delegate?.cameraViewControllerDidCancel(self)
    }
    
    private func handlePermissionError() {
        DispatchQueue.main.async { self.delegate?.cameraViewControllerDidCancel(self) }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate
extension CameraViewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let imageData = photo.fileDataRepresentation(), let image = UIImage(data: imageData) else {
            delegate?.cameraViewControllerDidCancel(self)
            return
        }
        delegate?.cameraViewController(self, didCapture: image)
    }
}
