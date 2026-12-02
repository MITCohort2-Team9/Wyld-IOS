import SwiftUI

// A trek saved with the heart. Shown in My Journey › Saved.
struct SavedTrek: Identifiable, Hashable {
    var id: String { trek.id }
    let trek: Trek
    let savedOn: Date
    var image: String? = nil

    var caption: String { "Saved \(savedOn.formatted(.dateTime.day().month(.abbreviated))) · pick a day to schedule" }
}
