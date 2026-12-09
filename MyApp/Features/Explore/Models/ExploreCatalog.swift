import Foundation

// Demo content: facts verified OpenStreetMap, SRTM/OpenTopoData, OSRM and Wikipedia (via TrekCatalog);
// community posts are illustrative.
//
// All Explore content. Places are the Discover treks: every card, category and filter reads the
// same `Trek` / `TrekFacts` values, so Explore always shows the same numbers as Discover.
enum ExploreCatalog {
    // One place built from its trek.
    private static func place(from trek: Trek) -> ExplorePlace {
        let f = trek.facts
        let id = ExplorePlaceID(rawValue: trek.id)!
        let level = ExploreLevel(rawValue: trek.difficulty) ?? .moderate
        let photos = trek.photo.imageNames
        let area = f.area.components(separatedBy: ",").first ?? f.area
        return ExplorePlace(
            id: id, name: trek.name,
            card: .init(tag: trek.tag.components(separatedBy: " · ").first ?? trek.tag,
                        meta: "\(area) · \(trek.distanceLabel) · \(trek.durationLabel)",
                        level: level, rating: trek.ratingLabel, photo: photos[0]),
            detail: .init(heroTag: trek.tag, location: trek.location, rating: trek.ratingLabel, photos: photos,
                          distance: trek.distanceLabel, time: trek.durationLabel, climb: trek.climbValue,
                          climbLabel: trek.climbLabel, level: level, routes: trek.routes, mapStyle: .illustrated,
                          finds: trek.finds.indices.map { i in
                              ExploreFind(photo: trek.findImageName(i), when: trek.finds[i].when,
                                          title: trek.finds[i].name, quote: trek.finds[i].quote)
                          },
                          isPrototyped: true),
            distanceKm: f.roadKmFromPune, durationHours: hours(f.durationText),
            trailTypes: trailTypes[id] ?? [], experiences: experiences(of: id))
    }

    // "~4.5 h return" → 4.5 (2 when there is no number, e.g. "Your pace").
    private static func hours(_ text: String) -> Double {
        let n = text.split(whereSeparator: { !($0.isNumber || $0 == ".") }).first.flatMap { Double($0) }
        return n ?? 2
    }

    private static let trailTypes: [ExplorePlaceID: Set<ExploreTrailType>] = [
        .visapur: [.fort, .viewpoint], .lohagad: [.fort, .viewpoint], .rajmachi: [.fort, .cave, .viewpoint],
        .sinhagad: [.fort, .viewpoint], .rajgad: [.fort, .viewpoint], .torna: [.fort, .viewpoint],
        .tikona: [.fort, .lake, .viewpoint], .harishchandragad: [.fort, .cave, .viewpoint],
        .kaas: [.plateau], .plusValley: [.waterfall, .forest], .devkund: [.waterfall, .riverGhat],
        .andharban: [.forest, .waterfall],
    ]

    static let places: [ExplorePlaceID: ExplorePlace] = {
        Dictionary(uniqueKeysWithValues: Trek.all.map { trek in
            let p = place(from: trek)
            return (p.id, p)
        })
    }()

    // Looks up a place.
    static func place(_ id: ExplorePlaceID) -> ExplorePlace { places[id]! }

    // Places in each "Browse by type" category.
    static func members(of experience: ExploreExperience) -> [ExplorePlaceID] {
        switch experience {
        case .waterfalls: [.devkund, .plusValley, .andharban]
        case .forts: [.visapur, .lohagad, .rajmachi, .sinhagad, .rajgad, .torna, .tikona, .harishchandragad]
        case .forest: [.andharban, .plusValley, .devkund, .harishchandragad]
        case .lakes: [.tikona, .devkund, .kaas]
        case .viewpoints: [.harishchandragad, .torna, .rajgad, .sinhagad, .lohagad, .visapur, .kaas]
        case .birding: [.andharban, .plusValley, .devkund, .harishchandragad, .kaas]
        }
    }

    // Categories a place belongs to.
    static func experiences(of id: ExplorePlaceID) -> Set<ExploreExperience> {
        Set(ExploreExperience.allCases.filter { members(of: $0).contains(id) })
    }

    // Subtitle on a category screen.
    static func categorySubtitle(_ experience: ExploreExperience) -> String {
        let n = members(of: experience).count
        let line: String = switch experience {
        case .waterfalls: "Flowing June–September"
        case .forts: "Stories on the trail"
        case .forest: "Quiet, shaded walks"
        case .lakes: "Water on the way"
        case .viewpoints: "Wide Sahyadri views"
        case .birding: "Watch from a distance"
        }
        return "\(n) places · \(line)"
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

    private static func photo(_ id: ExplorePlaceID, _ n: Int = 1) -> String { "Photos/\(id.trekID)-\(n)" }

    static let leftColumn: [ExperienceTile] = [
        .init(experience: .waterfalls, subtitle: "At their best Jun–Sep", photo: photo(.devkund), height: 260, scrimHeight: 120),
        .init(experience: .lakes, subtitle: "Water on the way", photo: photo(.tikona, 4), height: 150, scrimHeight: 105),
        .init(experience: .birding, subtitle: "Watch from a distance", photo: photo(.andharban, 2), height: 120, scrimHeight: 84)
    ]

    static let rightColumn: [ExperienceTile] = [
        .init(experience: .forts, subtitle: "Stories on the trail", photo: photo(.lohagad), height: 150, scrimHeight: 105),
        .init(experience: .forest, subtitle: "Quiet, shaded walks", photo: photo(.andharban), height: 270, scrimHeight: 120),
        .init(experience: .viewpoints, subtitle: "Wide Sahyadri views", photo: photo(.harishchandragad), height: 110, scrimHeight: 77)
    ]

    static let collections: [ExploreCollection] = [
        .init(id: .chaseTheMonsoon, title: "Chase the monsoon",
              carouselSubtitle: "\(rows(for: .chaseTheMonsoon).count) treks at their best in the rains",
              pageSubtitle: "Best June–September · go with care in heavy rain", photo: photo(.plusValley)),
        .init(id: .leavingToday, title: "Leaving today",
              carouselSubtitle: "About an hour or less from Pune", pageSubtitle: "About an hour or less by road from Pune", photo: photo(.sinhagad, 2)),
        .init(id: .bestOfSaturday, title: "Best of Saturday",
              carouselSubtitle: "Full-day treks worth the alarm", pageSubtitle: "Full-day treks worth the alarm", photo: photo(.rajmachi)),
        .init(id: .waterfallsAtFullFlow, title: "Waterfall treks",
              carouselSubtitle: "Walks that end at falling water", pageSubtitle: "Best June–September", photo: photo(.devkund, 2))
    ]

    // Looks up a collection.
    static func collection(_ id: ExploreCollectionID) -> ExploreCollection { collections.first { $0.id == id }! }

    // The treks in each collection.
    static func rows(for id: ExploreCollectionID) -> [ExploreCollectionRow] {
        let ids: [ExplorePlaceID] = switch id {
        case .chaseTheMonsoon: [.plusValley, .devkund, .andharban, .lohagad]
        case .leavingToday: [.sinhagad, .torna, .tikona, .rajgad, .visapur]
        case .bestOfSaturday: [.rajmachi, .harishchandragad, .rajgad, .torna]
        case .waterfallsAtFullFlow: [.devkund, .plusValley, .andharban]
        }
        return ids.map { pid in
            let t = pid.trek
            return ExploreCollectionRow(place: pid, title: t.name, meta: "\(t.facts.roadLabel) · \(t.distanceLabel) · \(t.difficulty)",
                                        photo: t.photo.imageNames[0])
        }
    }

    // A row in a collection or results list.
    struct ResultRow: Identifiable {
        var id: String { title }
        let place: ExplorePlaceID
        let title: String
        let meta: String
        let status: String
        let statusIsPositive: Bool
        let photo: String
        let opensDetail: Bool
    }

    // "Waterfalls near Tamhini": the waterfall treks, with when they flow.
    static var waterfallResults: [ResultRow] {
        members(of: .waterfalls).map { pid in
            let t = pid.trek
            return ResultRow(place: pid, title: t.name, meta: "\(t.facts.roadLabel) · \(t.difficulty) · \(t.distanceLabel)",
                             status: "Best June–September", statusIsPositive: true, photo: t.photo.imageNames[0], opensDetail: true)
        }
    }
}
