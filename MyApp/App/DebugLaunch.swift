import Foundation

#if DEBUG
// Launch arguments for checking screens in the simulator, e.g.
// `xcrun simctl launch <device> <bundle> -wyld.onboardingComplete YES -wyldScreen profile`.
enum DebugLaunch {
    static var screen: String? { UserDefaults.standard.string(forKey: "wyldScreen") }
    static var query: String? { UserDefaults.standard.string(forKey: "wyldQuery") }
    static func `is`(_ name: String) -> Bool { screen == name }
}
#endif
