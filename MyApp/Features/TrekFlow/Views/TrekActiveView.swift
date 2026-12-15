import SwiftUI

// The active trek screen (A/02): map, live stats, quests panel, pause and end trek.
struct TrekActiveView: View {
    let run: TrekRun
    let location: LocationPermission
    @Binding var path: [TrekFlowRoute]
    let onExit: (TrekFlowExit) -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mode = 0
    @State private var panelHeight: CGFloat = TrekQuestPanel.collapsed
    @State private var camera: TrekCameraRequest?
    @State private var submitted: TrekFinding?
    @State private var showsEndAlert = false
    @State private var showsLeaveConfirm = false

    // How open the quests panel is, from 0 (closed) to 1 (open). Fades the stats card.
    private var progress: CGFloat {
        let p = (panelHeight - TrekQuestPanel.collapsed) / (TrekQuestPanel.expanded - TrekQuestPanel.collapsed)
        return min(1, max(0, p))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            TrekMapCanvas(image: "Journey/map-active-visapur", isMoving: !run.isPaused)

            JourneyCircleButton(systemImage: "chevron.left", size: 44, fill: .white.opacity(0.72),
                                tint: JourneyStyle.mapText, label: "Leave trek") { showsLeaveConfirm = true }
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(58))
            MapControlsColumn()
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.top, JourneyStyle.y(120))
            statusArea
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(112))

            // Tabs + stats card sit 12 pt above the collapsed panel; they fade and lift as it opens.
            VStack(alignment: .leading, spacing: 10) {
                Spacer()
                if !run.crew.isEmpty { modeSwitch }
                if mode == 0 || run.crew.isEmpty { statsCard } else { groupCard }
                Color.clear.frame(height: TrekQuestPanel.collapsed + 2)
            }
            .ignoresSafeArea(edges: .bottom)
            .opacity(1 - progress)
            .offset(y: -12 * progress)
            .allowsHitTesting(progress < 0.5)

            TrekQuestPanel(run: run, height: $panelHeight,
                           onQuest: { camera = TrekCameraRequest(quest: $0) },
                           onAllQuests: { path.append(.allQuests) })

            if let submitted {
                TrekSubmittedCard(finding: submitted) { withAnimation(.spring(duration: 0.45)) { self.submitted = nil } }
                    .padding(.top, JourneyStyle.y(170))
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(2)
            }

            if showsEndAlert {
                TrekEndAlert(onKeepGoing: { withAnimation(.easeOut(duration: 0.2)) { showsEndAlert = false } },
                             onFinished: finish,
                             onPartial: { onExit(.partial) })
                    .transition(.opacity)
                    .zIndex(3)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .fullScreenCover(item: $camera) { request in
            TrekCaptureView(request: request, run: run, location: location) { finding in
                appState.findings.append(finding)
                run.findingIDs.append(finding.id)
                run.markSubmitted(questID: request.quest?.id)
                camera = nil
                showSubmitted(finding)
            }
        }
        .alert("Leave the trek?", isPresented: $showsLeaveConfirm) {
            Button("Leave", role: .destructive) { onExit(.leave) }
            Button("Stay", role: .cancel) {}
        } message: {
            Text("Tracking keeps running. You can come back from the pass.")
        }
        .onAppear { location.refreshLocation() }
        .sensoryFeedback(.selection, trigger: panelHeight == TrekQuestPanel.expanded)
    }

    // Status pill (GPS, paused) and the mode switch.
    @ViewBuilder private var statusArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle().fill(run.isPaused ? Color(hex: 0x6B6357) : Color(hex: 0x2E7A39)).frame(width: 8, height: 8)
                Text(run.isPaused ? "Paused · timer stopped · location off"
                     : location.isAuthorized ? "Tracking · GPS ±8 m · updated now" : "Location off · showing the trailhead")
                    .font(AppFont.system(size: 12))
                    .foregroundStyle(JourneyStyle.mapText)
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(.white, in: Capsule())
            .shadow(color: .black.opacity(0.1), radius: 6, y: 2)

            if run.isPaused {
                Text("Paused at \(TrekRun.format(run.elapsed(at: .now)))")
                    .font(.martian(12))
                    .foregroundStyle(JourneyStyle.mapText)
                    .frame(width: 168, height: 32)
                    .background(.white, in: Capsule())
                    .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeOut(duration: 0.25), value: run.isPaused)
    }

    // Trek / Group tabs.
    private var modeSwitch: some View {
        HStack(spacing: 0) {
            ForEach(Array(["Trek", "Group · \(run.crew.count + 1)"].enumerated()), id: \.offset) { i, title in
                Button { withAnimation(.snappy) { mode = i } } label: {
                    Text(title)
                        .font(AppFont.system(size: 14, weight: .semibold))
                        .foregroundStyle(mode == i ? .white : JourneyStyle.mapText)
                        .frame(width: 96, height: 34)
                        .background(mode == i ? JourneyStyle.forest : .clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(mode == i ? .isSelected : [])
            }
        }
        .padding(2)
        .frame(width: 196, height: 38)
        .background(.white, in: Capsule())
        .padding(.leading, 16)
    }

    // Live time, distance and climb, with Pause/Camera or Resume/End trek.
    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack(alignment: .top) {
                    stat("COMPLETE", "42%")
                    Spacer()
                    stat("ELAPSED", TrekRun.format(run.elapsed(at: context.date)))
                    Spacer()
                    stat("RETURN TO START", "~1h 10m")
                }
            }
            GeometryReader { geo in
                Capsule().fill(Color.black.opacity(0.08))
                    .overlay(alignment: .leading) { Capsule().fill(TrekColor.forest).frame(width: geo.size.width * 0.42) }
            }
            .frame(height: 5)
            Text("Return time is an estimate from your pace and the mapped route.")
                .font(AppFont.system(size: 12))
                .foregroundStyle(JourneyStyle.mapBody)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                if run.isPaused {
                    actionButton("Resume", "play.fill", fill: TrekColor.laterite, tint: .white) {
                        withAnimation(.snappy) { run.resume() }
                    }
                    actionButton("End trek", "stop", fill: Color(hex: 0xF6D9D3), tint: TrekColor.laterite) {
                        withAnimation(.easeOut(duration: 0.2)) { showsEndAlert = true }
                    }
                } else {
                    actionButton("Pause", "pause", fill: .black.opacity(0.05), tint: JourneyStyle.mapText) {
                        withAnimation(.snappy) { run.pause() }
                    }
                    actionButton("Camera", "camera", fill: .black.opacity(0.05), tint: JourneyStyle.mapText) {
                        camera = TrekCameraRequest(quest: nil)
                    }
                }
            }
        }
        .padding(16)
        .frame(width: 361, height: 188)
        .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 4)
        .frame(maxWidth: .infinity)
    }

    // Group view (sample data).
    private var groupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GROUP · SAMPLE POSITIONS").font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.mapBody)
            ForEach(Array(groupRows.enumerated()), id: \.offset) { _, row in
                let (name, status) = row
                HStack {
                    Text(name).font(AppFont.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Spacer()
                    Text(status).font(AppFont.system(size: 13)).foregroundStyle(JourneyStyle.mapBody)
                }
            }
        }
        .padding(16)
        .frame(width: 361, height: 188, alignment: .top)
        .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 4)
        .frame(maxWidth: .infinity)
    }

    // You, then each crew member with a sample status (at most four rows fit the card).
    private var groupRows: [(String, String)] {
        let statuses = ["120 m ahead", "With you", "80 m behind"]
        let others = run.crew.prefix(3).enumerated().map { i, member in (member.name, statuses[i % statuses.count]) }
        return [("You", "On the trail · sharing")] + others
    }

    // One stat: label and value.
    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.mapBody)
            Text(value).font(AppFont.system(size: 24, weight: .bold)).foregroundStyle(JourneyStyle.mapText).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    // A rounded button in the stats card.
    private func actionButton(_ title: String, _ symbol: String, fill: Color, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(AppFont.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(fill, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }

    // Shows "Finding submitted" for 4 seconds.
    private func showSubmitted(_ finding: TrekFinding) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.45)) { submitted = finding }
        Task {
            try? await Task.sleep(for: .seconds(4))
            if submitted?.id == finding.id {
                withAnimation(.spring(duration: 0.45)) { submitted = nil }
            }
        }
    }

    // "I finished": moves on to the review; there is no way back into the trek.
    private func finish() {
        showsEndAlert = false
        if run.isPaused { run.resume() }
        run.pause()
        run.stage = .review
    }
}
