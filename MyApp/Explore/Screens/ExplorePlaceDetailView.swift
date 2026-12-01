import SwiftUI

/// EXD · Detail (… via Explore). Visapur, Kaas, Plus Valley and Devkund are fully
/// prototyped in Figma; the other eleven are "sample data" screens where only Back
/// has a prototype connection, so their other controls are drawn but not interactive.
struct ExplorePlaceDetailView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    @Environment(\.dismiss) private var dismiss
    let place: ExplorePlace

    @State private var knowBeforeExpanded = false
    private var detail: ExploreDetailContent { place.detail }
    private var live: Bool { detail.isPrototyped }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ExploreHeroPhotoCycler(photos: detail.photos, interactive: live)
                    .frame(height: 520 + topAdjust)
                    .overlay {
                        LinearGradient(stops: [
                            .init(color: .clear, location: 0.35),
                            .init(color: .black.opacity(0.66), location: 0.9)
                        ], startPoint: .top, endPoint: .bottom)
                        .allowsHitTesting(false)
                    }
                    .overlay(alignment: .topLeading) { heroText.padding(.top, 308 + topAdjust).allowsHitTesting(false) }
                    .clipped()

                sheet
                    .padding(.top, -32)
                Color.white.frame(height: 110)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: [.top, .bottom])
        .background(Color.white.ignoresSafeArea())
        .overlay(alignment: .top) { topControls }
        .overlay(alignment: .bottom) { bottomBar }
        .preferredColorScheme(.dark)   // light status bar over the photo, as designed
    }

    // MARK: Hero text

    private var heroText: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(detail.heroTag)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ExploreColor.forest)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(Capsule().fill(.white.opacity(0.88)))
            Text(place.name)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .frame(height: 41, alignment: .leading)
                .padding(.top, 8)
            Text(detail.location)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 3)
            Text(detail.rating)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Capsule().fill(.white.opacity(0.22)))
                .padding(.top, 33)
        }
        .padding(.leading, 24)
    }

    // MARK: Fixed controls

    private var topControls: some View {
        HStack {
            Button { dismiss() } label: { ExploreDetailCircle(glyph: .back) }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            Spacer()
            // Share has no prototype connection in Figma.
            ExploreDetailCircle(glyph: .share)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.top, 52 + topAdjust)
        .ignoresSafeArea(edges: .top)
    }

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Rectangle().fill(ExploreColor.detailHairline).frame(height: 1)
            HStack(spacing: 12) {
                ExploreSaveHeart(isOn: store.isSaved(place.id), size: 50) {
                    if live { store.toggleSave(place.id) }
                }
                .allowsHitTesting(live)
                Button {
                    store.open(.schedule(place: place.id, route: detail.routes.first ?? ""))
                } label: {
                    Text("SCHEDULE TREK")
                        .font(.system(size: 14, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Capsule().fill(ExploreColor.schedule))
                }
                .buttonStyle(.plain)
                .allowsHitTesting(live)
            }
            .padding(.horizontal, 24)
            .padding(.top, 13)
            .padding(.bottom, 6)
        }
        .background(Color.white.opacity(0.96).ignoresSafeArea(edges: .bottom))
    }

    // MARK: Sheet

    private var sheet: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let cw = w - 48
            ZStack(alignment: .topLeading) {
                Capsule().fill(ExploreColor.detailGrabber)
                    .frame(width: 37, height: 5)
                    .offset(x: (w - 37) / 2, y: 8)

                label("Trek information", 13, .semibold).offset(x: 24, y: 24)
                stats(cw: cw).offset(y: 48)
                weather.frame(width: cw, height: 116).offset(x: 24, y: 112)

                Text("Trail map").font(.system(size: 22, weight: .bold)).foregroundStyle(ExploreColor.detailInk).offset(x: 24, y: 252)
                label(detail.routeCountText, 14, .semibold)
                    .frame(width: cw, alignment: .trailing).offset(x: 24, y: 258)
                ExploreTrailMapPreview(style: detail.mapStyle, routeCount: detail.routes.count,
                                       onOpen: live ? { openMap(detail.routes.first) } : nil)
                    .frame(width: cw).offset(x: 24, y: 290)
                routeChips.frame(width: w).offset(y: 492)
                label("Sample routes · details on the map", 12, .regular).offset(x: 24, y: 534)

                Text("What to expect now").font(.system(size: 22, weight: .bold)).foregroundStyle(ExploreColor.detailInk).offset(x: 24, y: 574)
                finds.frame(width: w, height: 214).offset(y: 612)
                label("Community reports · sample data", 12, .regular).offset(x: 24, y: 836)

                offlineRow.frame(width: cw, height: 64).offset(x: 24, y: 876)
                difficultyNote.frame(width: cw, height: 56).offset(x: 24, y: 956)
                knowBefore.frame(width: cw).offset(x: 24, y: 1028)
            }
            .frame(width: w, height: 1280, alignment: .topLeading)
        }
        .frame(height: 1280)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous).fill(.white)
        )
    }

    private func label(_ text: String, _ size: CGFloat, _ weight: Font.Weight) -> some View {
        Text(text).font(.system(size: size, weight: weight)).foregroundStyle(ExploreColor.detailMuted)
    }

    private func stats(cw: CGFloat) -> some View {
        let col = cw / 4
        let items: [(String, String, Color)] = [
            (detail.distance, "Distance", ExploreColor.detailInk),
            (detail.time, "Time", ExploreColor.detailInk),
            (detail.climb, detail.climbLabel, ExploreColor.detailInk),
            (detail.level.rawValue, "Level", detail.level.color)
        ]
        return ZStack(alignment: .topLeading) {
            ForEach(1..<4, id: \.self) { i in
                Rectangle().fill(ExploreColor.detailHairline)
                    .frame(width: 1, height: 40)
                    .offset(x: 24 + CGFloat(i) * col, y: 2)
            }
            ForEach(items.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 3) {
                    Text(items[i].0).font(.system(size: 18, weight: .bold)).foregroundStyle(items[i].2)
                    Text(items[i].1).font(.system(size: 12)).foregroundStyle(ExploreColor.detailMuted)
                }
                .offset(x: 24 + CGFloat(i) * col + (i == 0 ? 0 : 12))
            }
        }
    }

    private var weather: some View {
        let days: [(String, String, String, String)] = [
            ("Sat", "wx_rain", "26°", "Showers"), ("Sun", "wx_cloud", "27°", "Cloudy"),
            ("Mon", "wx_sun", "28°", "Clear"), ("Tue", "wx_cloud", "27°", "Cloudy"),
            ("Wed", "wx_rain", "25°", "Showers")
        ]
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(ExploreColor.detailPanel)
            HStack {
                Text("Weather this week").font(.system(size: 12, weight: .semibold))
                Spacer()
                Text("Sample forecast").font(.system(size: 11))
            }
            .foregroundStyle(ExploreColor.detailMuted)
            .padding(.horizontal, 14)
            .offset(y: 10)
            ForEach(days.indices, id: \.self) { i in
                let d = days[i]
                ZStack(alignment: .topLeading) {
                    Text(d.0).font(.system(size: 12, weight: .semibold)).foregroundStyle(ExploreColor.detailInk).offset(y: 30)
                    Image("explore_\(d.1)").resizable().scaledToFit().frame(width: 24, height: 22).offset(y: 48)
                    Text(d.2).font(.system(size: 15, weight: .bold)).foregroundStyle(ExploreColor.detailInk).offset(y: 74)
                    Text(d.3).font(.system(size: 11)).foregroundStyle(ExploreColor.detailMuted).offset(y: 94)
                }
                .offset(x: 14 + CGFloat(i) * 66)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var routeChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Array(detail.routes.enumerated()), id: \.offset) { i, route in
                    let chip = Text(route)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(i == 0 ? .white : ExploreColor.detailInk)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(Capsule().fill(i == 0 ? ExploreColor.forest : .white))
                        .overlay(Capsule().strokeBorder(i == 0 ? .clear : ExploreColor.detailHairline, lineWidth: 1))
                    if live {
                        Button { openMap(route) } label: { chip }.buttonStyle(.plain)
                    } else {
                        chip
                    }
                }
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
        .frame(height: 34)
    }

    private var finds: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                ForEach(detail.finds) { find in
                    ExploreCoverPhoto(hash: find.photo)
                        .frame(width: 250, height: 210)
                        .overlay {
                            LinearGradient(stops: [
                                .init(color: .clear, location: 0.25),
                                .init(color: .black.opacity(0.78), location: 1)
                            ], startPoint: .top, endPoint: .bottom)
                        }
                        .overlay(alignment: .topLeading) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(find.when)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(ExploreColor.forest)
                                    .padding(.horizontal, 10)
                                    .frame(height: 24)
                                    .background(Capsule().fill(.white.opacity(0.88)))
                                    .padding(.leading, -2)
                                Spacer().frame(height: 74)
                                Text(find.title)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(height: 19, alignment: .leading)
                                Text(find.quote)
                                    .font(.system(size: 12.5))
                                    .lineSpacing(2)
                                    .foregroundStyle(.white.opacity(0.92))
                                    .padding(.top, 5)
                                    .frame(width: 222, alignment: .leading)
                            }
                            .padding(.leading, 14)
                            .padding(.top, 12)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 24)
        }
        .scrollIndicators(.hidden)
    }

    private var offlineRow: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white)
            RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(ExploreColor.detailHairline, lineWidth: 1)
            Text("Download for offline").font(.system(size: 15, weight: .semibold)).foregroundStyle(ExploreColor.detailInk).offset(x: 15, y: 11)
            Text("Map, routes and tips").font(.system(size: 12)).foregroundStyle(ExploreColor.detailMuted).offset(x: 15, y: 33)
            HStack {
                Spacer()
                Button { store.open(.downloads) } label: {
                    Text("Download")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ExploreColor.forest)
                        .frame(width: 84, height: 36)
                        .background(Capsule().fill(ExploreColor.downloadFill))
                }
                .buttonStyle(.plain)
                .allowsHitTesting(live)
            }
            .padding(.trailing, 13)
            .offset(y: 13)
        }
    }

    private var difficultyNote: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(ExploreColor.detailPanel)
            Image("explore_info_ellipse").resizable().frame(width: 18, height: 18)
                .overlay(Text("i").font(.system(size: 12, weight: .bold)).foregroundStyle(ExploreColor.detailMuted))
                .offset(x: 14, y: 19)
            Text("Difficulty is community-based: it reflects how people who completed this trek rated it.")
                .font(.system(size: 12.5))
                .lineSpacing(2)
                .foregroundStyle(ExploreColor.detailNote)
                .frame(width: 290, alignment: .leading)
                .offset(x: 42, y: 10)
        }
        .accessibilityElement(children: .combine)
    }

    private var knowBefore: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                if live { withAnimation(.easeInOut(duration: 0.25)) { knowBeforeExpanded.toggle() } }
            } label: {
                ZStack(alignment: .topLeading) {
                    Color.clear
                    Text("Know before you go").font(.system(size: 16, weight: .bold)).offset(x: 16, y: 11)
                    Text("Optional · 2 safety notes").font(.system(size: 12)).offset(x: 16, y: 34)
                    HStack {
                        Spacer()
                        Image("explore_kb_chevron").resizable().frame(width: 14, height: 8)
                    }
                    .padding(.trailing, 19)
                    .offset(y: 25)
                }
                .frame(height: 60)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .allowsHitTesting(live)
            .accessibilityValue(knowBeforeExpanded ? "Expanded" : "Collapsed")

            if knowBeforeExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    alert("Alert 1").padding(.top, 6)
                    alert("Alert 2").padding(.top, 18)
                }
                .padding(.leading, 16)
                .frame(height: 132, alignment: .top)
                .transition(.opacity)
            }
        }
        .foregroundStyle(ExploreColor.knowBeforeText)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(ExploreColor.knowBeforeFill))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func alert(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 14, weight: .semibold))
            Text("Detail · sample alert").font(.system(size: 12))
        }
    }

    private func openMap(_ route: String?) {
        store.open(.trailMap(place: place.id, route: route ?? ""))
    }
}

// MARK: - Photo cycler ("Photo cycler / <place>")

/// Cycles through the photos every 3.2 s with a 0.9 s crossfade. On prototyped
/// screens, 64 pt tap zones on the left/right edges go to the previous/next photo.
struct ExploreHeroPhotoCycler: View {
    let photos: [String]
    let interactive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    @State private var epoch = 0

    var body: some View {
        ZStack {
            ExploreColor.heroFallback
            ForEach(photos.indices, id: \.self) { i in
                ExploreCoverPhoto(hash: photos[i]).opacity(i == index ? 1 : 0)
            }
            if interactive, photos.count > 1 {
                HStack {
                    Color.clear.frame(width: 64).contentShape(Rectangle()).onTapGesture { step(-1) }
                    Spacer()
                    Color.clear.frame(width: 64).contentShape(Rectangle()).onTapGesture { step(1) }
                }
            }
        }
        .task(id: epoch) {
            guard photos.count > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3.2))
                if Task.isCancelled { break }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.9)) { index = (index + 1) % photos.count }
            }
        }
        .accessibilityHidden(true)
    }

    private func step(_ delta: Int) {
        withAnimation(.easeInOut(duration: 0.35)) { index = (index + delta + photos.count) % photos.count }
        epoch += 1
    }
}
