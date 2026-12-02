import SwiftUI

// Date formats used in My Journey.
extension Date {
    // "Sun 22 Nov" — the day format used on passes and captions.
    var journeyDay: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f.string(from: self).replacingOccurrences(of: ",", with: "")
    }
}
