import UIKit
import CoreLocation

#if DEBUG
// Simulator check for the Atlas and nature records: `-wyldScreen atlas -wyldSeedFinds YES`
// adds a few example finds on real trails (once). Never runs without that launch argument.
enum DebugNatureSeed {
    static let marker = "[debug seed]"

    @MainActor
    static func seedIfAsked(_ env: AppEnvironment) {
        guard UserDefaults.standard.bool(forKey: "wyldSeedFinds"),
              !env.store.findings.contains(where: { $0.note.hasPrefix(marker) }) else { return }
        let examples: [(trek: String, t: CGFloat, photo: String, species: String?, category: NatureCategory, detail: String?, count: Int?)] = [
            ("plus-valley", 0.55, "find-plus-valley-1", "Rhacophorus malabaricus", .amphibian, "Resting", 1),
            ("plus-valley", 0.3, "find-plus-valley-2", "Strobilanthes callosa", .tree, "Flowering", nil),
            ("visapur-fort", 0.6, "find-visapur-fort-1", "Bos gaurus", .mammal, "Feeding", 3),
            ("visapur-fort", 0.25, "find-visapur-fort-2", "Danaus chrysippus", .butterfly, "Feeding", 1),
            ("devkund-waterfall", 0.9, "find-devkund-waterfall-1", nil, .water, "Waterfall", nil),
            ("kaas-plateau", 0.5, "find-kaas-plateau-1", "Impatiens lawii", .flower, "Flowering", nil),
        ]
        for (i, e) in examples.enumerated() {
            let trek = Trek.byID(e.trek)
            let c = trek.pointAlongRoute(e.t)
            let species = e.species.flatMap(SpeciesCatalog.species(scientificName:))
            let photo = UIImage(named: "Finds/\(e.photo)")?.jpegData(compressionQuality: 0.8)
            let file = photo.flatMap { try? env.store.savePhoto($0) }
            env.store.add(Finding(
                id: UUID(), trailID: e.trek, sessionID: nil, questID: nil, checkpointIndex: nil,
                type: e.category.findingType.rawValue, note: marker, photoFileName: file ?? "",
                capturedAt: .now.addingTimeInterval(-Double(i) * 86_400 * 9),
                coordinate: Coordinate(c), horizontalAccuracy: 8, syncState: .queued,
                category: e.category.rawValue, speciesName: species?.commonName,
                scientificName: species?.scientificName, detail: e.detail, count: e.count,
                confidence: species == nil ? nil : .sure, altitude: 640))
        }
        Task { await env.nature.checkPending() }
    }
}
#endif
