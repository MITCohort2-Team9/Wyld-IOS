import SwiftUI

// A finished trek, shown as a tall ticket. The `samples` are SAMPLE data from the Figma file;
// tickets filed from a real trek carry a `record` with the recorded numbers.
struct CompletedTrek: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let ticketImage: String
    var backImage: String? = nil
    let rarity: Rarity
    let date: String
    let distance: String
    let duration: String
    // nil when the climb wasn't recorded.
    let climb: String?
    let climbFloors: Int
    let highestPoint: String
    let questsDone: Int
    let questsTotal: Int
    let quests: [String]
    let nextQuest: String
    // Discover trek whose `Finds/` photos are used for the Wrapped polaroids.
    let findsTrekID: String
    let finds: [String]
    let rarestFind: String
    let steps: String
    // Ended as partial (A/10): no Adventure Card art and no wrap.
    var isPartial = false
    // Set for treks recorded with Active Trek: the ticket, its back and Wrapped are
    // drawn from this real data instead of the sample artwork.
    var record: TrekRecord? = nil
    // Picked in "Make it yours" before the reveal: the ticket's photo and the explorer's own line.
    var coverPhoto: UIImage? = nil
    var caption: String? = nil

    // The ticket has a back to flip to (sample artwork, or drawn from a record).
    var hasBack: Bool { backImage != nil || record != nil }

    var findImages: [String] { (1...3).map { "Finds/find-\(findsTrekID)-\($0)" } }
    var summary: String {
        [distance, climb, "\(finds.count) finds", "\(questsDone)/\(questsTotal) quests"].compactMap { $0 }.joined(separator: " · ")
    }
}
