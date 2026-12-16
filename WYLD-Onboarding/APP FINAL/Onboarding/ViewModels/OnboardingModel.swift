import SwiftUI
import CoreLocation

/// Drives the onboarding flow: which stage is visible, the auth navigation path,
/// and what the user picked along the way.
@Observable
final class OnboardingModel {
    enum Stage {
        case splash
        case auth
        case interests
        case location
        case finished
    }

    var stage: Stage
    var authPath: [AuthRoute]
    var selectedInterests: Set<Interest> = []
    /// Name typed on Create account (nil for Apple / Google sign-in).
    var userName: String?

    let authService = AuthService()

    static let minimumInterests = 3

    /// Start somewhere other than the splash, e.g. `OnboardingModel(stage: .auth, authPath: [.signIn])`
    /// so a preview opens on a specific screen with all navigation still working.
    init(stage: Stage = .splash, authPath: [AuthRoute] = []) {
        self.stage = stage
        self.authPath = authPath
    }

    /// Back to the Welcome screen with a clean slate.
    func restart() {
        authPath.removeAll()
        selectedInterests.removeAll()
        stage = .auth
    }

    func toggle(_ interest: Interest) {
        if selectedInterests.contains(interest) {
            selectedInterests.remove(interest)
        } else {
            selectedInterests.insert(interest)
        }
    }

    /// Called by every auth screen once the user is signed in.
    func didAuthenticate() {
        authPath.removeAll()
        stage = .interests
    }
}

/// Screens pushed on top of the Welcome screen.
enum AuthRoute: Hashable {
    case socialAuth
    case signIn
    case resetPassword
    case checkEmail(String)
    case createAccount
}
