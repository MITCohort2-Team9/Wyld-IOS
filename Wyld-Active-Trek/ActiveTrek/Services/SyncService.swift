import Foundation
import Observation

// MARK: - Backend interface

/// Everything the Active Trek module sends to a server. Replace
/// `MockTrekSyncBackend` with a real implementation once the WYLD API exists.
protocol TrekSyncBackend {
    /// Uploads a finding and its photo. Returns the server-side state
    /// (normally `.pendingReview` until a reviewer verifies it).
    func uploadFinding(_ finding: Finding, photo: Data) async throws -> SyncState
    func uploadSession(_ session: TrekSession) async throws
    func submitDetour(_ detour: Detour, trailID: String) async throws
    /// TN/01 · the explorer's note and sightings for the next person on this trail.
    func submitReview(_ review: TrekReview) async throws
}

/// MOCK — no WYLD backend is configured yet. This never touches the network;
/// it only simulates latency so the offline queue, "pending review" and
/// "synced" states can be exercised end to end.
struct MockTrekSyncBackend: TrekSyncBackend {
    var latency: Duration = .milliseconds(700)

    func uploadFinding(_ finding: Finding, photo: Data) async throws -> SyncState {
        try await Task.sleep(for: latency)
        return .pendingReview
    }

    func uploadSession(_ session: TrekSession) async throws {
        try await Task.sleep(for: latency)
    }

    func submitDetour(_ detour: Detour, trailID: String) async throws {
        try await Task.sleep(for: latency)
    }

    func submitReview(_ review: TrekReview) async throws {
        try await Task.sleep(for: latency)
    }
}

// MARK: - Outbox

enum OutboxItem: Codable, Hashable {
    case finding(UUID)
    case session(UUID)
    case detour(session: UUID, detour: UUID)
    case review(session: UUID)
}

/// Persistent outbox. Items are written to disk when created and removed only
/// after the backend accepts them, so nothing is lost while offline.
@Observable
final class SyncQueue {
    private(set) var outbox: [OutboxItem]
    private(set) var isFlushing = false
    private(set) var lastSyncedAt: Date?
    /// Increments each time a flush empties the outbox after having had items.
    private(set) var completedSyncCount = 0

    @ObservationIgnored private let store: TrekStore
    @ObservationIgnored private let backend: any TrekSyncBackend
    @ObservationIgnored private let connectivity: ConnectivityMonitor
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    @ObservationIgnored private var retryDelay: Duration = .seconds(15)

    init(store: TrekStore, backend: any TrekSyncBackend, connectivity: ConnectivityMonitor) {
        self.store = store
        self.backend = backend
        self.connectivity = connectivity
        outbox = store.files.load([OutboxItem].self, from: "outbox.json") ?? []
        connectivity.onChange = { [weak self] online in
            guard online, let self else { return }
            Task { await self.flush() }
        }
        Task { await flush() }
    }

    var pendingCount: Int { outbox.count }

    func enqueue(_ item: OutboxItem) {
        guard !outbox.contains(item) else { return }
        outbox.append(item)
        persist()
        Task { await flush() }
    }

    func flush() async {
        guard connectivity.isOnline, !isFlushing, !outbox.isEmpty else { return }
        isFlushing = true
        defer { isFlushing = false }

        while let item = outbox.first, connectivity.isOnline {
            do {
                try await process(item)
                outbox.removeFirst()
                persist()
            } catch {
                markFailed(item)
                scheduleRetry()
                break
            }
        }
        if outbox.isEmpty {
            retryDelay = .seconds(15)
            lastSyncedAt = .now
            completedSyncCount += 1
        }
    }

    /// A failure while online (e.g. a server error) otherwise waits for the next
    /// connectivity change or new item. Retry with backoff, capped at 10 minutes.
    private func scheduleRetry() {
        guard retryTask == nil else { return }
        let delay = retryDelay
        retryDelay = min(retryDelay * 2, .seconds(600))
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard let self, !Task.isCancelled else { return }
            self.retryTask = nil
            await self.flush()
        }
    }

    private func process(_ item: OutboxItem) async throws {
        switch item {
        case .finding(let id):
            guard let finding = store.finding(id: id),
                  let photo = store.photoData(named: finding.photoFileName) else { return }
            store.updateFinding(id: id) { $0.syncState = .uploading }
            let state = try await backend.uploadFinding(finding, photo: photo)
            store.updateFinding(id: id) { $0.syncState = state }
        case .session(let id):
            guard let session = store.session(id: id) else { return }
            try await backend.uploadSession(session)
        case .detour(let sessionID, let detourID):
            guard let session = store.session(id: sessionID),
                  let detour = session.detours.first(where: { $0.id == detourID }) else { return }
            try await backend.submitDetour(detour, trailID: session.trailID)
        case .review(let sessionID):
            guard let review = store.review(forSession: sessionID) else { return }
            try await backend.submitReview(review)
        }
    }

    private func markFailed(_ item: OutboxItem) {
        if case .finding(let id) = item {
            store.updateFinding(id: id) { $0.syncState = .queued }
        }
    }

    private func persist() {
        store.files.save(outbox, to: "outbox.json")
    }
}
