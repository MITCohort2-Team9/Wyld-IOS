import SwiftUI
import CoreLocation

// How the trek flow was left. PassDetailView dismisses the cover first, then acts on this.
enum TrekFlowExit {
    case leave          // ‹ on the active trek: tracking keeps running (state stays in AppState)
    case cancel         // ‹ on permission / trail card before starting
    case file           // FILE TO MY JOURNEY
    case planNext       // Plan your next trek →
    case partial        // End as partial
}
