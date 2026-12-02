import SwiftUI
import Observation

// Top-level tabs. `search` uses the system search role (the separate circle in the iOS tab bar).
enum AppTab: Hashable {
    case discover, myJourney, community, search
}
