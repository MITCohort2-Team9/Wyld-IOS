# WYLD · My Journey — implementation handoff (for Claude Code / Xcode)

Sources: Figma file `pziQTFTdtws179lcomE8xF`, page **HIGH-FIDELITY REDESIGN — REVIEW**
(Section 07 My Journey, Section 09 PS/01, Section 12 recap/atlas/stamps, Section 14 Active Trek,
Section 16 Trek Wrapped) and the screen recording `ScreenRecording_12-01-2026_11-55-29_1.mp4`
(20 stills in `reference-frames/`). All sizes are points on a 393 × 852 iPhone canvas.

Discover (already built) stays as is. This adds the **My Journey** tab and everything reachable from it.

---------------------------------------------------------------------------------------------------
## 1. Navigation map — every button, where it goes, and how you get back

Rule: **one owner per screen, no loops.** Pushed screens return with pop (`dismiss()` / back
swipe). Sheets and full-screen covers return with dismiss. Never push a screen that is already
below you in the stack; never navigate "forward" to My Journey from inside My Journey — pop or
dismiss instead. Tab switches reset nothing except what's noted.

```
My Journey tab (NavigationStack, root = MyJourneyView)
├─ Segmented: Scheduled | Saved | Completed            (state change, no navigation)
├─ Stack/Grid toggle                                    (state change)
├─ Header buttons
│   ├─ ✦ Season recap (Completed only) ──fullScreenCover──▶ SeasonRecapView (4 slides) ─✕/‹ on slide 1─▶ dismiss
│   ├─ Map (Atlas) ─────────────────────push────────────▶ AtlasView ─Map button (on) / back swipe─▶ pop
│   └─ Stamps ─────────────────────────push────────────▶ StampsView ─‹─▶ pop
│
├─ SCHEDULED stack
│   ├─ tap a back card ─────────────── brings it to front (spring), no navigation
│   └─ tap front card ──────────────────push────────────▶ PassDetailView(trek)
│        ├─ ‹ ──────────────────────────────────────────▶ pop
│        ├─ Directions ─────────────────push────────────▶ DirectionsView ─‹─▶ pop
│        │     └─ Open directions ──────▶ Apple Maps (external URL), stays on DirectionsView
│        ├─ Edit plan ──────────────────sheet───────────▶ ScheduleSheet(prefilled) ─save/swipe down─▶ dismiss
│        └─ Start trek ────────────fullScreenCover──────▶ TrekFlow (own NavigationStack)
│              StartTrekView: permission sheet ─Continue─▶ system location prompt ─▶ trail card
│                 ├─ ‹ ──────────────────────────────────▶ dismiss TrekFlow (back to PassDetail)
│                 ├─ Not now ────────────────────────────▶ trail card (no GPS)
│                 └─ Start Trek ─────push─────────────────▶ ActiveTrekView
│                       ├─ ‹ ─────────────────────────────▶ pop to StartTrekView
│                       ├─ Trek | Group · 4 tabs          (state change)
│                       ├─ Pause / Camera                  (state; camera = system picker sheet)
│                       └─ Quests panel ▲ ────────────────▶ expands in place
│
├─ SAVED stack
│   ├─ tap a back card ─────────────── brings it to front
│   ├─ tap front card / "Pick a day" ──sheet───────────▶ ScheduleSheet(trek) — the existing Discover one
│   │     ├─ swipe down / ‹ ─────────────────────────────▶ dismiss → same Saved state
│   │     └─ SCHEDULE & GET BOARDING PASS ─▶ dismiss sheet → PassIssuedView (fullScreenCover)
│   │            ├─ ✕ ──────────────────────────────────▶ dismiss → Scheduled segment selected
│   │            └─ VIEW IN MY JOURNEY ─────────────────▶ dismiss → Scheduled segment selected
│   │               (trek moves Saved → Scheduled; never push a second MyJourneyView)
│
└─ COMPLETED stack
    ├─ tap any ticket ──────────────── lift overlay (in place, matchedGeometry), dims the stack
    │     ├─ ✕ (put back) ─────────────────────────────▶ ticket springs back into the stack
    │     ├─ Turn over ────────────────────────────────▶ 3D flip to back (in place)
    │     │     ├─ Turn back ──────────────────────────▶ flip to front
    │     │     ├─ ‹ ──────────────────────────────────▶ flip to front
    │     │     └─ ✕ ──────────────────────────────────▶ put back
    │     └─ Open memory ─────────fullScreenCover───────▶ TrekWrappedView(trek) — 6 slides
    │           ├─ ✕ (any slide) ──────────────────────▶ dismiss → lifted ticket still showing
    │           ├─ BACK TO MY JOURNEY ─────────────────▶ dismiss → lifted ticket
    │           ├─ SHARE YOUR WRAP ────────────────────▶ ShareLink (system sheet)
    │           └─ Plan your next trek → ──────────────▶ dismiss, switch tab to Discover
    └─ Grid view: tap a tile ───────────────────────────▶ same lift overlay as the stack
```

Tab bar: hidden on PassDetail, Directions, TrekFlow, Wrapped, Season recap, lifted/turned-over ticket. Visible on the
three stacks, Atlas, Stamps.

---------------------------------------------------------------------------------------------------
## 2. Shared look (dark "display case")

| Token | Value |
|---|---|
| Screen background | linear gradient top→bottom `#2A221C` 0% → `#1B1916` 60% → `#141210` 100% |
| Text primary | `#F5F3EE` |
| Text secondary | `#F5F3EE` @ 60–70% |
| Glass button / segmented track | white @ 10% |
| Primary action (laterite) | `#A24A2E` (Start trek, Open memory) |
| Info rows | white @ 7%, radius 12 |
| Stamps background | gradient `#13261B` → `#0D1A12` (60%) → `#080F0A`, plus a `#2E7A39` @25% ellipse 520×260 at (-63, 520) |
| Light map screens (Directions / Start / Active) | ground `#F4EFE4`, sheets `#FBF8F2`, text `#1B1814`, warning chip `#F8E7C8` |

Fonts (all free, OFL — bundle them; Claude Code can download from Google Fonts):
**Playfair Display Bold** (PassDetail trek title, 30), **Anek Latin Bold / ExtraBold** (Atlas/Stamps/recap
titles 34–40, permission title 24), **Martian Mono Medium / SemiBold** (mono captions 11–12). Everything else SF Pro.

---------------------------------------------------------------------------------------------------
## 3. Screens (Figma frame → spec)

### 3.1 Header (all three stacks) — MJ/01–03
- Title "My Journey" SF Pro Bold 34 at (20, 56).
- Round 44×44 glass buttons (white @10%, r22), right-aligned, 8 pt apart: **Atlas** (map, x 281), **Stamps** (x 333).
  Completed adds **Season recap ✦** at x 227.
- Segmented control (20, 112) 293×36, r18, track white@10%. Segments 96×32 r16; selected = `#F5F3EE` fill, label
  `#1B1916` Semibold 13; others label `#F5F3EE` Regular 13. Thumb slides with spring(0.3, bounce 0.15).
- Stack/Grid toggle (321, 112) 56×36 r18; selected half `#F5F3EE`.
- Hint at y 748, Regular 12, 55% opacity, centred: "Newest at the front · drag to browse · tap to lift"
  (Completed: "Tap a ticket to lift it").

### 3.2 Scheduled stack — MJ/01 (stack area starts y 150)
- Back card: 321×164 at (36, 30). Front card: 345×176 at (24, 114). Radius 10, shadow 18 @45% black.
- Caption 16 pt below the front card: Semibold 13, white 75% — "Next up · Sun 22 Nov · Malavli station"
  (for Rajmachi: "Sun 6 Dec · Lonavala station").
- Tap the back card → it springs to the front (spring 0.45, bounce 0.15), the other goes back; caption crossfades.
- Images: `pass-stack-visapur-fort`, `pass-stack-rajmachi-fort`.

### 3.3 Saved stack — MJ/02
- Three cards: 311×158 at (41,30), 328×167 at (33,106), 345×176 at (24,182). Front = newest.
- Caption "Saved 2 Nov · pick a day to schedule" (Kumbhe: "Saved 28 Oct · …").
- Front card has a **Pick a day** pill (forest `#244C35`, white text) — tap it or the card to open ScheduleSheet.
- Images: `pass-saved-plus-valley`, `pass-saved-kumbhe-waterfall`, `pass-saved-harishchandragad`.

### 3.4 Completed stack — MJ/03
Five tall tickets, newest (front) at the bottom, older ones peek above:
| Ticket | frame | depth dim |
|---|---|---|
| Lohagad Fort | 264×528 at (65, 0) | black 28% |
| Kaas Plateau | 273×546 at (60, 74) | 21% |
| Devkund Waterfall | 282×564 at (56, 148) | 14% |
| Andharban | 291×582 at (51, 222) | 7% |
| Visapur Fort (front) | 300×600 at (47, 296) | 0% |
Radius 10, shadow 18 @45%. Stack scrolls/drags vertically under the header. Images: `ticket-front-*`.

**Rarity glow** (outer glow on the ticket): Common `#F3EEDF` (35% r20 + 15% r60), Uncommon `#58D69B`
(55/30), Rare `#6EA8FF` (65/38), Epic `#C27BFF` (70/42), Legendary `#FFCF5A` (80/50).
Sample rarities: Lohagad Common, Kaas Common, Devkund Uncommon, Andharban Rare, Visapur Rare.

### 3.5 Lifted ticket — MJ/04
- Tapped ticket animates (matchedGeometryEffect, spring 0.5, bounce 0.2) to 260×520 at (67, 170) on screen,
  shadow 40 @55% + its rarity glow. Other tickets fade to 28% opacity.
- ✕ "Put back" 36×36 r18 white@16% at (341, 118).
- Buttons at y 698: **Open memory** 168×44 r22 `#A24A2E`; **Turn over** 168×44 r22 white@14%. Semibold 15 white.

### 3.6 Turned over — MJ/04b (rotation reference RT/01–03)
- 3D flip around Y (0.6 s ease-in-out; swap face at 90°). Back = `ticket-back-visapur-fort` 295×656 at (49, 60),
  glow `#5B8CFF` @45%.
- ‹ Back 40×40 at (16, 54); ✕ 40×40 at (349, 60). Actions row at y 742: Open memory 214×44, Turn back 131×44.
- Only Visapur has a back image; for other tickets hide "Turn over" (or flip to a generic back).

### 3.7 Grid — MJ/05
3 columns, tiles 111×247 r4, gaps 10, label under each (Semibold 11, 6 pt below). Newest first. Tap → lift.

### 3.8 Pass detail — PS/01 (from a Scheduled card)
- ‹ 40×40 white@16% at (16, 54). Title Playfair Display Bold 30 at (68, 60); subtitle Regular 14 @70% at (20, 100):
  "Today · meet 06:30 at Malavli station".
- Pass 359×183 at (17, 160) — `pass-scheduled-visapur-fort` / `pass-scheduled-rajmachi-fort`.
- Info rows 353×50 r12 white@7% at y 370 / 428 / 486 / 544: label Regular 12 @60%, value Semibold 14:
  Crew "You, Aarav, Neha, Rohan · all accepted" · Offline map "Downloaded · 42 MB" ·
  Last light "18:04 · start back by 15:30" · Weather "Sample forecast — check before you leave".
- Directions / Edit plan: 170×48 r24 white@10% at y 700. Start trek: 353×54 r27 `#A24A2E` at y 760, Semibold 16.

### 3.9 Directions — DI/5.1
- Full-screen map image `map-directions-visapur` (sample tile, route baked in). ‹ 44×44 white@72% at (16, 58);
  map controls column 45×146 at (332, 120); camera 52×52 at (325, 276).
- Sheet `#FBF8F2` from y 425, top radius 24, grabber 36×5: "Getting to the trailhead";
  From · current location / To · trailhead card (white, r16, 130 tall);
  "About 1 h 30 min by car · 52 km (estimate)" Semibold 17; warning chip `#F8E7C8` r12
  "Forest entry fee at the base. Rules can change — confirm locally before you go.";
  **Open directions** 353×56 laterite → open Apple Maps to the trailhead
  (`maps://?daddr=18.7215,73.4865` — Bhaje village, approximate; label as sample).

### 3.10 Start trek — A/01 → A/01b → trail card
- Same map. Dim black 22%. Permission sheet from y 351: glyph 56×56 r18 `#DCE8F2`; title Anek Latin Bold 24
  "Track this trek with your location"; body Regular 17 `#4D463D`; 3 tick points; **Continue** 353×56 laterite;
  **Not now** text button.
- Continue → `CLLocationManager.requestWhenInUseAuthorization()` (needs `NSLocationWhenInUseUsageDescription`:
  "Your location is used to show where you are on the trail and unlock checkpoints when you reach them.").
- Then trail card 361×148 r24 at (16, 670): "Visapur Fort Trail", "Easy · 5.5 km · ~3 h", "Offline ready" chip,
  **Start Trek** button + chevron. Start Trek → ActiveTrekView.

### 3.11 Active trek — A/02
- Map `map-active-visapur`. Live status pill (16,112) 234×28 white r14, green dot `#2E7A39`,
  "Tracking · GPS ±8 m · updated now" Regular 12.
- Trek | Group · 4 tabs (16, 475) 196×38 r19; selected `#244C35`.
- Stats card 361×188 r24 at (16, 523): COMPLETE 42% · ELAPSED 1h 24m · RETURN TO START ~1h 10m (mono labels),
  progress bar, note "Return time is an estimate from your pace and the mapped route.", Pause + Camera buttons.
- Quests panel from y 723: "Quests · 40% complete", bar, "2 of 5 completed · 1 awaiting review", chevron expands.
- Sample values; elapsed can tick live from a start Date.

### 3.12 Trek Wrapped (Open memory) — Section 16 W/1–W/6
Story slides, progress dashes on top (6 × white), auto-advance 4 s, tap to advance, ✕ dismiss.
| Slide | Background | Content |
|---|---|---|
| 1 | `#1B4332`, sun `#F9C74F`, hills `#2D6A4F` / `#95D5B2` | "Your trek, wrapped." Heavy 64; chips trek name / date |
| 2 | `#F9C74F` | "You walked" · "5.5" Heavy 170 + "km" · "in 3 h 05 m" · chip "≈ 7,200 steps · estimate"; dark route curve |
| 3 | `#FF6B6B`, bars `#7A1E1E`/`#FFD6D6` | "You climbed" · "+150 m" · "That's about 50 floors of stairs." · chip "Highest point: …" |
| 4 | `#CDB4DB` | "You noticed" · "3 finds" · 3 tilted polaroids (use Finds/find-<trek>-1…3) · chip "Rarest: …" |
| 5 | `#3A0CA3`, accent `#B8F35C` | "Quests" · "3/4" · 4 rows (ticked/unticked) · chip "Next time: …" |
| 6 | `#1B4332` + confetti dots | "Remember this one?" · tilted ticket with glow · summary line · BACK TO MY JOURNEY (`#F9C74F`) · SHARE YOUR WRAP (white@14%) · Plan your next trek → (`#B8F35C`) |
Per-trek numbers (sample): Visapur 22 Nov 2026, 5.5 km, 3 h 05 m, +150 m, quests 3/4 ·
Lohagad 14 Aug, 6.2 km, 3 h 40 m, +310 m, 2/3 · Kaas 21 Sep, 4.0 km, 2 h 10 m, +60 m, 3/3 ·
Devkund 27 Sep, 6.8 km, 3 h 20 m, +120 m, 3/4 · Andharban 19 Oct, 13 km, 5 h 50 m, climb not recorded, 4/4.

### 3.13 Season recap — MJ/16-1 … 16-4 (✦ button on Completed)
Shared chrome: 5 position dashes (16,56) 69×3 r1.5 `#F4EFE4` (inactive 30%); mono kicker
"YOUR MONSOON · JUN–OCT 2026" Martian Mono SemiBold 11 @80% at (68, 80); ‹ (16,54), ▷ play (297,70), ✕ (341,70).
Tap to advance; 5 s auto-advance only if play is on (off by default).
1. `#1E3326` — "Your monsoon, 2026" Anek Latin ExtraBold 40; body Regular 17 @85%; art `recap-opening-art` at (-50, 424) 491×458.
2. `#14130F` — "Everywhere you went" ExtraBold 34; `recap-area-map` 353×300 r20 at (20,180); totals TREKS 6 · ON FOOT 48.6 km · CLIMBED +1,520 m at y 510; note "Calculated from your recorded treks only." `#C8BFB1` 13.
3. `#2A1E36` — kicker "YOUR TRAIL STYLE" `#B892F2`; "Fort collector" 40; body; `recap-fort-glyph` 120×120 at (137, 420).
4. `#14130F` — "Cards you kept" 34; fanned tickets 168×246 (Visapur, Devkund, Andharban) at y 200; "3 tickets kept · 2 Rare, 1 Uncommon"; **Share my season** (laterite, 353×56 at y 690); "Exact locations are left out of the shared image."
Last slide → ✕ or Share. ✕ always dismisses back to Completed.

### 3.14 Atlas — V/18
Full-screen `map-atlas`; top scrim `#07090E` 92% → 0% (240 tall); title "My Journey" Anek Latin Bold 34 white;
Map button (on) 44×44 white at (333, 54) → pop. Pins: dark capsules `#0B0D10` @88% r999, label Semibold 13 white.
Tickets (○): Bhimashankar (226,270), Pawna Lake (110,330), Kumbhe (250,520).
Cards (◆ rarity emblem): Visapur (180,430), Lohagad (150,470), Andharban (90,600), Devkund (220,640).
Legend 353×84 r18 at (20, 680): "○ Ticket waiting · ◆ Card collected (emblem = rarity)" +
"Sample positions — this map tile isn't georeferenced yet." Tab bar visible. Tapping a card pin → lift that ticket
(pop to Completed + lift) — optional.

### 3.15 Stamps — J/14b
Title "Stamps" Anek Latin ExtraBold 34 at (68, 54) with ‹; caption "FIELD STAMPS · 7 FINDS · SAMPLE" Martian Mono
Medium 12 `#C8BFB1` at (20, 170). Two-column scrolling grid of stamp images 160×200 (gap ~12):
`stamp-1-karvi-in-bloom` … `stamp-7-crimson-rose`, `stamp-8-locked`. (Badges "×2", "New", "Unverified" are baked in.)

---------------------------------------------------------------------------------------------------
## 4. Assets (Figma frame **"XCODE EXPORT · My Journey"**, below the Discover export board)
All PNG; passes/tickets/stamps/recap at @3x, maps at @2x. Put them in a new catalog group `Journey/`
(namespace on) → `Image("Journey/ticket-front-visapur-fort")`.

| Group | Names |
|---|---|
| Scheduled passes (detail) | pass-scheduled-visapur-fort, pass-scheduled-rajmachi-fort |
| Scheduled stack faces | pass-stack-visapur-fort, pass-stack-rajmachi-fort |
| Saved passes | pass-saved-plus-valley, pass-saved-kumbhe-waterfall, pass-saved-harishchandragad |
| Completed tickets | ticket-front-lohagad-fort, -kaas-plateau, -devkund-waterfall, -andharban, -visapur-fort |
| Ticket back | ticket-back-visapur-fort |
| Stamps | stamp-1-karvi-in-bloom, stamp-2-thrush, stamp-3-blue-mormon, stamp-4-bladderwort, stamp-5-smithia, stamp-6-pond-heron, stamp-7-crimson-rose, stamp-8-locked |
| Season recap | recap-opening-art, recap-area-map, recap-fort-glyph |
| Maps | map-atlas, map-directions-visapur, map-active-visapur |
The Wrapped find polaroids reuse the Discover `Finds/` photos already in the project.

## 5. Motion
| Interaction | Spec |
|---|---|
| Segment / stack-grid switch | crossfade + slight scale 0.98→1, 0.25 s |
| Bring back card to front | spring(0.45, bounce 0.15) |
| Lift ticket | matchedGeometryEffect, spring(0.5, bounce 0.2); others fade to 28% |
| Turn over | rotation3DEffect Y 0→180, 0.6 s ease-in-out, face swap at 90°, perspective 0.5 |
| Push screens | system push; sheets system |
| Wrapped / recap | fullScreenCover; slides crossfade 0.35 s; progress dashes fill linearly |
| Pass issued | existing PassIssuedView |
Reduce Motion: no 3D flip (crossfade), no confetti, springs → 0.25 s ease.

## 6. Sample data — label, don't ship as real
All dates, crews, stats, quests, rarities, weather, map tiles (not georeferenced), trailhead coordinates,
"42 MB", season totals, stamp finds.
