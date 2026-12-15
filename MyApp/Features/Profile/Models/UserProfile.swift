import SwiftUI
import UIKit
import Observation

// The signed-in person: name, profile photo and the interests picked in onboarding.
// Kept on the device (UserDefaults + a photo file) until there is an account backend.
@Observable
final class UserProfile {
    var name: String { didSet { defaults.set(name, forKey: Keys.name) } }
    // Interests chosen on "Choose your interests", in the order they appear there.
    var interests: [Interest] { didSet { defaults.set(interests.map(\.rawValue), forKey: Keys.interests) } }
    var photo: UIImage?
    // People following you. Shown as a count only (no following count, no list of names).
    // Stays 0 until there is an account backend.
    var followers = 0

    private let defaults: UserDefaults

    // Used until the person types a name (Apple / Google sign-in don't hand one over yet).
    static let defaultName = "WYLD Explorer"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        name = defaults.string(forKey: Keys.name) ?? Self.defaultName
        let raw = defaults.stringArray(forKey: Keys.interests) ?? []
        interests = Interest.allCases.filter { raw.contains($0.rawValue) }
        if let data = try? Data(contentsOf: Self.photoURL) { photo = UIImage(data: data) }
    }

    // Two letters for the avatar when there is no photo ("Kevin Mathew" → "KM").
    var initials: String {
        let parts = name.split(separator: " ").prefix(2)
        let letters = parts.compactMap(\.first).map(String.init).joined()
        return letters.isEmpty ? "W" : letters.uppercased()
    }

    // Called when onboarding finishes.
    func adoptOnboarding(name: String?, interests picked: Set<Interest>) {
        if let name, !name.trimmingCharacters(in: .whitespaces).isEmpty {
            self.name = name.trimmingCharacters(in: .whitespaces)
        }
        if !picked.isEmpty {
            interests = Interest.allCases.filter(picked.contains)
        }
    }

    // Saves (or clears) the profile photo.
    func setPhoto(_ image: UIImage?) {
        photo = image
        if let data = image?.jpegData(compressionQuality: 0.85) {
            try? FileManager.default.createDirectory(at: Self.photoURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: Self.photoURL, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: Self.photoURL)
        }
    }

    private static var photoURL: URL {
        URL.applicationSupportDirectory.appending(path: "Profile/avatar.jpg")
    }

    private enum Keys {
        static let name = "wyld.profile.name"
        static let interests = "wyld.profile.interests"
    }
}

// Short labels and symbols for the profile's interest capsules.
extension Interest {
    var shortTitle: String {
        switch self {
        case .hiking: "Hiking"
        case .waterfalls: "Waterfalls"
        case .lakes: "Lakes"
        case .camping: "Camping"
        case .stargazing: "Stargazing"
        case .mountains: "Mountains"
        case .wildlife: "Wildlife"
        case .viewpoints: "Viewpoints"
        case .beaches: "Beaches"
        case .adventure: "Adventure"
        }
    }
}
