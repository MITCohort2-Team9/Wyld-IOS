// xcode: set sdk=iOS

import SwiftUI
import Observation

// Shared app state: selected tab, My Journey segment, saved / scheduled / completed treks.
@Observable
final class AppState {
    // Selected tab and My Journey segment.
    var tab: AppTab = .discover {
        didSet { if oldValue != .search && oldValue != tab { lastMainTab = oldValue } }
    }
    // The tab Explore was opened from; Explore's round button goes back to it.
    var lastMainTab: AppTab = .discover
    var journeySegment: JourneySegment = .scheduled
    // Photo behind tabs without their own (Community): the trek last shown on Discover.
    var backdropPhoto = "Photos/visapur-fort-1"

    // Saved, scheduled and completed treks (sample data to start with).
    // Oldest first: the last item is the newest and sits at the front of the stack.
    var saved: [SavedTrek] = SavedTrek.samples
    var scheduled: [TrekPlan] = TrekPlan.samples
    var completed: [CompletedTrek] = CompletedTrek.samples

    // True when the trek is in Saved.
    func isSaved(_ trek: Trek) -> Bool { saved.contains { $0.trek.id == trek.id } }

    // Heart button: adds the trek to Saved, or removes it.
    func toggleSaved(_ trek: Trek) {
        if isSaved(trek) {
            saved.removeAll { $0.trek.id == trek.id }
        } else {
            saved.append(SavedTrek(trek: trek, savedOn: .now))
        }
    }

    // Scheduling a saved trek moves it from Saved to Scheduled.
    func schedule(_ pass: TrekPlan) {
        saved.removeAll { $0.trek.id == pass.trek.id }
        scheduled.append(pass)
    }

    // Edit plan: swaps in the changed pass. A trek already started from it picks up the new crew.
    func replaceScheduled(_ pass: TrekPlan) {
        if let i = scheduled.firstIndex(where: { $0.id == pass.id }) { scheduled[i] = pass }
        if let activeRun, activeRun.pass.id == pass.id { activeRun.pass = pass }
    }

    // Number printed on the next trek ticket.
    func nextSerial() -> Int { 33 + scheduled.count }

    // A trek invite link that was opened; shows "Join trek" over the app.
    var openedInvite: TrekInvite?

    // The trek in progress. Kept when the person leaves the active screen so it can be resumed.
    var activeRun: TrekRun?
    // Findings submitted from the trek camera (C/01–C/04).
    var findings: [TrekFinding] = []
    // Toast over My Journey ("Added to Completed · 6 tickets").
    var toast: JourneyToast?
    // Ticket that should play the drop-in animation when it is added to the Completed stack.
    var droppingTicketID: String?

    // The running trek for this pass, or a new one if none is running.
    func run(for pass: TrekPlan) -> TrekRun {
        if let activeRun, activeRun.pass.id == pass.id { return activeRun }
        let run = TrekRun(pass: pass)
        activeRun = run
        return run
    }

    // Findings logged during this trek.
    func findings(of run: TrekRun) -> [TrekFinding] {
        findings.filter { run.findingIDs.contains($0.id) }
    }

    // FILE TO MY JOURNEY (ST/01–02): called once the trek flow has been dismissed.
    // Selects My Journey › Completed, drops the new ticket onto the stack and shows the toast.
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

    // "End as partial" (A/10): the pass moves to Completed as a partial trek — no card, no wrap.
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

    // Shows a short message over My Journey for 2.5 seconds.
    func showToast(_ text: String) {
        let toast = JourneyToast(text: text)
        withAnimation(.easeOut(duration: 0.25)) { self.toast = toast }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            if self.toast?.id == toast.id { withAnimation(.easeIn(duration: 0.3)) { self.toast = nil } }
        }
    }
}
