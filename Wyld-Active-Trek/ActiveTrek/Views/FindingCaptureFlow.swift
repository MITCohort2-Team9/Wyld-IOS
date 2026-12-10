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
    // Nature record
    @State private var category: NatureCategory?
    @State private var species: SpeciesInfo?
    @State private var detail: String?
    @State private var count = 1
    @State private var confidence: IDConfidence = .likely
    @State private var showSpeciesPicker = false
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
        .onAppear {
            findingType = quest?.suggestedFindingType
            if findingType == FindingType.wildlife.rawValue { findingType = nil }
        }
        .sheet(isPresented: $showSpeciesPicker) {
            if let category {
                SpeciesPickerSheet(category: category) { picked in
                    species = picked
                }
                .presentationDetents([.large])
            }
        }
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
                    .font(AppFont.system(size: 34, weight: .light))
                    .foregroundStyle(.white.opacity(0.8))
                Text("The camera isn’t available on this device.")
                    .font(AppFont.font(.headline)).foregroundStyle(.white)
                Text("Choose a photo you’ve taken instead. Location and time are taken from now, when you add it.")
                    .font(AppFont.font(.footnote)).foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Text("Choose from Photos")
                        .font(AppFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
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
                    .font(AppFont.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(.black.opacity(0.35), in: Circle())
            }
            .accessibilityLabel("Close")
            if let quest {
                Label("Quest · \(quest.title)", systemImage: "flag")
                    .font(AppFont.font(.footnote).weight(.semibold))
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
                            Text(quest != nil ? "Suggested from quest" : "What did you find?").stampStyle()
                            Text(title).font(WyldFont.title).foregroundStyle(WyldColor.textPrimary)
                                .lineLimit(2).minimumScaleFactor(0.8)
                            if let species {
                                Text(species.scientificName)
                                    .font(AppFont.font(.footnote).italic())
                                    .foregroundStyle(WyldColor.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    kindPicker

                    if let category {
                        natureFields(category)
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

                    WyldTextField(placeholder: category?.isLiving == true
                                  ? "Anything else? Size, colour, sound (optional)"
                                  : "Add a short note (optional)", text: $note)

                    if let errorMessage {
                        Text(errorMessage).font(AppFont.font(.footnote)).foregroundStyle(WyldColor.actionPrimary)
                    }

                    PrimaryLedgeButton(title: "Submit Finding", action: submit)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: 640)
            .fixedSize(horizontal: false, vertical: true)
            .background(
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                    .fill(WyldColor.bgSurface)
                    .shadow(color: .black.opacity(0.18), radius: 12, y: -4)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
    }

    // MARK: Nature record

    private var title: String {
        if let species { return species.commonName }
        if let category {
            if !category.isLiving, let detail { return detail }
            return category.rawValue
        }
        return findingType ?? "New finding"
    }

    /// Nature kinds first; trail features (viewpoint, junction…) under "Something else".
    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Kind").stampStyle()
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(NatureCategory.allCases) { c in
                        ChoiceChip(title: c.rawValue, systemImage: c.systemImage, isSelected: category == c) {
                            withAnimation(.snappy) { select(c) }
                        }
                    }
                    Menu {
                        ForEach(FindingType.allCases.filter { ![.wildlife, .plant, .water].contains($0) }) { type in
                            Button(type.rawValue) {
                                withAnimation(.snappy) {
                                    category = nil; species = nil; detail = nil
                                    findingType = type.rawValue
                                }
                            }
                        }
                    } label: {
                        ChoiceChip(title: category == nil && findingType != nil ? findingType! : "Something else",
                                   systemImage: "ellipsis", isSelected: category == nil && findingType != nil) {}
                            .allowsHitTesting(false)
                    }
                }
                .padding(.vertical, 1)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -20)
            .contentMargins(.horizontal, 20, for: .scrollContent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func select(_ c: NatureCategory) {
        guard category != c else { return }
        category = c
        findingType = c.findingType.rawValue
        if species?.category != c { species = nil }
        if let detail, !c.details.contains(detail) { self.detail = nil }
        count = 1
    }

    @ViewBuilder
    private func natureFields(_ category: NatureCategory) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if category.isLiving {
                Button { showSpeciesPicker = true } label: {
                    HStack(spacing: 10) {
                        Image(systemName: species == nil ? "magnifyingglass" : "checkmark.circle.fill")
                            .font(AppFont.system(size: 15, weight: .semibold))
                            .foregroundStyle(species == nil ? WyldColor.textSecondary : WyldColor.statusSuccess)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(species?.commonName ?? "Name it")
                                .font(AppFont.font(.subheadline).weight(.semibold))
                                .foregroundStyle(WyldColor.textPrimary)
                            Text(species == nil ? "Not sure is fine — a clear photo is still useful" : "Tap to change")
                                .font(AppFont.font(.caption))
                                .foregroundStyle(WyldColor.textSecondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(AppFont.system(size: 12, weight: .semibold))
                            .foregroundStyle(WyldColor.textTertiary)
                    }
                    .padding(12)
                    .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(WyldColor.lineSeparator, lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if species != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("How sure are you?").stampStyle()
                        Picker("How sure are you?", selection: $confidence) {
                            ForEach(IDConfidence.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }

            if category.isCountable {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("How many?").font(AppFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                        Text("Your best count").font(AppFont.font(.caption)).foregroundStyle(WyldColor.textSecondary)
                    }
                    Spacer()
                    Text("\(count)")
                        .font(AppFont.font(.title3).weight(.bold).monospacedDigit())
                        .foregroundStyle(WyldColor.textPrimary)
                        .frame(minWidth: 28)
                    Stepper("How many?", value: $count, in: 1...999)
                        .labelsHidden()
                }
                .padding(12)
                .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(WyldColor.lineSeparator, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(category.isLiving ? "What was it doing?" : "What is it?").stampStyle()
                FlowChips(items: category.details, selection: $detail)
            }

            if species?.isSensitive == true {
                Label("This species is at risk from hunting or collecting. Its exact spot stays on your phone and won't be shown to others.",
                      systemImage: "lock.shield")
                    .font(AppFont.font(.footnote))
                    .foregroundStyle(WyldColor.statusWarning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .transition(.opacity)
    }

    @ViewBuilder
    private var locationRow: some View {
        if let location {
            FactRow(systemImage: "location", label: "Location",
                    value: WyldFormat.coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
                        + " · ±\(Int(location.horizontalAccuracy.rounded())) m"
                        + (location.verticalAccuracy >= 0 ? " · \(Int(location.altitude.rounded())) m high" : ""),
                    labelWidth: 70, verticalPadding: 9)
        } else {
            HStack(spacing: 10) {
                Image(systemName: "location").font(AppFont.system(size: 12)).foregroundStyle(WyldColor.textSecondary).frame(width: 15)
                Text("Location").font(AppFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary).frame(width: 70, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(awaitingLocation ? "Finding your position…" : "Unavailable — Retry, or confirm the place later")
                        .font(AppFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.statusWarning)
                    if !awaitingLocation {
                        Button("Retry") { retryLocation() }
                            .font(AppFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.actionPrimaryText)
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
                quest: quest, type: findingType, note: note,
                category: category, species: species, detail: detail,
                count: category?.isCountable == true ? count : nil,
                confidence: confidence
            ))
            dismiss()
        } catch {
            errorMessage = "Couldn’t save the photo on this phone. Check free storage and try again."
        }
    }
}

/// Detail choices that wrap onto several lines. Tap again to clear.
private struct FlowChips: View {
    let items: [String]
    @Binding var selection: String?

    var body: some View {
        WrapLayout(spacing: 8) {
            ForEach(items, id: \.self) { item in
                ChoiceChip(title: item, isSelected: selection == item) {
                    withAnimation(.snappy) { selection = selection == item ? nil : item }
                }
            }
        }
    }
}

/// Lays children out in rows, wrapping to the next row when one is full.
struct WrapLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxX, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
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
