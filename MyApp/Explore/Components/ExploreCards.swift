import SwiftUI

// MARK: - Section header ("GS / Section header", action hidden)

struct ExploreSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(ExploreFont.titleS)
            .foregroundStyle(ExploreColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// "Explore" / category titles — GS/Display L.
struct ExploreDisplayTitle: View {
    let text: String
    var color: Color = ExploreColor.textPrimary

    var body: some View {
        Text(text)
            .font(ExploreFont.displayL)
            .tracking(-0.17)
            .foregroundStyle(color)
            .frame(minHeight: 38, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Collections carousel ("Explore / Collections carousel")

/// One collection at a time. Auto-advances every 3 s and loops 4 → 1.
/// Drag on the left half → previous, right half → next; any manual change
/// restarts the 3 s timer. Tap opens the collection.
struct ExploreCollectionsCarousel: View {
    let collections: [ExploreCollection]
    let onOpen: (ExploreCollectionID) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0          // unbounded "virtual" index, mapped modulo count
    @State private var timerEpoch = 0

    private func wrap(_ i: Int) -> Int { ((i % collections.count) + collections.count) % collections.count }
    private var current: ExploreCollection { collections[wrap(index)] }

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack {
                    ForEach((index - 1)...(index + 1), id: \.self) { i in
                        card(collections[wrap(i)])
                            .frame(width: w, height: 200)
                            .offset(x: CGFloat(i - index) * (w + 12))
                    }
                }
                .frame(width: w, height: 200)
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { value in
                            if abs(value.translation.width) < 10, abs(value.translation.height) < 10 {
                                onOpen(current.id)
                            } else if abs(value.translation.width) > abs(value.translation.height) {
                                move(by: value.startLocation.x < w / 2 ? -1 : 1, duration: 0.35)
                            }
                        }
                )
            }
            .frame(height: 200)

            HStack(spacing: 6) {
                ForEach(collections.indices, id: \.self) { i in
                    Capsule()
                        .fill(ExploreColor.pageDot.opacity(i == wrap(index) ? 0.85 : 0.22))
                        .frame(width: i == wrap(index) ? 18 : 6, height: 6)
                }
            }
            .frame(height: 6)
            .padding(.bottom, 4)
        }
        .frame(height: 222, alignment: .top)
        .task(id: timerEpoch) {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                if Task.isCancelled { break }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) { index += 1 }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Collection: \(current.title). \(current.carouselSubtitle)")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen(current.id) }
        .accessibilityAdjustableAction { move(by: $0 == .increment ? 1 : -1, duration: 0.35) }
    }

    private func move(by delta: Int, duration: Double) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) { index += delta }
        timerEpoch += 1
    }

    private func card(_ c: ExploreCollection) -> some View {
        ExploreCoverPhoto(hash: c.photo)
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 124)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title)
                        .font(ExploreFont.titleS)
                        .foregroundStyle(.white)
                        .frame(height: 24)
                    Text(c.carouselSubtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(height: 18)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Browse-by-experience tile

struct ExploreExperienceTileView: View {
    let tile: ExploreCatalog.ExperienceTile

    var body: some View {
        ExploreCoverPhoto(hash: tile.photo)
            .frame(height: tile.height)
            .overlay(alignment: .top) {
                LinearGradient(stops: [
                    .init(color: Color(hex: 0x0A0A08, opacity: 0.75), location: 0),
                    .init(color: Color(hex: 0x0A0A08, opacity: 0.35), location: 0.55),
                    .init(color: Color(hex: 0x0A0A08, opacity: 0), location: 1)
                ], startPoint: .top, endPoint: .bottom)
                .frame(height: tile.scrimHeight)
            }
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tile.experience.title)
                        .font(.system(size: 17, weight: .semibold))
                        .frame(height: 22)
                    Text(tile.subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(height: 18)
                }
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(14)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Destination card ("Explore / Destination card (Discover style)")

struct ExploreDestinationCard: View {
    let place: ExplorePlace
    let isSaved: Bool
    let onOpen: () -> Void
    let onToggleSave: () -> Void

    var body: some View {
        Button(action: onOpen) {
            ExploreCoverPhoto(hash: place.card.photo)
                .background(ExploreColor.forest)
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.42),
                        .init(color: .black.opacity(0.7), location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(place.name)
                            .font(.system(size: 19, weight: .bold))
                            .lineSpacing(-1)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        Text(place.card.meta)
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            pill(place.card.level.rawValue, fill: place.card.level.color)
                            pill(place.card.rating, fill: .white.opacity(0.22))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                }
                .overlay(alignment: .topLeading) {
                    Text(place.card.tag)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ExploreColor.forest)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.88)))
                        .padding(10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .frame(height: 272)
                .exploreShadow(opacity: 0.18, radius: 15, y: 10)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            ExploreSaveHeart(isOn: isSaved, size: 32, action: onToggleSave)
                .padding(.top, 8)
                .padding(.trailing, 10)
        }
        .accessibilityElement(children: .contain)
    }

    private func pill(_ text: String, fill: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(Capsule().fill(fill))
    }
}

// MARK: - Result card (EX/3.4)

struct ExploreResultCard: View {
    let row: ExploreCatalog.ResultRow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ExploreCoverPhoto(hash: row.photo).frame(height: 150)
            VStack(alignment: .leading, spacing: 3) {
                Text(row.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                    .frame(height: 22)
                Text(row.meta)
                    .font(.system(size: 13))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .frame(height: 18)
                Text(row.status.uppercased())
                    .font(ExploreFont.stamp)
                    .tracking(0.66)
                    .foregroundStyle(row.statusIsPositive ? ExploreColor.statusSuccess : ExploreColor.textTertiary)
                    .frame(height: 14)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ExploreColor.bgRaised)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(ExploreColor.lineSeparator, lineWidth: 1))
    }
}

// MARK: - Collection row (EX/2.x)

struct ExploreCollectionRowView: View {
    let row: ExploreCollectionRow

    var body: some View {
        HStack(spacing: 12) {
            ExploreCoverPhoto(hash: row.photo)
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Text(row.meta)
                    .font(.system(size: 13))
                    .foregroundStyle(ExploreColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // "Save · 44" has no prototype connection in Figma — drawn as designed, not interactive.
            Image(systemName: "bookmark")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ExploreColor.textPrimary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(ExploreColor.fillSegmented))
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Trail map preview (EXD)

struct ExploreTrailMapPreview: View {
    let style: ExploreTrailMapStyle
    let routeCount: Int
    var onOpen: (() -> Void)?

    var body: some View {
        ZStack(alignment: .topLeading) {
            switch style {
            case .photo:
                ExploreCoverPhoto(hash: "da8a074e10")
            case .illustrated:
                ExploreColor.mapIllustrationBackground
                vector("map_forest", 346, 142.619, -0.5, -0.5)
                vector("map_forest_patch", 91.4005, 35.8412, 29.31, 19.5)
                vector("map_water", 91.3664, 37.3785, 229.3, 114.5)
                vector("map_contour1", 320.8, 70.8001, 19.6, 79.6)
                vector("map_contour2", 320.8, 66.8001, 27.6, 63.6)
                vector("map_contour3", 320.8, 62.8002, 35.6, 47.6)
            }
            vector("route_main", 214.001, 104.001, 38, 58)
            if routeCount >= 2 { vector("route_long", 212.501, 107.318, 38.75, 58.75) }
            if routeCount >= 3 { vector("route_nature", 212.501, 102.501, 38.75, 58.75) }
            vector("map_start", 12, 12, 34, 154)
            vector("map_summit", 12, 12, 244, 54)

            Group {
                if let onOpen {
                    Button(action: onOpen) { openMapLabel }.buttonStyle(.plain)
                } else {
                    openMapLabel
                }
            }
            .offset(x: 12, y: 142)
        }
        .frame(height: 190)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onTapGesture { onOpen?() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Trail map preview")
    }

    private var openMapLabel: some View {
        Text("Open map")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(ExploreColor.schedule)
            .frame(width: 112, height: 36)
            .background(Capsule().fill(.white))
    }

    private func vector(_ name: String, _ w: CGFloat, _ h: CGFloat, _ x: CGFloat, _ y: CGFloat) -> some View {
        Image("explore_\(name)")
            .resizable()
            .frame(width: w, height: h)
            .offset(x: x, y: y)
            .accessibilityHidden(true)
    }
}
