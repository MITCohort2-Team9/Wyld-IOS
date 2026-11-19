import Foundation

/// One full-screen slide of the "About WYLD" story.
struct IntroSlide: Identifiable, Equatable {
    enum Overlay: Equatable {
        case none
        case destinationPreview      // Discover — place + community finding
        case journeyStatus           // My Journey — Scheduled / Completed / Saved
        case communityFind           // Community — someone's recent find
        case conditions              // Explore beyond — weather / terrain / season
    }

    let id: Int
    let heading: String
    let body: String
    /// Asset catalogue name of the full-screen photograph.
    let imageName: String
    let overlay: Overlay
    /// The opening slide shows the WYLD logo above its heading.
    var showsLogo = false
    var isClosing = false

    static let slides: [IntroSlide] = [
        IntroSlide(id: 0,
                   heading: "The world is yours to explore.",
                   body: "Discover trails, forts, waterfalls and the wild places around you.",
                   imageName: "intro_explore", overlay: .none, showsLogo: true),
        IntroSlide(id: 1,
                   heading: "Find somewhere wild.",
                   body: "Discover waterfalls, forts and viewpoints around Pune — with what to know before you go.",
                   imageName: "intro_discover", overlay: .destinationPreview),
        IntroSlide(id: 2,
                   heading: "Your adventures. Your story.",
                   body: "Every trail you plan, finish or save, kept in one place.",
                   imageName: "intro_journey", overlay: .journeyStatus),
        IntroSlide(id: 3,
                   heading: "Go further, together.",
                   body: "See what other explorers found this week, and share your own finds.",
                   imageName: "intro_community", overlay: .communityFind),
        IntroSlide(id: 4,
                   heading: "There’s more out there.",
                   body: "Weather, terrain and seasons, so you know what’s ahead.",
                   imageName: "intro_beyond", overlay: .conditions),
        IntroSlide(id: 5,
                   heading: "Your next adventure starts here.",
                   body: "",
                   imageName: "intro_closing", overlay: .none, showsLogo: true, isClosing: true)
    ]
}
