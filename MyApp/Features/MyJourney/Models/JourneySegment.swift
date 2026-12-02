import SwiftUI

// My Journey segments (Figma MJ/01–03).
enum JourneySegment: String, CaseIterable, Hashable {
    case scheduled = "Scheduled", saved = "Saved", completed = "Completed"
}
