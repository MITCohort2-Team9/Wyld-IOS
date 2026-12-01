import SwiftUI

/// Capsule tag drawn over a photo (e.g. "Fort · best in monsoon").
struct PhotoTagPill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.wyld.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.wyld.tagOnPhoto, in: Capsule())
    }
}

/// Compact stat capsule drawn over a photo (km / time / rating / difficulty).
struct PhotoStatPill: View {
    let text: String
    var tint: Color = Color.wyld.textOnPhoto

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.wyld.pillOnPhoto, in: Capsule())
    }
}

/// Glass circle button used for back / share / heart controls over photography.
struct GlassCircleButton: View {
    let icon: WYLDIcon
    var filled: Bool = false
    var tint: Color = .white

    var body: some View {
        Image(systemName: icon.sfSymbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 34, height: 34)
            .background(Color.wyld.glassButton, in: Circle())
    }
}

/// Row of stat blocks used on the trek detail screen ("Trek information").
struct TrekStatBlock: View {
    let value: String
    let label: String
    var valueColor: Color = Color.wyld.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(valueColor)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Color.wyld.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
