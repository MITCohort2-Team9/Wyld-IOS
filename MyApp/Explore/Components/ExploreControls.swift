import SwiftUI
import UIKit

// MARK: - Wrapping layout for chip groups

/// Left-aligned wrapping row layout (Figma "flex-wrap, gap 8").
struct ExploreFlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Chips

/// "GS / Chip": h34, r17, 1.5 pt ink border, 15 semibold. Selected = ink fill, bg/base text.
struct GSChip: View {
    let label: String
    var selected = false

    var body: some View {
        Text(label)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(selected ? ExploreColor.bgBase : ExploreColor.textPrimary)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background(Capsule().fill(selected ? ExploreColor.textPrimary : .clear))
            .overlay(Capsule().strokeBorder(ExploreColor.textPrimary, lineWidth: 1.5))
    }
}

/// Filters-sheet chip: h36, r18, px15. Off = 1 pt ink@28% border; on = ink fill, #F4EFE4 text.
struct ExploreFilterChip: View {
    let label: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isOn ? ExploreColor.bgBase : ExploreColor.textPrimary)
                .padding(.horizontal, 15)
                .frame(height: 36)
                .background(Capsule().fill(isOn ? ExploreColor.textPrimary : .clear))
                .overlay(Capsule().strokeBorder(isOn ? ExploreColor.textPrimary : ExploreColor.textPrimary.opacity(0.28), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.18), value: isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Save heart (component 3180:19250 / 3180:19252)

/// Heart glyph from the Save heart SVG, expressed in a 40×40 box.
struct ExploreHeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 40
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var path = Path()
        path.move(to: p(20, 27))
        path.addCurve(to: p(12, 17.2), control1: p(20, 27), control2: p(12, 22))
        path.addCurve(to: p(16, 13), control1: p(12, 14.8), control2: p(13.8, 13))
        path.addCurve(to: p(20, 15.4), control1: p(17.6, 13), control2: p(19, 14))
        path.addCurve(to: p(24, 13), control1: p(21, 14), control2: p(22.4, 13))
        path.addCurve(to: p(28, 17.2), control1: p(26.2, 13), control2: p(28, 14.8))
        path.addCurve(to: p(20, 27), control1: p(28, 22), control2: p(20, 27))
        path.closeSubpath()
        return path
    }
}

/// Circle white 88%, shadow y2 σ4 12%; heart stroke 1.8 (#171717) or filled #E0464E.
struct ExploreSaveHeart: View {
    let isOn: Bool
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.white.opacity(0.88))
                    .exploreShadow(opacity: 0.12, radius: 4, y: 2)
                ExploreHeartShape()
                    .fill(isOn ? ExploreColor.heart : .clear)
                ExploreHeartShape()
                    .stroke(isOn ? ExploreColor.heart : ExploreColor.detailInk,
                            style: StrokeStyle(lineWidth: 1.8 * size / 40, lineJoin: .round))
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.3), value: isOn)
        .accessibilityLabel(isOn ? "Saved" : "Save")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Glass nav button ("GS / Nav button (glass 44)")

struct ExploreGlassBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ExploreColor.textPrimary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(ExploreColor.glassFill))
                .overlay(Circle().strokeBorder(ExploreColor.glassRim, lineWidth: 0.5))
                .exploreShadow(opacity: 0.1, radius: 2.5, y: 2)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
    }
}

// MARK: - Detail top controls (Back / Share, 40 pt)

private struct DetailBackGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 40
        var p = Path()
        p.move(to: CGPoint(x: r.minX + 20 * s, y: r.minY + 12 * s))
        p.addLine(to: CGPoint(x: r.minX + 12 * s, y: r.minY + 20 * s))
        p.addLine(to: CGPoint(x: r.minX + 20 * s, y: r.minY + 28 * s))
        return p
    }
}

private struct DetailShareGlyph: Shape {
    func path(in r: CGRect) -> Path {
        let s = r.width / 40
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * s, y: r.minY + y * s) }
        var p = Path()
        p.move(to: pt(20, 12)); p.addLine(to: pt(20, 23))
        p.move(to: pt(25, 17)); p.addLine(to: pt(20, 12)); p.addLine(to: pt(15, 17))
        p.move(to: pt(12, 21)); p.addLine(to: pt(12, 28)); p.addLine(to: pt(28, 28)); p.addLine(to: pt(28, 21))
        return p
    }
}

struct ExploreDetailCircle: View {
    enum Glyph { case back, share }
    let glyph: Glyph

    var body: some View {
        ZStack {
            Circle().fill(.ultraThinMaterial)
            Circle().fill(Color.white.opacity(0.85))
            Group {
                switch glyph {
                case .back: DetailBackGlyph().stroke(ExploreColor.detailInk, style: .init(lineWidth: 2, lineCap: .round, lineJoin: .round))
                case .share: DetailShareGlyph().stroke(ExploreColor.detailInk, style: .init(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .frame(width: 40, height: 40)
        .exploreShadow(opacity: 0.12, radius: 4, y: 2)
    }
}

// MARK: - Toggle ("Schedule / Toggle", 51×31)

struct ExploreToggle: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule().fill(isOn ? ExploreColor.schedule : ExploreColor.toggleOff)
                Circle().fill(.white)
                    .frame(width: 27, height: 27)
                    .exploreShadow(opacity: 0.15, radius: 2, y: 2)
                    .padding(2)
            }
            .frame(width: 51, height: 31)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isOn)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

// MARK: - Distance slider ("Explore / Distance slider")

struct ExploreDistanceSlider: View {
    @Binding var stop: ExploreDistanceStop
    private let stops = ExploreDistanceStop.allCases

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Distance from you")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
                Text(stop.headerText)
                    .font(ExploreFont.martian(12, weight: 500))
                    .foregroundStyle(stop == .any ? ExploreColor.textPrimary : ExploreColor.primaryButton)
            }
            GeometryReader { geo in
                let inset: CGFloat = 18
                let trackWidth = geo.size.width - inset * 2
                let step = trackWidth / CGFloat(stops.count - 1)
                let knobX = inset + step * CGFloat(stop.rawValue)
                ZStack(alignment: .topLeading) {
                    Capsule().fill(ExploreColor.textPrimary.opacity(0.14))
                        .frame(width: trackWidth, height: 4).offset(x: inset, y: 16)
                    Capsule().fill(ExploreColor.textPrimary)
                        .frame(width: max(1, knobX - inset), height: 4).offset(x: inset, y: 16)
                    ForEach(stops) { s in
                        let x = inset + step * CGFloat(s.rawValue)
                        Circle().fill(s.rawValue <= stop.rawValue ? ExploreColor.textPrimary : ExploreColor.stopInactive)
                            .frame(width: 6, height: 6).offset(x: x - 3, y: 15)
                        Text(s.label)
                            .font(ExploreFont.martian(11, weight: 500))
                            .foregroundStyle(ExploreColor.textTertiary.opacity(s == stop ? 1 : 0.8))
                            .fixedSize()
                            .frame(width: 70, alignment: s == .km10 ? .leading : (s == .any ? .trailing : .center))
                            .offset(x: s == .km10 ? 0 : (s == .any ? geo.size.width - 70 : x - 35), y: 38)
                    }
                    Circle().fill(.white)
                        .frame(width: 28, height: 28)
                        .exploreShadow(opacity: 0.22, radius: 3, y: 2)
                        .offset(x: knobX - 14, y: 4)
                }
                .frame(width: geo.size.width, height: 60, alignment: .topLeading)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let index = Int(((value.location.x - inset) / step).rounded())
                            let new = ExploreDistanceStop(rawValue: min(max(index, 0), stops.count - 1)) ?? .any
                            if new != stop { withAnimation(.easeInOut(duration: 0.25)) { stop = new } }
                        }
                )
            }
            .frame(height: 60)
            .padding(.top, 8)
        }
        .frame(height: 92, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Distance from you")
        .accessibilityValue(stop.headerText)
        .accessibilityAdjustableAction { direction in
            let i = stop.rawValue + (direction == .increment ? 1 : -1)
            if let s = ExploreDistanceStop(rawValue: i) { stop = s }
        }
    }
}

// MARK: - Tab bar ("GS / Tab bar", shown on results and category screens)

struct ExploreTabBar: View {
    let onSelect: (ExploreExternalRoute) -> Void

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 0.67) {
                tab("Discover", "safari", .discover)
                tab("My Journey", "figure.hiking", .myJourney)
                tab("Community", "person.3", .community)
            }
            .padding(3.5)
            .frame(width: 283, height: 62)
            .background(Capsule().fill(.ultraThinMaterial))
            .background(Capsule().fill(ExploreColor.glassFill))
            .overlay(Capsule().strokeBorder(ExploreColor.glassRim, lineWidth: 0.5))
            .exploreShadow(opacity: 0.12, radius: 8, y: 4)

            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(ExploreColor.bgBase)
                .frame(width: 62, height: 62)
                .background(Circle().fill(ExploreColor.textPrimary))
                .overlay(Circle().strokeBorder(ExploreColor.glassRim, lineWidth: 0.5))
                .exploreShadow(opacity: 0.12, radius: 8, y: 4)
                .accessibilityLabel("Explore")
                .accessibilityAddTraits(.isSelected)
        }
        .frame(maxWidth: .infinity)
    }

    private func tab(_ title: String, _ symbol: String, _ route: ExploreExternalRoute) -> some View {
        Button { onSelect(route) } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .regular))
                    .frame(width: 22, height: 22)
                Text(title).font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(ExploreColor.textSecondary)
            .frame(width: 91, height: 54)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Home floating bar (collapsed tab bar + search pill + filter)

struct ExploreHomeBottomBar: View {
    let activeFilters: Int
    let onDiscover: () -> Void
    let onSearch: () -> Void
    let onFilters: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onDiscover) {
                Image(systemName: "safari")
                    .font(.system(size: 21))
                    .foregroundStyle(ExploreColor.safariIcon)
                    .frame(width: 62, height: 62)
                    .background(pillBackground(Circle()))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Discover")

            HStack(spacing: 10) {
                Button(action: onSearch) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 17, weight: .medium))
                            .frame(width: 20, height: 20)
                        Text("Search trails").font(ExploreFont.inter(17))
                    }
                    .foregroundStyle(ExploreColor.searchPlaceholder)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Rectangle().fill(Color.black.opacity(0.12)).frame(width: 1, height: 22)

                // Filter button at the right end of the pill (smaller than Figma's 52 pt, per review).
                Button(action: onFilters) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ExploreColor.filterIcon)
                        .frame(width: 40, height: 40)
                        .overlay(alignment: .topTrailing) {
                            if activeFilters > 0 {
                                Text("\(activeFilters)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 16, height: 16)
                                    .background(Circle().fill(ExploreColor.primaryButton))
                                    .offset(x: -2, y: 2)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(activeFilters > 0 ? "Filters, \(activeFilters) active" : "Filters")
            }
            .padding(.leading, 20)
            .padding(.trailing, 11)
            .frame(height: 62)
            .frame(maxWidth: .infinity)
            .background(pillBackground(Capsule()))
            .contentShape(Capsule())
            .onTapGesture(perform: onSearch)   // the rest of the pill opens search too
        }
        .padding(.horizontal, 20)
    }

    private func pillBackground<S: Shape>(_ shape: S) -> some View {
        shape.fill(Color.white.opacity(0.94))
            .overlay(shape.stroke(Color.black.opacity(0.06), lineWidth: 1))
            .exploreShadow(opacity: 0.12, radius: 10, y: 6)
    }
}

// MARK: - Interactive swipe-back with a hidden navigation bar

/// The Explore screens draw their own back buttons and hide the system bar,
/// which disables UIKit's edge-swipe. This re-enables it for this stack only.
struct ExploreSwipeBackEnabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.isEnabled = true
            navigationController?.interactivePopGestureRecognizer?.delegate = nil
        }
    }
}
