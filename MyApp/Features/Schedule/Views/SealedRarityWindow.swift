import SwiftUI

// Iridescent foil square with a lock: the rarity is revealed by tearing the stub at the finish.
struct SealedRarityWindow: View {
    @State private var shimmer = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(AngularGradient(colors: [.pink, .yellow, .mint, .cyan, .purple, .pink], center: .center, angle: .degrees(shimmer ? 360 : 0)))
            .opacity(0.85)
            .overlay {
                VStack(spacing: 1) {
                    Image(systemName: "lock.fill").font(NewspaperFont.system(size: 9, weight: .bold))
                    Text("SEALED").font(NewspaperFont.system(size: 6, weight: .heavy))
                    Text("OPENS AT THE FINISH").font(NewspaperFont.system(size: 4, weight: .bold))
                }
                .foregroundStyle(.black.opacity(0.65))
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) { shimmer = true }
            }
    }
}
