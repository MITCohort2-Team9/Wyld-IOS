import SwiftUI

// Onboarding (WYLD-Onboarding) on first launch, then the tab app.
struct ContentView: View {
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = false
    @State private var onboarding = OnboardingModel()
    @Environment(UserProfile.self) private var profile
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            #if DEBUG
            // `-wyldScreen ticketProof [-wyldQuery back|long|longBack]`: the completed ticket at 1×, to compare with
            // the reference PNGs; `long` uses long names to check the text shrinks to fit.
            if DebugLaunch.is("wrapArt") {
                // `-wyldScreen wrapArt`: Wrapped's drawn pieces on a synthetic path (debug only; no trek uses it)
                DebugWrapArt()
            } else if DebugLaunch.is("ticketProof") {
                let back = DebugLaunch.query?.lowercased().hasSuffix("back") == true
                CompletedTicketView(ticket: DebugLaunch.query?.hasPrefix("long") == true ? .debugLongNames : .sampleVisapur,
                                    isFlipped: back)
                    .rotation3DEffect(.degrees(back ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(hex: 0xF4F4F4))
            } else if onboardingComplete {
                RootTabView()
                    .transition(.opacity)
            } else {
                OnboardingFlow(model: onboarding)
                    .transition(.opacity)
            }
            #else
            if onboardingComplete {
                RootTabView()
                    .transition(.opacity)
            } else {
                OnboardingFlow(model: onboarding)
                    .transition(.opacity)
            }
            #endif
        }
        .animation(.easeInOut(duration: 0.4), value: onboardingComplete)
        // Trek invite links (wyld://join?...): show "Join trek".
        .onOpenURL { url in
            if let invite = TrekInvite(url: url) { appState.openedInvite = invite }
        }
        .sheet(item: Binding(get: { appState.openedInvite }, set: { appState.openedInvite = $0 })) { invite in
            TrekInviteSheet(invite: invite)
        }
        .onChange(of: onboarding.stage) { _, stage in
            if stage == .finished {
                profile.adoptOnboarding(name: onboarding.userName, interests: onboarding.selectedInterests)
                onboardingComplete = true
            }
        }
        #if DEBUG
        .task {
            guard DebugLaunch.is("interests") else { return }
            try? await Task.sleep(for: .seconds(3))   // after the splash
            onboarding.stage = .interests
        }
        #endif
        .onChange(of: onboardingComplete) { _, complete in
            // Shown again (Debug "Show onboarding again"): restart from the splash.
            if !complete { onboarding = OnboardingModel() }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
        .environment(UserProfile())
        .environment(AppEnvironment())
}

#if DEBUG
// Debug only: a ticket with long names, for `-wyldScreen ticketProof -wyldQuery long`
private extension TrekTicket {
    static let debugLongNames = TrekTicket(
        id: "debug-long", trekName: "Harishchandragad", subtitle: "Khireshwar village via Tolar Khind, Ahmednagar district",
        summitElevationM: 1424, distanceKm: 18.6, durationMinutes: 612, ascentM: 1180, nextSummit: "Kalsubai Peak",
        rarity: .legendary, ticketNumber: 128, completedOn: .now, questsCleared: 12, questsTotal: 14,
        photoAsset: "ticket-visapur-waterfall", photoFocusY: 0.27,
        finds: [
            TicketFind(name: "Indian giant squirrel", scientificName: "Ratufa indica elphinstonei", photoAsset: nil, isRarest: false),
            TicketFind(name: "Malabar whistling thrush", scientificName: "Myophonus horsfieldii", photoAsset: nil, isRarest: true),
            TicketFind(name: "Karvi", scientificName: nil, photoAsset: nil, isRarest: false),
        ])
}
#endif

#if DEBUG
import CoreLocation

// Debug only: route, elevation, stickers and stamp drawn from a made-up loop, to check the drawing code
private struct DebugWrapArt: View {
    private let points: [TrackPoint] = (0..<120).map { i in
        let t = Double(i) / 119 * 1.7 * .pi
        let location = CLLocation(coordinate: CLLocationCoordinate2D(latitude: 18.71 + 0.01 * sin(t) + 0.002 * sin(5 * t),
                                                                     longitude: 73.48 + 0.014 * cos(t) - 0.003 * t),
                                  altitude: 600 + 380 * sin(t / 1.7) + 30 * sin(7 * t), horizontalAccuracy: 5,
                                  verticalAccuracy: 5, timestamp: .now)
        return TrackPoint(location)
    }

    var body: some View {
        ZStack {
            Color(hex: 0x3E6B35).ignoresSafeArea()
            ContourLayer(seed: "debug", color: WrapPalette.paper, still: true).ignoresSafeArea()
            VStack(spacing: 18) {
                RecordedRoute(points: points, color: WrapPalette.paper, still: true).frame(height: 220)
                ElevationProfile(altitudes: points.map(\.altitude)).fill(WrapPalette.paper.opacity(0.22))
                    .overlay(ElevationProfile(altitudes: points.map(\.altitude), ridgeOnly: true).stroke(WrapPalette.paper, lineWidth: 2))
                    .frame(height: 110)
                HStack(spacing: 20) {
                    WoodSign(text: "Visapur").frame(width: 150)
                    SummitFlag(color: WrapPalette.paper).frame(width: 34, height: 48)
                    TrailMarkerPin(color: WrapPalette.paper, blaze: Color(hex: 0xD9962B)).frame(width: 44, height: 58)
                }
                HStack(spacing: 30) {
                    CompassRose(color: WrapPalette.paper).frame(width: 78, height: 78)
                    PassportStamp(name: "Visapur", date: "22 Nov 2026", color: WrapPalette.paper.opacity(0.85)).frame(width: 112)
                }
            }
            .padding(20)
        }
    }
}
#endif
