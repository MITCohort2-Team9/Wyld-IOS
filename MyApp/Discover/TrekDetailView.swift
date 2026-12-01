import SwiftUI

/// Trail page opened from a Discover card (Figma DW/03 · recording 0:10–0:22).
///
/// - The card zooms into a full-bleed hero; a white sheet with a grabber overlaps it.
/// - Scrolling: the hero moves at half speed (parallax) and stretches when pulled down;
///   back / share stay pinned; a thin glass header fades in once the hero is gone.
/// - Fixed bottom bar: save heart + SCHEDULE TREK, which opens the schedule sheet.
struct TrekDetailView: View {
    let trek: Trek

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var scrollY: CGFloat = 0
    @State private var selectedRoute = 0
    @State private var showSafety = false
    @State private var download: DownloadState = .idle
    @State private var showSchedule = false
    @State private var showMap = false
    @State private var issued: ScheduledTrek?
    @State private var pendingIssue: ScheduledTrek?
    @State private var heroPhoto = 0
    @State private var heroProgress: CGFloat = 0
    @State private var safeTop: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let heroHeight: CGFloat = 520
    private let sheetOverlap: CGFloat = 32
    private let margin: CGFloat = 24
    private let photoDuration: Double = 3.2
    private let crossfade: Double = 0.9

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(spacing: 0) {
                    heroBlock
                    sheet
                        .padding(.top, -sheetOverlap)
                }
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top
            } action: { _, newValue in
                scrollY = newValue
            }
            topControls
        }
        .background(Color.wyld.background)
        .ignoresSafeArea(edges: .top)
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { safeTop = $0 }
        .task(id: HeroTimerKey(active: heroIsVisible, photo: heroPhoto)) { await runHeroTimer() }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showSchedule, onDismiss: {
            if let pendingIssue { issued = pendingIssue; self.pendingIssue = nil }
        }) {
            ScheduleSheet(trek: trek, initialRoute: selectedRoute) { scheduled in
                appState.schedule(scheduled)
                pendingIssue = scheduled
                showSchedule = false
            }
        }
        .fullScreenCover(item: $issued) { pass in
            PassIssuedView(scheduled: pass) {
                issued = nil
            } onViewInJourney: {
                issued = nil
                appState.journeySegment = .scheduled
                appState.tab = .myJourney
                dismiss()
            }
        }
        .sheet(isPresented: $showMap) {
            TrailMapSheet(trek: trek, selectedRoute: $selectedRoute)
        }
    }

    // MARK: Hero

    /// Full-bleed hero that runs under the status bar to the top corners of the phone.
    /// Scrolling up moves the photo at half speed (parallax); pulling down stretches it from the top.
    /// Tap the left third → previous photo, right third → next photo (same as the Discover card).
    private var heroBlock: some View {
        let pull = max(0, -scrollY)
        let photoOffset = scrollY < 0 ? scrollY : scrollY * 0.5
        let photos = trek.photo.imageNames
        return GeometryReader { geo in
            ZStack(alignment: .bottomLeading) {
                ZStack {
                    ForEach(Array(photos.enumerated()), id: \.offset) { i, name in
                        TrekPhotoView(imageName: name)
                            .opacity(i == heroPhoto ? 1 : 0)
                    }
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.4), location: 0),
                            .init(color: .clear, location: 0.25),
                            .init(color: .clear, location: 0.5),
                            .init(color: .black.opacity(0.6), location: 1),
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                }
                .frame(width: geo.size.width, height: heroHeight + pull)
                .clipped()
                .offset(y: photoOffset)
                .frame(height: heroHeight, alignment: .top)

                heroText
            }
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { location in
                let w = geo.size.width
                if location.x < w / 3 { showHeroPhoto(heroPhoto - 1) }
                else if location.x > w * 2 / 3 { showHeroPhoto(heroPhoto + 1) }
            }
            .overlay(alignment: .top) {
                StoryProgressBar(count: photos.count, index: heroPhoto, progress: heroProgress)
                    .padding(.horizontal, margin)
                    .padding(.top, safeTop + 8 + 40 + 12)
                    .offset(y: photoOffset)
                    .opacity(heroTextOpacity)
            }
        }
        .frame(height: heroHeight)
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Next photo") { showHeroPhoto(heroPhoto + 1) }
        .accessibilityAction(named: "Previous photo") { showHeroPhoto(heroPhoto - 1) }
    }

    private var heroTextOpacity: Double { 1 - Double(min(1, max(0, scrollY) / 260)) }

    /// Auto-advance runs only while the hero is on screen.
    private var heroIsVisible: Bool { scrollY < heroHeight - sheetOverlap }

    /// Tap → change photo; the timer restarts because the task is keyed on the photo index.
    private func showHeroPhoto(_ i: Int) {
        let n = trek.photo.imageNames.count
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { heroProgress = 0 }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) { heroPhoto = (i + n) % n }
    }

    /// Same cycler as the Discover card: fill the bar for 3.2 s, then crossfade (0.9 s) to the next photo.
    private func runHeroTimer() async {
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { heroProgress = 0 }
        guard heroIsVisible else { return }
        try? await Task.sleep(for: .milliseconds(30))
        guard !Task.isCancelled else { return }
        withAnimation(.linear(duration: photoDuration)) { heroProgress = 1 }
        try? await Task.sleep(for: .seconds(photoDuration))
        guard !Task.isCancelled else { return }
        withAnimation(.easeInOut(duration: crossfade)) {
            heroPhoto = (heroPhoto + 1) % trek.photo.imageNames.count
        }
    }

    private struct HeroTimerKey: Hashable {
        let active: Bool
        let photo: Int
    }

    /// Tag · title · place · rating, sitting just above the sheet (Figma DW/03 spacing).
    private var heroText: some View {
        VStack(alignment: .leading, spacing: 6) {
            PhotoTagPill(text: trek.tag)
            VStack(alignment: .leading, spacing: 4) {
                Text(trek.name)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.wyld.textOnPhoto)
                Text(trek.location)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.wyld.textOnPhotoSecondary)
                PhotoStatPill(text: trek.ratingLabel)
            }
        }
        .padding(.horizontal, margin)
        .padding(.bottom, sheetOverlap + 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(heroTextOpacity)
        .allowsHitTesting(false)
    }

    private var topControls: some View {
        let headerOpacity = Double(min(1, max(0, (scrollY - (heroHeight - 160)) / 60)))
        return ZStack {
            Rectangle().fill(.regularMaterial)
                .frame(height: safeTop + 56)
                .opacity(headerOpacity)
                .overlay(alignment: .bottom) {
                    Text(trek.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .padding(.bottom, 18)
                        .opacity(headerOpacity)
                        .frame(height: 56, alignment: .bottom)
                }
            HStack {
                GlassCircleButton(systemImage: WYLDIcon.back.sfSymbol) { dismiss() }
                    .accessibilityLabel("Back")
                Spacer()
                ShareLink(item: "\(trek.name) — \(trek.location) on WYLD") {
                    Image(systemName: WYLDIcon.share.sfSymbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .frame(width: 40, height: 40)
                }
                .glassEffect(.regular.interactive(), in: .circle)
            }
            .padding(.horizontal, 16)
            .padding(.top, safeTop + 8)
            .frame(maxHeight: safeTop + 56, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // MARK: Sheet content

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            trekInfo.padding(.top, 24)
            weather.padding(.top, 26)
            trailMap.padding(.top, 24)
            expectNow.padding(.top, 26)
            offlineCard.padding(.top, 26)
            difficultyNote.padding(.top, 16)
            knowBeforeYouGo.padding(.top, 16)
        }
        .padding(.horizontal, margin)
        .padding(.bottom, 40)
        .overlay(alignment: .top) {
            Capsule().fill(Color.wyld.grabber)
                .frame(width: 37, height: 5)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.wyld.background,
            in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
        )
    }

    private var trekInfo: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trek information")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.textSecondary)
            HStack(spacing: 0) {
                TrekStatBlock(value: trek.distanceLabel, label: "Distance")
                divider
                TrekStatBlock(value: trek.durationLabel, label: "Time").padding(.leading, 12)
                divider
                TrekStatBlock(value: trek.climbValue, label: trek.climbLabel).padding(.leading, 12)
                divider
                TrekStatBlock(value: trek.difficulty, label: "Level", valueColor: Color.wyld.difficulty(trek.difficulty)).padding(.leading, 12)
            }
        }
    }

    private var divider: some View {
        Rectangle().fill(Color.wyld.separator).frame(width: 1, height: 40)
    }

    private var weather: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weather this week").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
                Spacer()
                Text("Sample forecast").font(.system(size: 11)).foregroundStyle(Color.wyld.textSecondary)
            }
            HStack {
                ForEach(Trek.sampleForecast, id: \.self) { day in
                    VStack(spacing: 6) {
                        Text(day.day).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
                        Image(day.icon.rawValue)
                            .renderingMode(.original)
                            .resizable().scaledToFit()
                            .frame(width: 24, height: 22)
                        Text("\(day.temp)°").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.wyld.textPrimary)
                        Text(day.label).font(.system(size: 11)).foregroundStyle(Color.wyld.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 116)
        .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var trailMap: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Trail map").font(.system(size: 22, weight: .bold)).foregroundStyle(Color.wyld.textPrimary)
                Spacer()
                Text("\(trek.routes.count) routes").font(.system(size: 13)).foregroundStyle(Color.wyld.textSecondary)
            }
            TrailMapPreview(routeCount: trek.routes.count, selected: selectedRoute, seed: trek.mapSeed)
                .frame(height: 190)
                .padding(.top, 12)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    Button { showMap = true } label: {
                        Text("Open map")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.wyld.forestMid)
                            .padding(.horizontal, 16).frame(height: 36)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(PressScaleStyle())
                    .padding(12)
                }
                .onTapGesture { showMap = true }

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, route in
                        RouteChip(title: route, isSelected: i == selectedRoute) {
                            withAnimation(.snappy) { selectedRoute = i }
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
            .padding(.top, 12)

            Text("Sample routes · details on the map")
                .font(.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                .padding(.top, 8)
        }
    }

    private var expectNow: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("What to expect now").font(.system(size: 22, weight: .bold)).foregroundStyle(Color.wyld.textPrimary)
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(Array(trek.finds.enumerated()), id: \.offset) { i, find in
                        FindCard(find: find, imageName: trek.findImageName(i))
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .padding(.horizontal, -margin)
            .padding(.top, 12)
            Text("Community reports · sample data")
                .font(.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                .padding(.top, 10)
        }
    }

    private var offlineCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Download for offline").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
                Text("Map, routes and tips").font(.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
            }
            Spacer()
            Button(action: startDownload) {
                Group {
                    switch download {
                    case .idle: Text("Download")
                    case .running: ProgressView().tint(Color.wyld.forest)
                    case .done: Label("Saved", systemImage: "checkmark")
                    }
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.wyld.forest)
                .padding(.horizontal, 14).frame(height: 34)
                .background(Color.wyld.forestTint, in: Capsule())
                .contentTransition(.opacity)
            }
            .buttonStyle(PressScaleStyle())
            .disabled(download != .idle)
        }
        .padding(.horizontal, 14)
        .frame(height: 64)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.wyld.separator))
        .sensoryFeedback(.success, trigger: download == .done)
    }

    private var difficultyNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle").foregroundStyle(Color.wyld.textTertiary)
            Text("Difficulty is community-based: it reflects how people who completed this trek rated it.")
                .font(.system(size: 12)).foregroundStyle(Color.wyld.textTertiary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var knowBeforeYouGo: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.spring(duration: 0.35, bounce: 0.1)) { showSafety.toggle() }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Know before you go").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.wyld.alertText)
                        Text("Optional · \(trek.safetyNotes.count) safety notes").font(.system(size: 12)).foregroundStyle(Color.wyld.alertText.opacity(0.8))
                    }
                    Spacer()
                    Image(systemName: WYLDIcon.chevronDown.sfSymbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.wyld.alertText)
                        .rotationEffect(.degrees(showSafety ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showSafety ? "Expanded" : "Collapsed")

            if showSafety {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(trek.safetyNotes, id: \.self) { note in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(note.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.wyld.alertText)
                            Text(note.detail).font(.system(size: 12)).foregroundStyle(Color.wyld.alertText.opacity(0.8))
                        }
                    }
                }
                .padding(.top, 16)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16)
        .background(Color.wyld.alertBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .clipped()
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            SaveHeartButton(isSaved: appState.isSaved(trek), size: 52) { appState.toggleSaved(trek) }
            PrimaryCapsuleButton(title: "SCHEDULE TREK") { showSchedule = true }
        }
        .padding(.horizontal, margin)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .background(
            LinearGradient(colors: [Color.wyld.background.opacity(0), Color.wyld.background], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        )
    }

    // MARK: Download (simulated until offline packs exist)

    enum DownloadState { case idle, running, done }

    private func startDownload() {
        withAnimation { download = .running }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation { download = .done }
        }
    }
}

// MARK: - Small pieces

struct RouteChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? Color.white : Color.wyld.textPrimary)
                .padding(.horizontal, 14).frame(height: 36)
                .background {
                    if isSelected { Capsule().fill(Color.wyld.forest) }
                    else { Capsule().stroke(Color.wyld.separator) }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "What to expect now" card. Uses a tinted placeholder + symbol until community photos are uploaded.
struct FindCard: View {
    let find: CommunityFind
    let imageName: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if trekImageExists(imageName) {
                TrekPhotoView(imageName: imageName)
            } else {
                LinearGradient(colors: [Color.wyld.forestMid, Color.wyld.photoPlaceholder], startPoint: .topTrailing, endPoint: .bottomLeading)
                Image(systemName: find.symbol)
                    .font(.system(size: 54))
                    .foregroundStyle(.white.opacity(0.18))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
        }
        .overlay(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                Text(find.when)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .padding(.horizontal, 8).frame(height: 24)
                    .background(Color.wyld.tagOnPhoto, in: Capsule())
                    .padding(12)
                Spacer(minLength: 0)
                // Name sits ~100 pt above the bottom edge; quote 14 pt below it.
                VStack(alignment: .leading, spacing: 14) {
                    Text(find.name).font(.system(size: 16, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                    Text(find.quote).font(.system(size: 12.5)).foregroundStyle(.white.opacity(0.85)).lineLimit(2)
                }
                .padding(.horizontal, 14)
                .frame(height: 100, alignment: .top)
            }
        }
        .frame(width: 250, height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { TrekDetailView(trek: Trek.all[2]) }
        .environment(AppState())
}
