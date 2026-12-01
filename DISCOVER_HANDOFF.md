# WYLD · Discover — implementation handoff (for Claude Code / Xcode)

Source of truth: Figma file `pziQTFTdtws179lcomE8xF`, page **HIGH-FIDELITY REDESIGN — REVIEW**,
Section 11 (Discover deck DW/01–01d, trail pages DW/03–03d, schedule SW/01, pass SW/03) and the
screen recording `ScreenRecording_11-30-2026_23-48-58_1.mp4`.

Project: `Untitled Project.xcodeproj`, target **MyApp**, iOS 27, SwiftUI, Swift 5 mode,
default actor isolation = MainActor, file-system-synchronized groups (new files under `MyApp/` are picked up automatically).

## File map
| File | What it does |
|---|---|
| `MyApp.swift` | Creates `AppState` and injects it into the environment |
| `App/AppState.swift` | `AppTab`, `ScheduledTrek`, `@Observable AppState` (tab, saved trek ids, scheduled passes) |
| `RootTabView.swift` | `TabView(selection:)` — Discover / My Journey / Community + search tab with `role: .search` |
| `Models/Trek.swift` | Trek model + the 4 destinations copied from Figma (routes, finds, safety notes, meet points, pass colours) |
| `Components/Pills.swift` | Tag + stat pills, Liquid Glass circle button, bouncing save heart, stat block, primary capsule, press style |
| `Components/ColorHex.swift` | `Color(hex:)` |
| `Components/TrekPhotoView.swift` | (existing) photo with placeholder fallback; `TrekPhotoCarousel` used by the detail hero |
| `Discover/DiscoverView.swift` | Header + "1 / 4" counter, deck, page dots, blurred-photo backdrop, zoom navigation |
| `Discover/DiscoverDeck.swift` | Peek deck: drag, commit, peeks, wraparound |
| `Discover/DiscoverCardView.swift` | Card, story progress bars, auto photo cycling, tap zones |
| `Discover/TrekDetailView.swift` | Trail page: parallax/stretch hero, sheet, all sections, bottom bar, schedule flow |
| `Discover/TrailMapPreview.swift` | Illustrated map (Canvas) + "Open map" sheet |
| `Schedule/ScheduleSheet.swift` | Schedule sheet, Monday-first calendar, time chips, who's-going segmented control |
| `Schedule/BoardingPassView.swift` | Boarding pass + sealed iridescent rarity window |
| `Schedule/PassIssuedView.swift` | "You're going…" reveal + system Add-to-calendar editor |
| `Journey/MyJourneyPreviewView.swift` | Temporary My Journey tab listing scheduled passes |

## Motion spec (what to keep when editing)
| Interaction | Behaviour | Values |
|---|---|---|
| Deck drag | Front card follows the finger 1:1, tilts around its bottom edge | tilt = progress × 7°, min drag 12 pt, horizontal-dominant only |
| Deck commit | Distance > 32 % of card width **or** projected end > 60 % | spring(duration 0.5, bounce 0.18); cancel → spring(0.4, 0.25) |
| Deck layout | Front 36 pt side margins; peeks stick out 22 pt per step (+20 pt for the 3rd); each step back is 6 % shorter and dimmed 18 % | prev card on the left, next two on the right, loops |
| Peek tap | Tapping a peeking card brings it forward | same spring |
| Photo cycling (front card only) | Story bar fills, then crossfade to next photo; pauses while dragging | 3.2 s per photo, 0.9 s crossfade |
| Photo tap zones | Left 25 % previous photo · right 25 % next photo · centre opens trail page | 0.35 s ease |
| Card → trail page | Native zoom transition from the card (`matchedTransitionSource` + `.navigationTransition(.zoom)`), interactive swipe-down/edge back | — |
| Trail hero | Parallax 0.5× on scroll, stretches on pull-down, text fades over 260 pt; glass header fades in after the hero | hero 520 pt, sheet overlap 32 pt, radius 28 |
| Know before you go | Expand/collapse, chevron rotates | spring(0.35, 0.1) |
| Who's going | White thumb slides between options | spring(0.3, 0.15) |
| Pass issued | Pass drops from above and lands at −2°, success haptic, checklist lines fade up one by one | spring(0.7, bounce 0.28); lines 180 ms apart |
| Reduce Motion | No tilt; deck/pass use short ease instead of springs; foil shimmer off | — |

Haptics: selection on deck change, calendar day and who's-going; light impact on save; success on pass landing and download.

## Assets
- `WYLDDiscover.xcassets` (already in the project): 28 colours, 12 vector icons, 16 photo slots.
- **Photos are still empty.** In Figma, select the 16 layers in the frame **"XCODE EXPORT · Discover photos"** (right of Section 11a), export (they're named `visapur-fort-1` … `devkund-waterfall-4`), then run `./add_photos.sh ~/Downloads` from the project folder. Until then `TrekPhotoView` shows a dark placeholder with a mountain glyph.
- The Figma photos are AI-generated placeholders at ~540×784 px — replace with real photography (≥1080 px wide) before release.
- "What to expect now" uses tinted placeholder cards with SF Symbols; the Figma find photos are not exported yet.

## Sample / placeholder data (do not ship as real)
Trek stats, ratings, weather ("Sample forecast"), community finds, safety notes ("sample alert"), start tips, route names, map illustration, offline download (simulated 1.6 s), "3 invites sent".

## Not built yet (next steps)
- Real map (the separate WYLD-TrailMap MapKit/OSM module) behind "Open map".
- Invite crew sheet, meet-point picker (rows are display-only), custom time beyond the inline picker.
- Real My Journey stack (the tab currently lists passes).
- Persistence of saved/scheduled state (in memory only).

## Update — 1 Dec 2026
- Trail page hero is now part of the scroll content and ignores the top safe area, so the photo fills to the top corners. Parallax 0.5×, stretch on pull-down. Story bars under the buttons.
- Tap the left third / right third of the hero to change photo (same as the Discover card). VoiceOver actions "Next photo" / "Previous photo".
- Rating pill sits 4 pt under the place line; hero text block ends 20 pt above the sheet.
- "What to expect now" cards use `Finds/find-<trek-id>-<1…3>` images when present (`Trek.findImageName(_:)`), else the tinted placeholder.
- Trail map preview restyled as a muted site plan (paper ground, grey blocks, textured forest, pale water, white roads, selected route = dark band with green edge). Layout is seeded per trek (`Trek.mapSeed`). Still an illustration with placeholder routes.
- `add_photos.sh <folder>` now also copies the 12 find photos and searches subfolders.
