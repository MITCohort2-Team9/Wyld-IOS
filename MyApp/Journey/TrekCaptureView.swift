import SwiftUI
import AVFoundation
import PhotosUI

/// Live camera for the trek (AVFoundation). On a device without a camera (the Simulator) it reports
/// `isLive == false` and "captures" the Figma sample photo instead.
@Observable
final class TrekCamera: NSObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private(set) var isLive = false
    private var completion: ((UIImage?) -> Void)?

    static let sample = UIImage(named: "Journey/trek-camera-sample")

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

    func stop() {
        guard isLive else { return }
        let session = session
        DispatchQueue.global(qos: .userInitiated).async { session.stopRunning() }
    }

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

/// AVCaptureVideoPreviewLayer in SwiftUI.
struct TrekCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

/// 05 Capture → 06 Retake / Use Photo → 07 Confirm sheet → Submit Finding.
/// ✕ on any step closes the camera and returns to the active trek unchanged.
struct TrekCaptureView: View {
    let request: TrekCameraRequest
    let run: TrekRun
    let location: LocationPermission
    let onSubmit: (TrekFinding) -> Void

    enum Step { case capture, review, confirm }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var camera = TrekCamera()
    @State private var step: Step = .capture
    @State private var photo: UIImage?
    @State private var capturedAt = Date.now
    @State private var flash = false
    @State private var shutterDown = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var kind = ""
    @State private var note = ""

    private let kinds = ["Trail junction", "Viewpoint", "Plant", "Bird", "Other"]

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            viewfinder
                .frame(width: 393, height: 524)
                .frame(maxWidth: .infinity)
                .clipped()
                .padding(.top, JourneyStyle.y(120))
                .overlay { if step == .confirm { Color.black.opacity(0.3).ignoresSafeArea() } }

            topBar.padding(.top, JourneyStyle.y(66))

            switch step {
            case .capture: captureControls
            case .review: reviewControls
            case .confirm: confirmSheet.transition(.move(edge: .bottom))
            }

            if flash { Color.white.ignoresSafeArea().allowsHitTesting(false) }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.1), value: step)
        .statusBarHidden(false)
        .preferredColorScheme(.dark)
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .onAppear {
            location.refreshLocation()
            kind = request.quest?.suggestedKind ?? "Other"
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    photo = image
                    capturedAt = .now
                    step = .review
                }
                pickerItem = nil
            }
        }
    }

    // MARK: Pieces

    @ViewBuilder private var viewfinder: some View {
        if let photo, step != .capture {
            Image(uiImage: photo).resizable().scaledToFill()
        } else if camera.isLive {
            TrekCameraPreview(session: camera.session)
        } else if let sample = TrekCamera.sample {
            Image(uiImage: sample).resizable().scaledToFill()
        } else {
            Color(white: 0.12)
        }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(.black.opacity(0.35), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close camera")
            .padding(.leading, 10)
            Spacer()
            Label(request.quest.map { "Quest · \($0.title)" } ?? "Log a find", systemImage: "flag")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(.black.opacity(0.45), in: Capsule())
            Spacer()
            Color.clear.frame(width: 54, height: 32)
        }
    }

    private var captureControls: some View {
        VStack(spacing: 0) {
            Label("Location attached · ±8 m", systemImage: "location")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 178, height: 28)
                .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .padding(.top, JourneyStyle.y(600))
            ZStack {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Group {
                        if let last = TrekCamera.sample {
                            Image(uiImage: last).resizable().scaledToFill()
                        } else {
                            Color.gray
                        }
                    }
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .accessibilityLabel("Choose from Photos")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 40)

                Button(action: shoot) {
                    ZStack {
                        Circle().stroke(.white, lineWidth: 4).frame(width: 78, height: 78)
                        Circle().fill(.white).frame(width: 64, height: 64)
                    }
                    .scaleEffect(shutterDown ? 0.92 : 1)
                }
                .buttonStyle(ShutterStyle(isDown: $shutterDown))
                .accessibilityLabel("Take photo")
            }
            .padding(.top, 72)
            Spacer()
            Text("Capture first — add the details after.")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.bottom, 8)
        }
    }

    private var reviewControls: some View {
        VStack {
            Spacer()
            HStack {
                Button("Retake") {
                    photo = nil
                    step = .capture
                }
                Spacer()
                Button("Use Photo") { step = .confirm }
                    .fontWeight(.semibold)
            }
            .font(.system(size: 17))
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
            .padding(.bottom, 92)
        }
    }

    private var confirmSheet: some View {
        VStack {
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5).frame(maxWidth: .infinity)
                HStack(alignment: .top, spacing: 14) {
                    Group {
                        if let photo { Image(uiImage: photo).resizable().scaledToFill() } else { Color.gray }
                    }
                    .frame(width: 88, height: 88)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(request.quest == nil ? "CHOOSE A CATEGORY" : "SUGGESTED FROM QUEST")
                            .font(.martian(11)).foregroundStyle(JourneyStyle.mapBody)
                        Text(kind).font(.system(size: 20, weight: .bold)).foregroundStyle(JourneyStyle.mapText)
                        Menu {
                            ForEach(kinds, id: \.self) { option in Button(option) { kind = option } }
                        } label: {
                            Label("Change", systemImage: "pencil")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(TrekColor.laterite)
                        }
                    }
                }
                VStack(spacing: 0) {
                    infoRow("location", "Location", location.coordinateText)
                    infoRow("clock", "Captured", "Today, \(capturedAt.formatted(date: .omitted, time: .shortened))")
                    infoRow("point.topleft.down.to.point.bottomright.curvepath", "Trail", "\(run.pass.trek.name) Trail · Checkpoint 2")
                    if let quest = request.quest { infoRow("flag", "Quest", quest.title) }
                }
                .padding(.horizontal, 14)
                .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                TextField("Add a short note (optional)", text: $note)
                    .font(.system(size: 15))
                    .foregroundStyle(JourneyStyle.mapText)
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.black.opacity(0.08)))
                JourneyCapsuleButton(title: "Submit Finding", height: 56, fill: TrekColor.laterite,
                                     font: .system(size: 17, weight: .semibold), action: submit)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .background(
                JourneyStyle.sheet
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                    .ignoresSafeArea(edges: .bottom)
            )
            .environment(\.colorScheme, .light)
        }
    }

    private func infoRow(_ symbol: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol).font(.system(size: 13)).foregroundStyle(Color(hex: 0x6B6357)).frame(width: 18)
            Text(label).font(.system(size: 13)).foregroundStyle(Color(hex: 0x6B6357)).frame(width: 70, alignment: .leading)
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    // MARK: Actions

    private func shoot() {
        withAnimation(.linear(duration: 0.05)) { flash = true }
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeOut(duration: 0.1)) { flash = false }
        }
        camera.capture { image in
            guard let image else { return }
            photo = image
            capturedAt = .now
            step = .review
        }
    }

    private func submit() {
        guard let photo else { return }
        onSubmit(TrekFinding(image: photo, kind: kind, note: note, questTitle: request.quest?.title,
                             coordinate: location.coordinateText, capturedAt: capturedAt))
    }
}

/// Shutter press: scale 0.92 while held.
private struct ShutterStyle: ButtonStyle {
    @Binding var isDown: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                withAnimation(.easeOut(duration: 0.12)) { isDown = pressed }
            }
    }
}
