import Foundation

// All Explore content: sample data copied from Figma Section 17 (text and image names).
// Replace with real data once there is a backend.
enum ExploreCatalog {
    private static let visapurFinds: [ExploreFind] = [
        .init(photo: "4ed9b7d1f2", when: "Seen 2 days ago", title: "Karvi in bloom",
              quote: "“Karvi near the second gate. Purple all the way up — go before 9.” Neha K."),
        .init(photo: "0c64988a12", when: "Heard 6 days ago", title: "Whistling thrush",
              quote: "“Heard by the stream, views across to Lohagad.”"),
        .init(photo: "5c3ca60799", when: "Seen 5 days ago", title: "Blue Mormon",
              quote: "“Three of them near the caves.”")
    ]

    private static let sampleRoutes = ["Main", "Long", "Sunrise"]

    // Builds one sample place with its card and detail page.
    private static func sample(_ id: ExplorePlaceID, _ name: String,
                               tag: String, meta: String, level: ExploreLevel, rating: String, photo: String,
                               heroTag: String, location: String,
                               distance: String, time: String, climb: String, detailLevel: ExploreLevel,
                               km: Int, hours: Double, types: Set<ExploreTrailType>) -> ExplorePlace {
        ExplorePlace(
            id: id, name: name,
            card: .init(tag: tag, meta: meta, level: level, rating: rating, photo: photo),
            detail: .init(heroTag: heroTag, location: location, rating: rating, photos: [photo],
                          distance: distance, time: time, climb: climb, climbLabel: "Climb", level: detailLevel,
                          routes: sampleRoutes, mapStyle: .photo, finds: visapurFinds, isPrototyped: false),
            distanceKm: km, durationHours: hours, trailTypes: types,
            experiences: experiences(of: id))
    }

    static let places: [ExplorePlaceID: ExplorePlace] = {
        let list: [ExplorePlace] = [
            ExplorePlace(
                id: .visapur, name: "Visapur Fort",
                card: .init(tag: "Fort", meta: "Malavli · 5.5 km · ~3 h", level: .easy, rating: "4.6 ★", photo: "8d38814182"),
                detail: .init(heroTag: "Fort · best in monsoon", location: "Malavli, Pune · 52 km away", rating: "4.6 ★",
                              photos: ["8d38814182", "20927b4c32", "e9972e9895", "506fd58fcf"],
                              distance: "5.5 km", time: "~3 h", climb: "+150 m", climbLabel: "Climb", level: .easy,
                              routes: ["Main", "Long", "Sunrise"], mapStyle: .photo, finds: visapurFinds, isPrototyped: true),
                distanceKm: 52, durationHours: 3, trailTypes: [.fort, .viewpoint], experiences: experiences(of: .visapur)),
            ExplorePlace(
                id: .kaas, name: "Kaas Plateau",
                card: .init(tag: "Wildflowers", meta: "Satara · 4 km · ~2 h", level: .easy, rating: "4.7 ★", photo: "004b0d1c87"),
                detail: .init(heroTag: "Wildflowers · bloom Sep–Oct", location: "Satara · 125 km away", rating: "4.7 ★",
                              photos: ["004b0d1c87", "57a1b6bd3a", "bd8ec4ff02", "4d80b42709"],
                              distance: "4 km", time: "~2 h", climb: "+60 m", climbLabel: "Climb", level: .easy,
                              routes: ["Main loop", "Lake trail", "Flower walk"], mapStyle: .illustrated,
                              finds: [
                                .init(photo: "6e9280d3c2", when: "Seen yesterday", title: "Bladderwort carpet",
                                      quote: "“Purple everywhere past the first gate.”"),
                                .init(photo: "7c6713b12b", when: "Seen 3 days ago", title: "Smithia flowers",
                                      quote: "“Yellow patches near Kumudini lake.”"),
                                .init(photo: "9f772935a8", when: "Seen last week", title: "Indian Pond Heron",
                                      quote: "“At the lake edge early morning.”")
                              ], isPrototyped: true),
                distanceKm: 125, durationHours: 2, trailTypes: [.plateau, .lake, .viewpoint], experiences: experiences(of: .kaas)),
            ExplorePlace(
                id: .plusValley, name: "Plus Valley",
                card: .init(tag: "Valley", meta: "Tamhini · 8 km · ~5 h", level: .moderate, rating: "4.5 ★", photo: "9c2bd20fd2"),
                detail: .init(heroTag: "Valley · monsoon falls", location: "Tamhini, Pune · 60 km away", rating: "4.5 ★",
                              photos: ["9c2bd20fd2", "eb039cac31", "86c11711ed", "91b8b782e7"],
                              distance: "8 km", time: "~5 h", climb: "+350 m", climbLabel: "Climb back", level: .moderate,
                              routes: ["Main descent", "Waterfall loop", "Rim walk"], mapStyle: .illustrated,
                              finds: [
                                .init(photo: "0c64988a12", when: "Heard 2 days ago", title: "Malabar whistling thrush",
                                      quote: "“Loud by the second stream crossing.”"),
                                .init(photo: "5a2548dc65", when: "Seen 4 days ago", title: "Bicoloured frog",
                                      quote: "“On the rocks near the pools.”"),
                                .init(photo: "c12d557be8", when: "Seen last week", title: "Ground orchids",
                                      quote: "“Along the descent, left side.”")
                              ], isPrototyped: true),
                distanceKm: 60, durationHours: 5, trailTypes: [.waterfall, .forest], experiences: experiences(of: .plusValley)),
            ExplorePlace(
                id: .devkund, name: "Devkund Waterfall",
                card: .init(tag: "Waterfall", meta: "Bhira · 9 km · ~4 h", level: .easy, rating: "4.6 ★", photo: "66de5d8f4b"),
                detail: .init(heroTag: "Waterfall · plunge pool", location: "Bhira, Raigad · 85 km away", rating: "4.6 ★",
                              photos: ["66de5d8f4b", "224e4c827c", "2d1ea6aaf6", "2d1bc8357a"],
                              distance: "9 km", time: "~4 h", climb: "+120 m", climbLabel: "Climb", level: .easy,
                              routes: ["Bhira dam trail", "River trail"], mapStyle: .illustrated,
                              finds: [
                                .init(photo: "1712183b0c", when: "Seen 3 days ago", title: "Crimson Rose butterfly",
                                      quote: "“Near the last river crossing.”"),
                                .init(photo: "c0cce23b38", when: "Heard last week", title: "Indian Pitta",
                                      quote: "“Calling in the forest stretch.”"),
                                .init(photo: "c22c42c55a", when: "Seen last week", title: "Wild ginger",
                                      quote: "“Flowering along the trail.”")
                              ], isPrototyped: true),
                distanceKm: 85, durationHours: 4, trailTypes: [.waterfall, .forest, .lake], experiences: experiences(of: .devkund)),
            sample(.lohagad, "Lohagad Fort", tag: "Fort", meta: "Malavli · 6 km · ~3 h", level: .easy, rating: "4.6 ★", photo: "504b9bcfc8",
                   heroTag: "Fort · four great gates", location: "Malavli, Pune · 55 km away",
                   distance: "6 km", time: "~3 h", climb: "+250 m", detailLevel: .easy, km: 55, hours: 3, types: [.fort, .viewpoint]),
            sample(.rajmachi, "Rajmachi Fort", tag: "Fort", meta: "Lonavala · 15 km · ~6 h", level: .moderate, rating: "4.7 ★", photo: "214cecd22e",
                   heroTag: "Fort · twin forts", location: "Lonavala · 75 km away",
                   distance: "15 km", time: "~6 h", climb: "+400 m", detailLevel: .moderate, km: 75, hours: 6, types: [.fort, .viewpoint]),
            sample(.harishchandragad, "Harishchandragad", tag: "Fort", meta: "Khireshwar · 10 km · ~6 h", level: .hard, rating: "4.8 ★", photo: "666afd9bda",
                   heroTag: "Fort · Konkan Kada cliff", location: "Khireshwar, Ahilyanagar · 125 km away",
                   distance: "10 km", time: "~6 h", climb: "+950 m", detailLevel: .hard, km: 125, hours: 6, types: [.fort, .viewpoint]),
            sample(.sinhagad, "Sinhagad Fort", tag: "Fort", meta: "Donje · 5 km · ~3 h", level: .moderate, rating: "4.5 ★", photo: "7fe23a0285",
                   heroTag: "Fort · history walk", location: "Donje, Pune · 30 km away",
                   distance: "5 km", time: "~3 h", climb: "+600 m", detailLevel: .moderate, km: 30, hours: 3, types: [.fort, .viewpoint]),
            sample(.kumbhe, "Kumbhe Waterfall", tag: "Waterfall", meta: "Mangaon · 3 km · ~2 h", level: .easy, rating: "4.5 ★", photo: "337f68646f",
                   heroTag: "Waterfall · monsoon only", location: "Mangaon, Raigad · 110 km away",
                   distance: "3 km", time: "~2 h", climb: "+100 m", detailLevel: .easy, km: 110, hours: 2, types: [.waterfall, .forest]),
            sample(.kataldhar, "Kataldhar Waterfall", tag: "Waterfall", meta: "Lonavala · 9 km · ~5 h", level: .hard, rating: "4.6 ★", photo: "1f2837253f",
                   heroTag: "Waterfall · rock-cut bowl", location: "Lonavala · 70 km away",
                   distance: "9 km", time: "~5 h", climb: "+350 m", detailLevel: .hard, km: 70, hours: 5, types: [.waterfall]),
            sample(.zenith, "Zenith Waterfall", tag: "Waterfall", meta: "Khopoli · 3 km · ~2 h", level: .easy, rating: "4.2 ★", photo: "6b218b5f2e",
                   heroTag: "Waterfall · short walk", location: "Khopoli · 80 km away",
                   distance: "3 km", time: "~2 h", climb: "+80 m", detailLevel: .easy, km: 80, hours: 2, types: [.waterfall]),
            sample(.andharban, "Andharban", tag: "Forest", meta: "Tamhini · 13 km · ~6 h", level: .moderate, rating: "4.7 ★", photo: "e8bcccb425",
                   heroTag: "Forest · ridge descent", location: "Pimpri, Tamhini · 70 km away",
                   distance: "13 km", time: "~6 h", climb: "−450 m", detailLevel: .moderate, km: 70, hours: 6, types: [.forest, .lake]),
            sample(.bhimashankar, "Bhimashankar", tag: "Wildlife", meta: "Ambegaon · 8 km · ~4 h", level: .moderate, rating: "4.6 ★", photo: "d213de6997",
                   heroTag: "Forest · wildlife sanctuary", location: "Ambegaon, Pune · 110 km away",
                   distance: "8 km", time: "~4 h", climb: "+700 m", detailLevel: .moderate, km: 110, hours: 4, types: [.forest]),
            sample(.pawna, "Pawna Lake", tag: "Lake", meta: "Maval · 3 km · ~2 h", level: .easy, rating: "4.4 ★", photo: "64e01cedba",
                   heroTag: "Lake · sunrise shore", location: "Thakursai, Maval · 60 km away",
                   distance: "3 km", time: "~2 h", climb: "+50 m", detailLevel: .easy, km: 60, hours: 2, types: [.lake]),
            sample(.mulshi, "Mulshi Lake", tag: "Lake", meta: "Mulshi · 4 km · ~2 h", level: .easy, rating: "4.3 ★", photo: "4c13626309",
                   heroTag: "Lake · backwater path", location: "Mulshi, Pune · 45 km away",
                   distance: "4 km", time: "~2 h", climb: "+60 m", detailLevel: .easy, km: 45, hours: 2, types: [.lake])
        ]
        return Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }()

    // Looks up a place.
    static func place(_ id: ExplorePlaceID) -> ExplorePlace { places[id]! }

    // Places in each "Browse by type" category.
    static func members(of experience: ExploreExperience) -> [ExplorePlaceID] {
        switch experience {
        case .waterfalls: [.devkund, .kumbhe, .kataldhar, .plusValley, .zenith]
        case .forts: [.visapur, .lohagad, .rajmachi, .harishchandragad, .sinhagad]
        case .forest: [.andharban, .plusValley, .bhimashankar, .devkund, .kumbhe]
        case .lakes: [.pawna, .mulshi, .devkund, .kaas, .andharban]
        case .viewpoints: [.harishchandragad, .kaas, .rajmachi, .lohagad, .visapur, .sinhagad]
        case .birding: [.bhimashankar, .kaas, .andharban, .mulshi, .plusValley]
        }
    }

    // Categories a place belongs to.
    static func experiences(of id: ExplorePlaceID) -> Set<ExploreExperience> {
        Set(ExploreExperience.allCases.filter { members(of: $0).contains(id) })
    }

    // Subtitle on a category screen.
    static func categorySubtitle(_ experience: ExploreExperience) -> String {
        switch experience {
        case .waterfalls: "5 sample places · Flowing June–September"
        case .forts: "5 sample places · Stories on the trail"
        case .forest: "5 sample places · Quiet, shaded walks"
        case .lakes: "5 sample places · Slow mornings nearby"
        case .viewpoints: "6 sample places · Wide Sahyadri views"
        case .birding: "5 sample places · Watch from a distance"
        }
    }

    // Order used when listing filtered results: category order, first appearance wins.
    static let browseOrder: [ExplorePlaceID] = {
        var seen = Set<ExplorePlaceID>()
        return ExploreExperience.allCases.flatMap { members(of: $0) }.filter { seen.insert($0).inserted }
    }()

    // A tile in the "Browse by type" grid.
    struct ExperienceTile: Identifiable {
        var id: ExploreExperience { experience }
        let experience: ExploreExperience
        let subtitle: String
        let photo: String
        let height: CGFloat
        let scrimHeight: CGFloat
    }

    static let leftColumn: [ExperienceTile] = [
        .init(experience: .waterfalls, subtitle: "At their best now", photo: "a3c20be9ef", height: 260, scrimHeight: 120),
        .init(experience: .lakes, subtitle: "Slow mornings nearby", photo: "8642a86272", height: 150, scrimHeight: 105),
        .init(experience: .birding, subtitle: "Watch from a distance", photo: "79c7a080eb", height: 120, scrimHeight: 84)
    ]

    static let rightColumn: [ExperienceTile] = [
        .init(experience: .forts, subtitle: "Stories on the trail", photo: "911e73b12a", height: 150, scrimHeight: 105),
        .init(experience: .forest, subtitle: "Quiet, shaded walks", photo: "fd23d544a1", height: 270, scrimHeight: 120),
        .init(experience: .viewpoints, subtitle: "Wide Sahyadri views", photo: "7205c82173", height: 110, scrimHeight: 77)
    ]

    static let collections: [ExploreCollection] = [
        .init(id: .chaseTheMonsoon, title: "Chase the monsoon",
              carouselSubtitle: "6 trails where the rain makes it", pageSubtitle: "6 trails where the rain makes it", photo: "14e0b61bfd"),
        .init(id: .leavingToday, title: "Leaving today",
              carouselSubtitle: "Under 2 hours from Pune", pageSubtitle: "Under 2 hours from Pune · start by 10", photo: "911e73b12a"),
        .init(id: .bestOfSaturday, title: "Best of Saturday",
              carouselSubtitle: "Full-day treks worth the alarm", pageSubtitle: "Full-day treks worth the alarm", photo: "17adc8507d"),
        .init(id: .waterfallsAtFullFlow, title: "Waterfalls at full flow",
              carouselSubtitle: "Reported flowing this week", pageSubtitle: "Reported flowing this week", photo: "a3c20be9ef")
    ]

    // Looks up a collection.
    static func collection(_ id: ExploreCollectionID) -> ExploreCollection { collections.first { $0.id == id }! }

    // All four collection screens list the same rows in Figma.
    static let collectionRows: [ExploreCollectionRow] = [
        .init(place: .devkund, title: "Devkund Waterfall", meta: "Bhira · 8 km · ◆", photo: "a3c20be9ef"),
        .init(place: .visapur, title: "Visapur Fort", meta: "Malavli · 5.5 km · ●", photo: "17adc8507d"),
        .init(place: .plusValley, title: "Plus Valley Trail", meta: "Tamhini · 8.4 km · ▲", photo: "1b2bb6cdb0"),
        .init(place: .kaas, title: "Kaas Plateau", meta: "Satara · 4 km · ●", photo: "248fbb58ec")
    ]

    // A row in a collection or results list.
    struct ResultRow: Identifiable {
        var id: String { title }
        let place: ExplorePlaceID
        let title: String
        let meta: String
        let status: String
        let statusIsPositive: Bool
        let photo: String
        // Only Devkund has a prototype connection in Figma.
        let opensDetail: Bool
    }

    static let waterfallResults: [ResultRow] = [
        .init(place: .devkund, title: "Devkund Waterfall", meta: "Bhira · 112 km · ◆ Moderate · 8 km",
              status: "Reported flowing 2 days ago", statusIsPositive: true, photo: "a3c20be9ef", opensDetail: true),
        .init(place: .kataldhar, title: "Kataldhar Waterfall", meta: "Lonavala · 70 km · ▲ Hard · 9 km",
              status: "Reported flowing last week", statusIsPositive: true, photo: "1f2837253f", opensDetail: false),
        .init(place: .zenith, title: "Zenith Waterfall", meta: "Khopoli · 80 km · ● Easy · 3 km",
              status: "No recent reports", statusIsPositive: false, photo: "6b218b5f2e", opensDetail: false)
    ]
}
