import Foundation

/// Persistence for onboarding results. UserDefaults is enough here: none of
/// these values are secret. The signed-in account identifier is stored in the
/// Keychain by `AuthenticationService`, never here.
struct OnboardingStorage {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private enum Key {
        static let completed = "wyld.onboarding.completed"
        static let interests = "wyld.preferences.interests"
        static let locationStatus = "wyld.preferences.locationStatus"
        static let accountProvider = "wyld.account.provider"
    }

    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Key.completed) }
        nonmutating set { defaults.set(newValue, forKey: Key.completed) }
    }

    var interests: Set<InterestCategory> {
        get { Set((defaults.stringArray(forKey: Key.interests) ?? []).compactMap(InterestCategory.init(rawValue:))) }
        nonmutating set { defaults.set(newValue.map(\.rawValue).sorted(), forKey: Key.interests) }
    }

    var locationStatus: LocationAccess {
        get { LocationAccess(rawValue: defaults.string(forKey: Key.locationStatus) ?? "") ?? .notDetermined }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Key.locationStatus) }
    }

    /// Which provider the user signed in with (nil if they haven't signed in).
    var accountProvider: String? {
        get { defaults.string(forKey: Key.accountProvider) }
        nonmutating set { defaults.set(newValue, forKey: Key.accountProvider) }
    }

    /// Development helper: lets you replay onboarding (e.g. from Preferences in a debug build).
    func reset() {
        [Key.completed, Key.interests, Key.locationStatus, Key.accountProvider].forEach(defaults.removeObject(forKey:))
    }
}
