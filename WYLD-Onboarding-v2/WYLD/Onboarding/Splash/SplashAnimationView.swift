import SwiftUI

/// Splash screens 1 + 2 as one continuous animation:
/// A glowing dot appears, draws the ridgeline, draws the winding trail,
/// settles into the cream/sage emblem, then the wordmark fades in (~4.6 s).
/// Holds the final state briefly, then hands off to About (`onFinished`).
struct SplashAnimationView: View {
    var holdDuration: Double = 1.0
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dotOpacity = 0.0
    @State private var ridgeProgress: CGFloat = 0
    @State private var trailProgress: CGFloat = 0
    @State private var settled = false          // switches glow → final emblem colours
    @State private var wordmarkVisible = false

    var body: some View {
        ZStack {
            SplashAtmosphere()

            VStack(spacing: 22) {
                ZStack {
                    // Glowing drawing layers (fade out once the emblem settles)
                    glowingStroke(WYLDRidgeShape(), progress: ridgeProgress, width: 3)
                        .opacity(settled ? 0 : 1)
                    glowingStroke(WYLDTrailShape(), progress: trailProgress, width: 3.5)
                        .opacity(settled ? 0 : 1)
                    // Final emblem (fades in over the glow)
                    WYLDEmblem(ridgeColor: WYLD.Palette.cream, trailColor: WYLD.Palette.sage, lineWidth: 5)
                        .opacity(settled ? 1 : 0)
                    // Initial spark
                    Circle()
                        .fill(WYLD.Palette.cream)
                        .frame(width: 6, height: 6)
                        .shadow(color: WYLD.Palette.cream.opacity(0.9), radius: 6)
                        .opacity(ridgeProgress == 0 ? dotOpacity : 0)
                        .position(x: 0.02 * 150, y: 0.78 * (150 / 1.6))   // ridge start point
                }
                .frame(width: 150, height: 150 / 1.6)

                WYLDWordmark(color: WYLD.Palette.cream, size: 34)
                    .opacity(wordmarkVisible ? 1 : 0)
                    .scaleEffect(wordmarkVisible ? 1 : 0.96)
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("WYLD")
        .task { await play() }
    }

    /// Three stacked strokes (wide soft → narrow bright) for a restrained glow.
    private func glowingStroke<S: Shape>(_ shape: S, progress: CGFloat, width: CGFloat) -> some View {
        let trail = TrailWithHead(base: AnyShapeBox(shape), progress: progress, headRadius: width)
        return ZStack {
            trail.stroke(WYLD.Palette.cream.opacity(0.25), style: StrokeStyle(lineWidth: width * 4, lineCap: .round, lineJoin: .round))
                .blur(radius: 6)
            trail.stroke(WYLD.Palette.cream.opacity(0.5), style: StrokeStyle(lineWidth: width * 2, lineCap: .round, lineJoin: .round))
                .blur(radius: 2)
            trail.stroke(WYLD.Palette.cream, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    @MainActor
    private func play() async {
        if reduceMotion {
            ridgeProgress = 1; trailProgress = 1
            withAnimation(.easeOut(duration: 0.4)) { settled = true; wordmarkVisible = true }
            try? await Task.sleep(for: .seconds(1.2 + holdDuration))
            onFinished()
            return
        }
        // Phase 1 — spark
        withAnimation(.easeOut(duration: 0.5)) { dotOpacity = 1 }
        try? await Task.sleep(for: .seconds(0.6))
        // Phase 2–3 — trail draws the ridgeline
        withAnimation(.timingCurve(0.45, 0, 0.25, 1, duration: 1.6)) { ridgeProgress = 1 }
        try? await Task.sleep(for: .seconds(1.6))
        // Phase 4 — winding exploration trail
        withAnimation(.timingCurve(0.45, 0, 0.25, 1, duration: 1.1)) { trailProgress = 1 }
        try? await Task.sleep(for: .seconds(1.15))
        // Phase 5 — the drawn paths become the emblem (same geometry, final colours)
        withAnimation(.easeInOut(duration: 0.6)) { settled = true }
        try? await Task.sleep(for: .seconds(0.45))
        // Phase 6 — wordmark
        withAnimation(.easeOut(duration: 0.6)) { wordmarkVisible = true }
        // Phase 7 — hold, then continue to About
        try? await Task.sleep(for: .seconds(0.6 + holdDuration))
        onFinished()
    }
}

/// Deep forest base with one subtle centred glow.
struct SplashAtmosphere: View {
    var body: some View {
        ZStack {
            WYLD.Palette.night
            RadialGradient(colors: [WYLD.Palette.forest.opacity(0.7), .clear],
                           center: .center, startRadius: 10, endRadius: 320)
        }
        .ignoresSafeArea()
    }
}

#Preview { SplashAnimationView(onFinished: {}) }
