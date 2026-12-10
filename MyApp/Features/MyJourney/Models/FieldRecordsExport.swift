import Foundation

/// Writes the user's finds as a Darwin Core CSV: the standard format biodiversity
/// databases (GBIF, iNaturalist imports, state survey portals) accept. One row per find.
/// Photos stay on the phone; the file has names, places and dates only.
enum FieldRecordsExport {
    private static let columns = [
        "occurrenceID", "basisOfRecord", "eventDate", "scientificName", "vernacularName", "kingdom",
        "individualCount", "occurrenceRemarks", "identificationVerificationStatus",
        "decimalLatitude", "decimalLongitude", "coordinateUncertaintyInMeters", "minimumElevationInMeters",
        "geodeticDatum", "locality", "country", "countryCode",
    ]

    /// Writes the file to a temporary folder and returns its URL, or nil if there's nothing to write.
    static func write(_ finds: [Finding], trails: any TrailProviding) -> URL? {
        guard !finds.isEmpty else { return nil }
        let dateFormat = ISO8601DateFormatter()
        dateFormat.formatOptions = [.withInternetDateTime]

        var lines = [columns.joined(separator: ",")]
        for f in finds {
            let category = f.natureCategory
            let kingdom: String = switch category?.group {
            case .animals: "Animalia"
            case .plants: category == .fungus ? "Fungi" : "Plantae"
            default: ""
            }
            let remarks = [category?.rawValue, f.detail, f.note.isEmpty ? nil : f.note]
                .compactMap { $0 }.joined(separator: "; ")
            let status: String = switch f.confidence {
            case .sure: "identified by observer (sure)"
            case .likely: "identified by observer (likely)"
            case .unsure: "identified by observer (unsure)"
            case nil: f.scientificName == nil ? "unidentified" : ""
            }
            let row: [String] = [
                "wyld:\(f.id.uuidString)",
                "HumanObservation",
                dateFormat.string(from: f.capturedAt),
                f.scientificName ?? "",
                f.speciesName ?? "",
                kingdom,
                f.count.map(String.init) ?? "",
                remarks,
                status,
                f.coordinate.map { String(format: "%.6f", $0.latitude) } ?? "",
                f.coordinate.map { String(format: "%.6f", $0.longitude) } ?? "",
                f.horizontalAccuracy.map { String(Int($0.rounded())) } ?? "",
                f.altitude.map { String(Int($0.rounded())) } ?? "",
                "WGS84",
                trails.trail(id: f.trailID)?.destination ?? "",
                "India",
                "IN",
            ]
            lines.append(row.map(escape).joined(separator: ","))
        }

        let url = FileManager.default.temporaryDirectory.appending(path: "WYLD-field-records.csv")
        do {
            try lines.joined(separator: "\r\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private static func escape(_ value: String) -> String {
        guard value.contains(where: { [",", "\"", "\n", "\r"].contains($0) }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
