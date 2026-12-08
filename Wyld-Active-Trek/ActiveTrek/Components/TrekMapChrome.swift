import SwiftUI

// Floating controls drawn over the trail map.

/// GS / Map · Controls — map style, layers, recenter.
struct MapControlsStack: View {
    var isFollowing: Bool
    let onStyle: () -> Void
    let onLayers: () -> Void
    let onRecenter: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            control("map", label: "Map style", action: onStyle)
            divider
            control("square.3.layers.3d", label: "Map layers", action: onLayers)
            divider
            control(isFollowing ? "location.fill" : "location", label: "Recenter", action: onRecenter)
        }
        .frame(width: 44)
        .glass(RoundedRectangle(cornerRadius: 22))
    }

    private var divider: some View {
        Rectangle().fill(WyldColor.lineSeparator).frame(width: 26, height: 0.5)
    }

    private func control(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(NewspaperFont.system(size: 16, weight: .medium))
                .foregroundStyle(WyldColor.textPrimary)
                .frame(width: 44, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Round glass camera button ("Camera · new finding").
struct CameraFAB: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "camera")
                .font(NewspaperFont.system(size: 18, weight: .medium))
                .foregroundStyle(WyldColor.textPrimary)
                .frame(width: 52, height: 52)
                .glass(Circle(), shadowRadius: 16, shadowY: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New finding")
    }
}

enum TrailMapMode: Hashable { case trail, discoveries }

/// GS / Map · Trail switcher.
struct TrailSwitcher: View {
    @Binding var mode: TrailMapMode

    var body: some View {
        HStack(spacing: 4) {
            option(.trail, title: "Trail", symbol: "point.topleft.down.to.point.bottomright.curvepath")
            option(.discoveries, title: "Discoveries", symbol: "photo")
        }
        .padding(4)
        .glass(Capsule())
    }

    private func option(_ value: TrailMapMode, title: String, symbol: String) -> some View {
        let selected = mode == value
        return Button {
            withAnimation(.snappy) { mode = value }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(NewspaperFont.system(size: selected ? 14 : 12, weight: .semibold))
                Text(title).font(selected ? NewspaperFont.font(.subheadline).weight(.semibold) : NewspaperFont.font(.footnote).weight(.semibold))
            }
            .foregroundStyle(selected ? WyldColor.bgBase : WyldColor.textSecondary)
            .padding(.horizontal, selected ? 16 : 12)
            .frame(height: 44)
            .background(selected ? WyldColor.lineInk : .clear, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// "Tracking · GPS ±8 m · updated now" chip.
struct LiveStatusChip: View {
    let text: String
    var dotColor: Color = WyldColor.statusSuccess

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(dotColor).frame(width: 8, height: 8)
            Text(text).font(NewspaperFont.font(.caption)).foregroundStyle(WyldColor.textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(WyldColor.bgRaised, in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Trail card (TM/01, TM/02)

struct TrailCard: View {
    let trail: Trail
    var isOfflineReady: Bool
    @Binding var isExpanded: Bool
    let onStart: () -> Void
    /// Record a Trail (R/01–R/05) is not built yet; the link is hidden until it is.
    var onRecordTrail: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(trail.name).font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text("● \(trail.metaLine)").font(NewspaperFont.font(.subheadline)).foregroundStyle(WyldColor.textSecondary)
                }
                Spacer(minLength: 0)
                if isOfflineReady {
                    StatusChip(text: "Offline ready", systemImage: "checkmark")
                } else {
                    StatusChip(text: "Not downloaded", systemImage: "arrow.down",
                               foreground: WyldColor.statusWarning, background: WyldColor.statusWarningSoft)
                }
            }

            if isExpanded {
                Text(trail.summary)
                    .font(NewspaperFont.font(.subheadline))
                    .foregroundStyle(WyldColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                FactList {
                    FactRow(systemImage: "mountain.2", label: "Elevation gain", value: "+\(trail.elevationGainMeters) m")
                    FactRow(systemImage: "location", label: "Starting point", value: trail.startingPoint)
                    FactRow(systemImage: "info.circle", label: "Access", value: trail.access)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            HStack(spacing: 10) {
                PrimaryLedgeButton(title: "Start Trek", systemImage: "figure.hiking", action: onStart)
                Button {
                    withAnimation(.spring(duration: 0.35)) { isExpanded.toggle() }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(NewspaperFont.system(size: 13, weight: .semibold))
                        .foregroundStyle(WyldColor.textPrimary)
                        .rotationEffect(.degrees(isExpanded ? 0 : 180))
                        .frame(width: 52, height: 52)
                        .background(WyldColor.fillSegmented, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Show less" : "Show trail details")
            }

            if isExpanded, let onRecordTrail {
                Button(action: onRecordTrail) {
                    HStack(spacing: 6) {
                        Circle().strokeBorder(WyldColor.mapRecorded, lineWidth: 1.5).frame(width: 10, height: 10)
                        Text("Missing a path? Record a Trail").font(NewspaperFont.font(.footnote).weight(.semibold))
                    }
                    .foregroundStyle(WyldColor.mapRecorded)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(WyldColor.lineSeparator, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 7, y: 8)
    }
}

// MARK: - Active stats (A/02, A/09)

/// Elapsed trek time, shown as a dark notch-style pill at the top of the map.
/// Dims while the trek is paused; the clock itself stops in the view model.
struct ElapsedNotch: View {
    let elapsed: TimeInterval
    let isPaused: Bool

    var body: some View {
        Text(WyldFormat.stopwatch(elapsed))
            .font(NewspaperFont.system(size: 17, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(.white.opacity(isPaused ? 0.55 : 1))
            .contentTransition(.numericText())
            .padding(.horizontal, 18)
            .frame(height: 40)
            .background(Color.black, in: Capsule())
            .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
            .accessibilityElement()
            .accessibilityLabel("Elapsed time \(WyldFormat.spokenDuration(elapsed))\(isPaused ? ", paused" : "")")
    }
}

struct ActiveStatsCard: View {
    /// False on a GPS-only trail: shows distance and climb instead of route progress.
    var isRouteMapped = true
    var distanceMeters: Double = 0
    var climbMeters: Double = 0
    let progressFraction: Double
    let progressText: String
    let returnEstimate: TimeInterval?
    let isPaused: Bool
    let onPause: () -> Void
    let onCamera: () -> Void
    let onResume: () -> Void
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if isRouteMapped {
                HStack(alignment: .top) {
                    stat("Complete", progressText, color: WyldColor.routeMain)
                    Spacer(minLength: 8)
                    stat("Return to start", returnEstimate.map { "~" + WyldFormat.duration($0) } ?? "—")
                }
                WyldProgressBar(value: progressFraction, tint: WyldColor.routeMain)
                Text(returnEstimate == nil
                     ? "Return time appears once there’s enough of your pace to estimate from."
                     : "Return time is an estimate from your pace and the mapped route.")
                    .font(NewspaperFont.font(.caption))
                    .foregroundStyle(WyldColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(alignment: .top) {
                    stat("Distance", WyldFormat.distance(distanceMeters), color: WyldColor.routeMain)
                    Spacer(minLength: 8)
                    stat("Climb", "+\(Int(climbMeters.rounded())) m")
                }
                Text("No mapped route here yet — your walk is recorded from GPS.")
                    .font(NewspaperFont.font(.caption))
                    .foregroundStyle(WyldColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                if isPaused {
                    PillButton(title: "Resume", kind: .primary, action: onResume)
                    PillButton(title: "End trek", systemImage: "stop", kind: .dangerSoft, action: onEnd)
                } else {
                    PillButton(title: "Pause", systemImage: "pause", action: onPause)
                    PillButton(title: "Camera", systemImage: "camera", action: onCamera)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(WyldColor.lineSeparator, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 7, y: 8)
    }

    private func stat(_ label: String, _ value: String, color: Color = WyldColor.textPrimary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).stampStyle()
            Text(value)
                .font(WyldFont.stat)
                .foregroundStyle(color)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Quest panel (A/02 collapsed, A/11 expanded)

struct QuestPanel: View {
    let quests: [Quest]
    let summary: QuestSummary
    @Binding var isExpanded: Bool
    let onSelect: (Quest) -> Void

    @State private var showAll = false

    var body: some View {
        BottomPanel(spacing: 10) {
            Button {
                withAnimation(.spring(duration: 0.35)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "flag")
                        .font(NewspaperFont.system(size: 12, weight: .semibold))
                        .foregroundStyle(WyldColor.rewardViolet)
                        .frame(width: 28, height: 28)
                        .background(WyldColor.rewardVioletSoft, in: RoundedRectangle(cornerRadius: 8))
                    Text("Quests").font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
                    Spacer()
                    Text(summary.percentText).font(WyldFont.mono).foregroundStyle(WyldColor.rewardViolet)
                    Image(systemName: "chevron.down")
                        .font(NewspaperFont.system(size: 11, weight: .bold))
                        .foregroundStyle(WyldColor.textPrimary)
                        .rotationEffect(.degrees(isExpanded ? 0 : 180))
                        .frame(width: 32, height: 32)
                        .background(WyldColor.fillSegmented, in: Circle())
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quests, \(summary.percentText)")
            .accessibilityHint(isExpanded ? "Collapses the quest list" : "Expands the quest list")

            WyldProgressBar(value: summary.fraction, tint: WyldColor.rewardViolet)
            Text(summary.line).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)

            if isExpanded {
                VStack(spacing: 0) {
                    ForEach(visibleQuests) { quest in
                        Button { onSelect(quest) } label: { QuestRow(quest: quest) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
                if quests.count > 3 {
                    Button(showAll ? "Show fewer" : "All \(quests.count) quests") {
                        withAnimation(.snappy) { showAll.toggle() }
                    }
                    .font(NewspaperFont.font(.subheadline).weight(.semibold))
                    .foregroundStyle(WyldColor.actionPrimaryText)
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 12).onEnded { value in
                if value.translation.height < -30 { withAnimation(.spring(duration: 0.35)) { isExpanded = true } }
                if value.translation.height > 30 { withAnimation(.spring(duration: 0.35)) { isExpanded = false } }
            }
        )
    }

    /// Open quests first (available/in progress/locked), finished ones after.
    private var visibleQuests: [Quest] {
        let order: [QuestState: Int] = [.available: 0, .inProgress: 1, .locked: 2, .submitted: 3, .completed: 4]
        let sorted = quests.sorted { (order[$0.state] ?? 9) < (order[$1.state] ?? 9) }
        return showAll ? sorted : Array(sorted.prefix(3))
    }
}

struct QuestRow: View {
    let quest: Quest

    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(dotColor).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(quest.title).font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                Text(quest.summary).font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary).lineLimit(1)
                Text(quest.statusLine).stampStyle()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(NewspaperFont.system(size: 10, weight: .semibold))
                .foregroundStyle(WyldColor.textTertiary)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .top) { Rectangle().fill(WyldColor.lineSeparator).frame(height: 1) }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var dotColor: Color {
        switch quest.state {
        case .available: WyldColor.statusInfo
        case .inProgress: WyldColor.accentYellow
        case .locked: WyldColor.textTertiary
        case .submitted: WyldColor.rewardViolet
        case .completed: WyldColor.statusSuccess
        }
    }
}
