import SwiftUI

/// What the trek camera was opened for: a quest ("Quest · Map an unclear junction") or a free find.
struct TrekCameraRequest: Identifiable {
    let id = UUID()
    let quest: TrekQuestItem?
}

/// 03 Active trek (A/02) with the quest panel (04), pause (09), end alert (10) and the
/// "Finding submitted" card (08).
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

    /// 0 = collapsed, 1 = expanded; drives the fade of the stats card and tabs.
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
                modeSwitch
                if mode == 0 { statsCard } else { groupCard }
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

    // MARK: Pieces

    @ViewBuilder private var statusArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle().fill(run.isPaused ? Color(hex: 0x6B6357) : Color(hex: 0x2E7A39)).frame(width: 8, height: 8)
                Text(run.isPaused ? "Paused · timer stopped · location off"
                     : location.isAuthorized ? "Tracking · GPS ±8 m · updated now" : "Location off · sample position")
                    .font(.system(size: 12))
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

    private var modeSwitch: some View {
        HStack(spacing: 0) {
            ForEach(Array(["Trek", "Group · 4"].enumerated()), id: \.offset) { i, title in
                Button { withAnimation(.snappy) { mode = i } } label: {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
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
                .font(.system(size: 12))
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

    private var groupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GROUP · SAMPLE").font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.mapBody)
            ForEach([("You", "On the trail · sharing"), ("Aarav", "120 m ahead"), ("Neha", "With you"), ("Rohan", "Not sharing")], id: \.0) { name, status in
                HStack {
                    Text(name).font(.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Spacer()
                    Text(status).font(.system(size: 13)).foregroundStyle(JourneyStyle.mapBody)
                }
            }
        }
        .padding(16)
        .frame(width: 361, height: 188, alignment: .top)
        .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 4)
        .frame(maxWidth: .infinity)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.mapBody)
            Text(value).font(.system(size: 24, weight: .bold)).foregroundStyle(JourneyStyle.mapText).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func actionButton(_ title: String, _ symbol: String, fill: Color, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(fill, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }

    // MARK: Behaviour

    private func showSubmitted(_ finding: TrekFinding) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.45)) { submitted = finding }
        Task {
            try? await Task.sleep(for: .seconds(4))
            if submitted?.id == finding.id {
                withAnimation(.spring(duration: 0.45)) { submitted = nil }
            }
        }
    }

    /// "I finished — mark complete": the stack is replaced by the review (no way back into the trek).
    private func finish() {
        showsEndAlert = false
        if run.isPaused { run.resume() }
        run.pause()
        run.stage = .review
    }
}

// MARK: - 04 Quest panel

/// A draggable panel with two detents (129 / 416 pt) that follows the finger 1:1, rubber-bands past
/// both ends and snaps to the nearer detent from the projected end with spring(0.42, 0.86).
struct TrekQuestPanel: View {
    static let collapsed: CGFloat = 129
    static let expanded: CGFloat = 416

    let run: TrekRun
    @Binding var height: CGFloat
    let onQuest: (TrekQuestItem) -> Void
    let onAllQuests: () -> Void

    @State private var dragStart: CGFloat?

    private var isExpanded: Bool { height > (Self.collapsed + Self.expanded) / 2 }
    private var awaiting: Int { 1 + run.quests.filter { $0.status == .submitted }.count }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            panel
                .frame(height: height, alignment: .top)
                .frame(maxWidth: .infinity)
                .background(
                    JourneyStyle.sheet
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.12), radius: 12, y: -2)
                )
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .contentShape(Rectangle())
                .gesture(drag)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color(hex: 0x6B6357).opacity(0.45)).frame(width: 36, height: 5)
                .padding(.top, 8)
                .accessibilityHidden(true)
            HStack(spacing: 10) {
                Image(systemName: "flag")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(TrekColor.purple)
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0xE9DFF5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Quests").font(.anek(20)).foregroundStyle(JourneyStyle.mapText)
                Spacer()
                Text("40% complete").font(.martian(12)).foregroundStyle(TrekColor.purple)
                Button { snap(to: isExpanded ? Self.collapsed : Self.expanded, velocity: 0) } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(JourneyStyle.mapText)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .frame(width: 32, height: 32)
                        .background(JourneyStyle.mapText.opacity(0.07), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Collapse quests" : "Expand quests")
            }
            .padding(.top, 8)
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xD8CFBF))
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3).fill(TrekColor.purple).frame(width: geo.size.width * 0.4)
                    }
            }
            .frame(height: 6)
            .padding(.top, 10)
            Text("2 of 5 completed · \(awaiting) awaiting review")
                .font(.system(size: 13))
                .foregroundStyle(JourneyStyle.mapBody)
                .padding(.top, 6)

            VStack(spacing: 0) {
                ForEach(run.quests) { quest in
                    Rectangle().fill(TrekColor.line).frame(height: 0.5)
                    questRow(quest)
                }
                Rectangle().fill(TrekColor.line).frame(height: 0.5)
                Button(action: onAllQuests) {
                    Text("All 5 quests")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(TrekColor.laterite)
                        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 20)
    }

    private func questRow(_ quest: TrekQuestItem) -> some View {
        Button { onQuest(quest) } label: {
            HStack(alignment: .center, spacing: 12) {
                Circle().fill(Color(hex: quest.dot)).frame(width: 9, height: 9)
                VStack(alignment: .leading, spacing: 3) {
                    Text(quest.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Text(quest.line).font(.system(size: 13)).foregroundStyle(JourneyStyle.mapBody).lineLimit(1)
                    Text(quest.statusText)
                        .font(.martian(11))
                        .foregroundStyle(quest.status == .submitted ? Color(hex: 0xB7791F) : JourneyStyle.mapText)
                }
                Spacer(minLength: 0)
                if !quest.isLocked {
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(JourneyStyle.mapBody)
                }
            }
            .frame(height: 81)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!quest.isLocked)   // locked rows look like the others (A/02) but can't be tapped
        .accessibilityHint(quest.isLocked ? "Locked" : "Opens the camera for this quest")
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { value in
                if dragStart == nil { dragStart = height }
                height = rubberBand((dragStart ?? height) - value.translation.height)
            }
            .onEnded { value in
                let start = dragStart ?? height
                dragStart = nil
                let projected = start - value.predictedEndTranslation.height
                let target = abs(projected - Self.collapsed) < abs(projected - Self.expanded) ? Self.collapsed : Self.expanded
                snap(to: target, velocity: -value.velocity.height)
            }
    }

    /// Past either detent the panel moves at a fraction of the finger's speed.
    private func rubberBand(_ raw: CGFloat) -> CGFloat {
        if raw > Self.expanded { return Self.expanded + (raw - Self.expanded) * 0.25 }
        if raw < Self.collapsed { return Self.collapsed - (Self.collapsed - raw) * 0.25 }
        return raw
    }

    /// Spring(response 0.42, damping 0.86) carrying the release velocity (points per second).
    private func snap(to target: CGFloat, velocity: CGFloat) {
        let distance = target - height
        let relative = abs(distance) < 1 ? 0 : velocity / distance
        withAnimation(.interpolatingSpring(Spring(response: 0.42, dampingRatio: 0.86), initialVelocity: relative)) {
            height = target
        }
    }
}

// MARK: - 08 Finding submitted

struct TrekSubmittedCard: View {
    let finding: TrekFinding
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0x2E7A39), in: Circle())
                Text("Finding submitted").font(.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
            }
            Text("Pending review — not verified yet. The quest shows “Submitted” until a reviewer checks the evidence, so your quest progress stays at 40% for now.")
                .font(.system(size: 13))
                .foregroundStyle(JourneyStyle.mapBody)
                .fixedSize(horizontal: false, vertical: true)
            Text("\((finding.questTitle ?? finding.kind).uppercased()) · SUBMITTED")
                .font(.martian(11))
                .foregroundStyle(Color(hex: 0x8A5A12))
                .lineLimit(1)
                .padding(.horizontal, 10).frame(height: 26)
                .background(TrekColor.amber, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(16)
        .frame(width: 361, alignment: .leading)
        .frame(minHeight: 164)
        .background(JourneyStyle.sheet, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .frame(maxWidth: .infinity)
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Dismiss")
    }
}

// MARK: - 10 End alert

struct TrekEndAlert: View {
    let onKeepGoing: () -> Void
    let onFinished: () -> Void
    let onPartial: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea().onTapGesture(perform: onKeepGoing)
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text("End this trek?").font(.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Text("You've covered 42% and haven't reached the top. Ending now saves it as a partial trek — partial treks don't become a story card.")
                        .font(.system(size: 13))
                        .foregroundStyle(JourneyStyle.mapBody)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                row("Keep going", weight: .semibold, color: TrekColor.laterite, action: onKeepGoing)
                row("I finished — mark complete", weight: .regular, color: JourneyStyle.mapText, action: onFinished)
                row("End as partial", weight: .regular, color: Color(hex: 0xB42318), action: onPartial)
            }
            .frame(width: 300)
            .background(JourneyStyle.sheet, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 24, y: 8)
        }
    }

    private func row(_ title: String, weight: Font.Weight, color: Color, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(TrekColor.line).frame(height: 0.5)
            Button(action: action) {
                Text(title)
                    .font(.system(size: 17, weight: weight))
                    .foregroundStyle(color)
                    .frame(maxWidth: .infinity, minHeight: 49)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Map with a slowly moving position dot

/// The baked sample map on a 393 × 852 canvas (so overlays line up), with the you-are-here dot
/// (`#1F7AE0` + halo) drifting along the route toward the next checkpoint (sample).
struct TrekMapCanvas: View {
    let image: String
    var isMoving = true

    @State private var start = Date.now

    var body: some View {
        GeometryReader { geo in
            let scale = max(geo.size.width / 393, geo.size.height / 852)
            TimelineView(.animation(minimumInterval: 0.25, paused: !isMoving)) { context in
                let t = min(1, context.date.timeIntervalSince(start) / 240)
                ZStack(alignment: .topLeading) {
                    Image(image).resizable().frame(width: 393, height: 852)
                    positionDot
                        .position(x: 165 + 9 * t, y: 418 - 22 * t)
                }
                .frame(width: 393, height: 852, alignment: .topLeading)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .ignoresSafeArea()
        .accessibilityLabel("Sample trail map")
    }

    private var positionDot: some View {
        ZStack {
            Circle().fill(Color(hex: 0x1F7AE0).opacity(0.18)).frame(width: 44, height: 44)
            Circle().fill(.white).frame(width: 18, height: 18)
            Circle().fill(Color(hex: 0x1F7AE0)).frame(width: 13, height: 13)
        }
    }
}
