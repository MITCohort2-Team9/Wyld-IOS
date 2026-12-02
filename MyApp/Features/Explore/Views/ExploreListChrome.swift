import SwiftUI

// Back button and tab bar shared by the pushed Explore list screens.
struct ExploreListChrome: ViewModifier {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    var showsTabBar = true
    let onBack: () -> Void

    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            content
            if showsTabBar {
                ExploreTabBar { store.open($0) }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
            }
        }
        .overlay(alignment: .topLeading) {
            ExploreGlassBackButton(action: onBack)
                .padding(.leading, 16)
                .padding(.top, 56 + topAdjust)
        }
        .ignoresSafeArea(edges: [.top, .bottom])
        .background(ExploreColor.bgBase.ignoresSafeArea())
    }
}

// Adds the list chrome to a screen.
extension View {
    // Back goes to onBack; showsTabBar hides the bar on some screens.
    func exploreListChrome(showsTabBar: Bool = true, onBack: @escaping () -> Void) -> some View {
        modifier(ExploreListChrome(showsTabBar: showsTabBar, onBack: onBack))
    }
}
