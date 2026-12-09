import SwiftUI

// Back button shared by the pushed Explore list screens. The bottom bar is the app's Explore
// search bar (RootTabView), so these screens don't draw a tab bar of their own.
struct ExploreListChrome: ViewModifier {
    @Environment(\.exploreTopAdjust) private var topAdjust
    var showsTabBar = false
    let onBack: () -> Void

    func body(content: Content) -> some View {
        content
        .overlay(alignment: .topLeading) {
            ExploreGlassBackButton(action: onBack)
                .padding(.leading, 16)
                .padding(.top, 56 + topAdjust)
        }
        .ignoresSafeArea(edges: .top)
        .background(ExploreColor.bgBase.ignoresSafeArea())
    }
}

// Adds the list chrome to a screen.
extension View {
    // Back goes to onBack. (`showsTabBar` is kept for existing call sites; no bar is drawn.)
    func exploreListChrome(showsTabBar: Bool = false, onBack: @escaping () -> Void) -> some View {
        modifier(ExploreListChrome(showsTabBar: showsTabBar, onBack: onBack))
    }
}
