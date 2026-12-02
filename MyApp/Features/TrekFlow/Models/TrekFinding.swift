import SwiftUI
import Observation

// A finding logged during a trek (camera chain C/01–C/04). Kept in AppState so it shows up
// in the review screen and on the ticket.
struct TrekFinding: Identifiable, Hashable {
    let id = UUID()
    let image: UIImage
    var kind: String
    var note: String
    let questTitle: String?
    let coordinate: String
    let capturedAt: Date
}
