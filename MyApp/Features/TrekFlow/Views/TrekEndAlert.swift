import SwiftUI

// The "End trek?" alert: keep going, I finished, or end as partial.
struct TrekEndAlert: View {
    let onKeepGoing: () -> Void
    let onFinished: () -> Void
    let onPartial: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea().onTapGesture(perform: onKeepGoing)
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text("End this trek?").font(NewspaperFont.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Text("You've covered 42% and haven't reached the top. Ending now saves it as a partial trek — partial treks don't become a story card.")
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(JourneyStyle.mapBody)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                row("Keep going", weight: .semibold, color: TrekColor.laterite, action: onKeepGoing)
                row("I finished — mark complete", weight: .regular, color: JourneyStyle.mapText, action: onFinished)
                row("End as partial", weight: .regular, color: Color(hex: 0xB42318), action: onPartial)
            }
            .frame(width: 300)
            .background(JourneyStyle.sheet, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 24, y: 8)
        }
    }

    // One choice in the alert.
    private func row(_ title: String, weight: Font.Weight, color: Color, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(TrekColor.line).frame(height: 0.5)
            Button(action: action) {
                Text(title)
                    .font(NewspaperFont.system(size: 17, weight: weight))
                    .foregroundStyle(color)
                    .frame(maxWidth: .infinity, minHeight: 49)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
