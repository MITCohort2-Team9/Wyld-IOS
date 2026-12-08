import SwiftUI

/// A/12 · Quest detail — evidence needed.
struct QuestDetailView: View {
    let quest: Quest
    let isTrekActive: Bool
    let onCapture: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .top) {
            WyldColor.bgSurface.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    header
                    content
                        .background(
                            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                                .fill(WyldColor.bgSurface)
                        )
                        .offset(y: -20)
                        .padding(.bottom, 100)
                }
            }
            .ignoresSafeArea(edges: .top)

            HStack {
                GlassCircleButton(systemImage: "chevron.left", accessibilityLabel: "Back") { dismiss() }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
        }
        .safeAreaInset(edge: .bottom) { actionBar }
    }

    private var header: some View {
        ZStack {
            if let image = quest.contextImageName {
                Image(image).resizable().scaledToFill()
            } else {
                WyldColor.routeMain
            }
            LinearGradient(colors: [.black.opacity(0.35), .clear, .black.opacity(0.2)], startPoint: .top, endPoint: .bottom)
        }
        .frame(height: 250)
        .frame(maxWidth: .infinity)
        .clipped()
        .accessibilityHidden(true)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            FlowTags(tags: [
                (quest.category, WyldColor.rewardViolet, WyldColor.rewardVioletSoft),
                (quest.statusLine, stateColors.0, stateColors.1),
            ])
            Text(quest.title)
                .font(WyldFont.displayL)
                .tracking(-0.17)
                .foregroundStyle(WyldColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(quest.detail)
                .font(NewspaperFont.font(.body))
                .foregroundStyle(WyldColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("What to send").font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
            VStack(spacing: 0) {
                ForEach(Array(quest.requirements.enumerated()), id: \.offset) { index, requirement in
                    HStack(spacing: 12) {
                        if requirement.isAutomatic {
                            Image(systemName: "checkmark")
                                .font(NewspaperFont.system(size: 9, weight: .heavy))
                                .foregroundStyle(.white)
                                .frame(width: 22, height: 22)
                                .background(WyldColor.statusSuccess, in: Circle())
                        } else {
                            Circle().strokeBorder(WyldColor.lineSeparator, lineWidth: 1.5).frame(width: 22, height: 22)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(requirement.title).font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                            Text(requirement.detail).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textTertiary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .overlay(alignment: .bottom) {
                        if index < quest.requirements.count - 1 {
                            Rectangle().fill(WyldColor.lineSeparator).frame(height: 1)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(WyldColor.lineSeparator, lineWidth: 1))

            if let safety = quest.safetyNote {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle").font(NewspaperFont.system(size: 12, weight: .semibold))
                    Text(safety).font(NewspaperFont.font(.footnote))
                }
                .foregroundStyle(WyldColor.statusWarning)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(WyldColor.statusWarningSoft, in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
    }

    @ViewBuilder
    private var actionBar: some View {
        VStack(spacing: 6) {
            switch quest.state {
            case .available, .inProgress:
                PrimaryLedgeButton(title: "Capture Evidence", systemImage: "camera", isEnabled: isTrekActive, action: onCapture)
                if !isTrekActive {
                    Text("Start the trek to capture evidence.").font(NewspaperFont.font(.caption)).foregroundStyle(WyldColor.textTertiary)
                }
            case .locked:
                Text(quest.checkpointIndex.map { "Unlocks when you reach checkpoint \($0)." } ?? "Not available yet.")
                    .font(NewspaperFont.font(.subheadline)).foregroundStyle(WyldColor.textSecondary)
                    .frame(maxWidth: .infinity).frame(height: 52)
            case .submitted:
                Text("Submitted — waiting for a reviewer to check the evidence.")
                    .font(NewspaperFont.font(.subheadline)).foregroundStyle(WyldColor.statusWarning)
                    .frame(maxWidth: .infinity).frame(height: 52)
            case .completed:
                Label("Quest completed", systemImage: "checkmark.circle.fill")
                    .font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.statusSuccess)
                    .frame(maxWidth: .infinity).frame(height: 52)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 30)
        .padding(.bottom, 8)
        .background(
            LinearGradient(stops: [.init(color: WyldColor.bgSurface.opacity(0), location: 0),
                                   .init(color: WyldColor.bgSurface, location: 0.3)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }

    private var stateColors: (Color, Color) {
        switch quest.state {
        case .available, .inProgress: (WyldColor.statusInfo, WyldColor.statusInfoSoft)
        case .locked: (WyldColor.textTertiary, WyldColor.fillSegmented)
        case .submitted: (WyldColor.statusWarning, WyldColor.statusWarningSoft)
        case .completed: (WyldColor.statusSuccess, WyldColor.statusSuccessSoft)
        }
    }
}

/// Wrapping row of stamp tags.
struct FlowTags: View {
    let tags: [(String, Color, Color)]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { items }
            VStack(alignment: .leading, spacing: 6) { items }
        }
    }

    @ViewBuilder private var items: some View {
        ForEach(Array(tags.enumerated()), id: \.offset) { _, tag in
            StampTag(text: tag.0, foreground: tag.1, background: tag.2)
        }
    }
}
