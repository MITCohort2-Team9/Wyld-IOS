import Foundation

/// Source of trail content (routes, checkpoints, quests, special places).
/// A real implementation would fetch from the WYLD content API and cache for offline use.
protocol TrailProviding {
    var allTrails: [Trail] { get }
    func trail(id: String) -> Trail?
    func discoveries(forTrail id: String) -> [TrailDiscovery]
}

/// Trails for every trek, built from `TrekCatalog` (the shared source of trek facts):
/// OpenStreetMap route geometry, named checkpoints and special places. Treks without a
/// mapped route (Kaas Plateau) get a GPS-only trail: a start point and no route progress.
/// Quests are game content generated from the checkpoints.
struct SampleTrailRepository: TrailProviding {
    let allTrails: [Trail] = TrekCatalog.all.map(Self.trail(from:))

    func trail(id: String) -> Trail? { allTrails.first { $0.id == id } }

    // Community posts (illustrative demo content), only for Visapur so far.
    func discoveries(forTrail id: String) -> [TrailDiscovery] {
        guard id == "visapur-fort" else { return [] }
        return [
            TrailDiscovery(id: "d1", title: "Rock-cut steps", category: "Historic",
                           subtitle: "Shared by a WYLD trekker at Visapur Fort\nSteps cut into the basalt below the ramparts.",
                           imageName: "discovery_rock_cut_steps"),
            TrailDiscovery(id: "d2", title: "Ledge facing Lohagad", category: "Viewpoint",
                           subtitle: "Shared by a WYLD trekker at Visapur Fort", imageName: "discovery_ledge_lohagad"),
            TrailDiscovery(id: "d3", title: "Bhaje cave cells", category: "Historic",
                           subtitle: "Shared by a WYLD trekker at Bhaje", imageName: "discovery_bhaje_caves"),
            TrailDiscovery(id: "d4", title: "Basalt cliff band", category: "Geology",
                           subtitle: "Shared by a WYLD trekker at Visapur", imageName: "discovery_basalt_cliff"),
            TrailDiscovery(id: "d5", title: "Cloud line below the plateau", category: "Landscape",
                           subtitle: "Shared by a WYLD trekker at Visapur Fort · Jun–Sep", imageName: "discovery_cloud_line"),
        ]
    }

    // Kept for the module's tests and previews.
    static var visapur: Trail { trail(from: TrekCatalog.facts("visapur-fort")!) }
    static var rajmachi: Trail { trail(from: TrekCatalog.facts("rajmachi-fort")!) }
    static var plusValley: Trail { trail(from: TrekCatalog.facts("plus-valley")!) }

    /// A trail built from a trek's facts.
    static func trail(from f: TrekFacts) -> Trail {
        Trail(
            id: f.id,
            name: "\(f.name) · \(f.routeName)",
            destination: f.name,
            difficulty: f.difficulty,
            distanceKm: f.distanceKm,
            durationText: f.durationText,
            summary: f.summary,
            elevationGainMeters: f.climbMeters,
            startingPoint: f.startingPoint,
            access: f.access,
            heroImageName: nil,
            route: f.route,
            checkpoints: f.isMapped ? f.checkpoints : [],
            specialPlaces: f.specialPlaces,
            restrictedAreas: [],
            questTemplates: f.isMapped ? quests(for: f) : [],
            isSampleData: false)
    }

    /// Game quests: reach each checkpoint after the start, plus two open quests.
    static func quests(for f: TrekFacts) -> [Quest] {
        var list: [Quest] = f.checkpoints.dropFirst().map { cp in
            Quest(id: "\(f.id)-reach-\(cp.index)", title: "Reach \(cp.name)",
                  summary: "Walk to \(cp.name) — it unlocks when you arrive.",
                  detail: "Reach \(cp.name) on the \(f.routeName). Your GPS position confirms the visit.",
                  category: "Explore", checkpointIndex: cp.index,
                  requirements: [QuestRequirement(title: "Arrive at checkpoint \(cp.index)", detail: "Confirmed automatically by GPS", isAutomatic: true)],
                  safetyNote: nil, suggestedFindingType: FindingType.viewpoint.rawValue, contextImageName: nil,
                  state: .locked)
        }
        list.append(Quest(id: "\(f.id)-document-overlook", title: "Document a viewpoint",
                          summary: "Photograph a view that isn't on the map yet and add a short note.",
                          detail: "Spotted a viewpoint that isn't on the map yet? Photograph it from a safe spot and add a short note.",
                          category: "Discover", checkpointIndex: nil,
                          requirements: [
                            QuestRequirement(title: "GPS position", detail: "Attached automatically when you capture", isAutomatic: true),
                            QuestRequirement(title: "Photo of the view", detail: "From a safe, stable spot", isAutomatic: false),
                            QuestRequirement(title: "Short note", detail: "What can you see from here?", isAutomatic: false),
                          ],
                          safetyNote: "Stay back from cliff edges.",
                          suggestedFindingType: FindingType.viewpoint.rawValue, contextImageName: nil, state: .available))
        list.append(Quest(id: "\(f.id)-record-find", title: "Record a plant or animal",
                          summary: "Photograph something living on the trail and name it if you can.",
                          detail: "Photograph a plant, bird, butterfly or frog without disturbing it. Reviewers confirm the species later.",
                          category: "Discover", checkpointIndex: nil,
                          requirements: [
                            QuestRequirement(title: "GPS position", detail: "Attached automatically when you capture", isAutomatic: true),
                            QuestRequirement(title: "Photo", detail: "Don't pick, handle or chase anything", isAutomatic: false),
                          ],
                          safetyNote: nil,
                          suggestedFindingType: FindingType.wildlife.rawValue, contextImageName: nil, state: .available))
        return list
    }

    /// Seeded on first launch so the scheduled-trek entry (MJ/10) has content.
    static func sampleSchedule(now: Date = .now) -> [ScheduledTrek] {
        let calendar = Calendar.current
        let today630 = calendar.date(bySettingHour: 6, minute: 30, second: 0, of: now) ?? now
        return [
            ScheduledTrek(id: UUID(), trailID: visapur.id, date: today630, crewName: nil),
            ScheduledTrek(id: UUID(), trailID: rajmachi.id,
                          date: calendar.date(byAdding: .day, value: -3, to: today630) ?? now, crewName: nil),
            ScheduledTrek(id: UUID(), trailID: plusValley.id,
                          date: calendar.date(byAdding: .day, value: 7, to: today630) ?? now, crewName: "Sunday Sahyadri crew"),
        ]
    }
}
