import SwiftUI

// Full-width primary capsule button ("SCHEDULE TREK").
struct PrimaryCapsuleButton: View {
    let title: String
    var isFilled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(NewspaperFont.system(size: 14, weight: .bold))
                .tracking(1)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .foregroundStyle(isFilled ? Color.white : Color.wyld.forest)
                .background(isFilled ? Color.wyld.forest : Color.white, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}
