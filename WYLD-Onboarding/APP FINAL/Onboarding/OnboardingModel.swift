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

// MARK: - Interests

enum Interest: String, CaseIterable, Identifiable {
    case hiking, waterfalls, lakes, camping, stargazing, mountains, wildlife, viewpoints, beaches, adventure

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .hiking: "Hiking & Treks"
        case .waterfalls: "Waterfalls"
        case .lakes: "Lakes"
        case .camping: "Camping"
        case .stargazing: "Stargazing"
        case .mountains: "Mountains"
        case .wildlife: "Wildlife & Nature"
        case .viewpoints: "Viewpoints"
        case .beaches: "Beaches"
        case .adventure: "Adventure Activities"
        }
    }

    /// Photo in Assets.xcassets/Onboarding (cropped from Figma's interest image sheet).
    var assetName: String { "interest_\(rawValue)" }

    var symbol: String {
        switch self {
        case .hiking: "figure.hiking"
        case .waterfalls: "drop.fill"
        case .lakes: "water.waves"
        case .camping: "tent.fill"
        case .stargazing: "sparkles"
        case .mountains: "mountain.2.fill"
        case .wildlife: "pawprint.fill"
        case .viewpoints: "binoculars.fill"
        case .beaches: "beach.umbrella.fill"
        case .adventure: "figure.climbing"
        }
    }

    var placeholderColors: [Color] {
        switch self {
        case .hiking: [Color(red: 0.55, green: 0.68, blue: 0.60), Color(red: 0.20, green: 0.33, blue: 0.24)]
        case .waterfalls: [Color(red: 0.42, green: 0.55, blue: 0.45), Color(red: 0.13, green: 0.25, blue: 0.20)]
        case .lakes: [Color(red: 0.62, green: 0.74, blue: 0.80), Color(red: 0.25, green: 0.40, blue: 0.38)]
        case .camping: [Color(red: 0.18, green: 0.22, blue: 0.45), Color(red: 0.85, green: 0.55, blue: 0.30)]
        case .stargazing: [Color(red: 0.08, green: 0.10, blue: 0.22), Color(red: 0.32, green: 0.30, blue: 0.48)]
        case .mountains: [Color(red: 0.60, green: 0.70, blue: 0.78), Color(red: 0.22, green: 0.28, blue: 0.30)]
        case .wildlife: [Color(red: 0.45, green: 0.55, blue: 0.30), Color(red: 0.25, green: 0.20, blue: 0.12)]
        case .viewpoints: [Color(red: 0.95, green: 0.65, blue: 0.40), Color(red: 0.45, green: 0.25, blue: 0.25)]
        case .beaches: [Color(red: 0.80, green: 0.85, blue: 0.88), Color(red: 0.75, green: 0.66, blue: 0.52)]
        case .adventure: [Color(red: 0.55, green: 0.55, blue: 0.52), Color(red: 0.25, green: 0.25, blue: 0.24)]
        }
    }
}

// MARK: - Auth

enum AuthError: Error {
    case invalidCredentials
    case socialSignInFailed
}

/// Stubbed auth backend. Replace these bodies with real calls
/// (Sign in with Apple via AuthenticationServices, Google SDK, your API).
struct AuthService {
    /// Stub: always succeeds after a short delay.
    func signInWithApple() async throws {
        try await Task.sleep(for: .seconds(1.5))
    }

    /// Stub: always succeeds after a short delay.
    func signInWithGoogle() async throws {
        try await Task.sleep(for: .seconds(1.5))
    }

    /// Stub: rejects passwords shorter than 8 characters so the error state can be tested.
    func signIn(email: String, password: String) async throws {
        try await Task.sleep(for: .seconds(1))
        if password.count < 8 {
            throw AuthError.invalidCredentials
        }
    }

    func createAccount(name: String, email: String, password: String) async throws {
        try await Task.sleep(for: .seconds(1))
    }

    func sendPasswordReset(to email: String) async throws {
        try await Task.sleep(for: .seconds(1))
    }
}

// MARK: - Location

/// Wraps CLLocationManager so the system "Allow location" prompt can be awaited.
final class LocationPermissionRequester: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
    }

    /// Shows the system prompt and waits until the user responds.
    /// Returns immediately if the user has already made a choice.
    func requestWhenInUse() async {
        // Xcode Previews never show the system prompt, so the delegate would never fire.
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        guard !isPreview, manager.authorizationStatus == .notDetermined else { return }
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            manager.requestWhenInUseAuthorization()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            // The delegate also fires once on setup with .notDetermined; ignore that.
            guard status != .notDetermined else { return }
            self.continuation?.resume()
            self.continuation = nil
        }
    }
}
