import Foundation

/// Source of trail content (routes, checkpoints, quests, special places).
/// A real implementation would fetch from the WYLD content API and cache for offline use.
protocol TrailProviding {
    var allTrails: [Trail] { get }
    func trail(id: String) -> Trail?
    func discoveries(forTrail id: String) -> [TrailDiscovery]
}

/// SAMPLE DATA — clearly illustrative. Route geometry approximates the real
/// trails but is not surveyed; checkpoints, quests and places mirror the Figma
/// content for Section 14 · Active Trek.
struct SampleTrailRepository: TrailProviding {
    let allTrails: [Trail] = [Self.visapur, Self.rajmachi, Self.plusValley]

    func trail(id: String) -> Trail? { allTrails.first { $0.id == id } }

    func discoveries(forTrail id: String) -> [TrailDiscovery] {
        guard id == Self.visapur.id else { return [] }
        return [
            TrailDiscovery(id: "d1", title: "Rock-cut steps and second gate", category: "Historic",
                           subtitle: "Documented at Visapur Fort · 3 months ago\nSteps cut into the basalt lead up to the inner gate.",
                           imageName: "discovery_rock_cut_steps"),
            TrailDiscovery(id: "d2", title: "Ledge facing Lohagad", category: "Viewpoint",
                           subtitle: "Found at Visapur Fort · 2 weeks ago", imageName: "discovery_ledge_lohagad"),
            TrailDiscovery(id: "d3", title: "Bhaje cave cells", category: "Historic",
                           subtitle: "Documented at Bhaje · 1 month ago", imageName: "discovery_bhaje_caves"),
            TrailDiscovery(id: "d4", title: "Basalt cliff band", category: "Geology",
                           subtitle: "Recorded at Visapur", imageName: "discovery_basalt_cliff"),
            TrailDiscovery(id: "d5", title: "Cloud line below the plateau", category: "Landscape",
                           subtitle: "Found at Visapur Fort · typically Jun–Sep", imageName: "discovery_cloud_line"),
        ]
    }

    // MARK: Visapur Fort (primary Figma trail)

    static let visapur = Trail(
        id: "visapur-fort",
        name: "Visapur Fort Trail",
        destination: "Visapur Fort",
        difficulty: .easy,
        distanceKm: 5.5,
        durationText: "~3 h",
        summary: "A short climb from Malavli to the broad top of Visapur, past rock-cut steps and two gates. Views across to Lohagad.",
        elevationGainMeters: 150,
        startingPoint: "Bhaje village trailhead, Malavli",
        access: "Forest entry fee; gate closes 5 pm (sample)",
        heroImageName: "discovery_rock_cut_steps",
        route: [
            Coordinate(18.73180, 73.47950), Coordinate(18.73110, 73.48060), Coordinate(18.73030, 73.48130),
            Coordinate(18.72990, 73.48260), Coordinate(18.72930, 73.48380), Coordinate(18.72850, 73.48460),
            Coordinate(18.72760, 73.48510), Coordinate(18.72680, 73.48600), Coordinate(18.72620, 73.48720),
            Coordinate(18.72550, 73.48790), Coordinate(18.72490, 73.48880), Coordinate(18.72440, 73.48960),
            Coordinate(18.72380, 73.49020), Coordinate(18.72320, 73.49080), Coordinate(18.72260, 73.49140),
        ],
        checkpoints: [
            Checkpoint(index: 1, name: "First gate", coordinate: Coordinate(18.72990, 73.48260)),
            Checkpoint(index: 2, name: "Second gate junction", coordinate: Coordinate(18.72760, 73.48510)),
            Checkpoint(index: 3, name: "Rock-cut cistern", coordinate: Coordinate(18.72550, 73.48790)),
            Checkpoint(index: 4, name: "Upper ramparts", coordinate: Coordinate(18.72380, 73.49020)),
        ],
        specialPlaces: [
            SpecialPlace(id: "lohagad-overlook", name: "Lohagad overlook", kind: .viewpoint,
                         coordinate: Coordinate(18.72600, 73.49080),
                         summary: "Open ledge facing Lohagad across the valley.",
                         offTrailMeters: 340, imageName: "discovery_ledge_lohagad",
                         verification: "Community-documented · not yet verified"),
            SpecialPlace(id: "old-stone-wall", name: "Old stone wall", kind: .landmark,
                         coordinate: Coordinate(18.72880, 73.48250),
                         summary: "A run of dressed stone from the old outer fortification.",
                         offTrailMeters: 120, imageName: "discovery_basalt_cliff",
                         verification: "Community-documented · not yet verified"),
            SpecialPlace(id: "bhaje-caves", name: "Bhaje caves", kind: .historic,
                         coordinate: Coordinate(18.73290, 73.48020),
                         summary: "Rock-cut Buddhist caves from the 2nd century BCE.",
                         offTrailMeters: 1200, imageName: "discovery_bhaje_caves",
                         verification: "Verified place"),
        ],
        restrictedAreas: [
            RestrictedArea(id: "closed-section", title: "Restricted area ahead",
                           message: "This section may have access restrictions. Check the available access information before proceeding.",
                           accessInfo: "Sample data: the upper eastern bastion is sometimes closed by the Forest Department after heavy rain. Follow posted signs and instructions from forest staff.",
                           center: Coordinate(18.72470, 73.48920), radiusMeters: 45, affectsSegment: "3–4"),
        ],
        questTemplates: [
            Quest(id: "reach-first-gate", title: "Reach the first gate",
                  summary: "Walk to the first gate — it unlocks when you arrive.",
                  detail: "Reach the first gate of Visapur. Your GPS position confirms the visit.",
                  category: "Explore", checkpointIndex: 1,
                  requirements: [QuestRequirement(title: "Arrive at checkpoint 1", detail: "Confirmed automatically by GPS", isAutomatic: true)],
                  safetyNote: nil, suggestedFindingType: FindingType.historic.rawValue, contextImageName: "discovery_rock_cut_steps",
                  state: .locked),
            Quest(id: "map-unclear-junction", title: "Map an unclear junction",
                  summary: "Photograph the fork past the second gate and mark the marked path.",
                  detail: "Past the second gate the path splits three ways. Help the next person take the right one.",
                  category: "Document the trail", checkpointIndex: 2,
                  requirements: [
                    QuestRequirement(title: "GPS position of the junction", detail: "Attached automatically when you capture", isAutomatic: true),
                    QuestRequirement(title: "Photo showing the paths", detail: "Stand on the trail — no need to walk the unknown path", isAutomatic: false),
                    QuestRequirement(title: "Which path is the marked route", detail: "Only if you can tell safely · optional", isAutomatic: false),
                    QuestRequirement(title: "Missing or misleading signs", detail: "Optional", isAutomatic: false),
                  ],
                  safetyNote: "Don’t leave the trail to investigate an unknown path.",
                  suggestedFindingType: FindingType.trailJunction.rawValue, contextImageName: "quest_trail_junction",
                  state: .locked),
            Quest(id: "document-overlook", title: "Document an overlook",
                  summary: "Find a viewpoint not yet in the database — photo + short note.",
                  detail: "Spotted a viewpoint that isn’t on the map yet? Photograph it from a safe spot and add a short note.",
                  category: "Discover", checkpointIndex: nil,
                  requirements: [
                    QuestRequirement(title: "GPS position", detail: "Attached automatically when you capture", isAutomatic: true),
                    QuestRequirement(title: "Photo of the view", detail: "From a safe, stable spot", isAutomatic: false),
                    QuestRequirement(title: "Short note", detail: "What can you see from here?", isAutomatic: false),
                  ],
                  safetyNote: "Stay back from cliff edges.",
                  suggestedFindingType: FindingType.viewpoint.rawValue, contextImageName: "discovery_ledge_lohagad",
                  state: .available),
            Quest(id: "verify-hidden-landmark", title: "Verify a hidden landmark",
                  summary: "Confirm the rock-cut cistern matches its map position.",
                  detail: "The cistern near checkpoint 3 was added from an old survey. Confirm it is where the map says.",
                  category: "Verify", checkpointIndex: 3,
                  requirements: [
                    QuestRequirement(title: "GPS position of the cistern", detail: "Attached automatically when you capture", isAutomatic: true),
                    QuestRequirement(title: "Photo of the cistern", detail: "Any angle is fine", isAutomatic: false),
                  ],
                  safetyNote: "Cisterns can be deep — don’t lean over the edge.",
                  suggestedFindingType: FindingType.historic.rawValue, contextImageName: "discovery_rock_cut_steps",
                  state: .locked),
            Quest(id: "reach-upper-ramparts", title: "Reach the upper ramparts",
                  summary: "Make it to the ramparts at the top of the fort.",
                  detail: "Reach the upper ramparts of Visapur. Your GPS position confirms the visit.",
                  category: "Explore", checkpointIndex: 4,
                  requirements: [QuestRequirement(title: "Arrive at checkpoint 4", detail: "Confirmed automatically by GPS", isAutomatic: true)],
                  safetyNote: nil, suggestedFindingType: FindingType.viewpoint.rawValue, contextImageName: "discovery_cloud_line",
                  state: .locked),
        ],
        isSampleData: true
    )

    // MARK: Secondary sample trails (used by the schedule list)

    static let rajmachi = Trail(
        id: "rajmachi-fort",
        name: "Rajmachi Fort Trail",
        destination: "Rajmachi Fort",
        difficulty: .moderate,
        distanceKm: 7.2,
        durationText: "~4 h",
        summary: "From Udhewadi village up to the twin forts of Shrivardhan and Manaranjan.",
        elevationGainMeters: 260,
        startingPoint: "Udhewadi village",
        access: "Village road; no entry fee (sample)",
        heroImageName: "discovery_basalt_cliff",
        route: [
            Coordinate(18.82820, 73.40100), Coordinate(18.82950, 73.40020), Coordinate(18.83080, 73.39930),
            Coordinate(18.83160, 73.39820), Coordinate(18.83250, 73.39700), Coordinate(18.83330, 73.39610),
        ],
        checkpoints: [
            Checkpoint(index: 1, name: "Kaleshwar temple", coordinate: Coordinate(18.83080, 73.39930)),
            Checkpoint(index: 2, name: "Shrivardhan gate", coordinate: Coordinate(18.83330, 73.39610)),
        ],
        specialPlaces: [],
        restrictedAreas: [],
        questTemplates: [
            Quest(id: "rajmachi-gate", title: "Reach Shrivardhan gate",
                  summary: "Walk up to the main gate.", detail: "Reach the gate of Shrivardhan.",
                  category: "Explore", checkpointIndex: 2,
                  requirements: [QuestRequirement(title: "Arrive at checkpoint 2", detail: "Confirmed automatically by GPS", isAutomatic: true)],
                  safetyNote: nil, suggestedFindingType: FindingType.historic.rawValue, contextImageName: nil, state: .locked),
        ],
        isSampleData: true
    )

    static let plusValley = Trail(
        id: "plus-valley",
        name: "Plus Valley Trail",
        destination: "Plus Valley",
        difficulty: .moderate,
        distanceKm: 6.0,
        durationText: "~4 h",
        summary: "A steep descent from Tamhini into a waterfall-carved gorge.",
        elevationGainMeters: 310,
        startingPoint: "Tamhini Ghat roadside",
        access: "Monsoon closures possible (sample)",
        heroImageName: "discovery_cloud_line",
        route: [
            Coordinate(18.46420, 73.43050), Coordinate(18.46330, 73.42960), Coordinate(18.46250, 73.42850),
            Coordinate(18.46180, 73.42760), Coordinate(18.46090, 73.42690),
        ],
        checkpoints: [
            Checkpoint(index: 1, name: "Valley rim", coordinate: Coordinate(18.46250, 73.42850)),
            Checkpoint(index: 2, name: "Valley floor", coordinate: Coordinate(18.46090, 73.42690)),
        ],
        specialPlaces: [],
        restrictedAreas: [],
        questTemplates: [
            Quest(id: "plus-floor", title: "Reach the valley floor",
                  summary: "Descend to the bottom of the valley.", detail: "Reach the valley floor.",
                  category: "Explore", checkpointIndex: 2,
                  requirements: [QuestRequirement(title: "Arrive at checkpoint 2", detail: "Confirmed automatically by GPS", isAutomatic: true)],
                  safetyNote: "Rocks are slippery after rain.", suggestedFindingType: FindingType.water.rawValue, contextImageName: nil, state: .locked),
        ],
        isSampleData: true
    )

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
