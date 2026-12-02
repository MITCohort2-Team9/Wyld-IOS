import SwiftUI
import UIKit
import ObjectiveC

// Screens that hide the navigation bar lose the edge swipe-back gesture.
// .swipeBackEnabled() turns it back on.
extension View {
    // Add to a screen to turn the swipe-back gesture back on.
    func swipeBackEnabled() -> some View {
        background(SwipeBackEnabler().frame(width: 0, height: 0))
    }
}

// Invisible helper that switches the gesture on when its screen appears.
private struct SwipeBackEnabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    // Empty screen that reaches the navigation controller.
    final class Controller: UIViewController {
        // Reaches the navigation controller and enables both back-swipe gestures.
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let nav = navigationController, let pop = nav.interactivePopGestureRecognizer else { return }
            let delegate = PopGestureDelegate.attached(to: nav)
            pop.delegate = delegate
            pop.isEnabled = true
            // iOS 26 full-width swipe-back.
            if let content = nav.interactiveContentPopGestureRecognizer {
                content.delegate = delegate
                content.isEnabled = true
            }
        }
    }
}

// Allows the pop gesture only when the stack has more than one screen (a swipe at the root would hang the UI).
private final class PopGestureDelegate: NSObject, UIGestureRecognizerDelegate {
    private static var key: UInt8 = 0
    weak var navigationController: UINavigationController?

    // One shared delegate per navigation controller.
    static func attached(to nav: UINavigationController) -> PopGestureDelegate {
        if let existing = objc_getAssociatedObject(nav, &key) as? PopGestureDelegate { return existing }
        let delegate = PopGestureDelegate()
        delegate.navigationController = nav
        objc_setAssociatedObject(nav, &key, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return delegate
    }

    // Allow the swipe only when there is a screen to go back to.
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        (navigationController?.viewControllers.count ?? 0) > 1
    }
}
