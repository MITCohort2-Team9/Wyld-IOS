import SwiftUI

// What the trek camera was opened for: a quest ("Quest · Map an unclear junction") or a free find.
struct TrekCameraRequest: Identifiable {
    let id = UUID()
    let quest: TrekQuestItem?
}
