import SwiftUI

/// Splash entry point used by the onboarding coordinator.
/// Splash 1 (the line drawing forming the mountain/path symbol) and Splash 2
/// (the full WYLD logo reveal) run as one continuous animation in
/// `SplashAnimationView`, then hand off to the introductory story.
struct SplashView: View {
    let onFinished: () -> Void

    var body: some View {
        SplashAnimationView(holdDuration: 1.0, onFinished: onFinished)
            .statusBarHidden(true)
    }
}

#Preview { SplashView(onFinished: {}) }
