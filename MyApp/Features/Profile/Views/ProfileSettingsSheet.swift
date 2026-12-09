import SwiftUI
import PhotosUI

// Profile › Settings: change photo, name and interests; sign out.
struct ProfileSettingsSheet: View {
    @Environment(UserProfile.self) private var profile
    @Environment(\.dismiss) private var dismiss
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = true

    @State private var pickedItem: PhotosPickerItem?
    @State private var confirmSignOut = false

    var body: some View {
        @Bindable var profile = profile
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        ProfileAvatar(size: 64)
                        VStack(alignment: .leading, spacing: 8) {
                            PhotosPicker(selection: $pickedItem, matching: .images) {
                                Text(profile.photo == nil ? "Add photo" : "Change photo")
                            }
                            if profile.photo != nil {
                                Button("Remove photo", role: .destructive) { profile.setPhoto(nil) }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    TextField("Name", text: $profile.name)
                        .textContentType(.name)
                        .submitLabel(.done)
                }

                Section {
                    ForEach(Interest.allCases) { interest in
                        let on = profile.interests.contains(interest)
                        Button {
                            if on {
                                profile.interests.removeAll { $0 == interest }
                            } else {
                                profile.interests = Interest.allCases.filter { profile.interests.contains($0) || $0 == interest }
                            }
                        } label: {
                            HStack {
                                Label { Text(interest.title) } icon: { Image(systemName: interest.symbol) }
                                Spacer()
                                if on { Image(systemName: "checkmark").foregroundStyle(Color.wyld.forest) }
                            }
                            .contentShape(Rectangle())
                        }
                        .foregroundStyle(Color.wyld.textPrimary)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                } header: {
                    Text("Interests")
                } footer: {
                    Text("Shown on your profile and used to pick treks for you.")
                }

                Section {
                    Button("Sign out", role: .destructive) { confirmSignOut = true }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Sign out of WYLD?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) {
                    dismiss()
                    onboardingComplete = false
                }
            }
        }
        .tint(Color.wyld.forest)
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    await MainActor.run { profile.setPhoto(image) }
                }
                await MainActor.run { pickedItem = nil }
            }
        }
    }
}
