# WYLD · Trek flow + Explore bar — implementation handoff (round 3)

Sources: Figma `pziQTFTdtws179lcomE8xF`, page **HIGH-FIDELITY REDESIGN — REVIEW**
(Section 14 Active Trek: A/01, A/02, A/09, A/10, A/11, C/01–C/04 · Section 09 TN/01, RV/01–04 ·
Section 06 AC/01 · Section 16 W/1–W/6 · Section 07 ST/01–02 · Section 17 EX/3.1) and two recordings:
`ScreenRecording_12-01-2026_16-12-23_1.mp4` (trek → review → reveal → wrapped → filed) and
`ScreenRecording_12-01-2026_16-14-25_1.mp4` (Explore bar). 21 stills in `reference-frames/`.
Read MYJOURNEY_HANDOFF.md first: this extends it. Sizes are points on a 393 × 852 canvas.

-----------------------------------------------------------------------------------------------
## A. The full trek flow (one fullScreenCover, one NavigationStack inside it — no loops)

```
PassDetail ── Start trek ──fullScreenCover──▶ TrekFlow
  01 Permission sheet ─Continue─▶ system location alert ─▶ 02 trail card ─Start Trek─▶ 03 Active trek
     └ Not now ─▶ 02 trail card (no GPS)            (‹ on 01/02 dismisses TrekFlow → PassDetail)
  03 Active trek
     ├ Quest panel: drag up/down or tap chevron ─▶ 04 Quests expanded (same screen, sheet-like panel)
     │     └ tap a quest ─▶ 05 Camera (quest attached)
     ├ Camera button ─▶ 05 Camera (no quest; "Log a find")
     ├ Pause ─▶ 09 Paused (Resume / End trek)
     │     └ End trek ─▶ 10 alert: Keep going (dismiss) · I finished — mark complete · End as partial
     └ ‹ ─▶ confirm "Leave the trek? Tracking keeps running" → dismiss TrekFlow (trek state kept in AppState)
  05 Camera ─shutter─▶ 06 Retake / Use Photo ─Use Photo─▶ 07 Confirm sheet ─Submit Finding─▶ back to 03
        with 08 "Finding submitted" card (auto-hides 4 s, or tap). ✕ on 05/06/07 returns to 03 unchanged.
  "I finished — mark complete" ─replace stack─▶ 11 Review ("How was Visapur?")
        ─Continue─▶ 12 Tear the stub ─pull/tap stub─▶ 13 card rises ─▶ 14 Rarity reveal (NEW)
        ─View your card─▶ 15 Adventure Card ─Done─▶ 16 Trek Wrapped (6 slides)
        ─FILE TO MY JOURNEY─▶ dismiss TrekFlow, select My Journey › Completed, 18 file animation + toast
        ─Plan your next trek →─▶ dismiss TrekFlow, select Discover tab
        ─SHARE YOUR WRAP─▶ ShareLink (stay)
  "End as partial" ─▶ dismiss TrekFlow; pass moves to Completed as "Partial" (no card, no wrap) + toast
     "Saved as a partial trek".
```
Rules: from 11 onward the stack is **replaced**, not pushed on top of the active trek, so Back can never
return into a finished trek. ‹ on 11 asks "Skip the review? Your trek stays saved" (Skip → 12, Cancel → stay);
‹ on 12–15 goes back one step inside the reveal only; 12–14 have **Skip** (jumps to 15). ✕ on wrapped
slides 1–5 jumps to slide 6 (the CTA slide) — it never exits without a choice. Every exit lands on a
tab root (My Journey › Completed or Discover); nothing ever pushes a second My Journey.

-----------------------------------------------------------------------------------------------
## B. Screen specs

### 01 Permission (A/01) — already in MYJOURNEY_HANDOFF §3.10. Sheet slides up (spring 0.4, bounce 0.1) over a 22 % black dim.
### 02 Trail card — 361×148 r24 `#FBF8F2` at (16, 670): "Visapur Fort Trail", "● Easy · 5.5 km · ~3 h",
"✓ Offline ready" chip `#DCEEDB`, **Start Trek** laterite `#B83220` capsule 198×46 + 46×46 chevron button.

### 03 Active trek (A/02) — as MYJOURNEY_HANDOFF §3.11, plus:
- Elapsed timer ticks every second from the start Date; COMPLETE bar `#244C35`.
- Map position dot `#1F7AE0` with halo; you-are-here moves along the baked route image slowly (sample).

### 04 Quest panel — the main fix: it must be a smooth draggable panel
- One panel, two detents: **collapsed 129 pt** (y 723) and **expanded 416 pt** (y 436). Background `#FBF8F2`,
  top radius 24, grabber 36×5 `#6B6357`@45 % at (20, 8) — note the grabber is **left-aligned** in Figma.
- Drive it with a DragGesture that follows the finger 1:1 (rubber-band past both ends), and on release
  snap to the nearer detent using the projected end (`predictedEndTranslation`) with
  **spring(response 0.42, dampingFraction 0.86)** carrying the release velocity. Chevron tap toggles with the same spring.
  The stats card (Active stats 361×188 at y 523) and Trek/Group tabs fade to 0 and move up 12 pt as the panel
  expands (interpolate with panel progress, don't animate separately). Not a `.sheet` — it lives in the screen.
- Header: quest mark 28×28 r8 `#E9DFF5` + "Quests" Anek Latin Bold 20 `#1B1814` + "40% complete"
  Martian Mono Medium 12 `#6A3FA0` + collapse button 32×32 r16 `#1B1814`@7 %. Progress bar 353×6 r3 track `#D8CFBF`
  fill `#6A3FA0`. "2 of 5 completed · 1 awaiting review" Regular 13 `#4D463D`.
- Rows (expanded, 81 pt each, 0.5 pt dividers `#E5DED0`), each tappable → camera with that quest:
  | dot | title (Semibold 15) | line (Regular 13, 1 line, truncate) | status (Martian Mono 11) |
  |---|---|---|---|
  | `#1F5A8A` | Map an unclear junction | Photograph the fork past the second gate and mark which way to go | AVAILABLE · CHECKPOINT 2 |
  | `#F2C230` | Document an overlook | Find a viewpoint not yet in the database — photograph it | IN PROGRESS |
  | `#6B6357` | Verify a hidden landmark | Confirm the rock-cut cistern matches its map position | LOCKED · REACH CHECKPOINT 3 (not tappable) |
  After a submit, the quest's status shows "SUBMITTED · PENDING REVIEW" (amber).
- "All 5 quests" Semibold 15 `#B83220` → pushes a simple list of all 5 (sample) with back.

### 05–07 Camera chain (C/01–C/03) — currently missing; build it
- **05 Capture**: black screen. Top: ✕ 32×32 r16 black@35 % at (16, 66); context pill 244×34 r16 black@45 %
  at (75, 66) "⚑ Quest · Map an unclear junction" Semibold 13 white (or "Log a find" without a quest).
  Viewfinder 393×524 at y 120: **live camera via AVFoundation** (`AVCaptureSession` + preview layer); in the
  Simulator (no camera) show the `Journey/trek-camera-sample` image instead. Location chip 178×28 r13 black@45 %
  "Location attached · ±8 m" at (108, 600). Shutter: 78 pt ring + 64 pt white fill at (158, 700), scale 0.92 on press,
  white flash 0.15 s. Last-photo thumb 44×44 r8 at (40, 717) → opens PhotosPicker as an alternative source.
  Caption at y 808 Regular 11 white@55 %.
- **06 Review**: same frame showing the captured photo; bottom bar "Retake" (left) and "Use Photo" (right,
  Semibold) at y ~560 white text, like the system camera.
- **07 Confirm sheet**: photo dims 30 %, sheet `#FBF8F2` from y 389 (463 tall, r24, grabber):
  88×88 r16 thumbnail + "SUGGESTED FROM QUEST" mono 11 + title "Trail junction" Bold 20 + "✎ Change" `#B83220`
  (menu: Trail junction / Viewpoint / Plant / Bird / Other). White card r14 with 4 rows (icon, label Regular 13 `#6B6357`,
  value Semibold 13): Location "18.7299° N, 73.4846° E · ±8 m (sample)" (use real GPS when available) ·
  Captured "Today, 10:42" (real time) · Trail "Visapur Fort Trail · Checkpoint 2" · Quest "Map an unclear junction".
  Text field 353×52 r14 "Add a short note (optional)". **Submit Finding** 353×56 laterite `#B83220`.
- **08 Submitted card** (C/04): 361×164 r22 `#FBF8F2` at (16, 170) over the active-trek screen, slides down from
  the top (spring 0.45): green check circle `#2E7A39` + "Finding submitted" Semibold 17; body Regular 13 `#4D463D`
  "Pending review — not verified yet. The quest shows “Submitted” until a reviewer checks the evidence, so your
  quest progress stays at 40% for now."; amber chip `#F8E7C8` mono "MAP AN UNCLEAR JUNCTION · SUBMITTED".
  Store the finding in AppState (photo, note, coords, quest) so it appears in review screen 11 and the ticket back.

### 09 Paused (A/09) — Pause turns into **Resume** (laterite filled) + **End trek** (`#F6D9D3` fill, `#B83220`
text, ◻ icon). Status pill → "● Paused · timer stopped · location off"; chip 168×32 r28 white
"Paused at 1h 24m" Martian Mono 12. Timer stops; Resume continues it.

### 10 End alert (A/10) — 300×283 r24 `#FBF8F2` centered, 30 % dim. Use a custom view (not system alert) to match:
"End this trek?" Semibold 17; body Regular 13 "You've covered 42% and haven't reached the top. Ending now saves it
as a partial trek — partial treks don't become a story card."; rows 49 pt with dividers: **Keep going** Semibold
17 `#B83220` · **I finished — mark complete** Regular 17 `#1B1814` · **End as partial** Regular 17 `#B42318`.

### 11 Review — "How was Visapur?" (TN/01), dark gradient background
- Playfair Display Bold 28 title at (68, 64) with ‹ at (16, 54); subtitle Regular 14 @65 %
  "Takes 20 seconds. Helps the next person decide."
- 5 rating chips 66×40 r20 white@8 % (Rough · Okay · Good · Great · Wow), selected = laterite `#A24A2E`; default Great.
- "What did you actually see?" Semibold 17; 3-column grid of 111×120 r14 photo tiles (bottom scrim, label Semibold 11):
  Karvi · Whistling thrush · Blue Mormon (pre-selected: 2 pt `#E3B45A` border) · Seasonal falls · "+ Something else"
  (white@8 %, opens camera). Tap toggles selection with a 0.2 s border fade. Images `Journey/review-find-*`.
  Include any finding submitted in 07 as an extra pre-selected tile.
- Note Regular 12 @60 %; text field 353×72 r14 white@8 % "Tell the next explorer (optional)".
- **Continue** 353×54 r27 laterite at y 760.

### 12–14 Reveal (RV/01–04)
- 12: "Trek complete" Playfair Bold 26 centered; subtitle "3 h 05 m · 5.5 km · +150 m. Tear off the stub of your
  boarding pass to reveal your Adventure Card." Pass `Journey/pass-scheduled-visapur-fort` 359×183 at (17, 300), stub
  glows (radial `#F3D98A`), sealed window says "READY · TEAR TO REVEAL"; "Pull the stub" `#F3D98A` Semibold 13 + curved arrow.
  **Skip** top-right.
- Tear: drag the stub (right 104 pt) to the right/down; it follows the finger with rotation up to 18°; past 60 pt
  (or a flick, or a tap) it detaches and falls away (spring + 0.5 s fade) with success haptic. Split the pass image into
  body (left 255 pt) and stub (right 104 pt) with `.mask`/cropping.
- 13: pass body slides down and shrinks to the bottom-left (spring 0.6) while the ticket `Journey/ticket-front-visapur-fort`
  rises from behind it to center (offset y 300→0, scale 0.6→1, 0.7 s), with a warm glow under it.
- 14: ticket 190×? centered at y 150; "NEW" capsule `#A24A2E` top-left; below "RARE · SCORE 48" Martian Mono 12
  `#6EA8FF`; "How rarity works" Regular 12 @55 % (→ small sheet explaining tiers); rare glow `#6EA8FF` pulses once;
  **View your card** laterite 353×54. ‹ / Skip as in frames.

### 15 Adventure Card (AC/01)
Nav: ‹ (8, 52), title "Adventure Card" Semibold 17, **Done** `#E58C54` Semibold 17 right. Ticket 280×622 at (57, 100) with
rare glow; "Tap the card to flip it" hint (flip = same 3D flip as My Journey, back = `ticket-back-visapur-fort`).
**Save card to Photos** 353×52 r26 laterite with download icon → render the ticket image to Photos
(`UIImageWriteToSavedPhotosAlbum`, add `NSPhotoLibraryAddUsageDescription`), toast "Saved to Photos".
Done → 16.

### 16–17 Trek Wrapped — same 6 slides as the memory replay (MYJOURNEY_HANDOFF §3.12) with this ending (W/6):
"Mission complete." + tilted glowing ticket + confetti + "5.5 km · +150 m · 3 finds · 3/4 quests" +
**FILE TO MY JOURNEY** (`#F9C74F` fill, `#1B4332` text) · **SHARE YOUR WRAP** (white@14 %) ·
**Plan your next trek →** (`#B8F35C` text). (Memory replay uses "Remember this one?" / BACK TO MY JOURNEY instead.)
Slides auto-advance 4 s; tap right 2/3 = next, left 1/3 = previous; long-press pauses.

### 18 Filing (ST/01–02)
After FILE TO MY JOURNEY: switch tab to My Journey, segment Completed. The new ticket drops in from above onto the
front of the stack (offset y −500 → 0, rotation −6° → 0, spring 0.6 bounce 0.25) while older tickets shift back one step
(their frames from MYJOURNEY_HANDOFF §3.4 shift up one slot). Toast 240×40 r20 `#F5F3EE`
"Added to Completed · 6 tickets" Semibold 13 `#1B1916` at y 700, fades after 2.5 s. Success haptic.
The pass is removed from Scheduled.

-----------------------------------------------------------------------------------------------
## C. Explore bottom bar — fix the overlap

Problem now: the system tab bar and a custom search bar are both drawn on Explore, so they overlap.
Spec (EX/3.1, recording 2 frames 19–21):
- On the **Explore root only**, the bottom shows: a 62×62 glass circle with the Discover compass at (20, 774)
  and a 271×62 glass search pill at (102, 774) containing magnifier, "Search trails" Regular 17, a 1 pt divider and the
  filter icon (line.3.horizontal.decrease, 52 pt tap area) → filter sheet. Nothing else.
- Implement with the native iOS 26+ search tab so there is only ONE bar:
  `Tab(value: .search, role: .search) { ExploreView() }` + on the TabView `.tabViewSearchActivation(.searchTabSelection)`,
  and `.searchable(text:, placement: .automatic, prompt: "Search trails")` on ExploreView's NavigationStack. When the
  search tab is selected iOS itself collapses the other tabs into one circle and shows the search field at the bottom.
  Put the filter button in `.searchToolbarBehavior` / a `ToolbarItem(placement: .bottomBar)` beside the field, or —
  if that can't match the Figma pill — hide the system bar on Explore (`.toolbar(.hidden, for: .tabBar)`) and draw the
  custom bar with `.safeAreaInset(edge: .bottom)`. **Either way, never both.** Tapping the compass circle selects the
  Discover tab.
- Explore **sub-screens** (category results like "Lakes & dams", collections) show the normal full tab bar
  (Discover · My Journey · Community + search circle) as in frame 21, with ‹ back to Explore.
- Content must scroll under the bar with the bar's glass on top, and the last row must be reachable
  (bottom content inset = bar height + 16).

-----------------------------------------------------------------------------------------------
## D. Assets (Figma frame "XCODE EXPORT · My Journey", new bottom row)
`trek-camera-sample` (393×524), `review-find-karvi`, `review-find-whistling-thrush`, `review-find-blue-mormon`,
`review-find-seasonal-falls` (111×120) — all @3x PNG → `WYLDDiscover.xcassets/Journey/`. Everything else (passes,
tickets, maps) was in the previous export.

## E. Sample data
Quest list, 42 %/1h 24m/~1h 10m, coordinates, "Today, 10:42" (use real values when available), rarity score 48,
wrapped numbers, "6 tickets".
