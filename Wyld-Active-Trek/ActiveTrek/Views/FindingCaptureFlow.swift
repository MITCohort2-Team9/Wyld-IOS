import SwiftUI
import PhotosUI
import UIKit
import CoreLocation

/// C/01 → C/05: capture (camera, or photo library where no camera exists),
/// preview, confirm with automatic context, submit.
struct FindingCaptureFlow: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss

    let vm: ActiveTrekViewModel
    let quest: Quest?

    @State private var image: UIImage?
    @State private var capturedAt = Date.now
    @State private var location: CLLocation?
    @State private var showCamera = FindingCaptureFlow.cameraAvailable
    @State private var pickerItem: PhotosPickerItem?
    @State private var findingType: String?
    @State private var note = ""
    @State private var awaitingLocation = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image {
                confirm(image)
            } else {
                captureFallback
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { captured in
                showCamera = false
                if let captured { accept(captured) } else if image == nil { dismiss() }
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let picked = UIImage(data: data) {
                    accept(picked)
                }
            }
        }
        .onChange(of: env.location.lastLocation) { _, newValue in
            guard awaitingLocation, let newValue, isUsable(newValue) else { return }
            location = newValue
            awaitingLocation = false
        }
        .onAppear { findingType = quest?.suggestedFindingType }
    }

    // MARK: C/01 without a camera (Simulator, some iPads)

    private static var cameraAvailable: Bool {
        #if DEBUG
        // UI tests can't drive the system camera; they use the Photos path instead.
        if ProcessInfo.processInfo.arguments.contains("-uiTestNoCamera") { return false }
        #endif
        return UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var captureFallback: some View {
        VStack(spacing: 0) {
            header
            Spacer()
            VStack(spacing: 14) {
                Image(systemName: "camera")
                    .font(NewspaperFont.system(size: 34, weight: .light))
                    .foregroundStyle(.white.opacity(0.8))
                Text("The camera isn’t available on this device.")
                    .font(NewspaperFont.font(.headline)).foregroundStyle(.white)
                Text("Choose a photo you’ve taken instead. Location and time are taken from now, when you add it.")
                    .font(NewspaperFont.font(.footnote)).foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Text("Choose from Photos")
                        .font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                        .padding(.horizontal, 24).frame(height: 48)
                        .background(.white, in: Capsule())
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(NewspaperFont.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(.black.opacity(0.35), in: Circle())
            }
            .accessibilityLabel("Close")
            if let quest {
                Label("Quest · \(quest.title)", systemImage: "flag")
                    .font(NewspaperFont.font(.footnote).weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(.black.opacity(0.45), in: Capsule())
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    // MARK: C/03 / C/05 confirm

    private func confirm(_ image: UIImage) -> some View {
        ZStack(alignment: .bottom) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.3).ignoresSafeArea())
                .accessibilityHidden(true)

            VStack { header; Spacer() }

            ScrollView {
                VStack(alignment: .center, spacing: 14) {
                    SheetGrabber()
                    HStack(spacing: 14) {
                        Image(uiImage: image)
                            .resizable().scaledToFill()
                            .frame(width: 88, height: 88)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(quest != nil ? "Suggested from quest" : "No confident suggestion").stampStyle()
                            Text(findingType ?? "New finding").font(WyldFont.title).foregroundStyle(WyldColor.textPrimary)
                            Menu {
                                ForEach(FindingType.allCases) { type in
                                    Button(type.rawValue) { findingType = type.rawValue }
                                }
                            } label: {
                                Label(findingType == nil ? "Choose type" : "Change", systemImage: "pencil")
                                    .font(NewspaperFont.font(.subheadline).weight(.semibold))
                                    .foregroundStyle(WyldColor.actionPrimaryText)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    FactList {
                        locationRow
                        FactRow(systemImage: "clock", label: "Captured", value: WyldFormat.capturedTime(capturedAt),
                                labelWidth: 70, verticalPadding: 9)
                        FactRow(systemImage: "point.topleft.down.to.point.bottomright.curvepath", label: "Trail",
                                value: trailLine, labelWidth: 70, verticalPadding: 9)
                        if let quest {
                            FactRow(systemImage: "flag", label: "Quest", value: quest.title, labelWidth: 70, verticalPadding: 9)
                        }
                    }

                    WyldTextField(placeholder: "Add a short note (optional)", text: $note)

                    if let errorMessage {
                        Text(errorMessage).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.actionPrimary)
                    }

                    PrimaryLedgeButton(title: "Submit Finding", action: submit)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: 500)
            .fixedSize(horizontal: false, vertical: true)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                    .fill(WyldColor.bgSurface)
                    .shadow(color: .black.opacity(0.18), radius: 12, y: -4)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
    }

    @ViewBuilder
    private var locationRow: some View {
        if let location {
            FactRow(systemImage: "location", label: "Location",
                    value: WyldFormat.coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
                        + " · ±\(Int(location.horizontalAccuracy.rounded())) m",
                    labelWidth: 70, verticalPadding: 9)
        } else {
            HStack(spacing: 10) {
                Image(systemName: "location").font(NewspaperFont.system(size: 12)).foregroundStyle(WyldColor.textSecondary).frame(width: 15)
                Text("Location").font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary).frame(width: 70, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(awaitingLocation ? "Finding your position…" : "Unavailable — Retry, or confirm the place later")
                        .font(NewspaperFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.statusWarning)
                    if !awaitingLocation {
                        Button("Retry") { retryLocation() }
                            .font(NewspaperFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.actionPrimaryText)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
        }
    }

    private var trailLine: String {
        var line = vm.trail.name
        if let index = quest?.checkpointIndex ?? vm.currentCheckpointIndex { line += " · Checkpoint \(index)" }
        return line
    }

    // MARK: Actions

    private func accept(_ picked: UIImage) {
        image = picked
        capturedAt = .now
        if let current = env.location.lastLocation, isUsable(current) {
            location = current
        } else {
            retryLocation()
        }
    }

    private func isUsable(_ fix: CLLocation) -> Bool {
        fix.horizontalAccuracy >= 0 && fix.horizontalAccuracy <= 65 && Date.now.timeIntervalSince(fix.timestamp) < 60
    }

    private func retryLocation() {
        guard env.location.isAuthorized else { return }
        awaitingLocation = true
        env.location.requestFreshLocation()
        Task {
            try? await Task.sleep(for: .seconds(12))
            awaitingLocation = false
        }
    }

    private func submit() {
        guard let image, let data = image.jpegData(compressionQuality: 0.82) else { return }
        do {
            try vm.submitFinding(FindingDraft(
                imageData: data, capturedAt: capturedAt, location: location,
                quest: quest, type: findingType, note: note
            ))
            dismiss()
        } catch {
            errorMessage = "Couldn’t save the photo on this phone. Check free storage and try again."
        }
    }
}

/// UIKit camera (provides the native C/02 preview: Retake / Use Photo).
struct CameraPicker: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void
        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}
