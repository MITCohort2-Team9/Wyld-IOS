import SwiftUI

/// Story-style progress dashes; the current one fills linearly.
struct StoryDashes: View {
    let count: Int
    let index: Int
    let progress: CGFloat
    var color: Color = .white
    var width: CGFloat? = nil

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                GeometryReader { geo in
                    Capsule().fill(color.opacity(0.3))
                        .overlay(alignment: .leading) {
                            Capsule().fill(color)
                                .frame(width: geo.size.width * (i < index ? 1 : i == index ? progress : 0))
                        }
                }
                .frame(width: width, height: 3)
            }
        }
        .animation(nil, value: index)
        .accessibilityHidden(true)
    }
}

/// Trek Wrapped (Figma Section 16, W/1–W/6).
/// - Memory replay ("Open memory" on a lifted ticket): ends on "Remember this one?" /
///   BACK TO MY JOURNEY; ✕ dismisses.
/// - After a finished trek (`onFile` set): ends on "Mission complete." / FILE TO MY JOURNEY;
///   ✕ on slides 1–5 jumps to the last slide, which has no ✕ — it never exits without a choice.
/// Auto-advances every 4 s; tap right 2/3 = next, left 1/3 = previous; long-press pauses.
struct TrekWrappedView: View {
    let ticket: CompletedTrek
    let onClose: () -> Void
    let onPlanNext: () -> Void
    /// Set for a newly finished trek: FILE TO MY JOURNEY.
    var onFile: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var slide = 0
    @State private var progress: CGFloat = 0
    @State private var isHeld = false

    private var isNewTrek: Bool { onFile != nil }

    private let count = 6
    private let duration: Double = 4

    private var isLight: Bool { [1, 2, 3].contains(slide) }
    private var ink: Color { isLight ? JourneyStyle.ink : .white }

    var body: some View {
        ZStack(alignment: .top) {
            slideView
                .id(slide)
                .transition(.opacity)

            VStack(alignment: .leading, spacing: 14) {
                StoryDashes(count: count, index: slide, progress: progress, color: ink)
                HStack {
                    Text("WYLD WRAPPED")
                        .font(.martian(12, semibold: true))
                        .tracking(1)
                    Spacer()
                    if !(isNewTrek && slide == count - 1) {
                        Button(action: close) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isNewTrek ? "Skip to the end" : "Close")
                    }
                }
                .foregroundStyle(ink)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
        }
        .animation(.easeInOut(duration: 0.35), value: slide)
        .statusBarHidden(false)
        .task(id: TimerKey(slide: slide, held: isHeld)) { await runTimer() }
    }

    private struct TimerKey: Hashable { let slide: Int; let held: Bool }

    // MARK: Timer and taps

    private func close() {
        if isNewTrek { slide = count - 1 } else { onClose() }
    }

    private func runTimer() async {
        var reset = Transaction()
        reset.disablesAnimations = true
        guard !isHeld else { return }   // long-press pauses on the current slide
        withTransaction(reset) { progress = 0 }
        guard slide < count - 1 else { withTransaction(reset) { progress = 1 }; return }
        try? await Task.sleep(for: .milliseconds(30))
        withAnimation(.linear(duration: duration)) { progress = 1 }
        try? await Task.sleep(for: .seconds(duration))
        guard !Task.isCancelled else { return }
        slide += 1
    }

    private func tap(at x: CGFloat, width: CGFloat) {
        if x < width / 3 { slide = max(0, slide - 1) } else if slide < count - 1 { slide += 1 }
    }

    // MARK: Slides

    @ViewBuilder private var slideView: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Group {
                    switch slide {
                    case 0: opening
                    case 1: walked
                    case 2: climbed
                    case 3: noticed
                    case 4: questsSlide
                    default: remember
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { tap(at: $0.x, width: geo.size.width) }
            .onLongPressGesture(minimumDuration: 0.3, maximumDistance: 30, perform: {}) { pressing in
                isHeld = pressing
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .accessibilityAction(named: "Next") { if slide < count - 1 { slide += 1 } }
        .accessibilityAction(named: "Previous") { slide = max(0, slide - 1) }
    }

    private func chip(_ text: String, fill: Color, ink: Color) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(ink)
            .padding(.horizontal, 14).frame(height: 34)
            .background(fill, in: Capsule())
    }

    private func bigTitle(_ text: String, color: Color, size: CGFloat = 64) -> some View {
        Text(text)
            .font(.system(size: size, weight: .heavy))
            .tracking(-1.5)
            .foregroundStyle(color)
            .lineSpacing(-8)
            .minimumScaleFactor(0.6)
    }

    private var opening: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0x1B4332).ignoresSafeArea()
            Circle().fill(Color(hex: 0xF9C74F)).frame(width: 150, height: 150)
                .position(x: 290, y: 470)
            Ellipse().fill(Color(hex: 0x2D6A4F)).frame(width: 620, height: 380).position(x: 120, y: 720)
            Ellipse().fill(Color(hex: 0x95D5B2)).frame(width: 640, height: 360).position(x: 380, y: 800)
            VStack(alignment: .leading, spacing: 18) {
                bigTitle("Your trek,\nwrapped.", color: Color(hex: 0xF5F3EE))
                HStack(spacing: 8) {
                    chip(ticket.name, fill: .white.opacity(0.14), ink: .white)
                    chip(ticket.date, fill: .white.opacity(0.14), ink: .white)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }

    private var walked: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0xF9C74F).ignoresSafeArea()
            Path { p in
                p.move(to: CGPoint(x: -20, y: 640))
                p.addCurve(to: CGPoint(x: 200, y: 560), control1: CGPoint(x: 60, y: 520), control2: CGPoint(x: 140, y: 660))
                p.addCurve(to: CGPoint(x: 430, y: 520), control1: CGPoint(x: 260, y: 470), control2: CGPoint(x: 360, y: 620))
            }
            .stroke(JourneyStyle.ink, style: StrokeStyle(lineWidth: 10, lineCap: .round))
            VStack(alignment: .leading, spacing: 4) {
                Text("You walked").font(.system(size: 26, weight: .bold))
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(ticket.distance.replacingOccurrences(of: " km", with: ""))
                        .font(.system(size: 170, weight: .heavy))
                        .tracking(-6)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text("km").font(.system(size: 40, weight: .heavy))
                }
                Text("in \(ticket.duration)").font(.system(size: 26, weight: .bold))
                chip("≈ \(ticket.steps) steps · estimate", fill: JourneyStyle.ink, ink: Color(hex: 0xF9C74F))
                    .padding(.top, 14)
            }
            .foregroundStyle(JourneyStyle.ink)
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }

    private var climbed: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0xFF6B6B).ignoresSafeArea()
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(0..<7, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 6)
                        .fill(i.isMultiple(of: 2) ? Color(hex: 0x7A1E1E) : Color(hex: 0xFFD6D6))
                        .frame(width: 40, height: CGFloat(60 + i * 38))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, -10)
            VStack(alignment: .leading, spacing: 8) {
                Text("You climbed").font(.system(size: 26, weight: .bold))
                Text(ticket.climb ?? "Not recorded")
                    .font(.system(size: ticket.climb == nil ? 56 : 110, weight: .heavy))
                    .tracking(-3)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text(ticket.climb == nil ? "Elevation wasn't recorded on this trek." : "That's about \(ticket.climbFloors) floors of stairs.")
                    .font(.system(size: 20, weight: .semibold))
                chip("Highest point: \(ticket.highestPoint)", fill: Color(hex: 0x7A1E1E), ink: Color(hex: 0xFFD6D6))
                    .padding(.top, 10)
            }
            .foregroundStyle(JourneyStyle.ink)
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }

    private var noticed: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0xCDB4DB).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 4) {
                Text("You noticed").font(.system(size: 26, weight: .bold))
                Text("\(ticket.finds.count) finds").font(.system(size: 88, weight: .heavy)).tracking(-3)
                ZStack {
                    ForEach(Array(ticket.findImages.enumerated()), id: \.offset) { i, image in
                        polaroid(image: image, caption: ticket.finds[i])
                            .rotationEffect(.degrees([-9, 4, -3][i]))
                            .offset(x: [-90, 80, -10][i], y: [0, 30, 170][i])
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
                Spacer()
                chip("Rarest: \(ticket.rarestFind)", fill: JourneyStyle.ink, ink: Color(hex: 0xCDB4DB))
                    .padding(.bottom, 60)
            }
            .foregroundStyle(JourneyStyle.ink)
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }

    private func polaroid(image: String, caption: String) -> some View {
        VStack(spacing: 6) {
            Color.clear
                .frame(width: 150, height: 150)
                .overlay { TrekPhotoView(imageName: image) }
                .clipped()
            Text(caption).font(.system(size: 12, weight: .semibold)).foregroundStyle(JourneyStyle.ink).lineLimit(1)
        }
        .frame(width: 150)
        .padding(10)
        .padding(.bottom, 6)
        .background(.white)
        .shadow(color: .black.opacity(0.2), radius: 10, y: 6)
    }

    private var questsSlide: some View {
        let accent = Color(hex: 0xB8F35C)
        return ZStack(alignment: .topLeading) {
            Color(hex: 0x3A0CA3).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 8) {
                Text("Quests").font(.system(size: 26, weight: .bold))
                Text("\(ticket.questsDone)/\(ticket.questsTotal)")
                    .font(.system(size: 130, weight: .heavy)).tracking(-4).foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(ticket.quests.prefix(ticket.questsTotal).enumerated()), id: \.offset) { i, quest in
                        let done = i < ticket.questsDone
                        HStack(spacing: 12) {
                            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22))
                                .foregroundStyle(done ? accent : .white.opacity(0.5))
                            Text(quest).font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white.opacity(done ? 1 : 0.6))
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(done ? "Done" : "Not done")
                    }
                }
                .padding(.top, 8)
                chip("Next time: \(ticket.nextQuest)", fill: accent, ink: Color(hex: 0x3A0CA3))
                    .padding(.top, 22)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }

    private var remember: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0x1B4332).ignoresSafeArea()
            if !reduceMotion { Confetti() }
            VStack(alignment: .leading, spacing: 0) {
                bigTitle(isNewTrek ? "Mission\ncomplete." : "Remember\nthis one?", color: .white, size: 52)
                Image(ticket.ticketImage)
                    .resizable()
                    .frame(width: 160, height: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .rarityGlow(ticket.rarity)
                    .rotationEffect(.degrees(6))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 34)
                Text(ticket.summary)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
                Spacer(minLength: 12)
                if let onFile {
                    JourneyCapsuleButton(title: "FILE TO MY JOURNEY", height: 52, fill: Color(hex: 0xF9C74F), tint: Color(hex: 0x1B4332),
                                         font: .system(size: 15, weight: .bold), action: onFile)
                } else {
                    JourneyCapsuleButton(title: "BACK TO MY JOURNEY", height: 52, fill: Color(hex: 0xF9C74F), tint: JourneyStyle.ink,
                                         font: .system(size: 15, weight: .bold), action: onClose)
                }
                ShareLink(item: "My \(ticket.name) trek, wrapped on WYLD: \(ticket.summary)") {
                    Text("SHARE YOUR WRAP")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(.white.opacity(0.14), in: Capsule())
                }
                .padding(.top, 12)
                Button(action: onPlanNext) {
                    Text("Plan your next trek →")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color(hex: 0xB8F35C))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }
}

/// Slow-drifting confetti dots for the last Wrapped slide.
private struct Confetti: View {
    @State private var drift = false
    private let dots: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
        (0.05, 0.22, 7, 0xB8F35C), (0.92, 0.2, 12, 0xB8F35C), (0.15, 0.4, 8, 0x9D8CFF), (0.83, 0.38, 6, 0xFF6B6B),
        (0.3, 0.52, 11, 0xF9C74F), (0.95, 0.47, 9, 0x9D8CFF), (0.1, 0.62, 13, 0xF9C74F), (0.88, 0.6, 9, 0xFF6B6B),
        (0.62, 0.28, 6, 0x9D8CFF), (0.42, 0.18, 5, 0xFFFFFF), (0.72, 0.68, 7, 0xB8F35C), (0.2, 0.75, 6, 0xFF6B6B),
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(Array(dots.enumerated()), id: \.offset) { i, dot in
                Circle().fill(Color(hex: dot.3))
                    .frame(width: dot.2, height: dot.2)
                    .position(x: geo.size.width * dot.0, y: geo.size.height * dot.1 + (drift ? 14 : -14) * (i.isMultiple(of: 2) ? 1 : -1))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { drift = true }
        }
    }
}
