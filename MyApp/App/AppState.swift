import SwiftUI
import Observation

/// Top-level tabs. `search` uses the system search role (the separate circle in the iOS tab bar).
enum AppTab: Hashable {
    case discover, myJourney, community, search
}

/// A trek the person has scheduled. Shown on the boarding pass and in My Journey › Scheduled.
struct TrekPlan: Identifiable, Hashable {
    var id = UUID()
    let trek: Trek
    let route: String
    let date: Date
    let startTime: String
    let meetPoint: String
    let crewLabel: String
    let serial: Int
    /// Figma artwork for the sample passes; passes scheduled in the app draw `BoardingPassView` instead.
    var stackImage: String? = nil
    var detailImage: String? = nil
    var crewDetail: String? = nil
}

/// Shared app state: selected tab, My Journey segment, saved / scheduled / completed treks.
@Observable
final class AppState {
    var tab: AppTab = .discover
    var journeySegment: JourneySegment = .scheduled

    /// Oldest first; the last one is the newest and sits at the front of the stack.
    var saved: [SavedTrek] = SavedTrek.samples
    var scheduled: [TrekPlan] = TrekPlan.samples
    var completed: [CompletedTrek] = CompletedTrek.samples

    func isSaved(_ trek: Trek) -> Bool { saved.contains { $0.trek.id == trek.id } }

    func toggleSaved(_ trek: Trek) {
        if isSaved(trek) {
            saved.removeAll { $0.trek.id == trek.id }
        } else {
            saved.append(SavedTrek(trek: trek, savedOn: .now))
        }
    }

    /// Scheduling a saved trek moves it from Saved to Scheduled.
    func schedule(_ pass: TrekPlan) {
        saved.removeAll { $0.trek.id == pass.trek.id }
        scheduled.append(pass)
    }

    func replaceScheduled(_ pass: TrekPlan) {
        if let i = scheduled.firstIndex(where: { $0.id == pass.id }) { scheduled[i] = pass }
    }

    func nextSerial() -> Int { 33 + scheduled.count }

    // MARK: Trek flow (TREKFLOW_HANDOFF)

    /// The trek in progress. Kept when the person leaves the active screen so it can be resumed.
    var activeRun: TrekRun?
    /// Findings submitted from the trek camera (C/01–C/04).
    var findings: [TrekFinding] = []
    /// Toast over My Journey ("Added to Completed · 6 tickets").
    var toast: JourneyToast?
    /// Ticket that should play the drop-in animation when it is added to the Completed stack.
    var droppingTicketID: String?

    func run(for pass: TrekPlan) -> TrekRun {
        if let activeRun, activeRun.pass.id == pass.id { return activeRun }
        let run = TrekRun(pass: pass)
        activeRun = run
        return run
    }

    func findings(of run: TrekRun) -> [TrekFinding] {
        findings.filter { run.findingIDs.contains($0.id) }
    }

    /// FILE TO MY JOURNEY (ST/01–02): called once the trek flow has been dismissed.
    /// Selects My Journey › Completed, drops the new ticket onto the stack and shows the toast.
    func file(_ run: TrekRun, animated: Bool) {
        let ticket = run.earnedTicket ?? run.makeTicket(findings: findings(of: run))
        scheduled.removeAll { $0.id == run.pass.id }
        activeRun = nil
        guard animated else {
            completed.append(ticket)
            return
        }
        tab = .myJourney
        journeySegment = .completed
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            droppingTicketID = ticket.id
            withAnimation(.spring(duration: 0.6, bounce: 0.25)) { completed.append(ticket) }
            showToast("Added to Completed · \(completed.count) tickets")
            try? await Task.sleep(for: .seconds(1))
            droppingTicketID = nil
        }
    }

    /// "End as partial" (A/10): the pass moves to Completed as a partial trek — no card, no wrap.
    func filePartial(_ run: TrekRun) {
        var ticket = run.makeTicket(findings: findings(of: run))
        ticket.isPartial = true
        scheduled.removeAll { $0.id == run.pass.id }
        activeRun = nil
        tab = .myJourney
        journeySegment = .completed
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.spring(duration: 0.6, bounce: 0.25)) { completed.append(ticket) }
            showToast("Saved as a partial trek")
        }
    }

    func showToast(_ text: String) {
        let toast = JourneyToast(text: text)
        withAnimation(.easeOut(duration: 0.25)) { self.toast = toast }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            if self.toast?.id == toast.id { withAnimation(.easeIn(duration: 0.3)) { self.toast = nil } }
        }
    }
}
