import SwiftUI

/// Illustrated boarding pass issued when a trek is scheduled (Figma component "Ticket / Boarding pass").
/// Body in the destination's paper colour with the trek photo as art; stub in its ink colour with the
/// day, and a sealed iridescent rarity window that only opens when the trek is finished.
struct BoardingPassView: View {
    let scheduled: ScheduledTrek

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
                    .font(.system(size: 9, weight: .semibold))
                    HStack(spacing: 6) {
                        Text("PNQ")
                        Image(systemName: "arrow.right").font(.system(size: 14, weight: .bold))
                        Text(trek.pass.code)
                    }
                    .font(.system(size: 22, weight: .bold, design: .serif))
                }
                .foregroundStyle(.white)
                .padding(8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            Text(trek.pass.genre)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundStyle(paper)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(ink, in: Capsule())

            HStack(alignment: .top, spacing: 14) {
                field("Date", scheduled.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                field("Meet", "\(scheduled.startTime) · \(scheduled.meetPoint)")
                field("Crew", scheduled.crewLabel)
            }
            HStack {
                Text("BOARDING PASS · WYLD").font(.system(size: 8, weight: .bold, design: .monospaced))
                Spacer()
                Text("Available offline").font(.system(size: 8))
            }
            .foregroundStyle(ink.opacity(0.8))
        }
        .padding(10)
        .background(paper, in: UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14, style: .continuous))
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 8)).foregroundStyle(ink.opacity(0.7))
            Text(value).font(.system(size: 10, weight: .semibold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private var perforation: some View {
        ZStack {
            Rectangle().fill(paper).frame(width: 1)
            Line()
                .stroke(ink.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(width: 1)
        }
        .frame(width: 1)
    }

    private var stub: some View {
        VStack(spacing: 2) {
            Text("DAY").font(.system(size: 8, weight: .bold)).opacity(0.8)
            Text(scheduled.date.formatted(.dateTime.day()))
                .font(.system(size: 30, weight: .bold, design: .serif))
            Text("\(scheduled.date.formatted(.dateTime.weekday(.abbreviated)).uppercased()) · \(scheduled.date.formatted(.dateTime.month(.abbreviated)).uppercased())")
                .font(.system(size: 7, weight: .bold))
                .opacity(0.85)
            SealedRarityWindow()
                .frame(width: 54, height: 46)
                .padding(.top, 4)
            Text("№ \(String(format: "%03d", scheduled.serial))")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .opacity(0.8)
        }
        .foregroundStyle(.white)
        .frame(width: 84)
        .frame(maxHeight: .infinity)
        .background(ink, in: UnevenRoundedRectangle(bottomTrailingRadius: 14, topTrailingRadius: 14, style: .continuous))
    }
}

/// Iridescent foil square with a lock: the rarity is revealed by tearing the stub at the finish.
struct SealedRarityWindow: View {
    @State private var shimmer = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(AngularGradient(colors: [.pink, .yellow, .mint, .cyan, .purple, .pink], center: .center, angle: .degrees(shimmer ? 360 : 0)))
            .opacity(0.85)
            .overlay {
                VStack(spacing: 1) {
                    Image(systemName: "lock.fill").font(.system(size: 9, weight: .bold))
                    Text("SEALED").font(.system(size: 6, weight: .heavy))
                    Text("OPENS AT THE FINISH").font(.system(size: 4, weight: .bold))
                }
                .foregroundStyle(.black.opacity(0.65))
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) { shimmer = true }
            }
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: 0))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return p
    }
}
