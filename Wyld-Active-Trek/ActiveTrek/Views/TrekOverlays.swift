import SwiftUI

// MARK: - A/10 · End trek — confirm (partial vs complete)

struct EndTrekDialog: View {
    let progressPercent: String
    let reachedEnd: Bool
    /// False on a GPS-only trail: there's no route end to reach, so both endings are offered plainly.
    var isRouteMapped = true
    let onKeepGoing: () -> Void
    let onComplete: () -> Void
    let onPartial: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
                .onTapGesture(perform: onKeepGoing)
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text("End this trek?").font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                    Text(!isRouteMapped
                         ? "Finishing saves your walk, time and finds as a completed trek. Partial treks don’t become a story card."
                         : reachedEnd
                         ? "You’ve reached the end of the mapped route. Finishing saves the trek with your route and finds."
                         : "You’ve covered \(progressPercent) and haven’t reached the top. Ending now saves it as a partial trek — partial treks don’t become a story card.")
                        .font(NewspaperFont.font(.footnote))
                        .foregroundStyle(WyldColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 18)

                option("Keep going", color: WyldColor.actionPrimaryText, weight: .semibold, action: onKeepGoing)
                if !isRouteMapped {
                    option("Finish trek", color: WyldColor.textPrimary, action: onComplete)
                    option("End as partial", color: WyldColor.actionPrimaryText, action: onPartial)
                } else if reachedEnd {
                    option("Finish trek", color: WyldColor.textPrimary, action: onComplete)
                } else {
                    option("I finished — mark complete", color: WyldColor.textPrimary, action: onComplete)
                    option("End as partial", color: WyldColor.actionPrimaryText, action: onPartial)
                }
            }
            .frame(width: 270)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .background(WyldColor.bgSurface.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.2), radius: 20, y: 8)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
        }
    }

    private func option(_ title: String, color: Color, weight: Font.Weight = .regular, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(NewspaperFont.font(.body).weight(weight))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(WyldColor.lineSeparator).frame(height: 0.5) }
    }
}

// MARK: - TM/03 · Checkpoint tapped

struct CheckpointPreviewCard: View {
    let checkpoint: Checkpoint
    let state: CheckpointState
    let quests: [Quest]
    let hasStarted: Bool
    let onQuest: (Quest) -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Checkpoint \(checkpoint.index) · \(stateLabel)").stampStyle(stateColor)
                    Text(checkpoint.name).font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
                }
                Spacer()
                closeButton(onClose)
            }
            Text(message).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(quests) { quest in
                Button { onQuest(quest) } label: { QuestRow(quest: quest) }
                    .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(WyldColor.lineSeparator, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 7, y: 8)
    }

    private var stateLabel: String {
        switch state {
        case .locked: "Locked"
        case .available: "Next up"
        case .completed: "Reached"
        }
    }

    private var stateColor: Color {
        switch state {
        case .locked: WyldColor.textTertiary
        case .available: WyldColor.statusWarning
        case .completed: WyldColor.statusSuccess
        }
    }

    private var message: String {
        switch state {
        case .locked where !hasStarted: "Checkpoints unlock when you reach them during a trek. Start the trek to begin."
        case .locked: "Reach the earlier checkpoints first — this one unlocks when you get there."
        case .available: "Your next checkpoint. It unlocks automatically when you arrive."
        case .completed: "You’ve been here on this trek."
        }
    }
}

// MARK: - TM/04 · Special location preview

struct SpecialPlacePreviewCard: View {
    let place: SpecialPlace
    let distanceText: String
    let onDetails: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Group {
                if let imageName = place.imageName {
                    Image(imageName).resizable().scaledToFill()
                } else {
                    WyldColor.bandViewpoint.overlay(Image(systemName: place.kind.systemImage).foregroundStyle(.white))
                }
            }
            .frame(width: 86, height: 104)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(place.kind.label).stampStyle(WyldColor.statusInfo)
                    Spacer()
                    Button(action: onDetails) {
                        HStack(spacing: 2) {
                            Text("Directions")
                            Image(systemName: "chevron.right").font(NewspaperFont.system(size: 10, weight: .bold))
                        }
                        .font(NewspaperFont.font(.subheadline).weight(.semibold))
                        .foregroundStyle(WyldColor.actionPrimaryText)
                    }
                    .buttonStyle(.plain)
                }
                Text(place.name).font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
                Text(place.summary).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary).lineLimit(2)
                Text(distanceText).font(WyldFont.mono).foregroundStyle(WyldColor.textPrimary).lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack {
                    Text(place.verification)
                        .font(NewspaperFont.font(.caption2))
                        .foregroundStyle(WyldColor.statusWarning)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(WyldColor.statusWarningSoft, in: Capsule())
                    Spacer()
                    closeButton(onClose)
                }
            }
        }
        .padding(12)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(WyldColor.lineSeparator, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 7, y: 8)
    }
}

private func closeButton(_ action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Image(systemName: "xmark")
            .font(NewspaperFont.system(size: 11, weight: .bold))
            .foregroundStyle(WyldColor.textSecondary)
            .frame(width: 30, height: 30)
            .background(WyldColor.fillSegmented, in: Circle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Close")
}

// MARK: - A/10p · Trek saved as partial / completed

struct TrekEndedView: View {
    let trail: Trail
    let session: TrekSession
    let findingsCount: Int
    let onDone: () -> Void
    var onResume: (() -> Void)?

    @State private var ringProgress = 0.0

    private var isPartial: Bool { session.status == .partial }
    private var duration: TimeInterval { session.accumulatedActiveSeconds }

    var body: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 40)
            ZStack {
                Circle().stroke(WyldColor.lineSeparator, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: ringProgress)
                    .stroke(isPartial ? Color(hex: 0xD4870F) : WyldColor.statusSuccess,
                            style: StrokeStyle(lineWidth: 10, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
                Text("\(Int((session.progressFraction * 100).rounded()))%")
                    .font(WyldFont.stat).foregroundStyle(WyldColor.textPrimary)
            }
            .frame(width: 92, height: 92)

            Text(isPartial ? "Saved as a partial trek" : "Trek complete")
                .font(WyldFont.title).foregroundStyle(WyldColor.textPrimary)
            Text(isPartial
                 ? "You covered \(Int((session.progressFraction * 100).rounded()))% of \(trail.destination) in \(WyldFormat.spokenDuration(duration)). Partial treks stay in My Journey with your route and finds, but they don’t earn a ticket. Finish the route next time to collect it."
                 : "You walked \(trail.name) in \(WyldFormat.spokenDuration(duration)). Your route and finds are saved to My Journey.")
                .font(NewspaperFont.font(.subheadline))
                .foregroundStyle(WyldColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)

            HStack(alignment: .top) {
                stat(WyldFormat.distance(session.distanceMeters), "Walked")
                Spacer()
                stat(WyldFormat.duration(duration), "Time")
                Spacer()
                stat("\(findingsCount)", "Finds kept")
            }
            .padding(16)
            .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer()

            VStack(spacing: 10) {
                Button(action: onDone) {
                    Text("Back to My Journey")
                        .stampStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(WyldColor.routeMain, in: Capsule())
                }
                if let onResume {
                    Button(action: onResume) {
                        Text("Resume trek")
                            .stampStyle(WyldColor.routeMain)
                            .frame(maxWidth: .infinity).frame(height: 48)
                            .background(WyldColor.bgRaised, in: Capsule())
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity)
        .background(WyldColor.bgBase.ignoresSafeArea())
        .onAppear {
            withAnimation(.easeOut(duration: 1.0).delay(0.2)) { ringProgress = session.progressFraction }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
            Text(label).font(NewspaperFont.font(.caption2)).foregroundStyle(WyldColor.textTertiary)
        }
    }
}
