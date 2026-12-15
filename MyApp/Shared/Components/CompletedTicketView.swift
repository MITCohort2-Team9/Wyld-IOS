import SwiftUI

// A completed trek ticket (front and back) on a fixed 320 × 540 pt canvas.
// The container drives `flipAngle` (0…180) and applies the turn; this view only swaps the faces.
struct CompletedTicketView: View, Animatable {
    let ticket: TrekTicket
    var flipAngle: Double
    // false (Reduce Motion): the faces cross-fade and nothing is mirrored
    var rotates: Bool = true

    static let size = CGSize(width: 320, height: 540)

    init(ticket: TrekTicket, flipAngle: Double, rotates: Bool = true) {
        self.ticket = ticket
        self.flipAngle = flipAngle
        self.rotates = rotates
    }

    init(ticket: TrekTicket, isFlipped: Bool) {
        self.init(ticket: ticket, flipAngle: isFlipped ? 180 : 0)
    }

    var animatableData: Double {
        get { flipAngle }
        set { flipAngle = newValue }
    }

    // Front fades out over 65°→90°, back fades in over 90°→115°; plain cross-fade without rotation
    private var frontOpacity: Double {
        rotates ? min(max((90 - flipAngle) / 25, 0), 1) : 1 - flipAngle / 180
    }
    private var backOpacity: Double {
        rotates ? min(max((flipAngle - 90) / 25, 0), 1) : flipAngle / 180
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            TicketFront(ticket: ticket)
                .opacity(frontOpacity)
                .accessibilityHidden(frontOpacity < 0.5)
            TicketBack(ticket: ticket)
                .rotation3DEffect(.degrees(rotates ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                .opacity(backOpacity)
                .accessibilityHidden(backOpacity < 0.5)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .compositingGroup()
    }
}

// Scales the fixed ticket canvas and reports the scaled size to layout
struct TicketCanvas<Content: View>: View {
    let scale: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(width: CompletedTicketView.size.width, height: CompletedTicketView.size.height)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: CompletedTicketView.size.width * scale, height: CompletedTicketView.size.height * scale, alignment: .topLeading)
    }
}

// Ticket outline: rounded rectangle with a semicircle notch on each side at the tear line
struct TicketNotchShape: Shape {
    func path(in r: CGRect) -> Path {
        let sx = r.width / 320, sy = r.height / 540
        var p = Path(roundedRect: r, cornerRadius: 22 * min(sx, sy), style: .continuous)
        let radius = 11 * sx
        for cx in [r.minX, r.maxX] {
            p.addEllipse(in: CGRect(x: cx - radius, y: r.minY + 292 * sy - radius, width: radius * 2, height: radius * 2))
        }
        return p
    }
}

// Pixel-step top edge used to clip the ticket photo
struct SteppedEdge: Shape {
    var columns = 100, maxSteps = 5, seed: UInt64 = 11
    func path(in r: CGRect) -> Path {
        var s = seed; let cw = r.width / CGFloat(columns)
        func rnd() -> CGFloat { s = (s &* 1103515245 &+ 12345) & 0x7fffffff; return CGFloat(s) / CGFloat(0x7fffffff) }
        var p = Path(); var first = true
        for x in 0..<columns {
            let wave = (sin(CGFloat(x) * 0.17 + 1) * 0.5 + 0.5)
            let steps = (CGFloat(maxSteps) * (0.25 * rnd() + 0.75 * wave)).rounded()
            let y = r.minY + steps * cw
            let x0 = r.minX + CGFloat(x) * cw, x1 = x0 + cw
            if first { p.move(to: CGPoint(x: x0, y: y)); first = false } else { p.addLine(to: CGPoint(x: x0, y: y)) }
            p.addLine(to: CGPoint(x: x1, y: y))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.closeSubpath()
        return p
    }
}

// Paper, outline and the parts both faces share
private struct TicketPaper<Content: View>: View {
    let ticket: TrekTicket
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            ticket.rarity.ticketPaper
            content
            // Dashed tear line between the notches
            Path { p in
                p.move(to: CGPoint(x: 20, y: 292))
                p.addLine(to: CGPoint(x: 300, y: 292))
            }
            .stroke(ticket.rarity.ticketInk, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
        }
        .frame(width: 320, height: 540, alignment: .topLeading)
        .clipShape(TicketNotchShape(), style: FillStyle(eoFill: true))
        .foregroundStyle(ticket.rarity.ticketInk)
    }
}

// Text styles used on the ticket
private extension View {
    // Two-line bold label, 13 pt apart
    func ticketLabel(_ color: Color? = nil) -> some View {
        self.font(.system(size: 11, weight: .bold)).tracking(0.33).lineSpacing(0).textCase(.uppercase)
            .foregroundStyle(color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.foreground))
    }

    // Small meta line
    func ticketMeta() -> some View {
        self.font(.system(size: 10, weight: .medium)).tracking(0.2)
    }

    // Places a view's top-left corner at (x, y) on the canvas
    func at(_ x: CGFloat, _ y: CGFloat) -> some View {
        self.fixedSize().offset(x: x, y: y)
    }

    // Places a view so its right edge is at x and its top at y
    func trailing(_ x: CGFloat, _ y: CGFloat) -> some View {
        self.fixedSize().frame(width: x, alignment: .trailing).offset(y: y)
    }
}

// Pixel text that shrinks to fit `maxWidth` on one line, staying centred on the line it was designed for.
// Its edge sits at x (left edge for .leading, right edge for .trailing); y is the top of the full-size line.
struct FitPixelText: View {
    let text: String
    let size: CGFloat
    let maxWidth: CGFloat
    var alignment: HorizontalAlignment = .leading
    let x: CGFloat
    let y: CGFloat
    var color: Color? = nil

    var body: some View {
        let fitted = TicketTextFit.pixelSize(text, size: size, maxWidth: maxWidth)
        let drop = TicketTextFit.pixelLineHeight(size - fitted) / 2
        let label = Text(verbatim: text).font(.pixel(fitted)).lineLimit(1)
            .foregroundStyle(color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.foreground))
        if alignment == .trailing {
            label.trailing(x, y + drop)
        } else {
            label.at(x, y + drop)
        }
    }
}

// Measures ticket text so long names and places shrink instead of running off the canvas
enum TicketTextFit {
    private static let pixelFontName = "Jersey10-Regular"

    // Largest size up to `size` at which the text fits `maxWidth`
    static func pixelSize(_ text: String, size: CGFloat, maxWidth: CGFloat) -> CGFloat {
        guard let font = UIFont(name: pixelFontName, size: size) else { return size }
        let width = (text as NSString).size(withAttributes: [.font: font]).width
        guard width > maxWidth, width > 0 else { return size }
        return floor(size * maxWidth / width * 10) / 10
    }

    // Line height of the pixel font at a size (falls back to the size itself)
    static func pixelLineHeight(_ size: CGFloat) -> CGFloat {
        guard size > 0, let font = UIFont(name: pixelFontName, size: size) else { return max(size, 0) }
        return font.lineHeight
    }

    // Size for a bold uppercase label so it fits `maxWidth`, never below `minimum`
    static func labelSize(_ text: String, size: CGFloat, tracking: CGFloat, maxWidth: CGFloat, minimum: CGFloat) -> CGFloat {
        let font = UIFont.systemFont(ofSize: size, weight: .bold)
        let upper = text.uppercased()
        let width = (upper as NSString).size(withAttributes: [.font: font, .kern: tracking]).width
        guard width > maxWidth, width > 0 else { return size }
        return max(minimum, floor(size * maxWidth / width * 10) / 10)
    }
}

// Photo band with the stepped top edge
private struct TicketPhoto: View {
    let ticket: TrekTicket
    let height: CGFloat
    let maxSteps: Int
    // How far below the visible band's top this window starts
    let extraOffset: CGFloat

    var body: some View {
        if let image = ticket.photoImage ?? ticket.photoAsset.flatMap({ UIImage(named: $0) }) {
            let h = 320 * image.size.height / max(image.size.width, 1)
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 320, height: h)
                .offset(y: -(ticket.photoFocusY * h) - extraOffset)
                .frame(width: 320, height: height, alignment: .top)
                .clipShape(SteppedEdge(columns: 100, maxSteps: maxSteps, seed: ticket.seed))
                .accessibilityHidden(true)
        }
    }
}

// Front face: summit, trek log, next summit, rarity, number, name and photo
private struct TicketFront: View {
    let ticket: TrekTicket

    var body: some View {
        let ink = ticket.rarity.ticketInk, paper = ticket.rarity.ticketPaper
        TicketPaper(ticket: ticket) {
            // Summit elevation
            if let summit = ticket.summitElevationM {
                Text("Summit\nElevation").ticketLabel().at(20, 26)
                FitPixelText(text: "\(summit)M", size: 76, maxWidth: 196, alignment: .trailing, x: 302, y: 2)
            }

            // Trek log display box
            RoundedRectangle(cornerRadius: 6, style: .continuous).fill(ink)
                .frame(width: 280, height: 74).offset(x: 20, y: 92)
            Text("Trek log").ticketLabel(paper).at(32, 103)
            FitPixelText(text: ticket.trekLogText, size: 38, maxWidth: 256, x: 32, y: 116, color: paper)

            // Next summit
            if let next = ticket.nextSummit {
                Text("Next\nSummit").ticketLabel().at(20, 184)
                FitPixelText(text: next.uppercased(), size: 44, maxWidth: 210, alignment: .trailing, x: 300, y: 174)
            }

            // Rarity
            Text("Rarity").ticketLabel().at(20, 226)
            FitPixelText(text: ticket.rarity.ticketName, size: 44, maxWidth: 220, alignment: .trailing, x: 300, y: 212)

            // Ticket number and date
            Text(ticket.metaText).ticketMeta().at(20, 266)

            // Rarity gems
            ForEach(0..<5, id: \.self) { i in
                Group {
                    if i < ticket.rarity.gems {
                        Rectangle().fill(ink)
                    } else {
                        Rectangle().strokeBorder(ink, lineWidth: 1.2)
                    }
                }
                .frame(width: 8, height: 8)
                .offset(x: 244 + CGFloat(i) * 12, y: 267)
            }

            // Trek name and subtitle under the tear line
            FitPixelText(text: ticket.trekName.uppercased(), size: 84, maxWidth: 288, x: 16, y: 294)
            Text(ticket.subtitle)
                .font(.system(size: TicketTextFit.labelSize(ticket.subtitle, size: 11, tracking: 0.33, maxWidth: 280, minimum: 8), weight: .bold))
                .tracking(0.33).textCase(.uppercase)
                .lineLimit(1).truncationMode(.tail)
                .frame(width: 280, alignment: .leading)
                .offset(x: 20, y: 370)

            // Photo window
            TicketPhoto(ticket: ticket, height: 154, maxSteps: 5, extraOffset: 0).offset(y: 386)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    // Spoken summary of the front
    private var accessibilityText: String {
        var parts = ["\(ticket.trekName) ticket.", "\(ticket.rarity.title)."]
        let km = ticket.distanceText.dropLast(2)
        let h = ticket.durationMinutes / 60, m = ticket.durationMinutes % 60
        var log = "\(km) kilometres, \(h) hour\(h == 1 ? "" : "s") \(m) minute\(m == 1 ? "" : "s")"
        if let ascent = ticket.ascentM { log += ", \(ascent) metres climbed" }
        parts.append(log + ".")
        if let summit = ticket.summitElevationM { parts.append("Summit \(summit.formatted()) metres.") }
        if let next = ticket.nextSummit { parts.append("Next summit \(next).") }
        return parts.joined(separator: " ")
    }
}

// Back face: finds, quests, note and field notes
private struct TicketBack: View {
    let ticket: TrekTicket

    var body: some View {
        let ink = ticket.rarity.ticketInk, paper = ticket.rarity.ticketPaper
        TicketPaper(ticket: ticket) {
            // Number of finds
            Text("Rare finds\non this trek").ticketLabel().at(20, 26)
            Text(String(format: "%02d", ticket.finds.count)).font(.pixel(76)).trailing(302, 2)

            // Rarest find display box
            if let rarest = ticket.rarestFind {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(ink)
                    .frame(width: 280, height: 74).offset(x: 20, y: 92)
                Text("Rarest find").ticketLabel(paper).at(32, 103)
                FitPixelText(text: rarest.name.uppercased(), size: 38, maxWidth: 256, x: 32, y: 116, color: paper)
            }

            // Quests cleared
            Text("Quests\ncleared").ticketLabel().at(20, 184)
            FitPixelText(text: "\(ticket.questsCleared) OF \(ticket.questsTotal)", size: 44, maxWidth: 210, alignment: .trailing, x: 300, y: 174)

            // The explorer's own line, or the note about the trail log
            Text(ticket.caption.map { "“\($0)”" } ?? "Your finds update the \(ticket.trekName) trail log for the next trekker.")
                .font(.system(size: 12, weight: .medium))
                .lineSpacing(16 - 14.32)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .frame(width: 280, height: 34, alignment: .topLeading)
                .offset(x: 20, y: 226)

            // Ticket number and date
            Text(ticket.metaText).ticketMeta().at(20, 262)

            // Field notes
            Text("Field notes").ticketLabel().at(20, 306)
            if ticket.finds.isEmpty {
                Text("No finds logged on this trek").font(.system(size: 12, weight: .medium)).at(20, 326)
            }
            ForEach(Array(ticket.shownFinds.enumerated()), id: \.offset) { i, find in
                let top = 326 + 62 * CGFloat(i)
                findPhoto(find, ink: ink).offset(x: 20, y: top)
                FitPixelText(text: find.name.uppercased(), size: 30, maxWidth: find.isRarest ? 156 : 216, x: 84, y: top - 2)
                if let latin = find.scientificName {
                    Text(latin).font(.system(size: 11, weight: .medium))
                        .lineLimit(1).truncationMode(.tail)
                        .frame(width: find.isRarest ? 156 : 216, alignment: .leading)
                        .offset(x: 84, y: top + 30)
                }
                if find.isRarest {
                    Text("RAREST")
                        .font(.system(size: 9, weight: .bold)).tracking(0.36)
                        .foregroundStyle(paper)
                        .frame(width: 52, height: 18)
                        .background(ink, in: RoundedRectangle(cornerRadius: 3, style: .continuous))
                        .offset(x: 248, y: top + 4)
                }
            }

            // Photo strip: the bottom of the front's photo band
            TicketPhoto(ticket: ticket, height: 32, maxSteps: 3, extraOffset: 122).offset(y: 508)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    // 52 × 52 find photo, centre-cropped
    private func findPhoto(_ find: TicketFind, ink: Color) -> some View {
        Group {
            if let name = find.photoAsset, UIImage(named: name) != nil {
                Image(name).resizable().scaledToFill()
            } else {
                ink.opacity(0.15)
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    // Spoken summary of the back
    private var accessibilityText: String {
        var parts = ["\(ticket.finds.count) find\(ticket.finds.count == 1 ? "" : "s")."]
        if let rarest = ticket.rarestFind { parts.append("Rarest, \(rarest.name).") }
        parts.append("\(ticket.questsCleared) of \(ticket.questsTotal) quests cleared.")
        return parts.joined(separator: " ")
    }
}

// Colour preview only: the Visapur sample with each tier's colours
#Preview("All tiers") {
    ScrollView([.horizontal, .vertical]) {
        VStack(alignment: .leading, spacing: 40) {
            ForEach([false, true], id: \.self) { back in
                HStack(spacing: 80) {
                    ForEach(RarityTier.allCases, id: \.self) { tier in
                        CompletedTicketView(ticket: .sampleVisapur.recoloured(tier), isFlipped: back)
                            .rotation3DEffect(.degrees(back ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                    }
                }
            }
        }
        .padding(60)
    }
}

// Copy of a ticket with another tier (preview only)
private extension TrekTicket {
    func recoloured(_ tier: RarityTier) -> TrekTicket {
        TrekTicket(id: id, trekName: trekName, subtitle: subtitle, summitElevationM: summitElevationM, distanceKm: distanceKm,
                   durationMinutes: durationMinutes, ascentM: ascentM, nextSummit: nextSummit, rarity: tier,
                   ticketNumber: ticketNumber, completedOn: completedOn, questsCleared: questsCleared, questsTotal: questsTotal,
                   photoAsset: photoAsset, photoFocusY: photoFocusY, finds: finds, edgeSeed: edgeSeed)
    }
}
