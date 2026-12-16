import SwiftUI

// Shared pieces for nature finds: choice chips, the species picker and rarity badges.

/// A selectable capsule (category, detail, filter).
struct ChoiceChip: View {
    let title: String
    var systemImage: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage).font(AppFont.system(size: 12, weight: .semibold))
                }
                Text(title).font(AppFont.font(.subheadline).weight(.semibold))
            }
            .foregroundStyle(isSelected ? WyldColor.bgRaised : WyldColor.textPrimary)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(isSelected ? WyldColor.textPrimary : WyldColor.bgRaised, in: Capsule())
            .overlay(Capsule().stroke(isSelected ? .clear : WyldColor.lineSeparator, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Small label with the rarity colour (e.g. "◆ Rare").
struct RarityBadge: View {
    let rarity: SightingRarity
    var isNotable = false

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(rarity.color)
                .overlay(Circle().stroke(rarity.edge, lineWidth: 0.75))
                .frame(width: 9, height: 9)
            Text(isNotable ? "\(rarity.rawValue) · Notable" : rarity.rawValue)
                .font(AppFont.font(.caption).weight(.semibold))
                .foregroundStyle(WyldColor.textPrimary)
        }
        .padding(.horizontal, 9)
        .frame(height: 24)
        .background(WyldColor.bgRaised, in: Capsule())
        .overlay(Capsule().stroke(rarity.color, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isNotable ? "\(rarity.rawValue), notable sighting" : rarity.rawValue)
    }
}

/// What the public records say about a find: rarity, records nearby, conservation status.
struct NatureCheckCard: View {
    let check: NatureCheck?
    /// The find has a name and a place but hasn't been checked (offline).
    var isWaiting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let check {
                HStack(spacing: 8) {
                    RarityBadge(rarity: check.rarity, isNotable: check.isNotable)
                    if let status = IUCN.label(check.iucnCode) {
                        Text(status)
                            .font(AppFont.font(.caption).weight(.semibold))
                            .foregroundStyle(IUCN.isThreatened(check.iucnCode) ? WyldColor.statusWarning : WyldColor.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
                Text(check.summary)
                    .font(AppFont.font(.footnote))
                    .foregroundStyle(WyldColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("From GBIF, the open database of biodiversity records researchers publish to.")
                    .font(AppFont.font(.caption2))
                    .foregroundStyle(WyldColor.textTertiary)
            } else if isWaiting {
                Label("Rarity is checked against public records when you're online.", systemImage: "icloud.and.arrow.up")
                    .font(AppFont.font(.footnote))
                    .foregroundStyle(WyldColor.textSecondary)
            } else {
                Label("Name it to see how rare it is here.", systemImage: "questionmark.circle")
                    .font(AppFont.font(.footnote))
                    .foregroundStyle(WyldColor.textSecondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(WyldColor.lineSeparator, lineWidth: 1))
    }
}

/// Pick what was seen: the common species of these treks first (offline), then any
/// species by name from GBIF when online. "Not sure" is always an option.
struct SpeciesPickerSheet: View {
    let category: NatureCategory
    let onPick: (SpeciesInfo?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var online: [SpeciesInfo] = []
    @State private var searching = false

    private var local: [SpeciesInfo] { SpeciesCatalog.search(query, in: category) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        onPick(nil)
                        dismiss()
                    } label: {
                        Label("Not sure what it is", systemImage: "questionmark.circle")
                            .font(AppFont.font(.body))
                            .foregroundStyle(WyldColor.textPrimary)
                    }
                }
                if !local.isEmpty {
                    Section("Often seen on these treks") {
                        ForEach(local) { row($0) }
                    }
                }
                if !onlineOnly.isEmpty {
                    Section("All species") {
                        ForEach(onlineOnly) { row($0) }
                    }
                } else if searching {
                    Section { ProgressView().frame(maxWidth: .infinity) }
                }
                if query.count >= 3, !searching, local.isEmpty, onlineOnly.isEmpty {
                    Section {
                        Text("No matches. Choose \"Not sure\" and describe it in the note.")
                            .font(AppFont.font(.footnote))
                            .foregroundStyle(WyldColor.textSecondary)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(WyldColor.bgSurface)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Search \(category.rawValue.lowercased())s")
            .navigationTitle(category.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .task(id: query) { await searchOnline() }
        }
    }

    private var onlineOnly: [SpeciesInfo] {
        online.filter { o in !local.contains { $0.scientificName == o.scientificName } }
    }

    private func row(_ species: SpeciesInfo) -> some View {
        Button {
            onPick(species)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(species.commonName)
                    .font(AppFont.font(.body))
                    .foregroundStyle(WyldColor.textPrimary)
                Text(species.scientificName)
                    .font(AppFont.font(.footnote).italic())
                    .foregroundStyle(WyldColor.textSecondary)
            }
        }
    }

    private func searchOnline() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard text.count >= 3 else { online = []; return }
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }
        searching = true
        defer { searching = false }
        online = (try? await GBIF.searchSpecies(text, category: category)) ?? []
    }
}
