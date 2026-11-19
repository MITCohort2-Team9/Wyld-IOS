import Foundation
import Observation

/// Location permission as the app records it (mirrors CLAuthorizationStatus
/// without importing Core Location into the model layer).
enum LocationAccess: String, Codable, Sendable {
    case notDetermined, whenInUse, denied, restricted, skipped
}

/// Shared, observable user preferences collected during onboarding and later
/// edited from Preferences. Every change is written straight to storage, so
/// selections survive Back navigation, page changes and relaunches.
@MainActor
@Observable
final class UserPreferences {
    var selectedInterests: Set<InterestCategory> {
        didSet { storage.interests = selectedInterests }
    }
    var locationAccess: LocationAccess {
        didSet { storage.locationStatus = locationAccess }
    }
    private(set) var account: AuthenticatedUser?
    private(set) var hasCompletedOnboarding: Bool

    @ObservationIgnored private let storage: OnboardingStorage

    init(storage: OnboardingStorage = OnboardingStorage()) {
        self.storage = storage
        selectedInterests = storage.interests
        locationAccess = storage.locationStatus
        hasCompletedOnboarding = storage.hasCompletedOnboarding
    }

    var canFinishInterests: Bool { selectedInterests.count >= InterestCategory.minimumSelection }

    func toggle(_ interest: InterestCategory) {
        if selectedInterests.contains(interest) { selectedInterests.remove(interest) }
        else { selectedInterests.insert(interest) }
    }

    func signedIn(_ user: AuthenticatedUser) {
        account = user
        storage.accountProvider = user.provider.rawValue
    }

    /// Saves everything onboarding collected and switches the app to Home.
    func completeOnboarding() {
        storage.interests = selectedInterests
        storage.locationStatus = locationAccess
        storage.hasCompletedOnboarding = true
        hasCompletedOnboarding = true
    }

    #if DEBUG
    /// Debug-only: replay onboarding from the start.
    func resetOnboarding() {
        storage.reset()
        selectedInterests = []
        locationAccess = .notDetermined
        account = nil
        hasCompletedOnboarding = false
    }
    #endif
}
