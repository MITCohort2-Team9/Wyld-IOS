import SwiftUI

// "Finding submitted" card that slides in after sending a finding.
struct TrekSubmittedCard: View {
    let finding: TrekFinding
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark")
                    .font(NewspaperFont.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0x2E7A39), in: Circle())
                Text("Finding submitted").font(NewspaperFont.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
            }
            Text("Pending review — not verified yet. The quest shows “Submitted” until a reviewer checks the evidence, so your quest progress stays at 40% for now.")
                .font(NewspaperFont.system(size: 13))
                .foregroundStyle(JourneyStyle.mapBody)
                .fixedSize(horizontal: false, vertical: true)
            Text("\((finding.questTitle ?? finding.kind).uppercased()) · SUBMITTED")
                .font(.martian(11))
                .foregroundStyle(Color(hex: 0x8A5A12))
                .lineLimit(1)
                .padding(.horizontal, 10).frame(height: 26)
                .background(TrekColor.amber, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(16)
        .frame(width: 361, alignment: .leading)
        .frame(minHeight: 164)
        .background(JourneyStyle.sheet, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .frame(maxWidth: .infinity)
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Dismiss")
    }
}
