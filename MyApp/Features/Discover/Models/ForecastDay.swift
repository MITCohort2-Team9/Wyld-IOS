import SwiftUI

// One day in the 5-day strip. Sample forecast until a weather service is wired in.
struct ForecastDay: Hashable {
    let day: String
    let icon: WYLDIcon
    let temp: Int
    let label: String
}
