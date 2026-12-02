import SwiftUI
import AVFoundation
import PhotosUI

// The phone camera for the trek. On the Simulator there is no camera, so it uses a sample photo.
@Observable
final class TrekCamera: NSObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private(set) var isLive = false
    private var completion: ((UIImage?) -> Void)?

    static let sample = UIImage(named: "Journey/trek-camera-sample")

    // Asks for camera access and starts the live picture (skipped on the Simulator).
    func start() async {
        #if targetEnvironment(simulator)
        return
        #else
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else { return }
        var allowed = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            allowed = await AVCaptureDevice.requestAccess(for: .video)
        }
        guard allowed, let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        session.sessionPreset = .photo
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        let session = session
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
                done.resume()
            }
        }
        isLive = true
        #endif
    }

    // Stops the camera when the screen closes.
    func stop() {
        guard isLive else { return }
        let session = session
        DispatchQueue.global(qos: .userInitiated).async { session.stopRunning() }
    }

    // Takes a photo; the Simulator returns the sample photo.
    func capture(_ completion: @escaping (UIImage?) -> Void) {
        guard isLive else { completion(Self.sample); return }
        self.completion = completion
        output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
    }

    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = photo.fileDataRepresentation()
        Task { @MainActor in
            self.completion?(data.flatMap(UIImage.init(data:)))
            self.completion = nil
        }
    }
}
