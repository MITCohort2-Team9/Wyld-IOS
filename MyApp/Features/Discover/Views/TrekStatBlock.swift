import SwiftUI

// One column in "Trek information".
struct TrekStatBlock: View {
    let value: String
    let label: String
    var valueColor: Color = Color.wyld.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(NewspaperFont.system(size: 18, weight: .bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(Color.wyld.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
