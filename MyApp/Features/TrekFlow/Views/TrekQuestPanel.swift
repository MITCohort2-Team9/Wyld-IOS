import SwiftUI

// The quests panel on the active trek. Drag it between 129 pt (closed) and 416 pt (open);
// it follows the finger and springs to the nearer height when let go.
struct TrekQuestPanel: View {
    static let collapsed: CGFloat = 129
    static let expanded: CGFloat = 416

    let run: TrekRun
    @Binding var height: CGFloat
    let onQuest: (TrekQuestItem) -> Void
    let onAllQuests: () -> Void

    @State private var dragStart: CGFloat?

    private var isExpanded: Bool { height > (Self.collapsed + Self.expanded) / 2 }
    private var awaiting: Int { 1 + run.quests.filter { $0.status == .submitted }.count }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            panel
                .frame(height: height, alignment: .top)
                .frame(maxWidth: .infinity)
                .background(
                    JourneyStyle.sheet
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.12), radius: 12, y: -2)
                )
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .contentShape(Rectangle())
                .gesture(drag)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // Grabber, quest rows and "All 5 quests".
    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color(hex: 0x6B6357).opacity(0.45)).frame(width: 36, height: 5)
                .padding(.top, 8)
                .accessibilityHidden(true)
            HStack(spacing: 10) {
                Image(systemName: "flag")
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(TrekColor.purple)
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0xE9DFF5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Quests").font(WyldType.display(22, relativeTo: .title2)).foregroundStyle(JourneyStyle.mapText)
                Spacer()
                Text("40% complete").font(.martian(12)).foregroundStyle(TrekColor.purple)
                Button { snap(to: isExpanded ? Self.collapsed : Self.expanded, velocity: 0) } label: {
                    Image(systemName: "chevron.up")
                        .font(NewspaperFont.system(size: 12, weight: .semibold))
                        .foregroundStyle(JourneyStyle.mapText)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .frame(width: 32, height: 32)
                        .background(JourneyStyle.mapText.opacity(0.07), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Collapse quests" : "Expand quests")
            }
            .padding(.top, 8)
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xD8CFBF))
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3).fill(TrekColor.purple).frame(width: geo.size.width * 0.4)
                    }
            }
            .frame(height: 6)
            .padding(.top, 10)
            Text("2 of 5 completed · \(awaiting) awaiting review")
                .font(NewspaperFont.system(size: 13))
                .foregroundStyle(JourneyStyle.mapBody)
                .padding(.top, 6)

            VStack(spacing: 0) {
                ForEach(run.quests) { quest in
                    Rectangle().fill(TrekColor.line).frame(height: 0.5)
                    questRow(quest)
                }
                Rectangle().fill(TrekColor.line).frame(height: 0.5)
                Button(action: onAllQuests) {
                    Text("All 5 quests")
                        .font(NewspaperFont.system(size: 15, weight: .semibold))
                        .foregroundStyle(TrekColor.laterite)
                        .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 20)
    }

    // One quest; tapping it opens the camera for that quest.
    private func questRow(_ quest: TrekQuestItem) -> some View {
        Button { onQuest(quest) } label: {
            HStack(alignment: .center, spacing: 12) {
                Circle().fill(Color(hex: quest.dot)).frame(width: 9, height: 9)
                VStack(alignment: .leading, spacing: 3) {
                    Text(quest.title).font(NewspaperFont.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Text(quest.line).font(NewspaperFont.system(size: 13)).foregroundStyle(JourneyStyle.mapBody).lineLimit(1)
                    Text(quest.statusText)
                        .font(.martian(11))
                        .foregroundStyle(quest.status == .submitted ? Color(hex: 0xB7791F) : JourneyStyle.mapText)
                }
                Spacer(minLength: 0)
                if !quest.isLocked {
                    Image(systemName: "chevron.right").font(NewspaperFont.system(size: 12, weight: .semibold)).foregroundStyle(JourneyStyle.mapBody)
                }
            }
            .frame(height: 81)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(!quest.isLocked)   // locked rows look like the others (A/02) but can't be tapped
        .accessibilityHint(quest.isLocked ? "Locked" : "Opens the camera for this quest")
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { value in
                if dragStart == nil { dragStart = height }
                height = rubberBand((dragStart ?? height) - value.translation.height)
            }
            .onEnded { value in
                let start = dragStart ?? height
                dragStart = nil
                let projected = start - value.predictedEndTranslation.height
                let target = abs(projected - Self.collapsed) < abs(projected - Self.expanded) ? Self.collapsed : Self.expanded
                snap(to: target, velocity: -value.velocity.height)
            }
    }

    // Past either end the panel moves slower than the finger (a stretchy feel).
    private func rubberBand(_ raw: CGFloat) -> CGFloat {
        if raw > Self.expanded { return Self.expanded + (raw - Self.expanded) * 0.25 }
        if raw < Self.collapsed { return Self.collapsed - (Self.collapsed - raw) * 0.25 }
        return raw
    }

    // Springs to the target height, keeping the speed of the flick (spring 0.42 / 0.86 from the spec).
    private func snap(to target: CGFloat, velocity: CGFloat) {
        let distance = target - height
        let relative = abs(distance) < 1 ? 0 : velocity / distance
        withAnimation(.interpolatingSpring(Spring(response: 0.42, dampingRatio: 0.86), initialVelocity: relative)) {
            height = target
        }
    }
}
