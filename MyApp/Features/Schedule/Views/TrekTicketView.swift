import SwiftUI

// The Trek Ticket you get when you schedule a trek, printed in the same pixel style as the
// completed ticket: paper body with the trek, route, date, start, crew and meet point, a
// stepped-edge photo band, a perforated tear line with notches, and an ink stub with the day,
// the sealed rarity window and the ticket number. Drawn on a 345 × 176 pt canvas and scaled to fit whatever frame it gets.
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

// The ticket at its design size, printed like the completed ticket: pixel type, bold uppercase
// labels, an ink display box and a stepped-edge band in the trek's terrain colour.
private struct TicketArtwork: View {
    let trek: Trek
    let scheduled: TrekPlan?
    private var ink: Color { Color(hex: trek.pass.ink) }
    private var paper: Color { Color(hex: trek.pass.paper) }
    private let stub = TrekTicketView.stubWidth
    private var mainWidth: CGFloat { TrekTicketView.canvas.width - stub }

    var body: some View {
        HStack(spacing: 0) {
            main
                .frame(width: mainWidth, height: TrekTicketView.canvas.height, alignment: .topLeading)
            stubSide
                .frame(width: stub, height: TrekTicketView.canvas.height)
        }
        .clipShape(TicketShape(stubWidth: stub))
        .overlay(perforation)
        .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
    }

    // Left: the trek and the plan.
    private var main: some View {
        ZStack(alignment: .topLeading) {
            paper

            // Header: what this is, and the kind of trek
            Text("Trek\nTicket").passLabel(7.5).foregroundStyle(ink).place(14, 12)
            FitPixelText(text: trek.pass.genre.uppercased(), size: 22, maxWidth: 120, alignment: .trailing,
                         x: mainWidth - 14, y: 4, color: ink)

            // Trek name, shrunk to fit on one line
            FitPixelText(text: trek.name.uppercased(), size: 42, maxWidth: mainWidth - 28, x: 12, y: 30, color: ink)
            Text("via \(scheduled?.route ?? trek.facts.routeName)").passLabel(7.5)
                .foregroundStyle(ink.opacity(0.85))
                .lineLimit(1).truncationMode(.tail)
                .frame(width: mainWidth - 28, alignment: .leading)
                .place(14, 74)

            // Display box: date, start and crew, or the trek's facts for a saved trek
            RoundedRectangle(cornerRadius: 5, style: .continuous).fill(ink)
                .frame(width: mainWidth - 28, height: 46)
                .place(14, 88)
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(fields.enumerated()), id: \.offset) { _, field in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(field.label).passLabel(6.5).foregroundStyle(paper.opacity(0.75))
                        Text(verbatim: field.value)
                            .font(.pixel(TicketTextFit.pixelSize(field.value, size: 22, maxWidth: fieldWidth - 6)))
                            .foregroundStyle(paper)
                            .lineLimit(1)
                            .frame(height: 24, alignment: .leading)
                    }
                    .frame(width: fieldWidth, alignment: .leading)
                }
            }
            .place(22, 94)

            // Meet point
            Text("Meet at \(scheduled?.meetPoint ?? trek.facts.meetPoint)").passLabel(7)
                .foregroundStyle(ink)
                .lineLimit(1).truncationMode(.tail)
                .frame(width: mainWidth - 28, alignment: .leading)
                .place(14, 140)

            // Terrain-colour band along the bottom, with the ticket's stepped top edge (decorative)
            Rectangle().fill(trek.terrain.color)
                .frame(width: mainWidth, height: 26)
                .clipShape(SteppedEdge(columns: 62, maxSteps: 3, seed: seed))
                .place(0, TrekTicketView.canvas.height - 26)
                .accessibilityHidden(true)
        }
    }

    // Three facts in the display box.
    private var fields: [(label: String, value: String)] {
        if let scheduled {
            return [("Date", scheduled.date.formatted(.dateTime.day().month(.abbreviated)).uppercased()),
                    ("Start", scheduled.startTime.uppercased()),
                    ("Crew", scheduled.crewLabel.uppercased())]
        }
        return [("Distance", trek.distanceLabel.uppercased()),
                (trek.climbLabel, trek.climbValue.uppercased()),
                ("Level", trek.difficulty.uppercased())]
    }

    private var fieldWidth: CGFloat { (mainWidth - 44) / 3 }

    // Same seed for the same trek, so its photo edge never changes.
    private var seed: UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        for b in trek.id.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return h & 0x7fffffff
    }

    // Right: the tear-off stub, in ink with paper type.
    private var stubSide: some View {
        VStack(spacing: 0) {
            Text("Admit\none").passLabel(6.5).multilineTextAlignment(.center).opacity(0.85)
                .padding(.top, 12)
            if let scheduled {
                let day = scheduled.date.formatted(.dateTime.day())
                Text(verbatim: day).font(.pixel(46)).frame(height: 42)
                    .padding(.top, 2)
                Text("\(scheduled.date.formatted(.dateTime.weekday(.abbreviated))) · \(scheduled.date.formatted(.dateTime.month(.abbreviated)))")
                    .passLabel(7)
                    .opacity(0.85)
            } else {
                Text(verbatim: trek.pass.code)
                    .font(.pixel(TicketTextFit.pixelSize(trek.pass.code, size: 38, maxWidth: stub - 16)))
                    .frame(height: 42)
                    .padding(.top, 2)
                Text("Saved").passLabel(7).opacity(0.85)
            }
            SealedRarityWindow()
                .frame(width: 52, height: 40)
                .padding(.top, 8)
            if let scheduled {
                Text(verbatim: "WYLD № " + String(format: "%03d", scheduled.serial))
                    .font(.system(size: 7.5, weight: .medium)).tracking(0.2)
                    .opacity(0.85)
                    .padding(.top, 8)
            }
            Spacer(minLength: 0)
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

// Pass type: the completed ticket's bold uppercase label, at pass size.
private extension View {
    func passLabel(_ size: CGFloat) -> some View {
        self.font(.system(size: size, weight: .bold)).tracking(size * 0.06).textCase(.uppercase)
    }

    // Places a view's top-left corner at (x, y) on the canvas.
    func place(_ x: CGFloat, _ y: CGFloat) -> some View {
        self.fixedSize().offset(x: x, y: y)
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
