import SwiftUI

/// A/03 — "Quest available: …  [Open]"
struct QuestAvailableBanner: View {
    let quest: Quest
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "flag.fill")
                .font(NewspaperFont.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(WyldColor.statusInfo, in: RoundedRectangle(cornerRadius: 8))
            Text("Quest available: \(quest.title)")
                .font(NewspaperFont.font(.footnote).weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 4)
            Button("Open", action: onOpen)
                .font(NewspaperFont.font(.subheadline).weight(.semibold))
                .foregroundStyle(WyldColor.textPrimary)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(.white, in: Capsule())
        }
        .padding(.leading, 6)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(WyldColor.lineInk, in: Capsule())
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

/// Short confirmation when a checkpoint without a quest is reached.
struct CheckpointReachedBanner: View {
    let checkpoint: Checkpoint

    var body: some View {
        InkToast(text: "Checkpoint \(checkpoint.index) reached · \(checkpoint.name)", systemImage: "checkmark.circle.fill")
    }
}

/// Shared layout for A/04 (off route) and A/07 (restricted area).
struct AlertCard: View {
    let systemImage: String
    let tint: Color
    let tintSoft: Color
    let title: String
    let message: String
    let detail: String
    let primaryTitle: String
    let secondaryTitle: String
    let onPrimary: () -> Void
    let onSecondary: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: systemImage)
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 28, height: 28)
                    .background(tintSoft, in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                    Text(message).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(detail).stampStyle(WyldColor.textSecondary)
                }
            }
            HStack(spacing: 8) {
                Button(action: onPrimary) {
                    Text(primaryTitle).font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(WyldColor.lineInk, in: Capsule())
                }
                Button(action: onSecondary) {
                    Text(secondaryTitle).font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .overlay(Capsule().strokeBorder(WyldColor.lineInk, lineWidth: 1.5))
                }
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(tint.opacity(0.7), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.16), radius: 8, y: 6)
    }
}

/// C/04 — finding submitted, pending review.
struct FindingSubmittedCard: View {
    let questTitle: String?
    let questPercentText: String
    let isOnline: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark")
                    .font(NewspaperFont.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(WyldColor.statusSuccess, in: Circle())
                Text(isOnline ? "Finding submitted" : "Finding saved on this phone")
                    .font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
            }
            Text(message)
                .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let questTitle {
                StampTag(text: "\(questTitle) · Submitted", foreground: WyldColor.statusWarning, background: WyldColor.statusWarningSoft)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.16), radius: 8, y: 6)
    }

    private var message: String {
        if !isOnline {
            return "You’re offline. It will upload automatically when you’re back online, then wait for review."
        }
        if questTitle != nil {
            return "Pending review — not verified yet. The quest shows “Submitted” until a reviewer checks the evidence, so your quest progress stays at \(questPercentText.replacingOccurrences(of: " complete", with: "")) for now."
        }
        return "Pending review — not verified yet. You’ll find it under Discoveries once it’s checked."
    }
}

/// A/05 — detour recording controls.
struct DetourChip: View {
    let detour: Detour
    let onPause: () -> Void
    let onFinish: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    HStack(spacing: 6) {
                        Circle().fill(WyldColor.mapRecorded).frame(width: 8, height: 8)
                            .opacity(detour.isPaused ? 0.4 : 1)
                        Text("Detour \(WyldFormat.shortStopwatch(detour.elapsed(at: context.date)))")
                            .font(WyldFont.mono).foregroundStyle(WyldColor.textPrimary)
                            .monospacedDigit()
                    }
                }
                .padding(.leading, 10)
                Button(action: onPause) {
                    Label(detour.isPaused ? "Resume" : "Pause", systemImage: detour.isPaused ? "play.fill" : "pause.fill")
                        .font(NewspaperFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                        .padding(.horizontal, 10).frame(height: 30)
                        .background(WyldColor.fillSegmented, in: Capsule())
                }
                Button(action: onFinish) {
                    Label("Finish", systemImage: "checkmark")
                        .font(NewspaperFont.font(.footnote).weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 10).frame(height: 30)
                        .background(WyldColor.rewardViolet, in: Capsule())
                }
            }
            .buttonStyle(.plain)
            .labelStyle(.titleAndIcon)
            .padding(4)
            .background(WyldColor.bgRaised, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)

            Text("Your planned trail stays unchanged")
                .font(NewspaperFont.font(.caption2))
                .foregroundStyle(WyldColor.rewardViolet)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(WyldColor.rewardVioletSoft, in: Capsule())
        }
    }
}
