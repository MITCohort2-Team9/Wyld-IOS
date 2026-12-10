import SwiftUI

// Message shown when a stack is empty.
struct JourneyEmptyState: View {
    let text: String
    var body: some View {
        Text(text)
            .font(AppFont.system(size: 15))
            .foregroundStyle(Color.wyld.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 48)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
