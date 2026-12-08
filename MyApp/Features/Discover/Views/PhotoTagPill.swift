import SwiftUI

// Capsule tag drawn over a photo (e.g. "Fort · best in monsoon").
struct PhotoTagPill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(NewspaperFont.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.wyld.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.wyld.tagOnPhoto, in: Capsule())
    }
}
