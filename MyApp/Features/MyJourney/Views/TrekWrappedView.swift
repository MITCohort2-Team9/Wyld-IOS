import SwiftUI

// Trek Wrapped (Figma Section 16), as "The Wyld Gazette": a sequence of full-screen
// editorial pages about one trek — from "Open memory", or after a new trek (then it
// ends on "Mission complete."). Pages change every 4.5 s; tap right/left to move,
// hold to pause. ✕ after a new trek jumps to the last page (it never exits silently).
//
// Data: a ticket filed from a recorded trek (`ticket.record`) shows only what was
// recorded — pages without data are left out, nothing is filled in. Older sample
// tickets keep their sample numbers.
struct TrekWrappedView: View {
    let ticket: CompletedTrek
    let onClose: () -> Void
    let onPlanNext: () -> Void
    // Set for a newly finished trek: FILE TO MY JOURNEY.
    var onFile: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppEnvironment.self) private var env
    // Current page, dash progress and press-to-pause.
    // Kept in the view because the timer and the animations are tied together.
    @State private var index = 0
    @State private var progress: CGFloat = 0
    @State private var isHeld = false

    private var isNewTrek: Bool { onFile != nil }
    private var data: WrapData { WrapData(ticket: ticket) }
    private var pages: [WrapPage] { data.pages }
    private var page: WrapPage { pages[min(index, pages.count - 1)] }
    private let duration: Double = 4.5

    private var ink: Color { page.isDark ? WyldPalette.cream : WyldPalette.ink }

    #if DEBUG
    // `-wyldScreen wrapNoticed`: open paused on "What you noticed".
    private func debugJump() {
        guard DebugLaunch.is("wrapNoticed"),
              let i = pages.firstIndex(where: { if case .fieldGuide = $0 { true } else { false } }) else { return }
        index = i
        isHeld = true
    }
    #endif

    var body: some View {
        ZStack(alignment: .top) {
            pageView
                .id(index)
                .transition(reduceMotion ? .opacity : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                                  removal: .opacity))

            VStack(alignment: .leading, spacing: 12) {
                StoryDashes(count: pages.count, index: index, progress: progress, color: ink)
                HStack {
                    Text("THE WYLD GAZETTE").wyldLabelStyle(ink, size: 11)
                    Spacer()
                    if !(isNewTrek && index == pages.count - 1) {
                        Button(action: close) {
                            Image(systemName: "xmark")
                                .font(NewspaperFont.system(size: 18, weight: .semibold))
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(ink)
                        .accessibilityLabel(isNewTrek ? "Skip to the end" : "Close")
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
        }
        .animation(.easeInOut(duration: 0.4), value: index)
        .statusBarHidden(false)
        .task(id: TimerKey(index: index, held: isHeld)) { await runTimer() }
        #if DEBUG
        .onAppear(perform: debugJump)
        #endif
    }

    // The timer restarts when either of these changes.
    private struct TimerKey: Hashable { let index: Int; let held: Bool }

    private func close() {
        if isNewTrek { index = pages.count - 1 } else { onClose() }
    }

    // Fills the dash, then moves to the next page.
    private func runTimer() async {
        var reset = Transaction()
        reset.disablesAnimations = true
        guard !isHeld else { return }   // long-press pauses on the current page
        withTransaction(reset) { progress = 0 }
        guard index < pages.count - 1 else { withTransaction(reset) { progress = 1 }; return }
        try? await Task.sleep(for: .milliseconds(30))
        withAnimation(.linear(duration: duration)) { progress = 1 }
        try? await Task.sleep(for: .seconds(duration))
        guard !Task.isCancelled else { return }
        index += 1
    }

    // Left third: previous page. Elsewhere: next page.
    private func tap(at x: CGFloat, width: CGFloat) {
        if x < width / 3 { index = max(0, index - 1) } else if index < pages.count - 1 { index += 1 }
    }

    private var pageView: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Group {
                    if page.isDark { NightJournalBackground() } else { PaperBackground() }
                }
                .ignoresSafeArea()
                content(for: page, width: geo.size.width)
                    .padding(.horizontal, 22)
                    .padding(.top, 84)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { tap(at: $0.x, width: geo.size.width) }
            .onLongPressGesture(minimumDuration: 0.3, maximumDistance: 30, perform: {}) { pressing in
                isHeld = pressing
            }
        }
        .accessibilityAction(named: "Next") { if index < pages.count - 1 { index += 1 } }
        .accessibilityAction(named: "Previous") { index = max(0, index - 1) }
    }

    @ViewBuilder private func content(for page: WrapPage, width: CGFloat) -> some View {
        switch page {
        case .cover: CoverPage(data: data)
        case .distance: DistancePage(data: data)
        case .elevation: ElevationPage(data: data)
        case .route: RoutePage(data: data)
        case .fieldGuide: FieldGuidePage(data: data, store: env.store)
        case .quests: QuestsPage(data: data)
        case .crew: CrewPage(data: data)
        case .honours: HonoursPage(data: data)
        case .final:
            FinalPage(ticket: ticket, data: data, isNewTrek: isNewTrek,
                      onFile: onFile, onClose: onClose, onPlanNext: onPlanNext)
        }
    }
}

// MARK: - Pages and data

enum WrapPage: Hashable {
    case cover, distance, elevation, route, fieldGuide, quests, crew, honours, final

    var isDark: Bool {
        switch self {
        case .cover, .elevation, .crew, .final: true
        default: false
        }
    }
}

/// What Wrapped shows, from a recorded trek or (older tickets) the sample strings.
struct WrapData {
    let ticket: CompletedTrek
    var record: TrekRecord? { ticket.record }

    var pages: [WrapPage] {
        guard let record else { return [.cover, .distance, .elevation, .fieldGuide, .quests, .final] }
        var pages: [WrapPage] = [.cover, .distance, .elevation, .route]
        if !record.findings.isEmpty { pages.append(.fieldGuide) }
        if !record.quests.isEmpty { pages.append(.quests) }
        if !record.crew.isEmpty { pages.append(.crew) }
        pages += [.honours, .final]
        return pages
    }

    var dateline: String { ticket.date.uppercased() }
    var editionLine: String {
        record.map { "\($0.content.numberText) · \($0.tier.title.uppercased()) EDITION" } ?? "\(ticket.rarity.rawValue.uppercased()) EDITION"
    }

    /// Distance split into number and unit: "5.4" + "km".
    var distanceParts: (value: Double, unit: String, decimals: Int) {
        if let record {
            let m = record.distanceMeters
            return m >= 1000 ? (m / 1000, "km", 1) : (m.rounded(), "m", 0)
        }
        let number = Double(ticket.distance.filter { $0.isNumber || $0 == "." }) ?? 0
        return (number, ticket.distance.contains("km") ? "km" : "m", ticket.distance.contains(".") ? 1 : 0)
    }

    var climbMeters: Double? {
        if let record { return record.climbMeters }
        return ticket.climb.flatMap { Double($0.filter(\.isNumber)) }
    }

    /// One illustrated plate per find.
    struct Plate: Identifiable {
        let id: String
        let caption: String
        let group: String
        let photoFileName: String?
        let assetName: String?
    }

    var plates: [Plate] {
        if let record {
            return record.findings.map {
                Plate(id: $0.id.uuidString, caption: TrekRecord.label(of: $0),
                      group: TrekRecord.group(of: $0).rawValue, photoFileName: $0.photoFileName, assetName: nil)
            }
        }
        // Sample tickets: as many plates as there are both names and photos (never index past either).
        return zip(ticket.finds, ticket.findImages).enumerated().map { i, pair in
            Plate(id: "\(i)", caption: pair.0, group: "Field notes", photoFileName: nil, assetName: pair.1)
        }
    }

    /// Quest ledger rows: title + state.
    var questRows: [(title: String, state: String, done: Bool)] {
        if let record {
            return record.quests.map { q in
                switch q.state {
                case .completed: (q.title, "Completed", true)
                case .submitted: (q.title, "Submitted · awaiting review", false)
                case .inProgress: (q.title, "In progress", false)
                case .available: (q.title, "Not attempted", false)
                case .locked: (q.title, "Not reached", false)
                }
            }
        }
        return ticket.quests.prefix(ticket.questsTotal).enumerated().map { i, title in
            let done = i < ticket.questsDone
            return (title, done ? "Completed" : "Not done", done)
        }
    }
}

// MARK: - Motion helpers

/// A number that counts up when its page appears (static under Reduce Motion).
private struct CountUp: View, Animatable {
    var value: Double
    var decimals: Int = 0
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(decimals == 0 ? Int(value.rounded()).formatted() : value.formatted(.number.precision(.fractionLength(decimals))))
            .monospacedDigit()
    }
}

/// Fades and lifts content in, staggered by `delay`.
private struct Rise: ViewModifier {
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 18)
            .onAppear {
                withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.7, bounce: 0.2).delay(delay)) {
                    shown = true
                }
            }
    }
}

private extension View {
    func rise(_ delay: Double = 0) -> some View { modifier(Rise(delay: delay)) }
}

/// Animates a target number from 0 when the page appears.
private struct AnimatedStat: View {
    let target: Double
    var decimals: Int = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Double = 0

    var body: some View {
        CountUp(value: shown, decimals: decimals)
            .onAppear {
                if reduceMotion { shown = target; return }
                withAnimation(.easeOut(duration: 1.4).delay(0.25)) { shown = target }
            }
            .accessibilityLabel(decimals == 0 ? "\(Int(target.rounded()))" : target.formatted(.number.precision(.fractionLength(decimals))))
    }
}

// MARK: - Pages

/// Masthead and headline, like the front page of an old newspaper.
private struct CoverPage: View {
    let data: WrapData

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 6) {
                Rectangle().fill(WyldPalette.goldLight).frame(height: 2)
                Text("The Wyld Gazette")
                    .font(WyldType.display(44, relativeTo: .largeTitle))
                    .foregroundStyle(WyldPalette.cream)
                    .lineLimit(1).minimumScaleFactor(0.5)
                HStack {
                    Text(data.dateline)
                    Spacer()
                    Text(data.editionLine)
                }
                .wyldLabelStyle(WyldPalette.goldLight, size: 9)
                Rectangle().fill(WyldPalette.goldLight).frame(height: 0.7)
            }
            .rise()

            Text("EXTRA · EXTRA").wyldLabelStyle(WyldPalette.goldLight).padding(.top, 34).rise(0.2)
            Text("Explorer returns from \(data.ticket.name)")
                .font(WyldType.display(46, relativeTo: .largeTitle))
                .foregroundStyle(WyldPalette.cream)
                .minimumScaleFactor(0.6)
                .padding(.top, 8)
                .rise(0.3)
                .accessibilityAddTraits(.isHeader)
            Text(data.record == nil
                 ? "A look back at one trek, page by page."
                 : "Every figure in this edition was recorded on the trail by your phone.")
                .font(NewspaperFont.system(size: 16))
                .foregroundStyle(WyldPalette.cream.opacity(0.75))
                .padding(.top, 14)
                .rise(0.45)
            Spacer()
            ContourLines(color: WyldPalette.goldLight, opacity: 0.22)
                .frame(height: 220)
                .rise(0.5)
        }
    }
}

/// Distance and time as an expedition record.
private struct DistancePage: View {
    let data: WrapData

    var body: some View {
        let d = data.distanceParts
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "Expedition record · No. 1", title: "Ground covered", size: 36).rise()
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                AnimatedStat(target: d.value, decimals: d.decimals)
                    .font(WyldType.display(150, relativeTo: .largeTitle))
                    .lineLimit(1).minimumScaleFactor(0.4)
                Text(d.unit).font(WyldType.display(44, relativeTo: .title))
            }
            .foregroundStyle(WyldPalette.ink)
            .padding(.top, 24)
            .rise(0.15)
            Text("on foot, in \(data.ticket.duration) of walking time")
                .font(NewspaperFont.system(size: 19, weight: .semibold))
                .foregroundStyle(WyldPalette.inkSoft)
                .rise(0.3)
            PaperCard {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Steps").wyldLabelStyle()
                    Text("≈ \(data.ticket.steps)").font(WyldType.display(30, relativeTo: .title2)).foregroundStyle(WyldPalette.ink)
                    Text("An estimate from your distance (average stride 0.75 m), not a step count.")
                        .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldPalette.inkSoft)
                }
            }
            .padding(.top, 28)
            .rise(0.45)
            Spacer()
        }
    }
}

/// Elevation as an altitude report.
private struct ElevationPage: View {
    let data: WrapData

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "Altitude report", title: "The climb", color: WyldPalette.cream, size: 36).rise()
            if let climb = data.climbMeters {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("+").font(WyldType.display(70, relativeTo: .largeTitle))
                    AnimatedStat(target: climb).font(WyldType.display(130, relativeTo: .largeTitle))
                        .lineLimit(1).minimumScaleFactor(0.4)
                    Text("m").font(WyldType.display(44, relativeTo: .title))
                }
                .foregroundStyle(WyldPalette.goldLight)
                .padding(.top, 22)
                .rise(0.15)
                Text("of ascent — about \(max(1, Int((climb / 3).rounded()))) floors of stairs.")
                    .font(NewspaperFont.system(size: 19, weight: .semibold))
                    .foregroundStyle(WyldPalette.cream.opacity(0.85))
                    .rise(0.3)
            } else {
                Text("Not recorded")
                    .font(WyldType.display(56, relativeTo: .largeTitle))
                    .foregroundStyle(WyldPalette.goldLight)
                    .padding(.top, 22)
                    .rise(0.15)
                Text("Your phone didn’t get a reliable altitude on this trek, so no climb is shown.")
                    .font(NewspaperFont.system(size: 17))
                    .foregroundStyle(WyldPalette.cream.opacity(0.8))
                    .rise(0.3)
            }
            Spacer()
            HStack(alignment: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Highest point").wyldLabelStyle(WyldPalette.goldLight)
                    Text(data.ticket.highestPoint)
                        .font(WyldType.display(26, relativeTo: .title2))
                        .foregroundStyle(WyldPalette.cream)
                }
                Spacer()
            }
            .padding(.bottom, 24)
            .rise(0.45)
            MountainProfile()
                .fill(WyldPalette.goldLight.opacity(0.16))
                .overlay(MountainProfile().stroke(WyldPalette.goldLight.opacity(0.6), lineWidth: 1.2))
                .frame(height: 150)
                .padding(.horizontal, -22)
                .rise(0.5)
        }
    }
}

private struct MountainProfile: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r.maxY))
        let pts: [(CGFloat, CGFloat)] = [(0, 0.8), (0.12, 0.62), (0.22, 0.7), (0.38, 0.3), (0.48, 0.42), (0.6, 0.1),
                                         (0.7, 0.35), (0.82, 0.25), (0.92, 0.55), (1, 0.48)]
        for (x, y) in pts { p.addLine(to: CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)) }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// The route: checkpoints reached, drawn over your own GPS track.
private struct RoutePage: View {
    let data: WrapData

    var body: some View {
        let record = data.record
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "The route", title: record?.trail.isMapped == false ? "Uncharted ground" : "Checkpoints",
                            size: 36).rise()
            if let record {
                TrackSketch(points: record.session.path.map(\.coordinate),
                            checkpoints: record.trail.checkpoints.map { ($0.coordinate, record.session.reachedCheckpoints.contains($0.index)) })
                    .frame(height: 220)
                    .padding(.top, 16)
                    .rise(0.15)
                if record.trail.isMapped {
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        AnimatedStat(target: Double(record.checkpointsReached)).font(WyldType.display(64, relativeTo: .largeTitle))
                        Text("of \(record.checkpointsTotal) checkpoints").font(NewspaperFont.system(size: 18, weight: .semibold))
                    }
                    .foregroundStyle(WyldPalette.ink)
                    .padding(.top, 8)
                    .rise(0.3)
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(record.trail.checkpoints) { cp in
                            let reached = record.session.reachedCheckpoints.contains(cp.index)
                            HStack(spacing: 10) {
                                Image(systemName: reached ? "checkmark.seal.fill" : "seal")
                                    .foregroundStyle(reached ? WyldPalette.olive : WyldPalette.sepia.opacity(0.6))
                                Text("\(cp.index). \(cp.name)")
                                    .font(NewspaperFont.system(size: 16, weight: reached ? .semibold : .regular))
                                    .foregroundStyle(reached ? WyldPalette.ink : WyldPalette.inkSoft)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityValue(reached ? "Reached" : "Not reached")
                        }
                    }
                    .padding(.top, 10)
                    .rise(0.45)
                } else {
                    Text("There’s no mapped route for \(record.trail.name) yet, so this is the path you walked, from GPS.")
                        .font(NewspaperFont.system(size: 17)).foregroundStyle(WyldPalette.inkSoft)
                        .padding(.top, 12)
                        .rise(0.3)
                }
                if record.detoursRecorded > 0 {
                    Text("+ \(record.detoursRecorded) detour\(record.detoursRecorded == 1 ? "" : "s") recorded for the map")
                        .wyldLabelStyle(WyldPalette.olive)
                        .padding(.top, 12)
                        .rise(0.55)
                }
            }
            Spacer()
        }
    }
}

/// Your GPS track as an engraved line, with checkpoint seals.
private struct TrackSketch: View {
    let points: [Coordinate]
    let checkpoints: [(Coordinate, Bool)]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let all = points + checkpoints.map(\.0)
            let project = projector(all, in: geo.size)
            ZStack {
                ContourLines(color: WyldPalette.sepia, opacity: 0.14)
                if points.count >= 2 {
                    Path { p in p.addLines(points.map(project)) }
                        .trim(from: 0, to: drawn)
                        .stroke(WyldPalette.burgundy, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                } else {
                    Text("Not enough GPS points to draw the track.")
                        .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldPalette.inkSoft)
                }
                ForEach(Array(checkpoints.enumerated()), id: \.offset) { _, cp in
                    Circle()
                        .fill(cp.1 ? WyldPalette.olive : WyldPalette.cream)
                        .overlay(Circle().strokeBorder(WyldPalette.ink, lineWidth: 1.2))
                        .frame(width: 12, height: 12)
                        .position(project(cp.0))
                }
            }
            .background(WyldPalette.cream.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(WyldPalette.rule))
        }
        .onAppear {
            if reduceMotion { drawn = 1 } else { withAnimation(.easeInOut(duration: 1.8).delay(0.2)) { drawn = 1 } }
        }
        .accessibilityElement()
        .accessibilityLabel("Map sketch of your GPS track")
    }

    private func projector(_ coords: [Coordinate], in size: CGSize) -> (Coordinate) -> CGPoint {
        let lats = coords.map(\.latitude), lons = coords.map(\.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(), let minLon = lons.min(), let maxLon = lons.max() else {
            return { _ in CGPoint(x: size.width / 2, y: size.height / 2) }
        }
        let inset: CGFloat = 24
        let w = size.width - inset * 2, h = size.height - inset * 2
        let lonScale = cos(((minLat + maxLat) / 2) * .pi / 180)
        let spanX = max((maxLon - minLon) * lonScale, 1e-6), spanY = max(maxLat - minLat, 1e-6)
        let scale = min(w / spanX, h / spanY)
        let ox = inset + (w - spanX * scale) / 2, oy = inset + (h - spanY * scale) / 2
        return { c in
            CGPoint(x: ox + (c.longitude - minLon) * lonScale * scale, y: oy + (maxLat - c.latitude) * scale)
        }
    }
}

/// Finds as a sheet of collectible stamps (field-guide plates).
private struct FieldGuidePage: View {
    let data: WrapData
    let store: TrekStore

    var body: some View {
        let plates = data.plates
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "Field guide · \(plates.count) entr\(plates.count == 1 ? "y" : "ies")", title: "What you noticed",
                            size: 36).rise()
            if let record = data.record {
                HStack(spacing: 14) {
                    ForEach(TrekRecord.FieldGroup.allCases, id: \.self) { group in
                        VStack(alignment: .leading, spacing: 2) {
                            AnimatedStat(target: Double(record.findings(in: group).count))
                                .font(WyldType.display(34, relativeTo: .title))
                                .foregroundStyle(WyldPalette.ink)
                            Text(group.rawValue).font(NewspaperFont.font(.caption).weight(.semibold)).foregroundStyle(WyldPalette.inkSoft)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.top, 14)
                .rise(0.15)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 18), GridItem(.flexible(), spacing: 18)], spacing: 18) {
                ForEach(Array(plates.prefix(4).enumerated()), id: \.element.id) { i, plate in
                    PlateView(plate: plate, number: i + 1, store: store).rise(0.25 + Double(i) * 0.1)
                }
            }
            .padding(.top, 16)
            if plates.count > 4 {
                Text("+ \(plates.count - 4) more in your field record").wyldLabelStyle().padding(.top, 10)
            }
            if data.record != nil {
                Text("Finds stay “Reported” until a reviewer verifies them.")
                    .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldPalette.inkSoft).padding(.top, 10)
            }
            Spacer()
        }
    }
}

// One find as a collectible postage stamp: perforated white edge, the photo in a printed
// frame, the plate number as the "value" and the name as the caption beneath.
private struct PlateView: View {
    let plate: WrapData.Plate
    let number: Int
    let store: TrekStore

    // Slight tilt so a sheet of stamps looks stuck in by hand.
    private var tilt: Double { [-2.5, 1.8, -1.2, 2.4][(number - 1) % 4] }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            stamp
                .rotationEffect(.degrees(tilt))
            VStack(alignment: .leading, spacing: 2) {
                Text("Pl. \(number) · \(plate.group)").wyldLabelStyle(WyldPalette.sepia, size: 8)
                Text(plate.caption)
                    .font(NewspaperFont.system(size: 14, weight: .semibold, design: .serif)).italic()
                    .foregroundStyle(WyldPalette.ink)
                    .lineLimit(2)
            }
            .padding(.horizontal, 4)
        }
        .accessibilityElement(children: .combine)
    }

    private var stamp: some View {
        VStack(spacing: 5) {
            Color.clear
                .aspectRatio(0.86, contentMode: .fit)
                .overlay {
                    if let name = plate.photoFileName, let photo = store.photo(named: name) {
                        Image(uiImage: photo).resizable().scaledToFill()
                    } else if let asset = plate.assetName {
                        TrekPhotoView(imageName: asset)
                    } else {
                        WyldPalette.paperShade
                    }
                }
                .clipped()
                .overlay(Rectangle().strokeBorder(WyldPalette.ink.opacity(0.35), lineWidth: 0.75))
                .overlay(alignment: .topTrailing) {
                    // Face value, as printed on a stamp.
                    Text("\(number)")
                        .font(WyldType.displayFixed(15))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.6), radius: 2)
                        .padding(5)
                }
            HStack {
                Text("WYLD")
                    .font(NewspaperFont.system(size: 7, weight: .heavy))
                    .tracking(1.4)
                Spacer()
                Text(plate.group.uppercased())
                    .font(NewspaperFont.system(size: 6.5, weight: .bold))
                    .tracking(0.8)
                    .lineLimit(1)
            }
            .foregroundStyle(WyldPalette.sepia)
        }
        .padding(9)
        .background(Color.white)
        .clipShape(PerforatedEdge(holeRadius: 3.2, spacing: 10))
        .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 2)
    }
}

// A rectangle with half-circle bites all round its edge, like a perforated postage stamp.
struct PerforatedEdge: Shape {
    var holeRadius: CGFloat
    var spacing: CGFloat

    func path(in rect: CGRect) -> Path {
        var holes = Path()
        func row(from a: CGPoint, to b: CGPoint) {
            let length = hypot(b.x - a.x, b.y - a.y)
            let count = max(Int(length / spacing), 1)
            let gap = length / CGFloat(count)
            for i in 0...count {
                let t = CGFloat(i) * gap / length
                let c = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
                holes.addEllipse(in: CGRect(x: c.x - holeRadius, y: c.y - holeRadius, width: holeRadius * 2, height: holeRadius * 2))
            }
        }
        row(from: CGPoint(x: rect.minX, y: rect.minY), to: CGPoint(x: rect.maxX, y: rect.minY))
        row(from: CGPoint(x: rect.minX, y: rect.maxY), to: CGPoint(x: rect.maxX, y: rect.maxY))
        row(from: CGPoint(x: rect.minX, y: rect.minY + spacing), to: CGPoint(x: rect.minX, y: rect.maxY - spacing))
        row(from: CGPoint(x: rect.maxX, y: rect.minY + spacing), to: CGPoint(x: rect.maxX, y: rect.maxY - spacing))
        return Path(rect).subtracting(holes)
    }
}

/// Quests as a ledger.
private struct QuestsPage: View {
    let data: WrapData

    var body: some View {
        let rows = data.questRows
        let done = rows.filter(\.done).count
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "Quest ledger", title: "Duties discharged", size: 36).rise()
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                AnimatedStat(target: Double(done)).font(WyldType.display(110, relativeTo: .largeTitle))
                Text("/ \(rows.count)").font(WyldType.display(44, relativeTo: .title))
            }
            .foregroundStyle(WyldPalette.ink)
            .padding(.top, 14)
            .rise(0.15)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                    HStack(alignment: .firstTextBaseline) {
                        Text(row.title)
                            .font(NewspaperFont.system(size: 16, weight: row.done ? .semibold : .regular))
                            .foregroundStyle(row.done ? WyldPalette.ink : WyldPalette.inkSoft)
                        Spacer(minLength: 8)
                        Text(row.state).wyldLabelStyle(row.done ? WyldPalette.olive : WyldPalette.sepia, size: 9)
                            .multilineTextAlignment(.trailing)
                    }
                    .padding(.vertical, 10)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(WyldPalette.rule).frame(height: 0.5)
                    }
                    .accessibilityElement(children: .combine)
                    .rise(0.25 + Double(i) * 0.08)
                }
            }
            .padding(.top, 8)
            if !data.ticket.nextQuest.isEmpty {
                Text("Next time: \(data.ticket.nextQuest)")
                    .font(NewspaperFont.system(size: 15, weight: .semibold, design: .serif)).italic()
                    .foregroundStyle(WyldPalette.burgundy)
                    .padding(.top, 16)
                    .rise(0.6)
            }
            Spacer()
        }
    }
}

/// The crew as an expedition team record. Members are simulated (no group sync yet).
private struct CrewPage: View {
    let data: WrapData

    var body: some View {
        let crew = data.record?.crew ?? []
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "Expedition team", title: "The party of \(crew.count + 1)", color: WyldPalette.cream, size: 36).rise()
            Text("Group sync isn’t connected yet: only your own figures are recorded; the crew rows are examples.")
                .wyldLabelStyle(WyldPalette.goldLight, size: 9)
                .padding(.top, 10)
                .rise(0.1)
            VStack(spacing: 10) {
                teamRow(initials: "YOU", name: "You", line: "\(data.ticket.distance) · \(data.ticket.duration) · \(data.record?.findings.count ?? 0) finds",
                        color: WyldPalette.burgundy, sample: false)
                    .rise(0.2)
                ForEach(Array(crew.enumerated()), id: \.element.id) { i, member in
                    teamRow(initials: member.initials, name: member.name, line: "Walked with you", color: member.color, sample: true)
                        .rise(0.3 + Double(i) * 0.08)
                }
            }
            .padding(.top, 18)
            Spacer()
        }
    }

    private func teamRow(initials: String, name: String, line: String, color: Color, sample: Bool) -> some View {
        HStack(spacing: 12) {
            Text(initials)
                .font(NewspaperFont.system(size: initials.count > 2 ? 10 : 13, weight: .bold, design: .serif))
                .foregroundStyle(WyldPalette.cream)
                .frame(width: 40, height: 40)
                .background(color, in: Circle())
                .overlay(Circle().strokeBorder(WyldPalette.goldLight.opacity(0.7), lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(NewspaperFont.system(size: 17, weight: .semibold)).foregroundStyle(WyldPalette.cream)
                Text(line).font(NewspaperFont.font(.subheadline)).foregroundStyle(WyldPalette.cream.opacity(0.7))
            }
            Spacer()
            if sample { Text("Example").wyldLabelStyle(WyldPalette.goldLight, size: 8) }
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(WyldPalette.goldLight.opacity(0.25)))
        .accessibilityElement(children: .combine)
    }
}

/// Achievements as stamps, and the XP they add up to.
private struct HonoursPage: View {
    let data: WrapData

    var body: some View {
        let record = data.record
        VStack(alignment: .leading, spacing: 0) {
            EditorialHeader(kicker: "Honours & distinctions", title: "Stamped in your journal", size: 36).rise()
            if let record {
                let titles = record.score.achievementTitles
                if titles.isEmpty {
                    Text("No new distinctions this time — they come from firsts and personal bests.")
                        .font(NewspaperFont.system(size: 16)).foregroundStyle(WyldPalette.inkSoft)
                        .padding(.top, 14)
                } else {
                    FlowStamps(titles: titles).padding(.top, 18)
                }
                PaperCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .lastTextBaseline) {
                            Text("Experience earned").wyldLabelStyle()
                            Spacer()
                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                AnimatedStat(target: Double(record.xp)).font(WyldType.display(40, relativeTo: .title))
                                Text("XP").font(WyldType.display(20, relativeTo: .title3))
                            }
                            .foregroundStyle(WyldPalette.burgundy)
                        }
                        ForEach(record.xpLines, id: \.title) { line in
                            HStack {
                                Text(line.title).font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldPalette.ink)
                                Spacer()
                                Text("+\(line.xp)").font(NewspaperFont.font(.subheadline).monospacedDigit()).foregroundStyle(WyldPalette.inkSoft)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        Text("XP is your rarity score × 10: \(record.score.total)/100 · \(record.tier.title).")
                            .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldPalette.inkSoft)
                    }
                }
                .padding(.top, 22)
                .rise(0.35)
            }
            Spacer()
        }
    }
}

/// Wrapping row of stamps.
private struct FlowStamps: View {
    let titles: [String]

    var body: some View {
        ExploreFlowLayout(spacing: 14) {
            ForEach(Array(titles.enumerated()), id: \.offset) { i, title in
                VintageStamp(title: title, subtitle: "WYLD · \(Date.now.formatted(.dateTime.year()))",
                             color: [WyldPalette.burgundy, WyldPalette.olive, WyldPalette.sepia][i % 3],
                             angle: [-6, 4, -2, 7][i % 4])
                    .frame(maxWidth: 160)
                    .rise(0.2 + Double(i) * 0.12)
            }
        }
    }
}

/// The completed journal page: the ticket, the summary, and what to do next.
private struct FinalPage: View {
    let ticket: CompletedTrek
    let data: WrapData
    let isNewTrek: Bool
    let onFile: (() -> Void)?
    let onClose: () -> Void
    let onPlanNext: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(isNewTrek ? "Mission complete." : "Remember this one?")
                .font(WyldType.display(44, relativeTo: .largeTitle))
                .foregroundStyle(WyldPalette.cream)
                .minimumScaleFactor(0.6)
                .rise()
                .accessibilityAddTraits(.isHeader)
            TicketFrontFace(ticket: ticket)
                .frame(width: 150, height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .rarityGlow(ticket.rarity, strength: 0.8)
                .rotationEffect(.degrees(5))
                .frame(maxWidth: .infinity)
                .padding(.top, 22)
                .rise(0.15)
            Text(ticket.summary)
                .font(NewspaperFont.system(size: 15, weight: .medium))
                .foregroundStyle(WyldPalette.cream.opacity(0.85))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
            Spacer(minLength: 12)
            if let onFile {
                JourneyCapsuleButton(title: "FILE TO MY JOURNEY", height: 52, fill: WyldPalette.goldLight, tint: WyldPalette.ink,
                                     font: NewspaperFont.system(size: 15, weight: .bold), action: onFile)
            } else {
                JourneyCapsuleButton(title: "BACK TO MY JOURNEY", height: 52, fill: WyldPalette.goldLight, tint: WyldPalette.ink,
                                     font: NewspaperFont.system(size: 15, weight: .bold), action: onClose)
            }
            ShareLink(item: "My \(ticket.name) trek, from The Wyld Gazette: \(ticket.summary)") {
                Text("SHARE YOUR WRAP")
                    .font(NewspaperFont.system(size: 15, weight: .bold))
                    .foregroundStyle(WyldPalette.cream)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(Capsule().strokeBorder(WyldPalette.goldLight.opacity(0.6), lineWidth: 1))
            }
            .padding(.top, 12)
            Button(action: onPlanNext) {
                Text("Plan your next trek →")
                    .font(NewspaperFont.system(size: 16, weight: .semibold))
                    .foregroundStyle(WyldPalette.goldLight)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
    }
}
