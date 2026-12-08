import SwiftUI
import UIKit

// "GS / Chip": h34, r17, 1.5 pt ink border, 15 semibold. Selected = ink fill, bg/base text.
struct GSChip: View {
    let label: String
    var selected = false

    var body: some View {
        Text(label)
            .font(NewspaperFont.system(size: 15, weight: .semibold))
            .foregroundStyle(selected ? ExploreColor.bgBase : ExploreColor.textPrimary)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(Capsule().fill(selected ? ExploreColor.textPrimary : .clear))
            .overlay(Capsule().strokeBorder(ExploreColor.textPrimary, lineWidth: 1.5))
    }
}
