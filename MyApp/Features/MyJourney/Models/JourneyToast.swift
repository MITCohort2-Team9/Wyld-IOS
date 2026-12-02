import SwiftUI
import Observation

// Short confirmation shown at the bottom of My Journey (ST/02).
struct JourneyToast: Identifiable, Equatable {
    let id = UUID()
    let text: String
}
