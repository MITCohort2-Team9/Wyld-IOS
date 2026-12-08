import SwiftUI

// Where every tab's big title sits (Discover, My Journey, Community, Search), so switching
// tabs never moves it: 20 pt from the left, 8 pt below the status bar, 38 pt display type.
enum TabHeader {
    static let leading: CGFloat = 20
    static let top: CGFloat = 8
    static let titleSize: CGFloat = 38
}

// A tab's big title in the shared position. Add `.padding(.top, TabHeader.top)` and
// `.padding(.leading, TabHeader.leading)` where it is placed.
struct TabTitle: View {
    let text: String
    var color: Color = Color.wyld.textPrimary

    var body: some View {
        Text(text)
            .font(WyldType.display(TabHeader.titleSize, relativeTo: .largeTitle))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
    }
}
