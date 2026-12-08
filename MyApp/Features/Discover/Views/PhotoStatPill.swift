import SwiftUI

// Stat capsule over a photo. Difficulty uses a solid fill (Easy green / Moderate amber / Hard red).
struct PhotoStatPill: View {
    let text: String
    var fill: Color? = nil

    var body: some View {
        Text(text)
            .font(NewspaperFont.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.wyld.textOnPhoto)
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background {
                if let fill {
                    Capsule().fill(fill)
                } else {
                    Capsule().fill(.black.opacity(0.28)).background(.ultraThinMaterial, in: Capsule())
                }
            }
            .environment(\.colorScheme, .dark)
    }
}
