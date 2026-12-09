import SwiftUI

// Demo content: facts verified OpenStreetMap, SRTM/OpenTopoData, OSRM and Wikipedia (via TrekCatalog);
// species are recorded in the northern Western Ghats; community posts and ratings are illustrative.
//
// The Discover treks. Every number a screen shows (distance, climb, route, meet point, how far
// from Pune) comes from `TrekCatalog` — the one source of trek facts — never from here.
extension Trek {
    // Builds a trek from its catalogue facts plus the Discover-only presentation.
    private static func make(_ id: String, tag: String, photo: DiscoverPhoto, rating: Double,
                             finds: [CommunityFind], safety: [SafetyNote], startTip: String, pass: PassStyle) -> Trek {
        let f = TrekCatalog.facts(id)!
        let descending = f.climbMeters < f.descentMeters / 2
        return Trek(
            id: f.id, name: f.name,
            location: "\(f.area) · \(f.roadLabel)",
            tag: tag, photo: photo,
            distanceLabel: f.distanceLabel,
            durationLabel: f.durationText.replacingOccurrences(of: " return", with: "").replacingOccurrences(of: " one way", with: ""),
            climbValue: id == "plus-valley" ? "+\(f.descentMeters) m" : f.climbLabel,
            climbLabel: id == "plus-valley" ? "Climb back" : (descending ? "Descent" : "Climb"),
            difficulty: f.difficulty.rawValue, rating: rating,
            routes: [f.routeName],
            finds: finds, safetyNotes: safety,
            meetPoint: f.meetPoint, startTip: startTip, pass: pass)
    }

    // The trek's shared facts.
    var facts: TrekFacts { TrekCatalog.facts(id)! }

    // Discover deck order.
    static let all: [Trek] = [
        make("visapur-fort", tag: "Fort · walled plateau", photo: .visapurFort, rating: 4.6,
             finds: [
                CommunityFind(kind: .plant, name: "Karvi shrubs", quote: "“Thick Karvi along the path up from the khind.”", when: "Posted last week"),
                CommunityFind(kind: .bird, name: "Crested serpent eagle", quote: "“Circling over the saddle, calling.”", when: "Posted 4 days ago"),
                CommunityFind(kind: .butterfly, name: "Common Rose", quote: "“Two of them near the ramparts.”", when: "Posted 6 days ago"),
             ],
             safety: [
                SafetyNote(title: "Steep rock steps near the top", detail: "Slippery after rain — wear shoes with grip."),
                SafetyNote(title: "Be down before dark", detail: "There is no lighting on the trail."),
             ],
             startTip: "Start early: the short climb is in full sun by 10.",
             pass: PassStyle(code: "VSP", genre: "FORT · PLATEAU", ink: 0x8A4B2A, paper: 0xF4E9D8)),
        make("kaas-plateau", tag: "Plateau · flowers Aug–Oct", photo: .kaasPlateau, rating: 4.7,
             finds: [
                CommunityFind(kind: .flower, name: "Law's balsam", quote: "“Pink carpets on both sides of the path.”", when: "Posted in September"),
                CommunityFind(kind: .flower, name: "Smithia", quote: "“The little yellow ‘Mickey Mouse’ flowers everywhere.”", when: "Posted in September"),
                CommunityFind(kind: .flower, name: "Bladderwort", quote: "“Purple patches in the wet hollows.”", when: "Posted in October"),
             ],
             safety: [
                SafetyNote(title: "Stay on the marked paths", detail: "The flowers are protected; trampling destroys them."),
                SafetyNote(title: "Book before you go", detail: "In the flowering season visits are by slot on kas.ind.in."),
             ],
             startTip: "Go on a weekday morning: fewer people and the flowers are open.",
             pass: PassStyle(code: "KAS", genre: "PLATEAU · BLOOM", ink: 0x6B3A7E, paper: 0xF0E6F1)),
        make("plus-valley", tag: "Valley · monsoon falls", photo: .plusValley, rating: 4.5,
             finds: [
                CommunityFind(kind: .bird, name: "Indian Pitta", quote: "“Calling from the forest on the way down.”", when: "Posted in July"),
                CommunityFind(kind: .frog, name: "Malabar gliding frog", quote: "“Green frog on a leaf above the stream.”", when: "Posted in July"),
                CommunityFind(kind: .butterfly, name: "Southern Birdwing", quote: "“Huge black-and-yellow wings near the floor.”", when: "Posted in September"),
             ],
             safety: [
                SafetyNote(title: "Steep, loose descent", detail: "Go with someone who knows the way; the climb back is harder."),
                SafetyNote(title: "Don't go down in heavy rain", detail: "Streams in the gorge rise quickly."),
             ],
             startTip: "Leave time for the 290 m climb back out.",
             pass: PassStyle(code: "PLV", genre: "VALLEY · RAINFOREST", ink: 0x2F5A3A, paper: 0xE3ECDD)),
        make("devkund-waterfall", tag: "Waterfall · plunge pool", photo: .devkundWaterfall, rating: 4.6,
             finds: [
                CommunityFind(kind: .bird, name: "White-throated kingfisher", quote: "“On a rock by the river near Bhira.”", when: "Posted in August"),
                CommunityFind(kind: .frog, name: "Bicoloured frog", quote: "“On the wet rocks by the second crossing.”", when: "Posted in August"),
                CommunityFind(kind: .butterfly, name: "Crimson Rose", quote: "“Near the last river crossing.”", when: "Posted in September"),
             ],
             safety: [
                SafetyNote(title: "Streams rise fast after heavy rain", detail: "Turn back rather than cross a flooded stream."),
                SafetyNote(title: "Don't swim in the plunge pool", detail: "It is deep and cold, with strong currents under the fall."),
             ],
             startTip: "Start from Bhira by 8 to be back before afternoon rain.",
             pass: PassStyle(code: "DVK", genre: "WATERFALL · MONSOON", ink: 0x1F5A8C, paper: 0xE0ECF6)),
        make("lohagad-fort", tag: "Fort · four great gates", photo: .lohagadFort, rating: 4.6,
             finds: [
                CommunityFind(kind: .bird, name: "Shikra", quote: "“Perched on the wall above Ganesh Darwaja.”", when: "Posted 5 days ago"),
                CommunityFind(kind: .butterfly, name: "Plain Tiger", quote: "“Several on the flowers at the top.”", when: "Posted last week"),
                CommunityFind(kind: .flower, name: "Kurdu (Celosia)", quote: "“Pink spikes all over the slopes after the rains.”", when: "Posted in September"),
             ],
             safety: [
                SafetyNote(title: "Narrow, exposed Vinchu Kata", detail: "Keep to the path along the spur; don't climb the walls."),
                SafetyNote(title: "Crowded steps on weekends", detail: "Go early, and step aside on the narrow stairs."),
             ],
             startTip: "Start early to have the gates to yourself.",
             pass: PassStyle(code: "LHG", genre: "FORT · GATES", ink: 0x5A3A22, paper: 0xF2E8DA)),
        make("rajmachi-fort", tag: "Fort · twin forts", photo: .rajmachiFort, rating: 4.7,
             finds: [
                CommunityFind(kind: .bird, name: "White-cheeked barbet", quote: "“Calling non-stop in the trees above the caves.”", when: "Posted last week"),
                CommunityFind(kind: .butterfly, name: "Common Crow", quote: "“Lots of them on the lower slopes.”", when: "Posted 2 weeks ago"),
                CommunityFind(kind: .frog, name: "Indian bullfrog", quote: "“Yellow males calling in a pool by the village.”", when: "Posted in June"),
             ],
             safety: [
                SafetyNote(title: "Steep climb from Kondivade", detail: "730 m of climbing — allow time and carry plenty of water."),
                SafetyNote(title: "Slippery in the monsoon", detail: "Parts of the path become streams in heavy rain."),
             ],
             startTip: "Start by 7 to climb the Konkan side before the heat.",
             pass: PassStyle(code: "RJM", genre: "FORT · TWIN FORTS", ink: 0x2C3E8C, paper: 0xE6E8F4)),
        make("sinhagad-fort", tag: "Fort · Pune's home fort", photo: .sinhagadFort, rating: 4.5,
             finds: [
                CommunityFind(kind: .bird, name: "Red-whiskered bulbul", quote: "“Singing in the scrub below the Pune Darwaja.”", when: "Posted 3 days ago"),
                CommunityFind(kind: .butterfly, name: "Common Jezebel", quote: "“Bright yellow and red near the top.”", when: "Posted last week"),
                CommunityFind(kind: .flower, name: "Ground orchid (Habenaria)", quote: "“White orchids in the grass after the rains.”", when: "Posted in August"),
             ],
             safety: [
                SafetyNote(title: "Steep and busy", detail: "590 m in 2.6 km; the path is crowded on weekends."),
                SafetyNote(title: "Rocky in places", detail: "Some short scrambles near the upper section."),
             ],
             startTip: "Start at dawn to reach the top before the crowds.",
             pass: PassStyle(code: "SNG", genre: "FORT · HISTORY", ink: 0x7A2E2E, paper: 0xF4E6E1)),
        make("rajgad-fort", tag: "Fort · Shivaji's capital", photo: .rajgadFort, rating: 4.8,
             finds: [
                CommunityFind(kind: .bird, name: "Grey junglefowl", quote: "“Crossing the path in the forest below the gate.”", when: "Posted last week"),
                CommunityFind(kind: .butterfly, name: "Tawny Coster", quote: "“Slow orange butterflies all along the machi.”", when: "Posted 2 weeks ago"),
                CommunityFind(kind: .flower, name: "Wild balsam", quote: "“Pink balsam on the walls after the rains.”", when: "Posted in September"),
             ],
             safety: [
                SafetyNote(title: "Rock patch below the Balekilla", detail: "Hold the railings; it is exposed."),
                SafetyNote(title: "Big fort, easy to lose time", detail: "Plan to start down by 3 pm."),
             ],
             startTip: "Start early: Rajgad's three machis take a full day to see.",
             pass: PassStyle(code: "RJG", genre: "FORT · CAPITAL", ink: 0x8C5A1E, paper: 0xF4EBDA)),
        make("torna-fort", tag: "Fort · highest in Pune", photo: .tornaFort, rating: 4.7,
             finds: [
                CommunityFind(kind: .bird, name: "Malabar lark", quote: "“Crested larks on the open ridge.”", when: "Posted last week"),
                CommunityFind(kind: .butterfly, name: "Common Mormon", quote: "“Near the temple on the ridge.”", when: "Posted 2 weeks ago"),
                CommunityFind(kind: .flower, name: "Murdannia", quote: "“Small flowers in the grass along the ridge.”", when: "Posted in September"),
             ],
             safety: [
                SafetyNote(title: "Exposed ridge", detail: "Strong wind and cloud on the ridge; keep to the path."),
                SafetyNote(title: "Long day", detail: "Allow four to five hours there and back."),
             ],
             startTip: "Start from Velhe by 7.",
             pass: PassStyle(code: "TRN", genre: "FORT · RIDGE", ink: 0x3E5A2A, paper: 0xE8EEDD)),
        make("tikona-fort", tag: "Fort · over Pawna lake", photo: .tikonaFort, rating: 4.4,
             finds: [
                CommunityFind(kind: .bird, name: "Little cormorant", quote: "“Drying its wings on the Pawna shore below.”", when: "Posted 4 days ago"),
                CommunityFind(kind: .butterfly, name: "Lime butterfly", quote: "“On the flowers at the foot of the climb.”", when: "Posted last week"),
                CommunityFind(kind: .frog, name: "Skittering frog", quote: "“In the water tanks on top.”", when: "Posted in August"),
             ],
             safety: [
                SafetyNote(title: "Steep final steps", detail: "Narrow rock-cut steps to the summit; go slowly."),
                SafetyNote(title: "Little shade", detail: "Carry water and a hat outside the monsoon."),
             ],
             startTip: "Go for sunrise over the Pawna reservoir.",
             pass: PassStyle(code: "TKN", genre: "FORT · LAKE VIEW", ink: 0x2F4F6A, paper: 0xE3EAF0)),
        make("harishchandragad", tag: "Fort · Konkan Kada cliff", photo: .harishchandragad, rating: 4.8,
             finds: [
                CommunityFind(kind: .bird, name: "Malabar whistling thrush", quote: "“Whistling by the stream near the temple.”", when: "Posted last week"),
                CommunityFind(kind: .butterfly, name: "Blue Tiger", quote: "“Dozens on the plateau in the morning.”", when: "Posted in October"),
                CommunityFind(kind: .plant, name: "Karvi", quote: "“Karvi thickets on the way to Konkan Kada.”", when: "Posted 2 weeks ago"),
             ],
             safety: [
                SafetyNote(title: "Unfenced cliff at Konkan Kada", detail: "Stay well back from the edge, especially in cloud."),
                SafetyNote(title: "Rock scramble at Tolar Khind", detail: "Short exposed section; take care in the wet."),
             ],
             startTip: "Start from Khireshwar by 7; many stay the night on top.",
             pass: PassStyle(code: "HCG", genre: "FORT · CLIFF", ink: 0x6B3A2A, paper: 0xF2E6DA)),
        make("andharban", tag: "Forest · one-way traverse", photo: .andharban, rating: 4.7,
             finds: [
                CommunityFind(kind: .bird, name: "Asian paradise flycatcher", quote: "“Long white tail streaming through the trees.”", when: "Posted in August"),
                CommunityFind(kind: .butterfly, name: "Blue Mormon", quote: "“Big blue swallowtails in the clearings.”", when: "Posted in September"),
                CommunityFind(kind: .frog, name: "Fungoid frog", quote: "“By a stream crossing past Hirdi.”", when: "Posted in July"),
             ],
             safety: [
                SafetyNote(title: "Arrange your pick-up", detail: "The trail ends at Bhira, 12 km from the start."),
                SafetyNote(title: "Stream crossings", detail: "Don't cross a fast-flowing stream; wait or turn back."),
             ],
             startTip: "Start by 8 — it's a long walk to Bhira.",
             pass: PassStyle(code: "ADB", genre: "FOREST · TRAVERSE", ink: 0x2A4A2E, paper: 0xE2EBDE)),
    ]

    // Long-term average for the month around Pune (IMD climate normals), for planning; not a forecast.
    static func typicalWeather(for date: Date = .now) -> (high: Int, label: String, icon: WYLDIcon) {
        let normals: [(Int, String, WYLDIcon)] = [
            (30, "Clear", .weatherSun), (32, "Clear", .weatherSun), (36, "Clear", .weatherSun), (38, "Hot, clear", .weatherSun),
            (37, "Hot, some cloud", .weatherCloud), (31, "Monsoon showers", .weatherCloudRain), (28, "Monsoon rain", .weatherCloudRain),
            (27, "Monsoon rain", .weatherCloudRain), (29, "Showers", .weatherCloudRain), (31, "Some cloud", .weatherCloud),
            (30, "Clear", .weatherSun), (29, "Clear", .weatherSun),
        ]
        let m = Calendar.current.component(.month, from: date) - 1
        return normals[max(0, min(11, m))]
    }
}
