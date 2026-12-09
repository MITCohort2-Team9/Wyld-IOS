import SwiftUI

// The Trek Ticket you get when you schedule a trek: an adventure entry ticket (not an airline
// pass). Paper body with the trek, route, date, start, meet point and crew, a photo sticker, a
// perforated tear line with notches, and an ink stub with the day, the sealed rarity window and
// the ticket number. Drawn on a 345 × 176 pt canvas and scaled to fit whatever frame it gets.
//
// Saved treks use the same ticket without a date: `TrekTicketView(trek:)`.
struct TrekTicketView: View {
    private let trek: Trek
    private let scheduled: TrekPlan?

    init(scheduled: TrekPlan) { self.trek = scheduled.trek; self.scheduled = scheduled }
    // A saved trek: same ticket, no date, time, crew or number.
    init(trek: Trek) { self.trek = trek; self.scheduled = nil }

    static let canvas = CGSize(width: 345, height: 176)
    // Width of the tear-off stub (the reveal screen tears this part off at the finish).
    static let stubWidth: CGFloat = 96

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / Self.canvas.width, geo.size.height / Self.canvas.height)
            TicketArtwork(trek: trek, scheduled: scheduled)
                .frame(width: Self.canvas.width, height: Self.canvas.height)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(Self.canvas.width / Self.canvas.height, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let scheduled else {
            return "Saved trek: \(trek.name), \(trek.facts.routeName), \(trek.facts.distanceDetail), \(trek.difficulty). No date yet."
        }
        let date = scheduled.date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return "Trek ticket: \(trek.name), \(scheduled.route) route, \(date), start \(scheduled.startTime), meet at \(scheduled.meetPoint), \(scheduled.crewLabel). Ticket number \(scheduled.serial)."
    }
}

// The ticket at its design size.
private struct TicketArtwork: View {
    let trek: Trek
    let scheduled: TrekPlan?
    private var ink: Color { Color(hex: trek.pass.ink) }
    private var paper: Color { Color(hex: trek.pass.paper) }
    private let stub = TrekTicketView.stubWidth

    var body: some View {
        HStack(spacing: 0) {
            main
            stubSide
                .frame(width: stub)
        }
        .clipShape(TicketShape(stubWidth: stub))
        .overlay(perforation)
        .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
    }

    // Left: the trek and the plan.
    private var main: some View {
        ZStack(alignment: .topLeading) {
            paper
            HStack(alignment: .top, spacing: 0) {
                // Printed vertically up the left edge.
                Text("WYLD · TREK TICKET")
                    .font(NewspaperFont.system(size: 7, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(ink.opacity(0.7))
                    .fixedSize()
                    .rotationEffect(.degrees(-90))
                    .frame(width: 14, height: 176)

                VStack(alignment: .leading, spacing: 0) {
                    Text(trek.pass.genre)
                        .font(NewspaperFont.system(size: 7.5, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(paper)
                        .padding(.horizontal, 6)
                        .frame(height: 15)
                        .background(ink, in: Capsule())

                    Text(trek.name.uppercased())
                        .font(WyldType.displayFixed(25))
                        .foregroundStyle(ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                        .lineSpacing(-4)
                        .padding(.top, 6)
                        .padding(.trailing, 58)   // room for the photo sticker

                    Text("via \(scheduled?.route ?? trek.facts.routeName)")
                        .font(NewspaperFont.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.8))
                        .lineLimit(1)
                        .padding(.top, 2)

                    Spacer(minLength: 6)

                    HStack(alignment: .top, spacing: 12) {
                        if let scheduled {
                            field("Date", scheduled.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                            field("Start", scheduled.startTime)
                            field("Crew", scheduled.crewLabel)
                        } else {
                            field("Distance", trek.facts.isMapped ? "\(trek.distanceLabel) one way" : trek.distanceLabel)
                            field(trek.climbLabel, trek.climbValue)
                            field("Level", trek.difficulty)
                        }
                    }
                    Rectangle().fill(ink.opacity(0.25)).frame(height: 0.75).padding(.vertical, 6)
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.and.ellipse").font(NewspaperFont.system(size: 8.5, weight: .bold))
                        Text("Meet at \(scheduled?.meetPoint ?? trek.facts.meetPoint)")
                            .font(NewspaperFont.system(size: 9.5, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(ink)
                }
                .padding(.vertical, 14)
                .padding(.trailing, 14)
                .padding(.leading, 4)
            }

            sticker
                .offset(x: TrekTicketView.canvas.width - TrekTicketView.stubWidth - 14 - 62, y: 14)
        }
    }

    // Tilted photo sticker with a white border, like a stamp stuck on the ticket.
    private var sticker: some View {
        TrekPhotoView(imageName: trek.photo.imageNames[0])
            .frame(width: 56, height: 62)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .padding(3)
            .background(.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
            .rotationEffect(.degrees(7))
    }

    // A small label with its value under it.
    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased())
                .font(NewspaperFont.system(size: 6.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(ink.opacity(0.6))
            Text(value)
                .font(NewspaperFont.system(size: 10, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    // Right: the tear-off stub.
    private var stubSide: some View {
        VStack(spacing: 2) {
            Text("ADMIT ONE")
                .font(NewspaperFont.system(size: 7, weight: .heavy))
                .tracking(1.2)
                .opacity(0.85)
            if let scheduled {
                Text(scheduled.date.formatted(.dateTime.day()))
                    .font(WyldType.displayFixed(34))
                    .padding(.top, 2)
                Text("\(scheduled.date.formatted(.dateTime.weekday(.abbreviated)).uppercased()) · \(scheduled.date.formatted(.dateTime.month(.abbreviated)).uppercased())")
                    .font(NewspaperFont.system(size: 7, weight: .bold))
                    .opacity(0.85)
            } else {
                Text(trek.pass.code)
                    .font(WyldType.displayFixed(28))
                    .padding(.top, 4)
                Text("SAVED")
                    .font(NewspaperFont.system(size: 7, weight: .bold))
                    .opacity(0.85)
            }
            SealedRarityWindow()
                .frame(width: 52, height: 42)
                .padding(.top, 6)
            if let scheduled {
                Text("№ \(String(format: "%03d", scheduled.serial))")
                    .font(NewspaperFont.system(size: 8, weight: .bold, design: .monospaced))
                    .opacity(0.85)
                    .padding(.top, 4)
            }
        }
        .foregroundStyle(paper)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ink)
    }

    // Dashed tear line between the body and the stub.
    private var perforation: some View {
        Path { p in
            let x = TrekTicketView.canvas.width - stub
            p.move(to: CGPoint(x: x, y: 12))
            p.addLine(to: CGPoint(x: x, y: TrekTicketView.canvas.height - 12))
        }
        .stroke(paper.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
        .allowsHitTesting(false)
    }
}

// Ticket outline: rounded corners, a notch top and bottom at the tear line, and a half-moon
// notch in each short end (as on an event ticket).
struct TicketShape: Shape {
    var stubWidth: CGFloat
    var corner: CGFloat = 12
    var notch: CGFloat = 9
    var endNotch: CGFloat = 11

    func path(in rect: CGRect) -> Path {
        var p = Path(roundedRect: rect, cornerRadius: corner, style: .continuous)
        let x = rect.maxX - stubWidth
        var cut = Path()
        cut.addEllipse(in: CGRect(x: x - notch, y: rect.minY - notch, width: notch * 2, height: notch * 2))
        cut.addEllipse(in: CGRect(x: x - notch, y: rect.maxY - notch, width: notch * 2, height: notch * 2))
        cut.addEllipse(in: CGRect(x: rect.minX - endNotch, y: rect.midY - endNotch, width: endNotch * 2, height: endNotch * 2))
        cut.addEllipse(in: CGRect(x: rect.maxX - endNotch, y: rect.midY - endNotch, width: endNotch * 2, height: endNotch * 2))
        p = p.subtracting(cut)
        return p
    }
}

#Preview {
    TrekTicketView(scheduled: TrekPlan.samples[1])
        .padding()
}
