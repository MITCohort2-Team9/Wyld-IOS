# WYLD onboarding v2 (SwiftUI)

Built from *Onboarding20.pdf* and the WYLD onboarding Figma page.

**Flow:** Splash → About WYLD story (6 slides) → Create account / Login → Choose interests (2 pages) → Share location → Home.

**Status: written but not compiled.** This session has no Xcode or Swift toolchain, so expect a few small compile fixes on the first build.
- **Requirements:** iOS 17+. The code uses `@Observable`, `sensoryFeedback` and the two-parameter `onChange`.
- **Concurrency:** written for Swift 6 strict concurrency, with UI state on the main actor.

## Add to your project
1. **Add the files:** drag the `WYLD` folder into your Xcode target and tick "Copy items if needed".
2. **App entry point:**
   - If your project already has an `@main` App, delete `App/WYLDApp.swift`.
   - Then, in your `WindowGroup`, show `AppRootView().environment(preferences)`.
   - Create `preferences` once, as `@State private var preferences = UserPreferences()`.
3. **Info.plist:** add `NSLocationWhenInUseUsageDescription`, for example "Allow WYLD to use your location to discover nearby trails, destinations and outdoor adventures." Don't add an Always or background key.
4. **Sign in with Apple:** in Signing & Capabilities, add *Sign in with Apple*.
5. **Google sign-in:**
   - Add the `GoogleSignIn` Swift package (v7+). The code switches on automatically through `#if canImport(GoogleSignIn)`.
   - In Info.plist, add `GIDClientID` and the reversed client ID URL scheme.

## Integration points (search for `INTEGRATION POINT`)
- **Sign-in backend:** `Services/AuthenticationService.swift` defines the `AuthBackend` protocol. Replace `PendingAuthBackend` with your server, which must verify the Apple and Google identity tokens.
- **Email accounts:** email sign-up and login show "Email accounts aren't available yet" until a backend exists. They never fake success.
- **Debug skip:** debug builds have a "Skip sign-in (debug build only)" link on the account screen so the rest of onboarding can be tested. It isn't compiled into release builds.

## Assets to add (placeholders show until then)
| Asset | Used on |
|---|---|
| `intro_explore`, `intro_discover`, `intro_journey`, `intro_community`, `intro_beyond`, `intro_closing` | the 6 About WYLD slides |
| `intro_preview_devkund`, `intro_preview_find` | small preview images on slides 2 and 4 |
| `auth_backpack`, `auth_signpost`, `auth_binoculars`, `auth_map`, `auth_compass` | account screen illustrations |
| `interest_fortsHistory` … `interest_easyWalks` (12, see `InterestCategory.imageName`) | interest tiles |
| `google_g_logo` | Google button. Use Google's official mark and don't ship the placeholder |

The WYLD logo is drawn in code (`Components/WYLDLogoView.swift`). If you have an official vector logo, swap it in there.

## Decisions to confirm
1. **Hiker "Get Started" screen removed.** The closing slide already shows "Your next adventure starts here." with Get Started. The spec says that button goes straight to account creation, so the separate hiker photo screen from the Figma page isn't in this flow.
2. **Step numbering.** The spec gives interests "Step 1 of 2 / 2 of 2" and location "Step 2 of 2", which clash.
   - The header counts setup steps: interests is "1 OF 2" and location is "2 OF 2".
   - The two interest pages are shown with page dots next to the selection count.
3. **Interest pages.** Page 1 (6 tiles) always continues with **Next**. Page 2's **Continue** needs at least 3 selections in total, counting both pages.
4. **About slides auto-advance** every 5 s. They can be paused and swiped, and Skip jumps to the closing slide.
5. **Slide 1 copy.** The spec gave no supporting line, so I wrote "Discover trails, forts, waterfalls and the wild places around you."

## What should work once it builds
- **Splash:** runs automatically and hands off to the slides.
- **About slides:**
  - Swipe paging, a progress bar, pause and Skip.
  - Get Started on the closing slide goes to the account screen.
- **Account screen:**
  - Apple and Google sign-in structured for real integration.
  - Email sign-up and login screens with validation and loading, error and success states.
- **Interests:**
  - Select and deselect with a haptic.
  - Selections persist across both pages, Back navigation and relaunches.
- **Location:**
  - Native When In Use prompt with granted, denied and restricted handling. It is never requested twice.
  - Denied shows how to turn it on in Settings, and Not Now continues.
- **Completion:**
  - Saves the completion flag, interests, location status and sign-in provider, then shows Home.
  - Relaunching skips onboarding.
- **Home placeholder:** Preferences lets people change interests and location later. Debug builds can also replay onboarding.

## Not done
- Compiling, running on a simulator and testing on several iPhone sizes. Fix any compile errors first.
- A real authentication backend.
- Final photography and illustrations.
