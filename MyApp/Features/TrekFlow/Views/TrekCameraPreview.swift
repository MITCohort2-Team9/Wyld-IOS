import SwiftUI
import AVFoundation
import PhotosUI

// AVCaptureVideoPreviewLayer in SwiftUI.
struct TrekCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    // Connects the live camera to the view.
    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    // A view whose layer shows the camera picture.
    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
