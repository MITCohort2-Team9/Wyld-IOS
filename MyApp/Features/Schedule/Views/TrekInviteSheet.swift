import SwiftUI

// Shown when someone opens a trek invite link: who invited them, the trek ticket,
// and Join trek (adds it to My Journey › Scheduled).
struct TrekInviteSheet: View {
    let invite: TrekInvite

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    private var alreadyJoined: Bool { appState.scheduled.contains { $0.id == invite.planID } }
    private var isPast: Bool { Calendar.current.startOfDay(for: invite.date) < Calendar.current.startOfDay(for: .now) }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("\(invite.host) invited you")
                    .font(WyldType.display(28, relativeTo: .title))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("Invite \(invite.code)")
                    .font(.martian(12))
                    .foregroundStyle(Color.wyld.textSecondary)
            }
            .padding(.top, 36)
            .padding(.horizontal, 24)

            TrekTicketView(scheduled: invite.plan(serial: appState.nextSerial()))
                .frame(width: 345)
                .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
                .padding(.top, 24)

            Text(statusText)
                .font(AppFont.system(size: 14))
                .foregroundStyle(Color.wyld.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28)
                .padding(.top, 20)

            Spacer(minLength: 16)

            VStack(spacing: 10) {
                if alreadyJoined {
                    PrimaryCapsuleButton(title: "VIEW IN MY JOURNEY", action: openJourney)
                } else if !isPast {
                    PrimaryCapsuleButton(title: "JOIN TREK", action: join)
                }
                Button(alreadyJoined || isPast ? "Close" : "Not now") { dismiss() }
                    .font(AppFont.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.wyld.forestMid)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(Color.wyld.background)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    private var statusText: String {
        if alreadyJoined { return "You're already on this trek. It's in My Journey › Scheduled." }
        if isPast { return "This trek's date has passed, so it can't be joined." }
        return "Join to add \(invite.trek.name) to your Scheduled treks, with \(invite.host) in your crew."
    }

    private func join() {
        appState.schedule(invite.plan(serial: appState.nextSerial()))
        openJourney()
        appState.showToast("Joined \(invite.host)'s trek")
    }

    private func openJourney() {
        appState.journeySegment = .scheduled
        appState.tab = .myJourney
        dismiss()
    }
}
