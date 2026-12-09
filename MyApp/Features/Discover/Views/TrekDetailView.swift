import SwiftUI

// The trail page opened from a Discover card (Figma DW/03): photo hero, trek details,
// and a fixed bottom bar with the heart and SCHEDULE TREK.
struct TrekDetailView: View {
    let trek: Trek

    // Opens on the photo the Discover card was showing.
    init(trek: Trek, startPhoto: Int = 0) {
        self.trek = trek
        _heroPhoto = State(initialValue: max(0, min(startPhoto, trek.photo.imageNames.count - 1)))
    }

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    // How far the page has scrolled (drives the hero and header).
    @State private var scrollY: CGFloat = 0
    // Route picked on the map; passed on to the Schedule sheet.
    @State private var selectedRoute = 0
    @State private var download: DownloadState = .idle
    // Sheets and covers opened from this page.
    @State private var showSchedule = false
    @State private var showMap = false
    @State private var issued: TrekPlan?
    // A pass scheduled in the sheet waits here until the sheet has closed.
    @State private var pendingIssue: TrekPlan?
    // Full-screen photos or finds.
    @State private var story: StoryLaunch?
    // Hero photo and its progress bar. Kept in the view because they animate together.
    @State private var heroPhoto = 0
    @State private var heroProgress: CGFloat = 0
    @State private var safeTop: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Layout sizes and photo timing from Figma.
    private let heroHeight: CGFloat = 520
    private let sheetOverlap: CGFloat = 32
    private let margin: CGFloat = 24
    private let photoDuration: Double = 3.2
    private let crossfade: Double = 0.9
    // Inner padding of every card on the sheet (weather, offline, notes).
    private let cardPadding: CGFloat = 16
    // Story bars sit right under the status bar; the buttons go below them, as on Instagram.
    private var barTop: CGFloat { safeTop + 6 }
    private var controlsTop: CGFloat { barTop + 3 + 10 }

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
        .fullScreenCover(isPresented: $showMap) {
            TrailMapSheet(trek: trek, selectedRoute: $selectedRoute)
        }
        .fullScreenCover(item: $story) { launch in
            PhotoStoryViewer(trek: trek, items: launch.items, start: launch.start)
        }
        #if DEBUG
        .task { try? await Task.sleep(for: .seconds(1)); debugOpen() }
        #endif
    }

    #if DEBUG
    private func debugOpen() {
        switch DebugLaunch.screen {
        case "schedule": showSchedule = true
        case "trailMap": showMap = true
        case "ticket":
            issued = TrekPlan(trek: trek, route: trek.routes[0], date: .now.addingTimeInterval(86_400 * 4), startTime: "6:30 AM",
                              meetPoint: trek.meetPoint, crewLabel: "You + 3", serial: appState.nextSerial())
        default: break
        }
    }
    #endif

    // Opens the photos full screen at the one showing.
    private func openPhotos() {
        story = StoryLaunch(items: trek.photoStories, start: heroPhoto)
    }

    // Opens a "What to expect now" find full screen.
    private func openFind(_ i: Int) {
        story = StoryLaunch(items: trek.findStories, start: i)
    }

    // Full-width photo at the top. It scrolls at half speed and stretches when pulled down.
    // Tap it to see the photos full screen.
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
            .onTapGesture { openPhotos() }
            .overlay(alignment: .top) {
                StoryProgressBar(count: photos.count, index: heroPhoto, progress: heroProgress)
                    .padding(.horizontal, 12)
                    .padding(.top, barTop)
                    .offset(y: photoOffset)
                    .opacity(heroTextOpacity)
            }
        }
        .frame(height: heroHeight)
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "View photos full screen") { openPhotos() }
        .accessibilityAction(named: "Next photo") { showHeroPhoto(heroPhoto + 1) }
        .accessibilityAction(named: "Previous photo") { showHeroPhoto(heroPhoto - 1) }
    }

    private var heroTextOpacity: Double { 1 - Double(min(1, max(0, scrollY) / 260)) }

    // Auto-advance runs only while the hero is on screen.
    private var heroIsVisible: Bool { scrollY < heroHeight - sheetOverlap }

    // Tap → change photo; the timer restarts because the task is keyed on the photo index.
    private func showHeroPhoto(_ i: Int) {
        let n = trek.photo.imageNames.count
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { heroProgress = 0 }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) { heroPhoto = (i + n) % n }
    }

    // Same cycler as the Discover card: fill the bar for 3.2 s, then crossfade (0.9 s) to the next photo.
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

    // The hero timer restarts when either of these changes.
    private struct HeroTimerKey: Hashable {
        let active: Bool
        let photo: Int
    }

    // Tag · title · place · rating, sitting just above the sheet (Figma DW/03 spacing).
    private var heroText: some View {
        VStack(alignment: .leading, spacing: 6) {
            PhotoTagPill(text: trek.tag)
            VStack(alignment: .leading, spacing: 4) {
                Text(trek.name)
                    .font(WyldType.display(38, relativeTo: .largeTitle))
                    .foregroundStyle(Color.wyld.textOnPhoto)
                HStack(alignment: .center) {
                    Text(trek.location)
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(Color.wyld.textOnPhotoSecondary)
                    Spacer(minLength: 8)
                    PhotoStatPill(text: trek.ratingLabel)
                }
            }
        }
        .padding(.horizontal, margin)
        .padding(.bottom, sheetOverlap + 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(heroTextOpacity)
        .allowsHitTesting(false)
    }

    // Back and share buttons, plus the small header that fades in after the hero.
    private var topControls: some View {
        let headerOpacity = Double(min(1, max(0, (scrollY - (heroHeight - 160)) / 60)))
        return ZStack {
            Rectangle().fill(.regularMaterial)
                .frame(height: controlsTop + 48)
                .opacity(headerOpacity)
                .overlay(alignment: .bottom) {
                    Text(trek.name)
                        .font(NewspaperFont.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .padding(.bottom, 18)
                        .opacity(headerOpacity)
                        .frame(height: 48, alignment: .bottom)
                }
            HStack {
                PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol) { dismiss() }
                    .accessibilityLabel("Back")
                Spacer()
                ShareLink(item: "\(trek.name) — \(trek.location) on WYLD") {
                    Image(systemName: WYLDIcon.share.sfSymbol)
                        .font(NewspaperFont.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .frame(width: 40, height: 40)
                }
                .glassEffect(.regular.interactive(), in: .circle)
            }
            .padding(.horizontal, 16)
            .padding(.top, controlsTop)
            .frame(maxHeight: controlsTop + 48, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    // The white sheet with all the trek sections.
    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            trekInfo.padding(.top, 28)
            weather.padding(.top, 24)
            trailMap.padding(.top, 24)
            expectNow.padding(.top, 24)
            knowBeforeYouGo.padding(.top, 24)
            offlineCard.padding(.top, 24)
            difficultyNote.padding(.top, 12)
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

    // Distance, time, climb and level.
    private var trekInfo: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trek information")
                .font(WyldType.display(26, relativeTo: .title2))
                .foregroundStyle(Color.wyld.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 4)
            HStack(spacing: 0) {
                TrekStatBlock(value: trek.distanceLabel, label: trek.facts.isMapped ? "One way" : "Distance")
                divider
                TrekStatBlock(value: trek.durationLabel, label: trek.facts.durationText.contains("one way") ? "Time, one way" : "Time, return").padding(.leading, 12)
                divider
                TrekStatBlock(value: trek.climbValue, label: trek.climbLabel).padding(.leading, 12)
                divider
                TrekStatBlock(value: trek.difficulty, label: "Level", valueColor: Color.wyld.difficulty(trek.difficulty)).padding(.leading, 12)
            }
            VStack(alignment: .leading, spacing: 10) {
                infoLine("mappin.and.ellipse", "Start", trek.facts.startingPoint)
                if let name = trek.facts.highPointName, let m = trek.facts.highPointMeters {
                    infoLine("mountain.2", "High point", "\(name), \(m.formatted()) m")
                }
                infoLine("calendar", "Best season", trek.facts.bestSeason)
                infoLine("car", "Getting there", "\(trek.facts.access) \(trek.facts.roadLabel) by road.")
            }
            .padding(.top, 14)
        }
    }

    // One fact with a symbol and a small label.
    private func infoLine(_ symbol: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .font(NewspaperFont.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.forestMid)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(NewspaperFont.system(size: 12, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
                Text(value).font(NewspaperFont.system(size: 14)).foregroundStyle(Color.wyld.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // Thin line between the stats.
    private var divider: some View {
        Rectangle().fill(Color.wyld.separator).frame(width: 1, height: 40)
    }

    // What the weather is usually like this month (long-term average, not a forecast).
    private var weather: some View {
        let typical = Trek.typicalWeather()
        let month = Date.now.formatted(.dateTime.month(.wide))
        return HStack(spacing: 14) {
            Image(typical.icon.rawValue)
                .renderingMode(.original)
                .resizable().scaledToFit()
                .frame(width: 34, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text("Usually in \(month)").font(NewspaperFont.system(size: 13, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
                Text("\(typical.high)° · \(typical.label)").font(NewspaperFont.system(size: 17, weight: .bold)).foregroundStyle(Color.wyld.textPrimary)
                Text("Average daytime high near Pune; hilltops are a few degrees cooler. Check the forecast before you go.")
                    .font(NewspaperFont.system(size: 11)).foregroundStyle(Color.wyld.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(cardPadding)
        .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // Map preview with a Full screen button; the routes are chosen inside the full-screen map.
    private var trailMap: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Trail map").font(WyldType.display(26, relativeTo: .title2)).foregroundStyle(Color.wyld.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(trek.facts.isMapped ? trek.facts.routeName : "No mapped route").font(NewspaperFont.system(size: 13)).foregroundStyle(Color.wyld.textSecondary)
            }
            TrailMapView(trek: trek, selectedRoute: selectedRoute, onTapFind: openFind)
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .onTapGesture { showMap = true }
                .overlay(alignment: .bottomTrailing) {
                    Button { showMap = true } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(NewspaperFont.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.wyld.textPrimary)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .padding(10)
                    .accessibilityLabel("Full screen map")
                }
                .padding(.top, 12)
        }
    }

    // "What to expect now": community finds.
    private var expectNow: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("What to expect now").font(WyldType.display(26, relativeTo: .title2)).foregroundStyle(Color.wyld.textPrimary)
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(Array(trek.finds.enumerated()), id: \.offset) { i, find in
                        Button { openFind(i) } label: {
                            FindCard(find: find, imageName: trek.findImageName(i))
                        }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityHint("Opens the photo full screen with where it was seen")
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .padding(.horizontal, -margin)
            .padding(.top, 12)
            Text("Posts from the WYLD community")
                .font(NewspaperFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                .padding(.top, 10)
        }
    }

    // Download for offline use (simulated).
    private var offlineCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Download for offline").font(NewspaperFont.system(size: 15, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
                Text("Map, routes and tips").font(NewspaperFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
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
                .font(NewspaperFont.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.wyld.forest)
                .padding(.horizontal, 14).frame(height: 34)
                .background(Color.wyld.forestTint, in: Capsule())
                .contentTransition(.opacity)
            }
            .buttonStyle(PressScaleStyle())
            .disabled(download != .idle)
        }
        .padding(cardPadding)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.wyld.separator))
        .sensoryFeedback(.success, trigger: download == .done)
    }

    // Note about how difficulty is rated.
    private var difficultyNote: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle").foregroundStyle(Color.wyld.textTertiary)
            Text("Difficulty is community-based: it reflects how people who completed this trek rated it.")
                .font(NewspaperFont.system(size: 12)).foregroundStyle(Color.wyld.textTertiary)
        }
        .padding(cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // "Before you set out": the safety notes, always open and set apart so they get read.
    private var knowBeforeYouGo: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(NewspaperFont.system(size: 22))
                    .foregroundStyle(Color.wyld.alertText)
                    .frame(width: 44, height: 44)
                    .background(Color.wyld.alertText.opacity(0.12), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Before you set out")
                        .font(WyldType.display(24, relativeTo: .title2))
                        .foregroundStyle(Color.wyld.alertText)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(trek.safetyNotes.count) safety note\(trek.safetyNotes.count == 1 ? "" : "s") for this trail · read before you start")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(Color.wyld.alertText.opacity(0.8))
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(trek.safetyNotes.enumerated()), id: \.element) { i, note in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i + 1)")
                            .font(NewspaperFont.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.wyld.alertBackground)
                            .frame(width: 24, height: 24)
                            .background(Color.wyld.alertText, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(note.title)
                                .font(NewspaperFont.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.wyld.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(note.detail)
                                .font(NewspaperFont.system(size: 13))
                                .foregroundStyle(Color.wyld.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                    if i < trek.safetyNotes.count - 1 {
                        Rectangle().fill(Color.wyld.alertText.opacity(0.18)).frame(height: 1).padding(.leading, 36)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.top, 14)
        }
        .padding(cardPadding)
        .background(Color.wyld.alertBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.wyld.alertText.opacity(0.35), lineWidth: 1))
    }

    // Heart and SCHEDULE TREK.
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

    // Offline download: not started, in progress, done.
    enum DownloadState { case idle, running, done }

    // Pretends to download for a moment (no offline packs yet).
    private func startDownload() {
        withAnimation { download = .running }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation { download = .done }
        }
    }
}

#Preview {
    NavigationStack { TrekDetailView(trek: Trek.all[2]) }
        .environment(AppState())
        .environment(UserProfile())
}
