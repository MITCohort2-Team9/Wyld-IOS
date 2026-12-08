import SwiftUI

// The boarding pass you get when you schedule a trek (Figma "Ticket / Boarding pass").
// Photo and details on the left, the day and a sealed rarity window on the stub.
struct BoardingPassView: View {
    let scheduled: TrekPlan

    private var trek: Trek { scheduled.trek }
    private var ink: Color { Color(hex: trek.pass.ink) }
    private var paper: Color { Color(hex: trek.pass.paper) }

    var body: some View {
        HStack(spacing: 0) {
            body_
            perforation
            stub
        }
        .frame(height: 150)
        .shadow(color: .black.opacity(0.18), radius: 16, y: 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Boarding pass to \(trek.name), \(scheduled.date.formatted(.dateTime.weekday(.wide).day().month(.wide))), \(scheduled.startTime), meet at \(scheduled.meetPoint).")
    }

    private var body_: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                TrekPhotoView(imageName: trek.photo.imageNames[0])
                    .frame(height: 62)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .overlay(LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .leading, endPoint: .trailing))
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Pune")
                        Spacer()
                        Text(trek.name)
                    }
                    .font(NewspaperFont.system(size: 9, weight: .semibold))
                    HStack(spacing: 6) {
                        Text("PNQ")
                        Image(systemName: "arrow.right").font(NewspaperFont.system(size: 14, weight: .bold))
                        Text(trek.pass.code)
                    }
                    .font(WyldType.displayFixed(24))
                }
                .foregroundStyle(.white)
                .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            Text(trek.pass.genre)
                .font(NewspaperFont.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(paper)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(ink, in: Capsule())

            HStack(alignment: .top, spacing: 14) {
                field("Date", scheduled.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                field("Meet", "\(scheduled.startTime) · \(scheduled.meetPoint)")
                field("Crew", scheduled.crewLabel)
            }
            HStack {
                Text("BOARDING PASS · WYLD").font(NewspaperFont.system(size: 8, weight: .bold, design: .monospaced))
                Spacer()
                Text("Available offline").font(NewspaperFont.system(size: 8))
            }
            .foregroundStyle(ink.opacity(0.8))
        }
        .padding(10)
        .background(paper, in: UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14, style: .continuous))
    }

    // A small label with its value under it.
    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(NewspaperFont.system(size: 8)).foregroundStyle(ink.opacity(0.7))
            Text(value).font(NewspaperFont.system(size: 10, weight: .semibold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    // Dashed tear line between the pass and the stub.
    private var perforation: some View {
        ZStack {
            Rectangle().fill(paper).frame(width: 1)
            Line()
                .stroke(ink.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(width: 1)
        }
        .frame(width: 1)
    }

    // The stub: day, date and the sealed rarity window.
    private var stub: some View {
        VStack(spacing: 2) {
            Text("DAY").font(NewspaperFont.system(size: 8, weight: .bold)).opacity(0.8)
            Text(scheduled.date.formatted(.dateTime.day()))
                .font(WyldType.displayFixed(32))
            Text("\(scheduled.date.formatted(.dateTime.weekday(.abbreviated)).uppercased()) · \(scheduled.date.formatted(.dateTime.month(.abbreviated)).uppercased())")
                .font(NewspaperFont.system(size: 7, weight: .bold))
                .opacity(0.85)
            SealedRarityWindow()
                .frame(width: 54, height: 46)
                .padding(.top, 4)
            Text("№ \(String(format: "%03d", scheduled.serial))")
                .font(NewspaperFont.system(size: 8, weight: .bold, design: .monospaced))
                .opacity(0.8)
        }
        .foregroundStyle(.white)
        .frame(width: 84)
        .frame(maxHeight: .infinity)
        .background(ink, in: UnevenRoundedRectangle(bottomTrailingRadius: 14, topTrailingRadius: 14, style: .continuous))
    }
}

// A vertical line, drawn dashed for the perforation.
private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: 0))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return p
    }
}
