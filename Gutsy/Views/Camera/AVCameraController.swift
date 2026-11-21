import AVFoundation
import UIKit
internal import Combine

/// Owns the live AVCaptureSession: permission, session lifecycle, photo capture,
/// and front/back flip. Pure engine, no SwiftUI — CameraPreviewView (rendering)
/// and CustomCameraView (UI) both stay simple by not touching AVFoundation directly.
@MainActor
final class AVCameraController: NSObject, ObservableObject {
    enum PermissionState {
        case notDetermined, authorized, denied
    }

    @Published private(set) var permissionState: PermissionState = .notDetermined

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.gutsy.camera.session")
    private var isConfigured = false
    private var onCapture: ((UIImage) -> Void)?

    override init() {
        super.init()
        session.sessionPreset = .photo
    }

    // MARK: - Permission + lifecycle

    func checkPermissionAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionState = .authorized
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    self?.permissionState = granted ? .authorized : .denied
                    if granted { self?.startSession() }
                }
            }
        default: // .denied, .restricted
            permissionState = .denied
        }
    }

    private func startSession() {
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.configureSessionIfNeeded()
            self.session.startRunning()
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    private func configureSessionIfNeeded() {
        guard !isConfigured else { return }
        session.beginConfiguration()
        defer { session.commitConfiguration(); isConfigured = true }

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }
        session.addInput(input)

        guard session.canAddOutput(photoOutput) else { return }
        session.addOutput(photoOutput)
    }

    // MARK: - Flip camera

    func flipCamera() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            let currentPosition = (self.session.inputs.first as? AVCaptureDeviceInput)?.device.position ?? .back
            let newPosition: AVCaptureDevice.Position = currentPosition == .back ? .front : .back

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: newPosition),
                  let newInput = try? AVCaptureDeviceInput(device: device) else { return }

            self.session.beginConfiguration()
            if let currentInput = self.session.inputs.first as? AVCaptureDeviceInput {
                self.session.removeInput(currentInput)
            }
            if self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
            }
            self.session.commitConfiguration()
        }
    }

    // MARK: - Capture

    func capturePhoto(completion: @escaping (UIImage) -> Void) {
        onCapture = completion
        sessionQueue.async { [weak self] in
            guard let self else { return }
            let settings = AVCapturePhotoSettings()
            // Portrait only — matches the app's capture flow elsewhere. If Gutsy ever
            // supports rotating the capture UI, this should move to
            // AVCaptureDevice.RotationCoordinator instead of a fixed angle.
            if let connection = self.photoOutput.connection(with: .video),
               connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension AVCameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                  didFinishProcessingPhoto photo: AVCapturePhoto,
                                  error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        Task { @MainActor [weak self] in
            self?.onCapture?(image)
        }
    }
}
