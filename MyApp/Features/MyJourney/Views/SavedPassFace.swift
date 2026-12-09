import SwiftUI

// A saved trek in My Journey: the same Trek Ticket as a scheduled one, without a date.
struct SavedPassFace: View {
    let saved: SavedTrek
    var body: some View {
        TrekTicketView(trek: saved.trek)
    }
}
