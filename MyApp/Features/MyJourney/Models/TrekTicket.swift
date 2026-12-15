import SwiftUI

// Ticket colours and labels for the existing rarity tier (defined with the Adventure Card)
extension RarityTier {
    // Paper colour of the ticket
    var ticketPaper: Color {
        switch self {
        case .common: Color(hex: 0xE7E3D8)
        case .uncommon: Color(hex: 0x6FBF73)
        case .rare: Color(hex: 0x4C8DF6)
        case .epic: Color(hex: 0xA77BF3)
        case .legendary: Color(hex: 0xEED80F)
        }
    }

    // Ink colour printed on the paper
    var ticketInk: Color {
        switch self {
        case .common: Color(hex: 0x121212)
        case .uncommon: Color(hex: 0x0B1A0D)
        case .rare: Color(hex: 0x0A1530)
        case .epic: Color(hex: 0x160A2E)
        case .legendary: Color(hex: 0x0B0B0B)
        }
    }

    // Name printed on the ticket
    var ticketName: String { title.uppercased() }
}

// One find listed on the back of a ticket
struct TicketFind: Hashable {
    let name: String
    // nil when the find has no confirmed species name
    let scientificName: String?
    // Asset-catalog photo; nil shows an empty ink tile
    let photoAsset: String?
    let isRarest: Bool
}

// Everything one ticket needs to render (front + back)
struct TrekTicket: Identifiable, Hashable {
    let id: String                // stable trek/visit id (also seeds the stepped edge)
    let trekName: String
    let subtitle: String
    let summitElevationM: Int?    // nil hides the summit row
    let distanceKm: Double
    let durationMinutes: Int
    let ascentM: Int?             // nil leaves the climb out of the trek log
    let nextSummit: String?       // nil hides the next summit row
    let rarity: RarityTier
    let ticketNumber: Int
    let completedOn: Date
    let questsCleared: Int
    let questsTotal: Int
    let photoAsset: String?       // nil leaves the photo window as plain paper
    let photoFocusY: CGFloat      // top of the visible band as a fraction of the photo's height
    let finds: [TicketFind]       // max 3 rendered
    var edgeSeed: UInt64? = nil   // fixed seed for the stepped edge; nil hashes the id
    var photoImage: UIImage? = nil // photo picked in "Make it yours"; shown instead of photoAsset
    var caption: String? = nil     // the explorer's own line, printed on the back
}

// Printed strings for the ticket
extension TrekTicket {
    // 5.5 → "5.5KM", 5.0 → "5KM"
    var distanceText: String {
        let rounded = (distanceKm * 10).rounded() / 10
        let s = rounded == rounded.rounded() ? String(Int(rounded)) : String(format: "%.1f", rounded)
        return "\(s)KM"
    }

    // 185 → "3H05"
    var durationText: String { "\(durationMinutes / 60)H" + String(format: "%02d", durationMinutes % 60) }

    // "5.5KM  3H05  +150M" (climb left out when it wasn't recorded)
    var trekLogText: String {
        [distanceText, durationText, ascentM.map { "+\($0)M" }].compactMap { $0 }.joined(separator: "  ")
    }

    // "22 NOV 2026"
    var dateText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.dateFormat = "d MMM yyyy"
        return f.string(from: completedOn).uppercased()
    }

    // "WYLD № 033 · 22 NOV 2026"
    var metaText: String { "WYLD № " + String(format: "%03d", ticketNumber) + " · " + dateText }

    // Up to three finds, and the rarest of them
    var shownFinds: [TicketFind] { Array(finds.prefix(3)) }
    var rarestFind: TicketFind? { finds.first(where: \.isRarest) }

    // Seed for the stepped photo edge: fixed for the sample, FNV-1a of the id otherwise
    var seed: UInt64 {
        if let edgeSeed { return edgeSeed }
        var h: UInt64 = 0xcbf29ce484222325
        for b in id.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return h & 0x7fffffff
    }
}

// Sample data — Visapur, 22 Nov 2026
extension TrekTicket {
    static let sampleVisapur = TrekTicket(
        id: "visapur-fort",
        trekName: "Visapur",
        subtitle: "Fort · Lonavala, Pune",
        summitElevationM: 1084,
        distanceKm: 5.5,
        durationMinutes: 185,
        ascentM: 150,
        nextSummit: "Lohagad",
        rarity: .rare,
        ticketNumber: 33,
        completedOn: DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 11, day: 22).date ?? .now,
        questsCleared: 3,
        questsTotal: 4,
        photoAsset: "ticket-visapur-waterfall",
        photoFocusY: 0.27,
        finds: [
            TicketFind(name: "Karvi in bloom", scientificName: "Strobilanthes callosus", photoAsset: "Journey/review-find-karvi", isRarest: false),
            TicketFind(name: "Whistling thrush", scientificName: "Myophonus horsfieldii", photoAsset: "Journey/review-find-whistling-thrush", isRarest: false),
            TicketFind(name: "Blue Mormon", scientificName: "Papilio polymnestor", photoAsset: "Journey/review-find-blue-mormon", isRarest: true),
        ],
        edgeSeed: 11
    )
}

// The ticket a completed trek files to My Journey; the after-trek reveal and card show the same one
extension CompletedTrek {
    // Built from the recording; nil for a trek with no recording
    var recordedTicket: TrekTicket? {
        guard let record else { return nil }
        return TrekTicket(
            id: id,
            trekName: record.trail.name,
            subtitle: record.trail.destination,
            summitElevationM: record.highestAltitude.map { Int($0.rounded()) },
            distanceKm: record.distanceMeters / 1000,
            durationMinutes: Int(record.session.accumulatedActiveSeconds / 60),
            ascentM: record.climbMeters.map { Int($0.rounded()) },
            nextSummit: nil,
            rarity: record.tier,
            ticketNumber: record.content.ticketNumber,
            completedOn: record.content.date,
            questsCleared: record.score.questsDone,
            questsTotal: record.score.questsTotal,
            photoAsset: Trek.all.first { $0.id == findsTrekID }?.photo.imageNames.first,
            // Same crop as the sample photo
            photoFocusY: 0.27,
            finds: record.findings.compactMap { finding in
                finding.type.map { TicketFind(name: $0, scientificName: nil, photoAsset: nil, isRarest: false) }
            }
        )
    }

    // The ticket for this trek: drawn from its recording, or from its own details when it has none.
    // `number` is its place in My Journey's Completed list; left out, a new trek gets the next number.
    func journeyTicket(number: Int? = nil) -> TrekTicket {
        var ticket = baseTicket(number: number)
        ticket.photoImage = coverPhoto
        ticket.caption = caption.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
        return ticket
    }

    // The ticket before the explorer's own photo and caption are applied
    private func baseTicket(number: Int?) -> TrekTicket {
        if let recordedTicket { return recordedTicket }
        // The Visapur sample keeps the designed reference ticket
        if id == TrekTicket.sampleVisapur.id { return .sampleVisapur }
        let sampleIndex = CompletedTrek.samples.firstIndex { $0.id == id }
        let trek = Trek.all.first { $0.id == findsTrekID }
        return TrekTicket(
            id: id,
            trekName: shortName,
            subtitle: trek?.location ?? name,
            summitElevationM: Self.summit(in: highestPoint),
            distanceKm: Self.numbers(in: distance).first ?? 0,
            durationMinutes: Self.minutes(in: duration),
            ascentM: climb.flatMap { Self.numbers(in: $0).first }.map { Int($0) },
            nextSummit: nil,
            rarity: rarity.tier,
            ticketNumber: number ?? (Self.firstSampleNumber + (sampleIndex ?? CompletedTrek.samples.count)),
            completedOn: Self.dateFormatter.date(from: date) ?? .now,
            questsCleared: questsDone,
            questsTotal: questsTotal,
            photoAsset: trek?.photo.imageNames.first,
            photoFocusY: 0.27,
            finds: finds.enumerated().map { i, find in
                let photo = findImages.indices.contains(i) ? findImages[i] : nil
                return TicketFind(name: find, scientificName: nil,
                                  photoAsset: photo.flatMap { UIImage(named: $0) != nil ? $0 : nil },
                                  isRarest: find == rarestFind)
            }
        )
    }

    // Ticket numbers continue from the samples: Lohagad is № 029 and Visapur № 033
    static let firstSampleNumber = 29

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    // Numbers in a label: "1 h 40 m" → [1, 40], "Lohagad, 1,032 m" → [1032]
    private static func numbers(in text: String) -> [Double] {
        text.replacingOccurrences(of: ",", with: "")
            .split { !($0.isNumber || $0 == ".") }
            .compactMap { Double($0) }
    }

    // "2 h 05 m" → 125; "45 m" → 45
    private static func minutes(in text: String) -> Int {
        let n = numbers(in: text).map { Int($0) }
        if text.contains("h") { return (n.first ?? 0) * 60 + (n.dropFirst().first ?? 0) }
        return n.first ?? 0
    }

    // "Lohagad, 1,032 m" → 1032; nil when no height is given
    private static func summit(in text: String) -> Int? {
        guard let last = text.components(separatedBy: ", ").last, last.contains("m") else { return nil }
        return numbers(in: last).last.map { Int($0) }
    }
}

// My Journey's rarity as the ticket's tier
extension Rarity {
    var tier: RarityTier {
        switch self {
        case .common: .common
        case .uncommon: .uncommon
        case .rare: .rare
        case .epic: .epic
        case .legendary: .legendary
        }
    }
}
