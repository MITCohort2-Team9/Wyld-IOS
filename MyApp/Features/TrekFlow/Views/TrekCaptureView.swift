import SwiftUI
import AVFoundation
import PhotosUI

// The trek camera: 05 Capture → 06 Retake / Use Photo → 07 Confirm sheet → Submit Finding.
// ✕ on any step closes the camera and goes back to the active trek unchanged.
struct TrekCaptureView: View {
    let request: TrekCameraRequest
    let run: TrekRun
    let location: LocationPermission
    let onSubmit: (TrekFinding) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // The live camera (a sample photo on the Simulator).
    @State private var camera = TrekCamera()
    // Step, photo, category and note.
    @State private var model = TrekCaptureViewModel()
    // White flash and shutter press, purely visual.
    @State private var flash = false
    @State private var shutterDown = false
    // The photo chosen with the Photos button, loaded below.
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            viewfinder
                .frame(width: 393, height: 524)
                .frame(maxWidth: .infinity)
                .clipped()
                .padding(.top, JourneyStyle.y(120))
                .overlay { if model.step == .confirm { Color.black.opacity(0.3).ignoresSafeArea() } }

            topBar.padding(.top, JourneyStyle.y(66))

            switch model.step {
            case .capture: captureControls
            case .review: reviewControls
            case .confirm: confirmSheet.transition(.move(edge: .bottom))
            }

            if flash { Color.white.ignoresSafeArea().allowsHitTesting(false) }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.1), value: model.step)
        .statusBarHidden(false)
        .preferredColorScheme(.dark)
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .onAppear {
            location.refreshLocation()
            model.prepare(for: request.quest)
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    model.didCapture(image)
                }
                pickerItem = nil
            }
        }
    }

    // The taken photo, the live camera, or the sample photo.
    @ViewBuilder private var viewfinder: some View {
        if let photo = model.photo, model.step != .capture {
            Image(uiImage: photo).resizable().scaledToFill()
        } else if camera.isLive {
            TrekCameraPreview(session: camera.session)
        } else if let sample = TrekCamera.sample {
            Image(uiImage: sample).resizable().scaledToFill()
        } else {
            Color(white: 0.12)
        }
    }

    // ✕ and the quest name.
    private var topBar: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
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
                .font(NewspaperFont.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(.black.opacity(0.45), in: Capsule())
            Spacer()
            Color.clear.frame(width: 54, height: 32)
        }
    }

    // Photos button and shutter.
    private var captureControls: some View {
        VStack(spacing: 0) {
            Label("Location attached · ±8 m", systemImage: "location")
                .font(NewspaperFont.system(size: 12, weight: .medium))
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
                .font(NewspaperFont.system(size: 11))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.bottom, 8)
        }
    }

    // Retake / Use Photo.
    private var reviewControls: some View {
        VStack {
            Spacer()
            HStack {
                Button("Retake") {
                    model.retake()
                }
                Spacer()
                Button("Use Photo") { model.usePhoto() }
                    .fontWeight(.semibold)
            }
            .font(NewspaperFont.system(size: 17))
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
            .padding(.bottom, 92)
        }
    }

    // The white sheet with the photo, category, details, note and Submit.
    private var confirmSheet: some View {
        VStack {
            Spacer()
            VStack(alignment: .leading, spacing: 14) {
                Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5).frame(maxWidth: .infinity)
                HStack(alignment: .top, spacing: 14) {
                    Group {
                        if let photo = model.photo { Image(uiImage: photo).resizable().scaledToFill() } else { Color.gray }
                    }
                    .frame(width: 88, height: 88)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(request.quest == nil ? "CHOOSE A CATEGORY" : "SUGGESTED FROM QUEST")
                            .font(.martian(11)).foregroundStyle(JourneyStyle.mapBody)
                        Text(model.kind).font(NewspaperFont.system(size: 20, weight: .bold)).foregroundStyle(JourneyStyle.mapText)
                        Menu {
                            ForEach(model.kinds, id: \.self) { option in Button(option) { model.kind = option } }
                        } label: {
                            Label("Change", systemImage: "pencil")
                                .font(NewspaperFont.system(size: 15, weight: .semibold))
                                .foregroundStyle(TrekColor.laterite)
                        }
                    }
                }
                VStack(spacing: 0) {
                    infoRow("location", "Location", location.coordinateText)
                    infoRow("clock", "Captured", "Today, \(model.capturedAt.formatted(date: .omitted, time: .shortened))")
                    infoRow("point.topleft.down.to.point.bottomright.curvepath", "Trail", "\(run.pass.trek.name) Trail · Checkpoint 2")
                    if let quest = request.quest { infoRow("flag", "Quest", quest.title) }
                }
                .padding(.horizontal, 14)
                .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                TextField("Add a short note (optional)", text: $model.note)
                    .font(NewspaperFont.system(size: 15))
                    .foregroundStyle(JourneyStyle.mapText)
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.black.opacity(0.08)))
                JourneyCapsuleButton(title: "Submit Finding", height: 56, fill: TrekColor.laterite,
                                     font: NewspaperFont.system(size: 17, weight: .semibold), action: submit)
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

    // One line in the details card (icon, label, value).
    private func infoRow(_ symbol: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol).font(NewspaperFont.system(size: 13)).foregroundStyle(Color(hex: 0x6B6357)).frame(width: 18)
            Text(label).font(NewspaperFont.system(size: 13)).foregroundStyle(Color(hex: 0x6B6357)).frame(width: 70, alignment: .leading)
            Text(value).font(NewspaperFont.system(size: 13, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    // Flashes the screen and takes the photo.
    private func shoot() {
        withAnimation(.linear(duration: 0.05)) { flash = true }
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeOut(duration: 0.1)) { flash = false }
        }
        camera.capture { image in
            guard let image else { return }
            model.didCapture(image)
        }
    }

    // Sends the finding back to the active trek.
    private func submit() {
        guard let finding = model.makeFinding(questTitle: request.quest?.title, coordinate: location.coordinateText) else { return }
        onSubmit(finding)
    }
}

// Shutter press: shrinks to 0.92 while held.
private struct ShutterStyle: ButtonStyle {
    @Binding var isDown: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                withAnimation(.easeOut(duration: 0.12)) { isDown = pressed }
            }
    }
}
