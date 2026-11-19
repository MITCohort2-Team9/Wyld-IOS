import SwiftUI
import UIKit

/// Temporary main-app entry point shown after onboarding.
/// Replace with the real tab view (Discover · My Journey · Community) — keep
/// the Preferences entry so interests and location can be changed later.
struct HomePlaceholderView: View {
    @Environment(UserPreferences.self) private var preferences

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: WYLD.Spacing.xs) {
                        WYLDHeaderLogo()
                        Text("Onboarding complete. The main app goes here.")
                            .font(.subheadline)
                            .foregroundStyle(WYLD.Palette.mutedGrey)
                    }
                    .padding(.vertical, WYLD.Spacing.xs)
                }
                Section("Your interests") {
                    Text(preferences.selectedInterests.isEmpty ? "None selected"
                         : preferences.selectedInterests.map(\.title).sorted().joined(separator: ", "))
                        .font(.subheadline)
                }
                Section {
                    NavigationLink("Preferences") { PreferencesView() }
                }
            }
            .navigationTitle("Home")
        }
        .tint(WYLD.Palette.forest)
    }
}

/// Lets people revisit their interests and location choice after onboarding.
struct PreferencesView: View {
    @Environment(UserPreferences.self) private var preferences
    @Environment(\.openURL) private var openURL
    @State private var location = LocationManager()

    var body: some View {
        List {
            Section {
                InterestGrid(categories: InterestCategory.allCases)
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
            } header: {
                Text("Interests")
            } footer: {
                Text("Pick at least \(InterestCategory.minimumSelection) so Discover can tailor suggestions.")
            }

            Section("Location") {
                LabeledContent("Access", value: statusText)
                switch location.status {
                case .notDetermined:
                    Button("Allow Location") { location.requestWhenInUse() }
                case .denied, .restricted:
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                default:
                    EmptyView()
                }
            }

            #if DEBUG
            Section {
                Button("Replay onboarding (debug)", role: .destructive) { preferences.resetOnboarding() }
            }
            #endif
        }
        .navigationTitle("Preferences")
        .onChange(of: location.status) { _, _ in preferences.locationAccess = location.access }
    }

    private var statusText: String {
        switch location.status {
        case .authorizedWhenInUse, .authorizedAlways: "While using the app"
        case .denied: "Off"
        case .restricted: "Restricted"
        default: "Not set"
        }
    }
}

#Preview { HomePlaceholderView().environment(UserPreferences()) }
