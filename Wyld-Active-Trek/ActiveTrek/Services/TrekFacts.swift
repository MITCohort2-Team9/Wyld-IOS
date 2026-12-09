import Foundation

// Demo content: facts verified OpenStreetMap (trail geometry via Overpass, named places, summit `ele`
// tags), SRTM 30 m via OpenTopoData (climb and descent along each route), OSRM (road km from
// Shivajinagar, Pune) and Wikipedia (history); community posts are illustrative.
//
// One source of truth for every trek's facts. Discover, Explore, My Journey, tickets and
// Active Trek all read these values. Distances are ONE WAY along the mapped route
// (Haversine over the route geometry, simplified with Douglas–Peucker at 10 m).
struct TrekFacts: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    /// The route the geometry follows.
    let routeName: String
    let startingPoint: String
    let meetPoint: String
    let area: String
    /// Driving distance from Shivajinagar, Pune (OSRM), rounded to 5 km.
    let roadKmFromPune: Int
    /// One way along `route`.
    let distanceKm: Double
    /// Total ascent / descent walking the route from start to end (SRTM, 5 m hysteresis).
    let climbMeters: Int
    let descentMeters: Int
    /// Named summit or high point and its height (OSM `ele`), when the trek has one.
    let highPointName: String?
    let highPointMeters: Int?
    let difficulty: TrailDifficulty
    /// Estimate for the whole outing (return unless it says one way).
    let durationText: String
    let bestSeason: String
    let summary: String
    let access: String
    /// Trailhead → destination. A single point means no mapped route (GPS-only).
    let route: [Coordinate]
    let checkpoints: [Checkpoint]
    let specialPlaces: [SpecialPlace]

    var isMapped: Bool { route.count > 1 }
    var distanceLabel: String { isMapped ? String(format: "%.1f km", distanceKm) : "No set route" }
    var distanceDetail: String { isMapped ? "\(distanceLabel) one way" : "Walk at your own pace" }
    var climbLabel: String { climbMeters > 0 ? "+\(climbMeters) m" : (descentMeters > 0 ? "−\(descentMeters) m" : "Flat") }
    var roadLabel: String { "≈\(roadKmFromPune) km from Pune" }
}

enum TrekCatalog {
    static func facts(_ id: String) -> TrekFacts? { all.first { $0.id == id } }

    static let all: [TrekFacts] = [
        TrekFacts(
            id: "visapur-fort", name: "Visapur Fort", routeName: "Gaimukh Khind path",
            startingPoint: "Gaimukh Khind, the saddle between Lohagad and Visapur (road from Malavli via Lohagadwadi)",
            meetPoint: "Malavli station", area: "Maval, Pune", roadKmFromPune: 70,
            distanceKm: 1.4, climbMeters: 180, descentMeters: 10,
            highPointName: "Visapur", highPointMeters: 1064,
            difficulty: .easy, durationText: "~1.5 h return",
            bestSeason: "Oct–Feb is cool and dry; Jun–Sep is green but the rock is slippery",
            summary: "A short, steep climb from Gaimukh Khind onto Visapur's broad walled plateau, looking across the saddle to Lohagad. Built in the early 1700s under Peshwa Balaji Vishwanath.",
            access: "Gaimukh Khind is reached by road from Malavli station through Bhaje and Lohagadwadi.",
            route: [
                Coordinate(18.71427, 73.48131), Coordinate(18.71433, 73.48182), Coordinate(18.71471, 73.48242),
                Coordinate(18.71513, 73.48364), Coordinate(18.71560, 73.48586), Coordinate(18.71719, 73.48880),
                Coordinate(18.71734, 73.48899), Coordinate(18.71811, 73.48896), Coordinate(18.71813, 73.48908),
                Coordinate(18.71836, 73.48911), Coordinate(18.71853, 73.48947), Coordinate(18.71953, 73.49000),
                Coordinate(18.71969, 73.49030), Coordinate(18.72123, 73.49005),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Gaimukh Khind", coordinate: Coordinate(18.71427, 73.48131)),
                Checkpoint(index: 2, name: "Visapur Fort ramparts", coordinate: Coordinate(18.72101, 73.49008)),
            ],
            specialPlaces: [
                SpecialPlace(id: "bhaje-caves", name: "Bhaje Caves", kind: .historic, coordinate: Coordinate(18.72937, 73.48125),
                             summary: "Rock-cut Buddhist caves from about the 2nd century BCE, on the hillside below Visapur.", offTrailMeters: 1290, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "visapur-summit", name: "Visapur high point (1,064 m)", kind: .viewpoint, coordinate: Coordinate(18.72176, 73.49276),
                             summary: "The highest point of the plateau, east of the ramparts.", offTrailMeters: 290, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "lohagad-fort", name: "Lohagad Fort", routeName: "Lohagadwadi steps",
            startingPoint: "Lohagadwadi village, at the foot of the fort's stepped path",
            meetPoint: "Malavli station", area: "Maval, Pune", roadKmFromPune: 70,
            distanceKm: 1.9, climbMeters: 150, descentMeters: 120,
            highPointName: "Lohagad", highPointMeters: 1032,
            difficulty: .easy, durationText: "~2 h return",
            bestSeason: "Oct–Feb is cool and dry; Jun–Sep is green and often in cloud",
            summary: "Stone steps through four gates — Ganesh, Narayan, Hanuman and Maha Darwaja — to the top of Lohagad, then out along the narrow Vinchu Kata spur.",
            access: "Lohagadwadi is reached by road from Malavli station via Bhaje.",
            route: [
                Coordinate(18.70859, 73.47919), Coordinate(18.70843, 73.47885), Coordinate(18.70675, 73.47808),
                Coordinate(18.70717, 73.47783), Coordinate(18.70679, 73.47781), Coordinate(18.70696, 73.47762),
                Coordinate(18.70757, 73.47780), Coordinate(18.70754, 73.47766), Coordinate(18.70731, 73.47763),
                Coordinate(18.70734, 73.47745), Coordinate(18.70806, 73.47693), Coordinate(18.70958, 73.47727),
                Coordinate(18.71006, 73.47713), Coordinate(18.71082, 73.47592), Coordinate(18.71109, 73.47478),
                Coordinate(18.71175, 73.47348), Coordinate(18.71179, 73.47289), Coordinate(18.71284, 73.47124),
                Coordinate(18.71428, 73.46938),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Lohagadwadi", coordinate: Coordinate(18.70859, 73.47919)),
                Checkpoint(index: 2, name: "Lohagad top (1,032 m)", coordinate: Coordinate(18.70975, 73.47722)),
                Checkpoint(index: 3, name: "Lohagad fort plateau", coordinate: Coordinate(18.71049, 73.47643)),
                Checkpoint(index: 4, name: "Vinchu Kata", coordinate: Coordinate(18.71428, 73.46938)),
            ],
            specialPlaces: [
                SpecialPlace(id: "bhaje-caves", name: "Bhaje Caves", kind: .historic, coordinate: Coordinate(18.72937, 73.48125),
                             summary: "Rock-cut Buddhist caves from about the 2nd century BCE, north of the fort.", offTrailMeters: 2080, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "rajmachi-fort", name: "Rajmachi Fort", routeName: "Kondivade route",
            startingPoint: "The trail above Kondivade village, near Karjat",
            meetPoint: "Karjat station", area: "Karjat, Raigad", roadKmFromPune: 105,
            distanceKm: 5.0, climbMeters: 730, descentMeters: 40,
            highPointName: "Shrivardhan", highPointMeters: 815,
            difficulty: .hard, durationText: "~5.5 h return",
            bestSeason: "Oct–Feb is best; Jun–Sep is lush but the climb is slippery",
            summary: "A steep climb from the Konkan side past the 1st-century BCE Kondane caves to Udhewadi, the village between Rajmachi's twin forts, Shrivardhan and Manaranjan.",
            access: "Start from Kondivade, reached by road from Karjat station. The long, gentler route from Lonavala arrives at the same village.",
            route: [
                Coordinate(18.84409, 73.37601), Coordinate(18.84364, 73.37676), Coordinate(18.84333, 73.37702),
                Coordinate(18.84342, 73.37721), Coordinate(18.84268, 73.37781), Coordinate(18.84266, 73.37797),
                Coordinate(18.84162, 73.37830), Coordinate(18.84102, 73.37741), Coordinate(18.84046, 73.37765),
                Coordinate(18.83993, 73.37755), Coordinate(18.83905, 73.37933), Coordinate(18.83884, 73.38034),
                Coordinate(18.83828, 73.38058), Coordinate(18.83798, 73.38050), Coordinate(18.83735, 73.38116),
                Coordinate(18.83704, 73.38102), Coordinate(18.83655, 73.38125), Coordinate(18.83598, 73.38087),
                Coordinate(18.83563, 73.38088), Coordinate(18.83500, 73.38123), Coordinate(18.83453, 73.38221),
                Coordinate(18.83424, 73.38233), Coordinate(18.83420, 73.38262), Coordinate(18.83375, 73.38280),
                Coordinate(18.83373, 73.38303), Coordinate(18.83427, 73.38360), Coordinate(18.83427, 73.38395),
                Coordinate(18.83460, 73.38447), Coordinate(18.83460, 73.38491), Coordinate(18.83367, 73.38524),
                Coordinate(18.83388, 73.38554), Coordinate(18.83387, 73.38614), Coordinate(18.83377, 73.38656),
                Coordinate(18.83347, 73.38694), Coordinate(18.83364, 73.38740), Coordinate(18.83345, 73.38768),
                Coordinate(18.83253, 73.38771), Coordinate(18.83236, 73.38799), Coordinate(18.83153, 73.38832),
                Coordinate(18.83122, 73.38858), Coordinate(18.83150, 73.38950), Coordinate(18.83199, 73.39014),
                Coordinate(18.83184, 73.39032), Coordinate(18.83164, 73.39023), Coordinate(18.83149, 73.39037),
                Coordinate(18.83118, 73.39192), Coordinate(18.83084, 73.39264), Coordinate(18.82934, 73.39371),
                Coordinate(18.82870, 73.39376), Coordinate(18.82686, 73.39452), Coordinate(18.82621, 73.39446),
                Coordinate(18.82613, 73.39466), Coordinate(18.82577, 73.39464), Coordinate(18.82568, 73.39525),
                Coordinate(18.82597, 73.39581), Coordinate(18.82703, 73.39636), Coordinate(18.82789, 73.39646),
                Coordinate(18.82853, 73.39671), Coordinate(18.82868, 73.39702), Coordinate(18.82913, 73.39730),
                Coordinate(18.82915, 73.39789), Coordinate(18.82961, 73.39843), Coordinate(18.82909, 73.39851),
                Coordinate(18.82932, 73.39868), Coordinate(18.82885, 73.39876), Coordinate(18.82877, 73.39897),
                Coordinate(18.82849, 73.39907), Coordinate(18.82837, 73.39938), Coordinate(18.82778, 73.39953),
                Coordinate(18.82761, 73.39973), Coordinate(18.82689, 73.40002),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Kondivade trail", coordinate: Coordinate(18.84409, 73.37601)),
                Checkpoint(index: 2, name: "Udhewadi (Rajmachi village)", coordinate: Coordinate(18.82582, 73.39465)),
                Checkpoint(index: 3, name: "Kalbhairav temple", coordinate: Coordinate(18.82913, 73.39730)),
                Checkpoint(index: 4, name: "Shrivardhan Balekilla", coordinate: Coordinate(18.82689, 73.40002)),
            ],
            specialPlaces: [
                SpecialPlace(id: "kondane-caves", name: "Kondane Caves", kind: .historic, coordinate: Coordinate(18.83936, 73.38441),
                             summary: "Buddhist rock-cut caves from about the 1st century BCE, just off the climb from Kondivade.", offTrailMeters: 410, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "manaranjan", name: "Manaranjan Fort", kind: .historic, coordinate: Coordinate(18.82982, 73.39547),
                             summary: "The smaller of Rajmachi's twin forts, north of the village.", offTrailMeters: 190, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "dhanya-kothar", name: "Dhanya Kothar cave", kind: .historic, coordinate: Coordinate(18.82769, 73.39946),
                             summary: "Rock-cut granary cave on Shrivardhan.", offTrailMeters: 10, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "kataldhar", name: "Kataldhar waterfall", kind: .water, coordinate: Coordinate(18.81487, 73.40601),
                             summary: "Monsoon waterfall south of Rajmachi, on the Lonavala side.", offTrailMeters: 1470, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "sinhagad-fort", name: "Sinhagad Fort", routeName: "Atkarwadi trail",
            startingPoint: "Atkarwadi, on the Donje side of the hill",
            meetPoint: "Atkarwadi", area: "Haveli, Pune", roadKmFromPune: 25,
            distanceKm: 2.6, climbMeters: 590, descentMeters: 10,
            highPointName: "Sinhagad", highPointMeters: 1310,
            difficulty: .moderate, durationText: "~3.5 h return",
            bestSeason: "Oct–Feb is cool and clear; Jun–Sep is green and misty",
            summary: "Pune's home fort: a steady 590 m climb from Atkarwadi to the Pune Darwaja. Site of the 1670 battle in which Tanaji Malusare fell.",
            access: "Atkarwadi is on the road from Donje to the Sinhagad ghat.",
            route: [
                Coordinate(18.37700, 73.76766), Coordinate(18.37677, 73.76795), Coordinate(18.37597, 73.76798),
                Coordinate(18.37558, 73.76747), Coordinate(18.37518, 73.76627), Coordinate(18.37440, 73.76555),
                Coordinate(18.37409, 73.76486), Coordinate(18.37372, 73.76458), Coordinate(18.37316, 73.76446),
                Coordinate(18.37241, 73.76393), Coordinate(18.37201, 73.76387), Coordinate(18.37197, 73.76375),
                Coordinate(18.37229, 73.76363), Coordinate(18.37169, 73.76347), Coordinate(18.37063, 73.76265),
                Coordinate(18.37000, 73.76239), Coordinate(18.36912, 73.76149), Coordinate(18.36839, 73.76112),
                Coordinate(18.36802, 73.76113), Coordinate(18.36738, 73.76088), Coordinate(18.36749, 73.76069),
                Coordinate(18.36653, 73.76054), Coordinate(18.36665, 73.76029), Coordinate(18.36658, 73.76008),
                Coordinate(18.36643, 73.76024), Coordinate(18.36605, 73.76026), Coordinate(18.36590, 73.76047),
                Coordinate(18.36606, 73.75997), Coordinate(18.36593, 73.75973), Coordinate(18.36558, 73.76022),
                Coordinate(18.36542, 73.75925), Coordinate(18.36569, 73.75825), Coordinate(18.36466, 73.75522),
                Coordinate(18.36470, 73.75499), Coordinate(18.36530, 73.75500),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Atkarwadi", coordinate: Coordinate(18.37700, 73.76766)),
                Checkpoint(index: 2, name: "Sinhagad Valley viewpoint", coordinate: Coordinate(18.37677, 73.76795)),
                Checkpoint(index: 3, name: "Pune Darwaja", coordinate: Coordinate(18.36544, 73.75918)),
                Checkpoint(index: 4, name: "Sinhagad Fort", coordinate: Coordinate(18.36515, 73.75500)),
            ],
            specialPlaces: [
                SpecialPlace(id: "kalyan-gate", name: "Kalyan Darwaja", kind: .historic, coordinate: Coordinate(18.36256, 73.75382),
                             summary: "The fort's southern gate, facing Kalyan village.", offTrailMeters: 270, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "rajgad-fort", name: "Rajgad Fort", routeName: "Gunjavane route",
            startingPoint: "Gunjavane village, north-east of the fort",
            meetPoint: "Gunjavane", area: "Velhe, Pune", roadKmFromPune: 55,
            distanceKm: 3.2, climbMeters: 580, descentMeters: 50,
            highPointName: "Rajgad Balekilla", highPointMeters: 1324,
            difficulty: .moderate, durationText: "~4 h return",
            bestSeason: "Oct–Feb is best; Jun–Sep is green but the rock patches are slippery",
            summary: "The capital of Shivaji's kingdom for over two decades. A 575 m climb from Gunjavane through the Gunjavane Darwaja to the Balekilla, the fort's highest citadel.",
            access: "Gunjavane is reached by road via Nasrapur or Velhe.",
            route: [
                Coordinate(18.25363, 73.70503), Coordinate(18.25300, 73.70465), Coordinate(18.25286, 73.70376),
                Coordinate(18.25257, 73.70352), Coordinate(18.25260, 73.70316), Coordinate(18.25211, 73.70270),
                Coordinate(18.25210, 73.70212), Coordinate(18.25081, 73.70014), Coordinate(18.25060, 73.69956),
                Coordinate(18.25065, 73.69893), Coordinate(18.25035, 73.69864), Coordinate(18.25004, 73.69858),
                Coordinate(18.24969, 73.69818), Coordinate(18.24973, 73.69784), Coordinate(18.24943, 73.69714),
                Coordinate(18.24965, 73.69658), Coordinate(18.24943, 73.69556), Coordinate(18.24963, 73.69536),
                Coordinate(18.24964, 73.69408), Coordinate(18.24912, 73.69257), Coordinate(18.24871, 73.69184),
                Coordinate(18.24881, 73.69123), Coordinate(18.24857, 73.69099), Coordinate(18.24826, 73.68980),
                Coordinate(18.24793, 73.68957), Coordinate(18.24767, 73.68809), Coordinate(18.24725, 73.68718),
                Coordinate(18.24727, 73.68659), Coordinate(18.24685, 73.68585), Coordinate(18.24690, 73.68555),
                Coordinate(18.24654, 73.68521), Coordinate(18.24648, 73.68460), Coordinate(18.24622, 73.68432),
                Coordinate(18.24641, 73.68422), Coordinate(18.24629, 73.68378), Coordinate(18.24424, 73.68426),
                Coordinate(18.24406, 73.68443), Coordinate(18.24393, 73.68309), Coordinate(18.24447, 73.68255),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Gunjavane", coordinate: Coordinate(18.25363, 73.70503)),
                Checkpoint(index: 2, name: "Gunjavane Darwaja", coordinate: Coordinate(18.24628, 73.68429)),
                Checkpoint(index: 3, name: "Balekilla Mahadarwaja", coordinate: Coordinate(18.24537, 73.68400)),
                Checkpoint(index: 4, name: "Rajgad Balekilla", coordinate: Coordinate(18.24447, 73.68255)),
            ],
            specialPlaces: [
                SpecialPlace(id: "rajwada", name: "Rajwada ruins", kind: .historic, coordinate: Coordinate(18.24557, 73.68233),
                             summary: "Remains of the royal palace below the Balekilla.", offTrailMeters: 120, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "kaleshwari", name: "Kaleshwari bastion", kind: .historic, coordinate: Coordinate(18.23978, 73.68655),
                             summary: "Bastion at the end of Suvela Machi.", offTrailMeters: 520, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "torna-fort", name: "Torna Fort", routeName: "Velhe ridge path",
            startingPoint: "The ridge path above Velhe village (first mapped point, about 1 km from the village)",
            meetPoint: "Velhe", area: "Velhe, Pune", roadKmFromPune: 45,
            distanceKm: 3.6, climbMeters: 600, descentMeters: 150,
            highPointName: "Torna", highPointMeters: 1383,
            difficulty: .moderate, durationText: "~4.5 h return",
            bestSeason: "Oct–Feb is best; Jun–Sep is often in cloud and slippery",
            summary: "The first fort Shivaji took, in 1646. A long ridge walk from above Velhe to the Kokan Darwaja and Torna's summit, the highest fort in Pune district.",
            access: "Velhe is reached by road via Nasrapur.",
            route: [
                Coordinate(18.28942, 73.62800), Coordinate(18.28753, 73.62592), Coordinate(18.28701, 73.62587),
                Coordinate(18.28643, 73.62508), Coordinate(18.28565, 73.62485), Coordinate(18.28532, 73.62422),
                Coordinate(18.28493, 73.62397), Coordinate(18.28402, 73.62386), Coordinate(18.28352, 73.62401),
                Coordinate(18.28060, 73.62325), Coordinate(18.27977, 73.62337), Coordinate(18.27911, 73.62301),
                Coordinate(18.27888, 73.62318), Coordinate(18.27918, 73.62342), Coordinate(18.27901, 73.62361),
                Coordinate(18.27886, 73.62351), Coordinate(18.27869, 73.62364), Coordinate(18.27871, 73.62352),
                Coordinate(18.27810, 73.62314), Coordinate(18.27781, 73.62243), Coordinate(18.27738, 73.62187),
                Coordinate(18.27730, 73.62232), Coordinate(18.27710, 73.62219), Coordinate(18.27681, 73.62228),
                Coordinate(18.27613, 73.62194), Coordinate(18.27548, 73.62203), Coordinate(18.27505, 73.62193),
                Coordinate(18.27462, 73.62136), Coordinate(18.27442, 73.62134), Coordinate(18.27373, 73.62062),
                Coordinate(18.27313, 73.62039), Coordinate(18.27305, 73.61985), Coordinate(18.27217, 73.61933),
                Coordinate(18.27148, 73.61831), Coordinate(18.27128, 73.61811), Coordinate(18.27097, 73.61808),
                Coordinate(18.27098, 73.61785), Coordinate(18.27097, 73.61808), Coordinate(18.27128, 73.61811),
                Coordinate(18.27148, 73.61831), Coordinate(18.27217, 73.61933), Coordinate(18.27305, 73.61985),
                Coordinate(18.27313, 73.62039), Coordinate(18.27373, 73.62062), Coordinate(18.27442, 73.62134),
                Coordinate(18.27462, 73.62136), Coordinate(18.27516, 73.62196), Coordinate(18.27523, 73.62252),
                Coordinate(18.27549, 73.62245), Coordinate(18.27567, 73.62277),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Torna ridge path", coordinate: Coordinate(18.28942, 73.62800)),
                Checkpoint(index: 2, name: "Kokan Darwaja", coordinate: Coordinate(18.27453, 73.62135)),
                Checkpoint(index: 3, name: "Torna summit", coordinate: Coordinate(18.27563, 73.62270)),
            ],
            specialPlaces: [
                SpecialPlace(id: "zunjar-machi", name: "Zunjar Machi", kind: .viewpoint, coordinate: Coordinate(18.27687, 73.62696),
                             summary: "Narrow spur east of the summit.", offTrailMeters: 400, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "valvan-darwaja", name: "Valvan Darwaja", kind: .historic, coordinate: Coordinate(18.26899, 73.61495),
                             summary: "Gate on the fort's western side.", offTrailMeters: 380, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "tikona-fort", name: "Tikona Fort", routeName: "Tikona summit path",
            startingPoint: "The foot of the summit path on the south-east side of Tikona",
            meetPoint: "Tikona Peth", area: "Maval, Pune", roadKmFromPune: 50,
            distanceKm: 0.8, climbMeters: 150, descentMeters: 0,
            highPointName: "Tikona", highPointMeters: 1087,
            difficulty: .easy, durationText: "~1 h return",
            bestSeason: "Oct–Feb is best; Jun–Sep is green with views over Pawna lake",
            summary: "A short, steep climb to Tikona's triangular summit, with views over the Pawna reservoir to Tung and Lohagad.",
            access: "Reached by road via Kamshet and Tikona Peth.",
            route: [
                Coordinate(18.63131, 73.51822), Coordinate(18.63154, 73.51668), Coordinate(18.63168, 73.51653),
                Coordinate(18.63154, 73.51631), Coordinate(18.63183, 73.51584), Coordinate(18.63177, 73.51518),
                Coordinate(18.63201, 73.51479), Coordinate(18.63209, 73.51428), Coordinate(18.63214, 73.51354),
                Coordinate(18.63203, 73.51347), Coordinate(18.63226, 73.51279), Coordinate(18.63180, 73.51295),
                Coordinate(18.63198, 73.51250),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Tikona trail foot", coordinate: Coordinate(18.63131, 73.51822)),
                Checkpoint(index: 2, name: "Tikona summit", coordinate: Coordinate(18.63198, 73.51250)),
            ],
            specialPlaces: [
            ]
        ),
        TrekFacts(
            id: "harishchandragad", name: "Harishchandragad", routeName: "Khireshwar via Tolar Khind",
            startingPoint: "Khireshwar village, on the Malshej side",
            meetPoint: "Khireshwar", area: "Akole, Ahilyanagar", roadKmFromPune: 120,
            distanceKm: 5.3, climbMeters: 650, descentMeters: 120,
            highPointName: "Taramati", highPointMeters: 1422,
            difficulty: .hard, durationText: "~6 h return",
            bestSeason: "Oct–Feb is best; Jun–Sep is wet and the Tolar Khind rock patch is slippery",
            summary: "Through Tolar Khind to the Harishchandreshwar temple and caves on top, a short walk from the sheer Konkan Kada cliff. Inside the Kalsubai–Harishchandragad Wildlife Sanctuary.",
            access: "Khireshwar is reached by road via Junnar and the Malshej Ghat.",
            route: [
                Coordinate(19.37822, 73.80724), Coordinate(19.38042, 73.80665), Coordinate(19.38238, 73.80673),
                Coordinate(19.38273, 73.80693), Coordinate(19.38283, 73.80741), Coordinate(19.38324, 73.80792),
                Coordinate(19.38344, 73.80798), Coordinate(19.38400, 73.80769), Coordinate(19.38424, 73.80763),
                Coordinate(19.38445, 73.80778), Coordinate(19.38566, 73.80729), Coordinate(19.38585, 73.80720),
                Coordinate(19.38604, 73.80671), Coordinate(19.38740, 73.80629), Coordinate(19.38777, 73.80694),
                Coordinate(19.38811, 73.80713), Coordinate(19.38842, 73.80708), Coordinate(19.38882, 73.80678),
                Coordinate(19.38885, 73.80659), Coordinate(19.38838, 73.80643), Coordinate(19.38840, 73.80621),
                Coordinate(19.38928, 73.80563), Coordinate(19.39079, 73.80505), Coordinate(19.39147, 73.80490),
                Coordinate(19.39185, 73.80501), Coordinate(19.39185, 73.80482), Coordinate(19.39252, 73.80451),
                Coordinate(19.39269, 73.80459), Coordinate(19.39310, 73.80428), Coordinate(19.39319, 73.80440),
                Coordinate(19.39336, 73.80434), Coordinate(19.39417, 73.80392), Coordinate(19.39473, 73.80343),
                Coordinate(19.39552, 73.80315), Coordinate(19.39545, 73.80293), Coordinate(19.39510, 73.80285),
                Coordinate(19.39572, 73.80200), Coordinate(19.39619, 73.80082), Coordinate(19.39602, 73.80015),
                Coordinate(19.39559, 73.79995), Coordinate(19.39504, 73.79892), Coordinate(19.39462, 73.79853),
                Coordinate(19.39458, 73.79819), Coordinate(19.39408, 73.79719), Coordinate(19.39387, 73.79725),
                Coordinate(19.39339, 73.79683), Coordinate(19.39343, 73.79531), Coordinate(19.39363, 73.79425),
                Coordinate(19.39349, 73.79297), Coordinate(19.39368, 73.79252), Coordinate(19.39281, 73.79085),
                Coordinate(19.39315, 73.78968), Coordinate(19.39281, 73.78820), Coordinate(19.39315, 73.78717),
                Coordinate(19.39269, 73.78682), Coordinate(19.39284, 73.78668), Coordinate(19.39285, 73.78634),
                Coordinate(19.39259, 73.78550), Coordinate(19.39208, 73.78480), Coordinate(19.39207, 73.78460),
                Coordinate(19.39164, 73.78420), Coordinate(19.39150, 73.78361), Coordinate(19.39118, 73.78348),
                Coordinate(19.39102, 73.78320), Coordinate(19.39108, 73.78298), Coordinate(19.39154, 73.78273),
                Coordinate(19.39152, 73.78199), Coordinate(19.39195, 73.78160), Coordinate(19.39189, 73.78079),
                Coordinate(19.39144, 73.77975),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Khireshwar", coordinate: Coordinate(19.37822, 73.80724)),
                Checkpoint(index: 2, name: "Tolar Khind", coordinate: Coordinate(19.39504, 73.80332)),
                Checkpoint(index: 3, name: "Harishchandreshwar temple", coordinate: Coordinate(19.39144, 73.77975)),
            ],
            specialPlaces: [
                SpecialPlace(id: "kokan-kada", name: "Konkan Kada", kind: .viewpoint, coordinate: Coordinate(19.39172, 73.77072),
                             summary: "The concave cliff facing the Konkan, west of the temple.", offTrailMeters: 950, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "kedareshwar", name: "Kedareshwar cave", kind: .historic, coordinate: Coordinate(19.39202, 73.77955),
                             summary: "Cave shrine with a Shiva linga standing in water, beside the temple.", offTrailMeters: 70, imageName: nil, verification: "Mapped in OpenStreetMap"),
                SpecialPlace(id: "taramati", name: "Taramati peak (1,422 m)", kind: .viewpoint, coordinate: Coordinate(19.38713, 73.77939),
                             summary: "The highest point on the plateau.", offTrailMeters: 480, imageName: nil, verification: "Mapped in OpenStreetMap"),
            ]
        ),
        TrekFacts(
            id: "devkund-waterfall", name: "Devkund Waterfall", routeName: "Bhira river trail",
            startingPoint: "Bhira, near the Bhira dam on the Kundalika",
            meetPoint: "Bhira", area: "Mangaon, Raigad", roadKmFromPune: 100,
            distanceKm: 4.9, climbMeters: 160, descentMeters: 60,
            highPointName: nil, highPointMeters: nil,
            difficulty: .moderate, durationText: "~3.5 h return",
            bestSeason: "Flows strongly Jun–Sep; Oct–Nov is calmer. Streams can rise fast after heavy rain",
            summary: "A 4.9 km walk up the Kundalika valley from Bhira to Devkund, the plunge pool where the river begins, below the cliffs of Plus Valley.",
            access: "Bhira is reached by road via Tamhini Ghat and Patnus.",
            route: [
                Coordinate(18.45426, 73.38745), Coordinate(18.45601, 73.38696), Coordinate(18.45657, 73.38836),
                Coordinate(18.45722, 73.38819), Coordinate(18.45755, 73.38792), Coordinate(18.45783, 73.38894),
                Coordinate(18.45968, 73.38925), Coordinate(18.46106, 73.38909), Coordinate(18.46076, 73.38930),
                Coordinate(18.46082, 73.38966), Coordinate(18.46158, 73.38996), Coordinate(18.46185, 73.39068),
                Coordinate(18.46225, 73.39106), Coordinate(18.46312, 73.39110), Coordinate(18.46360, 73.39129),
                Coordinate(18.46452, 73.39081), Coordinate(18.46594, 73.39110), Coordinate(18.46670, 73.39095),
                Coordinate(18.46773, 73.39127), Coordinate(18.46818, 73.39166), Coordinate(18.46920, 73.39167),
                Coordinate(18.46970, 73.39160), Coordinate(18.47066, 73.39099), Coordinate(18.47090, 73.39103),
                Coordinate(18.47157, 73.39172), Coordinate(18.47167, 73.39214), Coordinate(18.47192, 73.39212),
                Coordinate(18.47224, 73.39177), Coordinate(18.47306, 73.39181), Coordinate(18.47329, 73.39217),
                Coordinate(18.47363, 73.39228), Coordinate(18.47480, 73.39336), Coordinate(18.47525, 73.39409),
                Coordinate(18.47571, 73.39391), Coordinate(18.47608, 73.39396), Coordinate(18.47694, 73.39493),
                Coordinate(18.47887, 73.39587), Coordinate(18.48056, 73.39744), Coordinate(18.48050, 73.39802),
                Coordinate(18.48083, 73.39854), Coordinate(18.48086, 73.39905), Coordinate(18.48113, 73.39924),
                Coordinate(18.48132, 73.39966), Coordinate(18.48152, 73.40179), Coordinate(18.48230, 73.40362),
                Coordinate(18.48153, 73.40482), Coordinate(18.48018, 73.40579), Coordinate(18.48006, 73.40623),
                Coordinate(18.47955, 73.40685),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Bhira", coordinate: Coordinate(18.45426, 73.38745)),
                Checkpoint(index: 2, name: "Devkund plunge pool", coordinate: Coordinate(18.47955, 73.40685)),
            ],
            specialPlaces: [
            ]
        ),
        TrekFacts(
            id: "plus-valley", name: "Plus Valley", routeName: "Tamhini descent",
            startingPoint: "The valley rim off the Tamhini Ghat road",
            meetPoint: "Tamhini Ghat", area: "Mulshi, Pune", roadKmFromPune: 65,
            distanceKm: 1.2, climbMeters: 0, descentMeters: 290,
            highPointName: nil, highPointMeters: nil,
            difficulty: .moderate, durationText: "~2 h return",
            bestSeason: "Jun–Sep for the waterfalls; Oct–Feb is dry and the rock is easier",
            summary: "A steep 290 m descent from the Tamhini Ghat road into the gorge where the Kundalika river begins, then the climb back out.",
            access: "The rim is on the Tamhini Ghat road between Mulshi and Tamhini.",
            route: [
                Coordinate(18.47715, 73.41732), Coordinate(18.47704, 73.41623), Coordinate(18.47662, 73.41523),
                Coordinate(18.47656, 73.41469), Coordinate(18.47568, 73.41302), Coordinate(18.47553, 73.41206),
                Coordinate(18.47580, 73.41182), Coordinate(18.47580, 73.41159), Coordinate(18.47556, 73.41072),
                Coordinate(18.47531, 73.41040), Coordinate(18.47567, 73.40921), Coordinate(18.47626, 73.40921),
                Coordinate(18.47728, 73.40884), Coordinate(18.47804, 73.40820),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Plus Valley rim", coordinate: Coordinate(18.47715, 73.41732)),
                Checkpoint(index: 2, name: "Valley floor", coordinate: Coordinate(18.47804, 73.40820)),
            ],
            specialPlaces: [
            ]
        ),
        TrekFacts(
            id: "andharban", name: "Andharban", routeName: "Pimpri to Bhira",
            startingPoint: "The Andharban Nature Trail gate near Pimpri, above Tamhini",
            meetPoint: "Pimpri (Tamhini)", area: "Mulshi, Pune", roadKmFromPune: 70,
            distanceKm: 12.3, climbMeters: 160, descentMeters: 710,
            highPointName: nil, highPointMeters: nil,
            difficulty: .moderate, durationText: "~5 h one way",
            bestSeason: "Jul–Oct, when the forest is dense and the streams are flowing",
            summary: "'Dark forest': a one-way, mostly downhill traverse through dense forest along the Tamhini escarpment, past Hirdi, to Bhira on the Kundalika.",
            access: "One way: arrange a pick-up at Bhira, 12 km from the start by trail.",
            route: [
                Coordinate(18.50961, 73.42513), Coordinate(18.51003, 73.42498), Coordinate(18.51113, 73.42331),
                Coordinate(18.51175, 73.42326), Coordinate(18.51177, 73.42243), Coordinate(18.51199, 73.42179),
                Coordinate(18.51194, 73.41966), Coordinate(18.51239, 73.41838), Coordinate(18.51327, 73.41746),
                Coordinate(18.51367, 73.41682), Coordinate(18.51447, 73.41636), Coordinate(18.51488, 73.41636),
                Coordinate(18.51560, 73.41598), Coordinate(18.51782, 73.41665), Coordinate(18.51847, 73.41620),
                Coordinate(18.51816, 73.41557), Coordinate(18.51765, 73.41540), Coordinate(18.51711, 73.41429),
                Coordinate(18.51777, 73.41243), Coordinate(18.51973, 73.41148), Coordinate(18.51878, 73.41156),
                Coordinate(18.51778, 73.41130), Coordinate(18.51738, 73.41135), Coordinate(18.51697, 73.41096),
                Coordinate(18.51560, 73.41075), Coordinate(18.51521, 73.41025), Coordinate(18.51465, 73.41013),
                Coordinate(18.51408, 73.40959), Coordinate(18.51416, 73.40877), Coordinate(18.51389, 73.40843),
                Coordinate(18.51379, 73.40802), Coordinate(18.51339, 73.40779), Coordinate(18.51294, 73.40717),
                Coordinate(18.51241, 73.40680), Coordinate(18.51224, 73.40629), Coordinate(18.51195, 73.40621),
                Coordinate(18.51175, 73.40590), Coordinate(18.51191, 73.40686), Coordinate(18.51063, 73.40755),
                Coordinate(18.51014, 73.40741), Coordinate(18.50931, 73.40672), Coordinate(18.50922, 73.40643),
                Coordinate(18.50873, 73.40624), Coordinate(18.50836, 73.40582), Coordinate(18.50818, 73.40497),
                Coordinate(18.50782, 73.40447), Coordinate(18.50737, 73.40294), Coordinate(18.50702, 73.40237),
                Coordinate(18.50710, 73.40218), Coordinate(18.50684, 73.40158), Coordinate(18.50695, 73.40116),
                Coordinate(18.50637, 73.40080), Coordinate(18.50582, 73.40021), Coordinate(18.50485, 73.40012),
                Coordinate(18.50440, 73.39969), Coordinate(18.50373, 73.39948), Coordinate(18.50336, 73.39914),
                Coordinate(18.50128, 73.39904), Coordinate(18.50067, 73.39795), Coordinate(18.50033, 73.39784),
                Coordinate(18.49928, 73.39683), Coordinate(18.49898, 73.39622), Coordinate(18.49762, 73.39442),
                Coordinate(18.49693, 73.39248), Coordinate(18.49673, 73.39055), Coordinate(18.49567, 73.38881),
                Coordinate(18.49400, 73.38700), Coordinate(18.49354, 73.38668), Coordinate(18.49095, 73.38567),
                Coordinate(18.48886, 73.38447), Coordinate(18.48747, 73.38390), Coordinate(18.48721, 73.38316),
                Coordinate(18.48670, 73.38278), Coordinate(18.48624, 73.38208), Coordinate(18.48637, 73.38161),
                Coordinate(18.48555, 73.38099), Coordinate(18.48558, 73.38080), Coordinate(18.48509, 73.38074),
                Coordinate(18.48487, 73.38053), Coordinate(18.48392, 73.38057), Coordinate(18.48376, 73.38025),
                Coordinate(18.48341, 73.38006), Coordinate(18.48291, 73.38015), Coordinate(18.48124, 73.37957),
                Coordinate(18.48061, 73.38008), Coordinate(18.47971, 73.38034), Coordinate(18.47894, 73.37964),
                Coordinate(18.47876, 73.37995), Coordinate(18.47842, 73.38004), Coordinate(18.47806, 73.38046),
                Coordinate(18.47759, 73.38042), Coordinate(18.47673, 73.38092), Coordinate(18.47549, 73.38120),
                Coordinate(18.47498, 73.38158), Coordinate(18.47377, 73.38190), Coordinate(18.47322, 73.38220),
                Coordinate(18.47247, 73.38205), Coordinate(18.47209, 73.38237), Coordinate(18.47141, 73.38210),
                Coordinate(18.47108, 73.38163), Coordinate(18.46989, 73.38189), Coordinate(18.46980, 73.38126),
                Coordinate(18.46957, 73.38112), Coordinate(18.46883, 73.38115), Coordinate(18.46781, 73.38150),
                Coordinate(18.46731, 73.38134), Coordinate(18.46426, 73.38118), Coordinate(18.46111, 73.38518),
                Coordinate(18.46087, 73.38631), Coordinate(18.45920, 73.38700), Coordinate(18.45797, 73.38727),
                Coordinate(18.45696, 73.38801), Coordinate(18.45649, 73.38815),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Andharban trailhead, Pimpri", coordinate: Coordinate(18.50961, 73.42513)),
                Checkpoint(index: 2, name: "Hirdi", coordinate: Coordinate(18.48664, 73.38270)),
                Checkpoint(index: 3, name: "Bhira", coordinate: Coordinate(18.45649, 73.38815)),
            ],
            specialPlaces: [
            ]
        ),
        TrekFacts(
            id: "kaas-plateau", name: "Kaas Plateau", routeName: "Plateau paths",
            startingPoint: "Kaas Plateau visitor entry, on the Satara–Kaas road",
            meetPoint: "Kaas Plateau entry", area: "Satara", roadKmFromPune: 135,
            distanceKm: 0.0, climbMeters: 0, descentMeters: 0,
            highPointName: "Kaas Plateau", highPointMeters: 1213,
            difficulty: .easy, durationText: "Your pace",
            bestSeason: "Late Aug–Oct, when the plateau flowers; quiet and dry the rest of the year",
            summary: "A volcanic plateau that flowers for a few weeks after the monsoon — balsams, Smithia, bladderworts and orchids. Part of the Western Ghats UNESCO World Heritage Site.",
            access: "In the flowering season visits are managed by the forest department: book a slot on kas.ind.in before you go.",
            route: [
                Coordinate(17.72030, 73.82360),
            ],
            checkpoints: [
                Checkpoint(index: 1, name: "Kaas Plateau entry", coordinate: Coordinate(17.72030, 73.82360)),
            ],
            specialPlaces: [
            ]
        ),
    ]
}
