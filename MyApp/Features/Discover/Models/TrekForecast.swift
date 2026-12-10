import Foundation
import CoreLocation

// One day of the real forecast at a trek's start point (Open-Meteo, no API key).
struct ForecastDay: Hashable, Identifiable {
    let date: Date
    let high: Int
    let low: Int
    // WMO weather code.
    let code: Int

    var id: Date { date }

    var day: String {
        Calendar.current.isDateInToday(date) ? "Today" : date.formatted(.dateTime.weekday(.abbreviated))
    }

    var label: String {
        switch code {
        case 0, 1: "Clear"
        case 2: "Some cloud"
        case 3: "Cloudy"
        case 45, 48: "Fog"
        case 51...57: "Drizzle"
        case 61...67, 80...82: "Rain"
        case 95...99: "Storms"
        default: "Cloudy"
        }
    }

    var icon: WYLDIcon {
        switch code {
        case 0, 1: .weatherSun
        case 51...67, 80...82, 95...99: .weatherCloudRain
        default: .weatherCloud
        }
    }
}

enum TrekForecast {
    // The next five days at `coordinate`, in India time.
    static func load(at coordinate: CLLocationCoordinate2D) async throws -> [ForecastDay] {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", coordinate.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", coordinate.longitude)),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "timezone", value: "Asia/Kolkata"),
            URLQueryItem(name: "forecast_days", value: "5"),
        ]
        let (data, response) = try await URLSession.shared.data(from: components.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let decoded = try JSONDecoder().decode(Response.self, from: data)

        let parser = DateFormatter()
        parser.dateFormat = "yyyy-MM-dd"
        parser.timeZone = TimeZone(identifier: "Asia/Kolkata")
        let d = decoded.daily
        return d.time.indices.compactMap { i in
            guard let date = parser.date(from: d.time[i]),
                  d.weather_code.indices.contains(i), d.temperature_2m_max.indices.contains(i),
                  d.temperature_2m_min.indices.contains(i) else { return nil }
            return ForecastDay(date: date,
                               high: Int(d.temperature_2m_max[i].rounded()),
                               low: Int(d.temperature_2m_min[i].rounded()),
                               code: d.weather_code[i])
        }
    }

    private struct Response: Decodable {
        struct Daily: Decodable {
            let time: [String]
            let weather_code: [Int]
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
        }
        let daily: Daily
    }
}
