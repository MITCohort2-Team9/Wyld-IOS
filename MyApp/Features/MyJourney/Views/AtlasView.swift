import SwiftUI
import MapKit

// The Atlas: a real map of your treks and of everything you've logged on them.
// Each find is a photo pin ringed in its rarity colour (from public biodiversity
// records); treks you've completed are labelled and open their card.
struct AtlasView: View {
    let tickets: [CompletedTrek]
    let onOpenCard: (String) -> Void
    // Stamps moved here from the My Journey header (the profile avatar took its place).
    var onOpenStamps: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(AppEnvironment.self) private var env
    @State private var camera: MapCameraPosition = .automatic
    @State private var filter: Filter = .all
    @State private var selectedID: UUID?
    @State private var exportURL: URL?

    enum Filter: Hashable {
        case all, notable
        case group(NatureGroup)
        var title: String {
            switch self {
            case .all: "All"
            case .notable: "Notable"
            case .group(let g): g.rawValue
            }
        }
    }

    private var finds: [Finding] {
        env.store.findings.filter { $0.coordinate != nil }.sorted { $0.capturedAt > $1.capturedAt }
    }

    private var shown: [Finding] {
        finds.filter { f in
            switch filter {
            case .all: true
            case .notable: f.natureCheck?.isNotable == true
            case .group(let g): f.natureCategory?.group == g
            }
        }
    }

    private var selected: Finding? { selectedID.flatMap { id in finds.first { $0.id == id } } }

    private var visits: [(ticket: CompletedTrek, coordinate: CLLocationCoordinate2D)] {
        tickets.compactMap { t in
            let id = t.record?.trail.id ?? t.findsTrekID
            guard let start = TrekCatalog.facts(id)?.route.first else { return nil }
            return (t, start.clCoordinate)
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            map.ignoresSafeArea()

            LinearGradient(colors: [Color(hex: 0x07090E, opacity: 0.55), Color(hex: 0x07090E, opacity: 0)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 200)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 10) {
                topBar
                filters
                Spacer(minLength: 0)
                if let selected {
                    FindDetailCard(finding: selected, photo: env.store.photo(named: selected.photoFileName),
                                   trailName: env.trails.trail(id: selected.trailID)?.destination) {
                        selectedID = nil
                    }
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    summary
                        .padding(.horizontal, 16)
                        .transition(.opacity)
                }
            }
            .padding(.bottom, 8)
        }
        .animation(.snappy, value: selectedID)
        .animation(.snappy, value: filter)
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
        .onAppear {
            fitAll()
            #if DEBUG
            if DebugLaunch.query == "select", let f = finds.first(where: { $0.natureCheck?.isNotable == true }) ?? finds.first { select(f) }
            #endif
        }
        .task { await env.nature.checkPending() }
        .sensoryFeedback(.selection, trigger: selectedID)
    }

    // MARK: Map

    private var map: some View {
        Map(position: $camera) {
            ForEach(visits, id: \.ticket.id) { visit in
                Annotation(visit.ticket.name, coordinate: visit.coordinate, anchor: .center) {
                    visitPin(visit.ticket)
                }
                .annotationTitles(.hidden)
            }
            ForEach(shown) { finding in
                if let c = finding.coordinate {
                    Annotation(finding.displayName, coordinate: c.clCoordinate, anchor: .bottom) {
                        LoggedFindPin(photo: env.store.photo(named: finding.photoFileName),
                                      symbol: finding.natureCategory?.systemImage ?? "camera.fill",
                                      rarity: finding.rarity,
                                      isNotable: finding.natureCheck?.isNotable == true,
                                      isSelected: finding.id == selectedID)
                            .onTapGesture { select(finding) }
                            .accessibilityLabel("\(finding.displayName)\(finding.rarity.map { ", \($0.rawValue)" } ?? "")")
                            .accessibilityAddTraits(.isButton)
                    }
                    .annotationTitles(.hidden)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
    }

    // A completed trek: a small diamond in its card's rarity colour, under the finds.
    // Tapping opens its card.
    private func visitPin(_ ticket: CompletedTrek) -> some View {
        Button { onOpenCard(ticket.id) } label: {
            Image(systemName: "diamond.fill")
                .font(AppFont.system(size: 9))
                .foregroundStyle(ticket.rarity.color)
                .frame(width: 22, height: 22)
                .background(Color(hex: 0x0B0D10, opacity: 0.88), in: Circle())
                .overlay(Circle().stroke(ticket.rarity.color, lineWidth: 2))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("\(ticket.name), \(ticket.rarity.rawValue) card")
        .accessibilityHint("Shows this ticket in Completed")
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack(spacing: 12) {
            PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol) { dismiss() }
                .accessibilityLabel("Back")
            VStack(alignment: .leading, spacing: 0) {
                Text("Your map").font(AppFont.system(size: 16, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
                Text(statsLine).font(AppFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .glassEffect(.regular, in: .capsule)
            Spacer()
            if let onOpenStamps {
                PhotoGlassButton(systemImage: "square.dashed", action: onOpenStamps)
                    .accessibilityLabel("Stamps")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var statsLine: String {
        let species = Set(finds.compactMap(\.scientificName)).count
        let notable = finds.filter { $0.natureCheck?.isNotable == true }.count
        var parts = ["\(finds.count) \(finds.count == 1 ? "find" : "finds")", "\(species) species"]
        if notable > 0 { parts.append("\(notable) notable") }
        return parts.joined(separator: " · ")
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach([Filter.all] + NatureGroup.allCases.map(Filter.group) + [Filter.notable], id: \.self) { f in
                    ChoiceChip(title: f.title, isSelected: filter == f) {
                        filter = f
                        selectedID = nil
                    }
                }
            }
            .padding(.vertical, 1)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
    }

    // Legend, what the finds are for, and sharing them as records.
    private var summary: some View {
        VStack(alignment: .leading, spacing: 10) {
            if finds.isEmpty {
                Text("Your finds will appear here")
                    .font(AppFont.system(size: 17, weight: .bold)).foregroundStyle(Color.wyld.textPrimary)
                Text("Photograph birds, frogs, flowers, rocks or springs on a trek. Each one is placed where you saw it and ringed in how rare it is here.")
                    .font(AppFont.system(size: 13)).foregroundStyle(Color.wyld.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(spacing: 6) {
                    ForEach(SightingRarity.allCases, id: \.self) { r in
                        HStack(spacing: 4) {
                            Circle().fill(r.color).overlay(Circle().stroke(r.edge, lineWidth: 0.75)).frame(width: 9, height: 9)
                            Text(r.rawValue).font(AppFont.system(size: 11, weight: .medium)).foregroundStyle(Color.wyld.textSecondary)
                        }
                    }
                }
                Text("Rarity comes from how many published records exist within \(NatureCheck.radiusKm) km. Your photos with a place and date are the kind of records researchers use.")
                    .font(AppFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let exportURL {
                    ShareLink(item: exportURL, subject: Text("WYLD field records"),
                              message: Text("My nature records from WYLD treks (Darwin Core CSV).")) {
                        Label("Share your records", systemImage: "square.and.arrow.up")
                            .font(AppFont.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.wyld.textPrimary)
                            .frame(maxWidth: .infinity).frame(height: 40)
                            .background(Color.wyld.surfaceMuted, in: Capsule())
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.wyld.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 12, y: 3)
        .task(id: finds.map(\.id)) { exportURL = FieldRecordsExport.write(finds, trails: env.trails) }
    }

    // MARK: Camera

    private func select(_ finding: Finding) {
        selectedID = finding.id
        if let c = finding.coordinate {
            // Close enough to see the trail around it, with the pin above the detail card.
            let distance = 9_000.0
            let centre = CLLocationCoordinate2D(latitude: c.latitude - distance * 0.075 / 111_000, longitude: c.longitude)
            withAnimation(.snappy) { camera = .camera(MapCamera(centerCoordinate: centre, distance: distance)) }
        }
    }

    private func fitAll() {
        var points = finds.compactMap { $0.coordinate.map { MKMapPoint($0.clCoordinate) } }
        points += visits.map { MKMapPoint($0.coordinate) }
        guard let first = points.first else {
            // Treks around Pune.
            camera = .region(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 18.6, longitude: 73.6),
                                                latitudinalMeters: 120_000, longitudinalMeters: 120_000))
            return
        }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for p in points { minX = min(minX, p.x); maxX = max(maxX, p.x); minY = min(minY, p.y); maxY = max(maxY, p.y) }
        let minSpan = 3_000 * MKMapPointsPerMeterAtLatitude(first.coordinate.latitude)
        let w = max(maxX - minX, minSpan) * 1.3, h = max(maxY - minY, minSpan) * 1.3
        // Room for the top bar and filters above, the panel below.
        let fullH = h / 0.55
        camera = .rect(MKMapRect(x: (minX + maxX) / 2 - w / 2, y: (minY + maxY) / 2 - h / 2 - fullH * 0.18,
                                 width: w, height: fullH))
    }
}

// A find's photo ringed in its rarity colour; a star when it's notable.
private struct LoggedFindPin: View {
    let photo: UIImage?
    let symbol: String
    let rarity: SightingRarity?
    let isNotable: Bool
    let isSelected: Bool

    private var size: CGFloat { isSelected ? 50 : 38 }
    private var ring: Color { rarity?.color ?? .white }

    var body: some View {
        VStack(spacing: -1) {
            ZStack {
                if let photo {
                    Image(uiImage: photo).resizable().scaledToFill()
                } else {
                    Color.wyld.forestMid
                    Image(systemName: symbol).font(AppFont.system(size: size * 0.4)).foregroundStyle(.white)
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(ring, lineWidth: 3.5))
            .overlay(Circle().inset(by: -1.75).stroke(rarity?.edge ?? Color.black.opacity(0.2), lineWidth: 0.75))
            .overlay(alignment: .topTrailing) {
                if isNotable {
                    Image(systemName: "star.fill")
                        .font(AppFont.system(size: 9, weight: .bold))
                        .foregroundStyle(Color(hex: 0x1B1814))
                        .frame(width: 18, height: 18)
                        .background(SightingRarity.legendary.color, in: Circle())
                        .overlay(Circle().stroke(.white, lineWidth: 1.5))
                        .offset(x: 5, y: -5)
                }
            }
            Triangle().fill(ring).frame(width: 10, height: 7)
        }
        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
        .animation(.snappy, value: isSelected)
    }

    private struct Triangle: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in
                p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
                p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.closeSubpath()
            }
        }
    }
}

// Everything about one logged find.
private struct FindDetailCard: View {
    let finding: Finding
    let photo: UIImage?
    let trailName: String?
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Group {
                    if let photo { Image(uiImage: photo).resizable().scaledToFill() } else { Color.wyld.surfaceMuted }
                }
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(finding.natureCategory?.rawValue ?? finding.type ?? "Find")
                        .font(AppFont.system(size: 12, weight: .semibold)).foregroundStyle(Color.wyld.textSecondary)
                    Text(finding.displayName)
                        .font(AppFont.system(size: 20, weight: .bold)).foregroundStyle(Color.wyld.textPrimary)
                        .lineLimit(2)
                    if let scientific = finding.scientificName {
                        Text(scientific).font(AppFont.system(size: 13).italic()).foregroundStyle(Color.wyld.textSecondary)
                    }
                }
                Spacer(minLength: 0)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(AppFont.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .frame(width: 32, height: 32)
                        .background(Color.wyld.surfaceMuted, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            if finding.natureCategory?.isLiving == true {
                NatureCheckCard(check: finding.natureCheck, isWaiting: finding.needsNatureCheck)
            }

            Text(facts)
                .font(AppFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if !finding.note.isEmpty {
                Text("“\(finding.note)”").font(AppFont.system(size: 13)).foregroundStyle(Color.wyld.textPrimary)
            }
            if finding.isSensitive {
                Label("Sensitive species: its exact spot isn't shown to others.", systemImage: "lock.shield")
                    .font(AppFont.system(size: 12, weight: .medium)).foregroundStyle(WyldColor.statusWarning)
            }
        }
        .padding(16)
        .background(Color.wyld.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 12, y: 3)
    }

    private var facts: String {
        var parts: [String] = []
        parts.append(finding.capturedAt.formatted(date: .abbreviated, time: .shortened))
        if let trailName { parts.append(trailName) }
        if let count = finding.count, count > 1 { parts.append("\(count) seen") }
        if let detail = finding.detail, finding.natureCategory?.isLiving == true { parts.append(detail) }
        if let confidence = finding.confidence { parts.append("ID: \(confidence.rawValue.lowercased())") }
        if let altitude = finding.altitude { parts.append("\(Int(altitude.rounded())) m high") }
        if let c = finding.coordinate {
            parts.append(WyldFormat.coordinate(latitude: c.latitude, longitude: c.longitude)
                         + (finding.horizontalAccuracy.map { " ±\(Int($0.rounded())) m" } ?? ""))
        }
        return parts.joined(separator: " · ")
    }
}
