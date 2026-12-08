import SwiftUI

// Printed artefacts from Figma "08 · After the trek": the boarding pass (body +
// tear-off stub), the postmark stamp and the Adventure Card front. Each is laid
// out at its Figma size and scaled as a whole, like a printed object, so the
// typography stays proportional on every phone.

enum TicketInk {
    static let paper = Color(hex: 0xF4E9D8)
    static let brown = Color(hex: 0x8A4B2A)
    static let ink = Color(hex: 0x1B1916)
    static let cream = Color(hex: 0xF6EBD6)
    static let foilEdge = Color(hex: 0xFFE9A8)
}

// MARK: - Shapes

/// Rectangle with rounded outer corners and semicircular bites cut from two
/// corners on one side — where the pass and stub meet along the perforation.
struct NotchedTicketShape: Shape {
    enum Side { case leading, trailing }
    var notchedSide: Side
    var cornerRadius: CGFloat = 14
    var notchRadius: CGFloat = 9

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = cornerRadius, n = notchRadius
        let notchLeft = notchedSide == .leading, notchRight = notchedSide == .trailing
        // Top edge, left → right.
        if notchLeft {
            p.move(to: CGPoint(x: rect.minX + n, y: rect.minY))
        } else {
            p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        }
        if notchRight {
            p.addLine(to: CGPoint(x: rect.maxX - n, y: rect.minY))
            p.addArc(center: CGPoint(x: rect.maxX, y: rect.minY), radius: n,
                     startAngle: .degrees(180), endAngle: .degrees(90), clockwise: true)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - n))
            p.addArc(center: CGPoint(x: rect.maxX, y: rect.maxY), radius: n,
                     startAngle: .degrees(270), endAngle: .degrees(180), clockwise: true)
        } else {
            p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
            p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r,
                     startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
            p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r,
                     startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        }
        if notchLeft {
            p.addLine(to: CGPoint(x: rect.minX + n, y: rect.maxY))
            p.addArc(center: CGPoint(x: rect.minX, y: rect.maxY), radius: n,
                     startAngle: .degrees(0), endAngle: .degrees(-90), clockwise: true)
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + n))
            p.addArc(center: CGPoint(x: rect.minX, y: rect.minY), radius: n,
                     startAngle: .degrees(90), endAngle: .degrees(0), clockwise: true)
        } else {
            p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
            p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r), radius: r,
                     startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
            p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r,
                     startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        }
        p.closeSubpath()
        return p
    }
}

/// Adventure Card die-cut: scalloped top and bottom edges plus a notch on each
/// side at the tear line between the art and the stub.
struct DieCutCardShape: Shape {
    var tearFraction: CGFloat
    var scallopRadius: CGFloat = 4.3
    var scallopPitch: CGFloat = 17.2
    var notchRadius: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var card = Path(rect)
        var holes = Path()
        let count = Int((rect.width - scallopPitch) / scallopPitch)
        let start = rect.midX - CGFloat(count) * scallopPitch / 2
        for i in 0...count {
            let x = start + CGFloat(i) * scallopPitch
            for y in [rect.minY, rect.maxY] {
                holes.addEllipse(in: CGRect(x: x - scallopRadius, y: y - scallopRadius,
                                            width: scallopRadius * 2, height: scallopRadius * 2))
            }
        }
        let tearY = rect.minY + rect.height * tearFraction
        for x in [rect.minX, rect.maxX] {
            holes.addEllipse(in: CGRect(x: x - notchRadius, y: tearY - notchRadius,
                                        width: notchRadius * 2, height: notchRadius * 2))
        }
        card = card.subtracting(holes)
        return card
    }
}

/// Fixed-size design canvas scaled to the width it's given.
struct ScaledArtboard<Content: View>: View {
    let size: CGSize
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / size.width, geo.size.height / size.height)
            content
                .frame(width: size.width, height: size.height)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(size, contentMode: .fit)
    }
}

// MARK: - Stamp

/// Postmark for a trail: the Figma stamp artwork where one exists, otherwise a
/// stamp lettered in the same style. Always drawn in the given ink.
struct TicketStamp: View {
    let trailID: String
    let startPlace: String
    let shortDestination: String
    let date: Date
    let number: Int
    let ink: Color

    init(trail: Trail, date: Date, number: Int, ink: Color) {
        self.init(trailID: trail.id, startPlace: trail.startPlace, shortDestination: trail.shortDestination,
                  date: date, number: number, ink: ink)
    }

    init(trailID: String, startPlace: String, shortDestination: String, date: Date, number: Int, ink: Color) {
        self.trailID = trailID
        self.startPlace = startPlace
        self.shortDestination = shortDestination
        self.date = date
        self.number = number
        self.ink = ink
    }

    private static let dateFormat: Date.FormatStyle = .dateTime.day(.twoDigits).month(.abbreviated).year()

    private var dateLine: String {
        "\(date.formatted(Self.dateFormat).uppercased()) · EXP № \(String(format: "%03d", number))"
    }

    var body: some View {
        // Always lettered live: the stamp artwork has its words baked in another typeface.
        lettered
    }

    /// The Figma stamp artwork (kept for reference; its text isn't in the WYLD typeface).
    @ViewBuilder private var artworkStamp: some View {
        if UIImage(named: "stamp_\(trailID)") != nil {
            Image("stamp_\(trailID)")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(ink)
                .overlay(alignment: .top) {
                    // The Visapur artwork leaves room for a printed date line.
                    if trailID == "visapur-fort" {
                        GeometryReader { geo in
                            Text(dateLine)
                                .font(.wyldFixed(.martianMono, size: geo.size.height * 0.07, weight: 600))
                                .foregroundStyle(ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .frame(width: geo.size.width * 0.86)
                                .position(x: geo.size.width / 2, y: geo.size.height * 0.745)
                        }
                    }
                }
                .accessibilityHidden(true)
        } else {
            lettered
        }
    }

    /// Generic stamp for trails without bespoke artwork.
    private var lettered: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: h * 0.11).strokeBorder(ink, lineWidth: h * 0.025)
                RoundedRectangle(cornerRadius: h * 0.07).strokeBorder(ink, lineWidth: h * 0.01)
                    .padding(h * 0.055)
                VStack(spacing: h * 0.03) {
                    Text("ARRIVAL · \(startPlace.uppercased())")
                        .font(.wyldFixed(.martianMono, size: h * 0.075, weight: 600))
                        .tracking(h * 0.01)
                    MountainGlyph()
                        .stroke(ink, style: StrokeStyle(lineWidth: h * 0.018, lineJoin: .round))
                        .frame(width: w * 0.62, height: h * 0.18)
                    Text(shortDestination.uppercased())
                        .font(.headlineFixed(h * 0.16, fallbackWeight: 900))
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .frame(height: h * 0.17)
                    Text(dateLine)
                        .font(.wyldFixed(.martianMono, size: h * 0.065, weight: 600))
                        .lineLimit(1).minimumScaleFactor(0.5)
                }
                .foregroundStyle(ink)
                .padding(.horizontal, w * 0.08)
            }
        }
        .aspectRatio(128 / 94, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private struct MountainGlyph: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.22, y: r.minY + r.height * 0.35))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.38, y: r.minY + r.height * 0.7))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.58, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.8, y: r.minY + r.height * 0.55))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        return p
    }
}

// MARK: - Boarding pass

/// The boarding pass from scheduling (Figma "Boarding pass · Visapur Fort").
/// Body 259 × 183 · stub 100 × 183 at Figma scale.
enum BoardingPassMetrics {
    static let bodySize = CGSize(width: 259, height: 183)
    static let stubSize = CGSize(width: 100, height: 183)
    static let size = CGSize(width: bodySize.width + stubSize.width, height: 183)
}

struct BoardingPassBody: View {
    let content: TicketContent

    private var fromCode: String { Trail.code(for: content.trail.startPlace) }
    private var toCode: String { Trail.code(for: content.trail.shortDestination) }

    var body: some View {
        let shape = NotchedTicketShape(notchedSide: .trailing)
        VStack(alignment: .leading, spacing: 0) {
            artWindow
            HStack(alignment: .top, spacing: 18) {
                field("Date", content.passDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                field("Meet", "\(content.passDate.formatted(date: .omitted, time: .shortened)) \(content.trail.startPlace)")
                field("Crew", content.crewText)
            }
            .padding(.top, 9)
            .padding(.horizontal, 15)
            Spacer(minLength: 0)
            HStack {
                Text("BOARDING PASS · WYLD")
                    .font(.wyldFixed(.martianMono, size: 7.5, weight: 600))
                    .tracking(1.4)
                Spacer()
                if content.isAvailableOffline {
                    Text("Available offline").font(NewspaperFont.system(size: 9))
                }
            }
            .foregroundStyle(TicketInk.brown)
            .padding(.horizontal, 15)
            .padding(.bottom, 10)
        }
        .frame(width: BoardingPassMetrics.bodySize.width, height: BoardingPassMetrics.bodySize.height)
        .background(TicketInk.paper, in: shape)
        .clipShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Boarding pass, \(content.trail.startPlace) to \(content.trail.destination), \(content.passDate.formatted(date: .complete, time: .shortened)), \(content.crewText)")
    }

    private var artWindow: some View {
        ZStack(alignment: .topLeading) {
            Image(content.artImageName)
                .resizable()
                .scaledToFill()
                .frame(width: 233, height: 100)
                .clipped()
            LinearGradient(colors: [.black.opacity(0.55), .black.opacity(0.1), .clear],
                           startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(content.trail.startPlace)
                    Spacer()
                    Text(content.trail.destination)
                }
                .font(NewspaperFont.system(size: 10.5, weight: .semibold))
                HStack(spacing: 6) {
                    Text(fromCode)
                    Capsule().frame(width: 34, height: 1.6)
                        .overlay(alignment: .trailing) {
                            Image(systemName: "chevron.right").font(NewspaperFont.system(size: 9, weight: .bold)).offset(x: 3)
                        }
                    Text(toCode)
                }
                .font(.headlineFixed(27, fallbackWeight: 900))
                .padding(.top, -2)
                Spacer(minLength: 0)
                Text("\(content.trail.genre) · \(content.season)".uppercased())
                    .font(.wyldFixed(.martianMono, size: 6.5, weight: 600))
                    .tracking(1)
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 3))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
            .padding(9)

            TicketStamp(trail: content.trail, date: content.passDate, number: content.ticketNumber,
                        ink: TicketInk.ink.opacity(0.85))
                .frame(width: 62, height: 46)
                .rotationEffect(.degrees(9))
                .blendMode(.multiply)
                .position(x: 196, y: 70)
        }
        .frame(width: 233, height: 100)
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .padding(.top, 13)
        .padding(.horizontal, 13)
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(NewspaperFont.system(size: 9)).foregroundStyle(TicketInk.brown)
            Text(value).font(NewspaperFont.system(size: 10.5, weight: .semibold)).foregroundStyle(TicketInk.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

struct BoardingPassStub: View {
    let content: TicketContent
    /// 0…1 — the sealed window shimmers while the stub waits to be torn.
    var shimmer: CGFloat = 0

    var body: some View {
        let shape = NotchedTicketShape(notchedSide: .leading)
        VStack(spacing: 0) {
            Text("DAY")
                .font(.wyldFixed(.martianMono, size: 7.5, weight: 600)).tracking(1)
                .padding(.top, 14)
            Text(content.date.formatted(.dateTime.day()))
                .font(.headlineFixed(40, fallbackWeight: 900))
                .padding(.top, -2)
            Text(content.date.formatted(.dateTime.weekday(.abbreviated)).uppercased() + " · "
                 + content.date.formatted(.dateTime.month(.abbreviated)).uppercased())
                .font(.wyldFixed(.martianMono, size: 7, weight: 600)).tracking(1)
                .padding(.top, -4)
            sealedWindow.padding(.top, 9)
            Spacer(minLength: 0)
            Text(content.numberText)
                .font(.wyldFixed(.martianMono, size: 7, weight: 600))
                .padding(.bottom, 9)
        }
        .foregroundStyle(TicketInk.cream)
        .frame(width: BoardingPassMetrics.stubSize.width, height: BoardingPassMetrics.stubSize.height)
        .background(TicketInk.brown, in: shape)
        .overlay(alignment: .leading) {
            // Perforation, left on the stub's edge when it tears.
            Line()
                .stroke(TicketInk.paper.opacity(0.55), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
                .frame(width: 1)
                .padding(.vertical, 12)
        }
        .overlay(alignment: .topTrailing) {
            // Tear tab.
            RoundedRectangle(cornerRadius: 4)
                .fill(TicketInk.paper.opacity(0.28))
                .frame(width: 10, height: 26)
                .overlay(Capsule().fill(TicketInk.cream.opacity(0.7)).frame(width: 2, height: 12))
                .padding(.top, 6).padding(.trailing, 4)
        }
    }

    private var sealedWindow: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(LinearGradient(colors: [Color(hex: 0xC9D6E8), Color(hex: 0xEDE3F5), Color(hex: 0xD3EEE6),
                                              Color(hex: 0xF5E7C8), Color(hex: 0xC8D2F0)],
                                     startPoint: UnitPoint(x: -0.2 + shimmer * 0.4, y: 0),
                                     endPoint: UnitPoint(x: 1.2 + shimmer * 0.4, y: 1)))
            RoundedRectangle(cornerRadius: 7)
                .strokeBorder(TicketInk.foilEdge, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                .padding(2)
            VStack(spacing: 2) {
                Image(systemName: "questionmark.diamond")
                    .font(NewspaperFont.system(size: 15, weight: .medium))
                Text("READY").font(.wyldFixed(.martianMono, size: 6.5, weight: 700)).tracking(0.8)
                Text("TEAR TO REVEAL").font(.wyldFixed(.martianMono, size: 5, weight: 600)).tracking(0.6)
            }
            .foregroundStyle(Color(hex: 0x5B5670))
        }
        .frame(width: 76, height: 60)
        .shadow(color: TicketInk.foilEdge.opacity(0.5), radius: 6)
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { $0.move(to: CGPoint(x: rect.midX, y: rect.minY)); $0.addLine(to: CGPoint(x: rect.midX, y: rect.maxY)) }
    }
}

// MARK: - Adventure Card (front)

/// RV/04 · the revealed card. 242 × 486 at Figma scale.
/// Everything the Adventure Card front prints. Built from a recorded trek
/// (`TicketContent.face`) or, in the WYLD app, from a sample ticket's own text.
struct AdventureCardFace {
    var destination: String
    var subtitle: String
    var numberText: String
    var tier: RarityTier
    var dateText: String
    var distanceText: String
    var durationText: String
    var climbText: String
    var questsText: String
    var artImageName: String
    /// Seeds the contour plate shown when there's no illustration.
    var artSeed: String
    /// Track drawn over the art; empty draws none.
    var route: [Coordinate]
    var stampTrailID: String
    var stampStartPlace: String
    var stampDestination: String
    var stampDate: Date
    var ticketNumber: Int
    var accessibilityText: String
}

extension TicketContent {
    var face: AdventureCardFace {
        let points = session.path.map(\.coordinate)
        return AdventureCardFace(
            destination: trail.destination,
            subtitle: subtitle,
            numberText: numberText,
            tier: tier,
            dateText: date.formatted(.dateTime.day(.twoDigits).month(.abbreviated).year(.twoDigits)).uppercased(),
            distanceText: distanceText.uppercased(),
            durationText: durationText.uppercased().replacingOccurrences(of: " ", with: ""),
            climbText: climbText.uppercased(),
            questsText: questsText.replacingOccurrences(of: " ", with: ""),
            artImageName: artImageName,
            artSeed: trail.id,
            route: points.count >= 2 ? points : trail.route,
            stampTrailID: trail.id,
            stampStartPlace: trail.startPlace,
            stampDestination: trail.shortDestination,
            stampDate: date,
            ticketNumber: ticketNumber,
            accessibilityText: "Adventure Card \(numberText), \(trail.destination). \(tier.title), score \(score.total) out of 100. "
                + "\(date.formatted(date: .long, time: .omitted)), \(distanceText), \(durationText), \(climbText), quests \(questsText)."
        )
    }
}

struct AdventureCardFront: View {
    static let size = CGSize(width: 242, height: 486)
    static let tearFraction: CGFloat = 0.685

    let face: AdventureCardFace
    /// −1…1 per axis; moves the holographic sheen.
    var tilt: CGSize = .zero

    init(content: TicketContent, tilt: CGSize = .zero) {
        self.init(face: content.face, tilt: tilt)
    }

    init(face: AdventureCardFace, tilt: CGSize = .zero) {
        self.face = face
        self.tilt = tilt
    }

    private var tier: RarityTier { face.tier }

    var body: some View {
        let shape = DieCutCardShape(tearFraction: Self.tearFraction)
        ZStack(alignment: .top) {
            LinearGradient(colors: tier.foil, startPoint: .topLeading, endPoint: .bottomTrailing)
            holoSheen
            VStack(spacing: 0) {
                artWindow
                    .padding(.top, 14)
                    .padding(.horizontal, 13)
                Spacer(minLength: 0)
                stub
            }
            tearLine
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String { face.accessibilityText }

    private var holoSheen: some View {
        LinearGradient(stops: [.init(color: .clear, location: 0.25),
                               .init(color: .white.opacity(0.55), location: 0.5),
                               .init(color: .clear, location: 0.75)],
                       startPoint: UnitPoint(x: 0 + tilt.width * 0.5, y: 0 + tilt.height * 0.3),
                       endPoint: UnitPoint(x: 1 + tilt.width * 0.5, y: 1 + tilt.height * 0.3))
            .blendMode(.softLight)
    }

    private var tearLine: some View {
        Rectangle()
            .fill(.clear)
            .frame(height: 1)
            .overlay(Rectangle().stroke(tier.ink.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            .padding(.horizontal, 14)
            .offset(y: Self.size.height * Self.tearFraction)
    }

    // MARK: Art

    private var artHeight: CGFloat { Self.size.height * Self.tearFraction - 14 - 10 }

    private var artWindow: some View {
        ZStack(alignment: .top) {
            if UIImage(named: face.artImageName) != nil {
                Image(face.artImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 216, height: artHeight)
                    .clipped()
            } else {
                // No illustration for this trail yet: an engraved contour plate instead.
                ContourPlate(seed: face.artSeed)
                    .frame(width: 216, height: artHeight)
            }
            // Tier colour grade and sheen over the illustration.
            tier.glow.opacity(0.08).blendMode(.color)
            LinearGradient(colors: [.white.opacity(0.0), .white.opacity(0.18), .white.opacity(0.0)],
                           startPoint: UnitPoint(x: -0.2 + tilt.width * 0.6, y: 0),
                           endPoint: UnitPoint(x: 1.2 + tilt.width * 0.6, y: 1))
                .blendMode(.screen)
            routeOverlay
            titlePlate.padding(8)
        }
        .frame(width: 216, height: artHeight)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(TicketInk.cream.opacity(0.9), lineWidth: 2))
    }

    private var titlePlate: some View {
        VStack(spacing: 1) {
            Text("WYLD · TREK TICKET")
                .font(.wyldFixed(.martianMono, size: 5.5, weight: 600)).tracking(1.2)
                .foregroundStyle(tier.ink)
            Text(face.destination.uppercased())
                .font(.headlineFixed(21, fallbackWeight: 900))
                .foregroundStyle(TicketInk.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(face.subtitle)
                .font(.wyldFixed(.instrumentSerif, size: 9.5, weight: 400))
                .foregroundStyle(TicketInk.ink.opacity(0.75))
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(TicketInk.paper, in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(tier.ink.opacity(0.7), lineWidth: 0.8).padding(2))
    }

    /// The explorer's own GPS track, drawn over the lower part of the art.
    private var routeOverlay: some View {
        let route = face.route
        return Canvas { context, size in
            guard route.count >= 2 else { return }
            let lats = route.map(\.latitude), lons = route.map(\.longitude)
            guard let minLat = lats.min(), let maxLat = lats.max(),
                  let minLon = lons.min(), let maxLon = lons.max() else { return }
            let box = CGRect(x: 24, y: size.height * 0.42, width: size.width - 48, height: size.height * 0.5)
            let spanX = max(maxLon - minLon, 1e-6), spanY = max(maxLat - minLat, 1e-6)
            let scale = min(box.width / spanX, box.height / spanY)
            let ox = box.midX - spanX * scale / 2, oy = box.midY + spanY * scale / 2
            func pt(_ c: Coordinate) -> CGPoint {
                CGPoint(x: ox + (c.longitude - minLon) * scale, y: oy - (c.latitude - minLat) * scale)
            }
            var path = Path()
            path.addLines(route.map(pt))
            context.stroke(path, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            context.stroke(path, with: .color(Color(hex: 0x2A3F8F)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round, dash: [4, 3]))
            let start = pt(route[0])
            context.fill(Path(ellipseIn: CGRect(x: start.x - 3.5, y: start.y - 3.5, width: 7, height: 7)), with: .color(Color(hex: 0x9CC4FF)))
            context.stroke(Path(ellipseIn: CGRect(x: start.x - 3.5, y: start.y - 3.5, width: 7, height: 7)), with: .color(Color(hex: 0x2A1E14)), lineWidth: 1)
        }
        .allowsHitTesting(false)
    }

    // MARK: Stub

    private var stub: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("ADMIT ONE")
                    .font(.headlineFixed(12.5, fallbackWeight: 800))
                Spacer()
                Text(face.numberText).font(.wyldFixed(.martianMono, size: 7, weight: 600))
            }
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 12) {
                        stat("Date", face.dateText)
                        stat("Distance", face.distanceText)
                    }
                    HStack(alignment: .top, spacing: 12) {
                        stat("Duration", face.durationText)
                        stat("Elevation", face.climbText)
                    }
                    stat("Quests", face.questsText)
                }
                Spacer(minLength: 0)
                TicketStamp(trailID: face.stampTrailID, startPlace: face.stampStartPlace,
                            shortDestination: face.stampDestination, date: face.stampDate,
                            number: face.ticketNumber, ink: tier.ink)
                    .frame(width: 92, height: 68)
                    .rotationEffect(.degrees(-6))
                    .blendMode(.multiply)
                    .padding(.top, 6)
            }
            .padding(.top, 3)
            Spacer(minLength: 0)
            HStack(spacing: 3) {
                ForEach(0..<5, id: \.self) { i in
                    Image(systemName: i < tier.gems ? "diamond.fill" : "diamond")
                        .font(NewspaperFont.system(size: 7.5, weight: .bold))
                }
                Text(tier.title.uppercased())
                    .font(.wyldFixed(.martianMono, size: 7, weight: 700)).tracking(0.8)
                    .padding(.leading, 4)
                Spacer()
                Text("W Y L D").font(.wyldFixed(.martianMono, size: 7, weight: 600))
            }
        }
        .foregroundStyle(tier.ink)
        .padding(.horizontal, 18)
        .padding(.top, 9)
        .padding(.bottom, 15)
        .frame(height: Self.size.height * (1 - Self.tearFraction))
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased())
                .font(.wyldFixed(.martianMono, size: 5, weight: 600)).tracking(0.6)
                .opacity(0.7)
            Text(value)
                .font(.wyldFixed(.martianMono, size: 8.5, weight: 700))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(minWidth: 54, alignment: .leading)
    }
}


/// Parchment with hand-engraved-looking contour rings, for trails without ticket art.
/// Deterministic per `seed`, so the same trail always gets the same plate.
struct ContourPlate: View {
    let seed: String

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xEFE3C8)))
            var hash: UInt64 = 1469598103934665603
            for b in seed.utf8 { hash = (hash ^ UInt64(b)) &* 1099511628211 }
            func next() -> Double { hash = hash &* 6364136223846793005 &+ 1442695040888963407; return Double(hash >> 33) / Double(1 << 31) }
            let ink = Color(hex: 0x6B5432)
            for peak in 0..<3 {
                let cx = size.width * (0.2 + next() * 0.6), cy = size.height * (0.35 + next() * 0.5)
                let base = 10 + next() * 10
                for ring in 0..<9 {
                    let r = base + Double(ring) * (9 + Double(peak) * 2)
                    var path = Path()
                    let steps = 48
                    for i in 0...steps {
                        let a = Double(i) / Double(steps) * 2 * .pi
                        let wobble = 1 + 0.12 * sin(a * 3 + Double(peak)) + 0.06 * sin(a * 5 + Double(ring))
                        let p = CGPoint(x: cx + cos(a) * r * wobble * 1.25, y: cy + sin(a) * r * wobble * 0.8)
                        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                    }
                    context.stroke(path, with: .color(ink.opacity(ring % 5 == 0 ? 0.55 : 0.25)),
                                   lineWidth: ring % 5 == 0 ? 0.9 : 0.5)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
