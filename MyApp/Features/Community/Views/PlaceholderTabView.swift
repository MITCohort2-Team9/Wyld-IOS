import SwiftUI

// "Coming soon" screen for the Community tab.
struct PlaceholderTabView: View {
    let title: String
    #if DEBUG
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = true
    #endif

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                TabTitle(text: title)
                    .padding(.leading, TabHeader.leading)
                    .padding(.top, TabHeader.top)
                VStack(spacing: 8) {
                    Text("\(title) is coming soon")
                        .font(NewspaperFont.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                    Text("This screen isn't in the current build yet.")
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(Color.wyld.textSecondary)
                        .multilineTextAlignment(.center)
                    #if DEBUG
                    // Testing only (Debug builds): onboarding normally shows on first launch only.
                    Button("Show onboarding again") { onboardingComplete = false }
                        .font(NewspaperFont.system(size: 14, weight: .semibold))
                        .padding(.top, 24)
                    #endif
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.wyld.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
