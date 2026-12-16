import SwiftUI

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
