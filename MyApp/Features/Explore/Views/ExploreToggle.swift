import SwiftUI
import UIKit

// On/off switch in the Filters sheet.
struct ExploreToggle: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule().fill(isOn ? ExploreColor.schedule : ExploreColor.toggleOff)
                Circle().fill(.white)
                    .frame(width: 27, height: 27)
                    .exploreShadow(opacity: 0.15, radius: 2, y: 2)
                    .padding(2)
            }
            .frame(width: 51, height: 31)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isOn)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}
