import SwiftUI

// Page indicator under the deck: the active dot stretches into a capsule.
struct PageDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(Color.wyld.textPrimary.opacity(i == index ? 0.85 : 0.22))
                    .frame(width: i == index ? 18 : 6, height: 6)
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.2), value: index)
        .accessibilityHidden(true)
    }
}
