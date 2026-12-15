import SwiftUI

// Trek Wrapped (Figma Section 16): bold Wrapped-style story slides about one trek with an adventure look —
// one trail colour per slide, pixel numerals, topo contours and trail-sign stickers. Opens from
// "Open memory" or after a new trek (then it ends on "Mission complete."). Instagram-style progress:
// tap right/left to move, hold to pause; the last slide stays until a button is used.
//
// Data: a ticket filed from a recorded trek (`ticket.record`) shows only what was recorded — the
// route, elevation and coordinates are drawn only when they exist; nothing is made up.
struct TrekWrappedView: View {
    let ticket: CompletedTrek
    let onClose: () -> Void
    let onPlanNext: () -> Void
    // Set for a newly finished trek: FILE TO MY JOURNEY.
    var onFile: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppEnvironment.self) private var env
    @State private var story: WrapStoryModel
    // Touch-down time, to tell a tap from a hold
    @State private var pressTask: Task<Void, Never>?
    @AccessibilityFocusState private var closeFocused: Bool

    private let slides: [WrapSlide]

    init(ticket: CompletedTrek, onClose: @escaping () -> Void, onPlanNext: @escaping () -> Void, onFile: (() -> Void)? = nil) {
        self.ticket = ticket
        self.onClose = onClose
        self.onPlanNext = onPlanNext
        self.onFile = onFile
        let slides = WrapSlide.slides(for: ticket)
        self.slides = slides
        _story = State(initialValue: WrapStoryModel(count: slides.count))
    }

    private var isNewTrek: Bool { onFile != nil }
    private var slide: WrapSlide { slides[min(story.currentIndex, slides.count - 1)] }
    private var palette: WrapPalette { WrapPalette.for(slide, terrain: ticket.terrain) }

    var body: some View {
        ZStack(alignment: .top) {
            slideView
                .id(story.currentIndex)
                .transition(.opacity)
                .animation(reduceMotion ? .easeInOut(duration: 0.2) : .easeInOut(duration: 0.35), value: story.currentIndex)

            header
                .opacity(story.isHolding ? 0 : 1)
                .animation(.easeOut(duration: 0.15), value: story.isHolding)
        }
        .statusBarHidden(false)
        .onChange(of: scenePhase, initial: true) { _, phase in story.isInBackground = phase != .active }
        .onChange(of: closeFocused) { _, focused in story.isButtonFocused = focused }
        #if DEBUG
        .onAppear(perform: debugJump)
        #endif
    }

    #if DEBUG
    // `-wyldScreen wrapNoticed [-wyldQuery final|walked|climbed|quests|opening]`: open paused on that slide
    // (default "You noticed").
    private func debugJump() {
        guard DebugLaunch.is("wrapNoticed") else { return }
        let wanted: WrapSlide = switch DebugLaunch.query {
        case "final": .remember
        case "walked": .walked
        case "climbed": .climbed
        case "quests": .quests
        case "opening": .opening
        default: .noticed
        }
        guard let target = slides.firstIndex(of: wanted) else { return }
        for _ in 0..<target { story.next() }
        story.isButtonFocused = true
    }
    #endif

    // Progress bars, then the label and ✕.
    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            StoryProgressBars(story: story)
                .padding(.top, 8)
            HStack {
                Text("WYLD WRAPPED")
                    .font(.martian(12, semibold: true))
                    .tracking(1)
                Spacer()
                if !(isNewTrek && story.isLast) {
                    Button(action: close) {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isNewTrek ? "Skip to the end" : "Close")
                    .accessibilityFocused($closeFocused)
                }
            }
            .foregroundStyle(palette.text)
            .padding(.horizontal, 16)
        }
    }

    // ✕: closes a memory, or jumps to the last slide after a new trek.
    private func close() {
        if isNewTrek { story.jumpToEnd() } else { onClose() }
    }

    // The slide, with tap (left third back, elsewhere next) and hold-to-pause.
    private var slideView: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                palette.background.ignoresSafeArea()
                ContourLayer(seed: ticket.id + "\(slide)", color: palette.text, still: reduceMotion)
                    .ignoresSafeArea()
                content
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
            .contentShape(Rectangle())
            .gesture(pressGesture(width: geo.size.width))
        }
        .ignoresSafeArea(edges: .bottom)
        .accessibilityAction(named: "Next") { story.next() }
        .accessibilityAction(named: "Previous") { story.previous() }
    }

    // A touch held 0.2 s pauses until it lifts; a shorter one is a tap.
    private func pressGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard pressTask == nil else { return }
                pressTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(200))
                    guard !Task.isCancelled else { return }
                    story.isHolding = true
                }
            }
            .onEnded { value in
                pressTask?.cancel()
                pressTask = nil
                if story.isHolding {
                    story.isHolding = false
                } else if abs(value.translation.width) < 12 && abs(value.translation.height) < 12 {
                    if value.location.x < width / 3 { story.previous() } else { story.next() }
                }
            }
    }

    @ViewBuilder private var content: some View {
        switch slide {
        case .opening: opening
        case .walked: walked
        case .climbed: climbed
        case .noticed: noticed
        case .quests: questsSlide
        case .remember: remember
        }
    }

    // MARK: Building blocks

    // Rounded label chip.
    private func chip(_ text: String, fill: Color, ink: Color) -> some View {
        Text(text)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(ink)
            .lineLimit(1)
            .padding(.horizontal, 14).frame(height: 34)
            .background(fill, in: Capsule())
    }

    // Large heavy sentence title.
    private func bigTitle(_ text: String, size: CGFloat = 60) -> some View {
        Text(text)
            .font(.system(size: size, weight: .heavy))
            .tracking(-1.5)
            .foregroundStyle(palette.text)
            .lineSpacing(-8)
            .minimumScaleFactor(0.6)
    }

    // Short bold line.
    private func line(_ text: String, size: CGFloat = 24) -> some View {
        Text(text).font(.system(size: size, weight: .bold)).foregroundStyle(palette.text)
    }

    // Huge pixel numeral.
    private func numeral(_ text: String, size: CGFloat) -> some View {
        Text(verbatim: text)
            .font(.pixel(size))
            .foregroundStyle(palette.text)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
    }

    // A photo with a caption, like a polaroid.
    private func polaroid(_ photo: WrapPhoto, caption: String?, size: CGFloat = 140) -> some View {
        VStack(spacing: 6) {
            Color.clear
                .frame(width: size, height: size)
                .overlay { photoView(photo) }
                .clipped()
            if let caption {
                Text(caption).font(.system(size: 12, weight: .semibold)).foregroundStyle(WrapPalette.ink).lineLimit(1)
            }
        }
        .frame(width: size)
        .padding(10)
        .padding(.bottom, 6)
        .background(Color(hex: 0xFBF8F1))
        .shadow(color: .black.opacity(0.2), radius: 10, y: 6)
    }

    @ViewBuilder private func photoView(_ photo: WrapPhoto) -> some View {
        switch photo {
        case .image(let image): Image(uiImage: image).resizable().scaledToFill()
        case .asset(let name): TrekPhotoView(imageName: name)
        case .stored(let file):
            if let image = env.store.photo(named: file) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color(hex: 0xE5E0D4)
            }
        }
    }

    // MARK: Slides

    // Slide 1 (laterite): the trek, its date, the start coordinates if recorded, and a trail sign.
    private var opening: some View {
        ZStack(alignment: .topLeading) {
            if let cover = ticket.coverPhoto {
                polaroid(.image(cover), caption: nil, size: 160)
                    .rotationEffect(.degrees(-6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 28).padding(.bottom, 200)
            }
            WoodSign(text: ticket.shortName)
                .rotationEffect(.degrees(-4))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.leading, 24).padding(.bottom, 70)
            VStack(alignment: .leading, spacing: 16) {
                bigTitle("Your trek,\nwrapped.")
                HStack(spacing: 8) {
                    chip(ticket.name, fill: palette.text.opacity(0.16), ink: palette.text)
                    chip(ticket.date, fill: palette.text.opacity(0.16), ink: palette.text)
                }
                if let coordinates = WrapSlide.startCoordinates(for: ticket) {
                    Text(coordinates)
                        .font(.system(size: 14, weight: .bold).smallCaps())
                        .tracking(1)
                        .foregroundStyle(palette.text.opacity(0.9))
                        .accessibilityLabel("Started at \(coordinates)")
                }
                if let caption = ticket.caption {
                    Text("“\(caption)”")
                        .font(.system(size: 22, weight: .bold))
                        .italic()
                        .foregroundStyle(palette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 110)
        }
    }

    // Slide 2 (moss): distance in pixel numerals, and the recorded route with a trail-marker pin.
    private var walked: some View {
        let distance = WrapSlide.split(ticket.distance)
        let route = WrapSlide.route(for: ticket)
        return VStack(alignment: .leading, spacing: 4) {
            line("You walked")
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                numeral(distance.value, size: 150)
                Text(distance.unit).font(.pixel(52)).foregroundStyle(palette.text)
            }
            line("in \(ticket.duration)")
            chip("≈ \(ticket.steps) steps · estimate", fill: palette.text, ink: palette.background)
                .padding(.top, 12)
            if let route {
                RecordedRoute(points: route, color: palette.text, still: reduceMotion)
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: .infinity)
                    .padding(.top, 8)
                    .padding(.bottom, 50)
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 110)
        .overlay(alignment: .topTrailing) {
            TrailMarkerPin(color: palette.text, blaze: Color(hex: 0xD9962B))
                .frame(width: 44, height: 58)
                .rotationEffect(.degrees(10))
                .padding(.top, 118).padding(.trailing, 28)
        }
    }

    // Slide 3 (monsoon teal): climb in pixel numerals over the recorded elevation profile, with a summit flag.
    private var climbed: some View {
        let altitudes = WrapSlide.altitudes(for: ticket)
        let climb = WrapSlide.climb(for: ticket)
        let profile = ElevationProfile(altitudes: altitudes)
        return GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                if altitudes.count > 1 {
                    let band = CGRect(x: 0, y: geo.size.height * 2 / 3, width: geo.size.width, height: geo.size.height / 3)
                    profile
                        .fill(palette.text.opacity(0.22))
                        .overlay(ElevationProfile(altitudes: altitudes, ridgeOnly: true)
                            .stroke(palette.text, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)))
                        .frame(width: band.width, height: band.height)
                        .offset(y: band.minY)
                        .accessibilityHidden(true)
                    if let summit = profile.summit {
                        SummitFlag(color: palette.text)
                            .frame(width: 34, height: 48)
                            .position(x: max(24, min(band.width - 24, band.width * summit.x + 10)), y: band.minY - 22)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    line("You climbed")
                    if let climb {
                        HStack(alignment: .lastTextBaseline, spacing: 8) {
                            numeral(climb.value, size: 120)
                            Text(climb.unit).font(.pixel(46)).foregroundStyle(palette.text)
                        }
                        line("That's about \(ticket.climbFloors) floors of stairs.", size: 20)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        numeral("NOT RECORDED", size: 64)
                        line("Elevation wasn't recorded on this trek.", size: 20)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    chip("Highest point: \(ticket.highestPoint)", fill: palette.text, ink: palette.background)
                        .padding(.top, 10)
                }
                .padding(.horizontal, 20)
                .padding(.top, 110)
                if altitudes.count < 2 {
                    SummitFlag(color: palette.text)
                        .frame(width: 60, height: 84)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        .padding(.trailing, 40).padding(.bottom, 90)
                }
            }
        }
    }

    // Slide 4 (sunrise ochre, ink text): finds as polaroids.
    private var noticed: some View {
        let shown = Array(WrapSlide.finds(for: ticket).prefix(3))
        return VStack(alignment: .leading, spacing: 4) {
            line("You noticed")
            HStack(alignment: .lastTextBaseline, spacing: 10) {
                numeral("\(ticket.record?.findings.count ?? ticket.finds.count)", size: 120)
                line("finds", size: 40)
            }
            ZStack {
                ForEach(Array(shown.enumerated()), id: \.offset) { i, find in
                    polaroid(find.photo, caption: find.caption)
                        .rotationEffect(.degrees([-9, 4, -3][i]))
                        .offset(x: [-86, 78, -8][i], y: [0, 26, 160][i])
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 20)
            Spacer()
            if !ticket.rarestFind.isEmpty {
                chip("Rarest: \(ticket.rarestFind)", fill: palette.text, ink: palette.background)
                    .padding(.bottom, 60)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 110)
    }

    // Slide 5 (dusk indigo): quests with a compass rose.
    private var questsSlide: some View {
        let accent = Color(hex: 0xB8F35C)
        let rows = WrapSlide.questRows(for: ticket)
        let done = rows.filter(\.done).count
        return VStack(alignment: .leading, spacing: 8) {
            line("Quests")
            numeral("\(done)/\(rows.count)", size: 130)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(rows.prefix(5).enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 12) {
                        Image(systemName: row.done ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22))
                            .foregroundStyle(row.done ? accent : palette.text.opacity(0.6))
                        Text(row.title).font(.system(size: 18, weight: .bold))
                            .foregroundStyle(palette.text.opacity(row.done ? 1 : 0.75))
                            .lineLimit(2)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(row.done ? "Done" : "Not done")
                }
            }
            .padding(.top, 8)
            if !ticket.nextQuest.isEmpty {
                chip("Next time: \(ticket.nextQuest)", fill: accent, ink: palette.background)
                    .padding(.top, 22)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 110)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .topTrailing) {
            CompassRose(color: palette.text)
                .frame(width: 78, height: 78)
                .rotationEffect(.degrees(12))
                .padding(.top, 128).padding(.trailing, 24)
        }
    }

    // Slide 6 (the trek's terrain colour): "Mission complete." / "Remember this one?", the ticket,
    // the passport stamp and the buttons. The bar fills and stays; nothing closes by itself.
    private var remember: some View {
        GeometryReader { geo in
            // Ticket sized to what's left after the title, summary and buttons
            let ticketWidth = min(160, max(96, (geo.size.height - 560) / 1.6875))
            ZStack(alignment: .topLeading) {
                if !reduceMotion { Confetti() }
                VStack(alignment: .leading, spacing: 0) {
                    bigTitle(isNewTrek ? "Mission\ncomplete." : "Remember\nthis one?", size: 50)
                    TicketCanvas(scale: ticketWidth / CompletedTicketView.size.width) {
                        CompletedTicketView(ticket: ticket.journeyTicket(), flipAngle: 0)
                    }
                    .rarityGlow(ticket.rarity)
                    .rotationEffect(.degrees(5))
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .bottomTrailing) {
                        PassportStamp(name: ticket.shortName, date: ticket.date, color: palette.text.opacity(0.85))
                            .frame(width: 112, height: 112)
                            .padding(.trailing, 4)
                            .offset(y: 28)
                    }
                    .padding(.top, 22)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(ticket.name) ticket, \(ticket.rarity.rawValue)")
                    // Summary on a dark pill so it reads on every terrain colour
                    Text(ticket.summary)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(WrapPalette.paper)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(.black.opacity(0.35), in: Capsule())
                        .frame(maxWidth: .infinity)
                        .padding(.top, 34)
                    Spacer(minLength: 12)
                    if let onFile {
                        JourneyCapsuleButton(title: "FILE TO MY JOURNEY", height: 52, fill: Color(hex: 0xF9C74F), tint: WrapPalette.ink,
                                             font: .system(size: 15, weight: .bold), action: onFile)
                    } else {
                        JourneyCapsuleButton(title: "BACK TO MY JOURNEY", height: 52, fill: Color(hex: 0xF9C74F), tint: WrapPalette.ink,
                                             font: .system(size: 15, weight: .bold), action: onClose)
                    }
                    ShareLink(item: "My \(ticket.name) trek, wrapped on WYLD: \(ticket.summary)") {
                        Text("SHARE YOUR WRAP")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(WrapPalette.paper)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(.black.opacity(0.25), in: Capsule())
                    }
                    .padding(.top, 12)
                    Button(action: onPlanNext) {
                        Text("Plan your next trek →")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(WrapPalette.paper)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 36)
                }
                .padding(.horizontal, 20)
                .padding(.top, 104)
            }
        }
    }
}

// MARK: - Palette

// Background and text colour of one slide
struct WrapPalette {
    let background: Color
    let text: Color

    static let paper = Color(hex: 0xF4EFE3)
    static let ink = Color(hex: 0x1C1A14)

    // Laterite, moss, monsoon teal, sunrise ochre (ink text), dusk indigo, then the trek's terrain colour
    static func `for`(_ slide: WrapSlide, terrain: Terrain) -> WrapPalette {
        switch slide {
        case .opening: WrapPalette(background: Color(hex: 0xB4462B), text: paper)
        case .walked: WrapPalette(background: Color(hex: 0x3E6B35), text: paper)
        // Monsoon teal, 1% darker for 4.5:1 with off-white (4.57)
        case .climbed: WrapPalette(background: Color(hex: 0x1E7876), text: paper)
        case .noticed: WrapPalette(background: Color(hex: 0xD9962B), text: ink)
        case .quests: WrapPalette(background: Color(hex: 0x2E3A78), text: paper)
        case .remember: WrapPalette(background: terrain.textBackground, text: paper)
        }
    }
}

// MARK: - Slides and their data

// One slide of the wrap; slides with no data for this trek are left out.
enum WrapSlide: Hashable {
    case opening, walked, climbed, noticed, quests, remember

    static func slides(for ticket: CompletedTrek) -> [WrapSlide] {
        var slides: [WrapSlide] = [.opening, .walked, .climbed]
        if !finds(for: ticket).isEmpty { slides.append(.noticed) }
        if !questRows(for: ticket).isEmpty { slides.append(.quests) }
        return slides + [.remember]
    }

    // "5.2 km" → ("5.2", "KM"); "850 m" → ("850", "M")
    static func split(_ text: String) -> (value: String, unit: String) {
        let value = text.prefix { $0.isNumber || $0 == "." || $0 == "," || $0 == "+" }
        let unit = text.dropFirst(value.count).trimmingCharacters(in: .whitespaces).uppercased()
        return (value.isEmpty ? text : String(value), unit)
    }

    // Recorded fixes with a usable horizontal accuracy; nil when there's no recorded route
    static func route(for ticket: CompletedTrek) -> [TrackPoint]? {
        guard let path = ticket.record?.session.path else { return nil }
        let good = path.filter { $0.horizontalAccuracy >= 0 && $0.horizontalAccuracy < 100 }
        return good.count > 1 ? good : nil
    }

    // Recorded altitudes with a usable vertical accuracy (same rule as the card); empty when none
    static func altitudes(for ticket: CompletedTrek) -> [Double] {
        guard let path = ticket.record?.session.path else { return [] }
        let samples = path.filter { $0.verticalAccuracy >= 0 && $0.verticalAccuracy < 15 }.map(\.altitude)
        return samples.count > 1 ? ElevationProfile.thinned(samples) : []
    }

    // Climb as a numeral and unit; a recorded trek without usable elevation has none
    static func climb(for ticket: CompletedTrek) -> (value: String, unit: String)? {
        if let record = ticket.record {
            return record.climbMeters.map { ("+\(Int($0.rounded()))", "M") }
        }
        return ticket.climb.map(split)
    }

    // "18.71° N · 73.48° E" from the first recorded fix; nil when nothing was recorded
    static func startCoordinates(for ticket: CompletedTrek) -> String? {
        guard let first = route(for: ticket)?.first else { return nil }
        let lat = String(format: "%.2f° %@", abs(first.latitude), first.latitude >= 0 ? "N" : "S")
        let lon = String(format: "%.2f° %@", abs(first.longitude), first.longitude >= 0 ? "E" : "W")
        return "\(lat) · \(lon)"
    }

    // Finds with a photo: the recorded ones, or the sample's names paired with its photos.
    static func finds(for ticket: CompletedTrek) -> [(photo: WrapPhoto, caption: String)] {
        if let record = ticket.record {
            return record.findings.map { (.stored($0.photoFileName), TrekRecord.label(of: $0)) }
        }
        return zip(ticket.finds, ticket.findImages).map { (.asset($0.1), $0.0) }
    }

    // Quest rows: recorded quest states, or the sample's done count.
    static func questRows(for ticket: CompletedTrek) -> [(title: String, done: Bool)] {
        if let record = ticket.record {
            return record.quests.map { ($0.title, $0.state == .completed) }
        }
        return ticket.quests.prefix(ticket.questsTotal).enumerated().map { ($0.element, $0.offset < ticket.questsDone) }
    }
}

// Where a wrap photo comes from.
enum WrapPhoto {
    case image(UIImage)     // picked in "Make it yours"
    case asset(String)      // asset catalog (sample finds)
    case stored(String)     // a recorded find's photo file in the trek store
}

extension CompletedTrek {
    // Terrain of the trek this ticket is for (dusk blue peak when unknown)
    var terrain: Terrain { Trek.all.first { $0.id == findsTrekID }?.terrain ?? .peak }
}

// Slow-drifting confetti dots for the last Wrapped slide.
private struct Confetti: View {
    @State private var drift = false
    private let dots: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
        (0.05, 0.22, 7, 0xB8F35C), (0.92, 0.2, 12, 0xF9C74F), (0.15, 0.4, 8, 0xF4EFE3), (0.83, 0.38, 6, 0xD9962B),
        (0.3, 0.52, 11, 0xF9C74F), (0.95, 0.47, 9, 0xF4EFE3), (0.1, 0.62, 13, 0xB8F35C), (0.88, 0.6, 9, 0xD9962B),
        (0.62, 0.28, 6, 0xF4EFE3), (0.42, 0.18, 5, 0xFFFFFF), (0.72, 0.68, 7, 0xB8F35C), (0.2, 0.75, 6, 0xF9C74F),
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(Array(dots.enumerated()), id: \.offset) { i, dot in
                Circle().fill(Color(hex: dot.3))
                    .frame(width: dot.2, height: dot.2)
                    .position(x: geo.size.width * dot.0, y: geo.size.height * dot.1 + (drift ? 14 : -14) * (i.isMultiple(of: 2) ? 1 : -1))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { drift = true }
        }
    }
}
