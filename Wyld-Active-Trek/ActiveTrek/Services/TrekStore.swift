import Foundation
import Observation
import UIKit

/// Small JSON-file store in Application Support. Everything a trek produces
/// (sessions, findings, photos, schedule, sync outbox) is written to disk
/// immediately, so it works fully offline and survives relaunches.
struct JSONFileStore {
    let directory: URL

    init(folderName: String) {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = base.appendingPathComponent(folderName, isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    func exists(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: directory.appendingPathComponent(name).path)
    }

    func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        guard let data = try? Data(contentsOf: directory.appendingPathComponent(name)) else { return nil }
        return try? Self.decoder.decode(T.self, from: data)
    }

    func save<T: Encodable>(_ value: T, to name: String) {
        do {
            let data = try Self.encoder.encode(value)
            try data.write(to: directory.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            assertionFailure("Failed to save \(name): \(error)")
        }
    }
}

@Observable
final class TrekStore {
    private(set) var sessions: [TrekSession] = []
    private(set) var findings: [Finding] = []
    private(set) var scheduled: [ScheduledTrek] = []
    private(set) var downloadedTrailIDs: Set<String> = []
    /// TN/01 · Tell the next explorer — one per finished trek.
    private(set) var reviews: [TrekReview] = []

    @ObservationIgnored let files: JSONFileStore
    @ObservationIgnored private let photoDirectory: URL

    init(folderName: String = "ActiveTrek") {
        files = JSONFileStore(folderName: folderName)
        photoDirectory = files.directory.appendingPathComponent("FindingPhotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: photoDirectory, withIntermediateDirectories: true)

        sessions = files.load([TrekSession].self, from: "sessions.json") ?? []
        findings = files.load([Finding].self, from: "findings.json") ?? []
        downloadedTrailIDs = files.load(Set<String>.self, from: "downloads.json") ?? []
        reviews = files.load([TrekReview].self, from: "reviews.json") ?? []
        if let saved = files.load([ScheduledTrek].self, from: "schedule.json") {
            scheduled = saved
        } else {
            scheduled = SampleTrailRepository.sampleSchedule()
            files.save(scheduled, to: "schedule.json")
        }
    }

    // MARK: Sessions

    var unfinishedSession: TrekSession? {
        sessions.last { !$0.status.isFinished }
    }

    var finishedSessions: [TrekSession] {
        sessions.filter(\.status.isFinished).sorted { ($0.endedAt ?? $0.startedAt) > ($1.endedAt ?? $1.startedAt) }
    }

    func session(id: UUID) -> TrekSession? { sessions.first { $0.id == id } }

    func upsert(_ session: TrekSession) {
        if let i = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[i] = session
        } else {
            sessions.append(session)
        }
        files.save(sessions, to: "sessions.json")
    }

    // MARK: Findings

    func findings(forTrail trailID: String) -> [Finding] {
        findings.filter { $0.trailID == trailID }.sorted { $0.capturedAt > $1.capturedAt }
    }

    func finding(id: UUID) -> Finding? { findings.first { $0.id == id } }

    func add(_ finding: Finding) {
        findings.append(finding)
        files.save(findings, to: "findings.json")
    }

    func updateFinding(id: UUID, _ change: (inout Finding) -> Void) {
        guard let i = findings.firstIndex(where: { $0.id == id }) else { return }
        change(&findings[i])
        files.save(findings, to: "findings.json")
    }

    // MARK: Reviews

    func review(forSession id: UUID) -> TrekReview? { reviews.first { $0.sessionID == id } }

    func save(_ review: TrekReview) {
        reviews.removeAll { $0.sessionID == review.sessionID }
        reviews.append(review)
        files.save(reviews, to: "reviews.json")
    }

    // MARK: Photos

    func savePhoto(_ data: Data) throws -> String {
        let name = UUID().uuidString + ".jpg"
        try data.write(to: photoDirectory.appendingPathComponent(name), options: .atomic)
        return name
    }

    func photoData(named name: String) -> Data? {
        try? Data(contentsOf: photoDirectory.appendingPathComponent(name))
    }

    func photo(named name: String) -> UIImage? {
        photoData(named: name).flatMap(UIImage.init(data:))
    }

    // MARK: Schedule

    func scheduledTrek(id: UUID) -> ScheduledTrek? { scheduled.first { $0.id == id } }

    func reschedule(id: UUID, to date: Date) {
        guard let i = scheduled.firstIndex(where: { $0.id == id }) else { return }
        scheduled[i].date = date
        files.save(scheduled, to: "schedule.json")
    }

    func removeScheduled(id: UUID) {
        scheduled.removeAll { $0.id == id }
        files.save(scheduled, to: "schedule.json")
    }

    // MARK: Offline downloads

    func isDownloaded(_ trailID: String) -> Bool { downloadedTrailIDs.contains(trailID) }

    func markDownloaded(_ trailID: String) {
        downloadedTrailIDs.insert(trailID)
        files.save(downloadedTrailIDs, to: "downloads.json")
    }
}
