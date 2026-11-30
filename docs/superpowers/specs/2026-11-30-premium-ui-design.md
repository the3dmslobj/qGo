# Premium UI redesign: cobalt "Midnight"

Status: design, awaiting approval · 2026-11-30 · builder check done

## Intent and why

qGo works, but its look doesn't feel premium. The current pure black-and-white
theme (monochrome, hairline cards, grey status tiers, heavy sans headings) was
the first attempt at "clean and minimal"; the owner looked at it and said
*everything* feels off. They want qGo to feel like the premium apps they
admire: a concept iOS banking app (Conceptzilla), Public, Wise and Headspace.

What they took from those, in their own choices during brainstorming:

- **Layout: "Midnight"**: a coloured top area with one big, confident number
  (for qGo: the ready time), a white sheet with rounded top corners sliding
  over it, small square action tiles, a clean list, and a floating pill-shaped
  navigation bar. They liked this layout most.
- **No gradient.** The gradient + grain hero "doesn't match the vibe". A **flat
  colour top** is what they want.
- **Colour: cobalt** `#1F3FBF` as qGo's brand colour.
- **Small status colours** (green / amber / red as dots and chips), with cobalt
  staying the main colour. This deliberately brings back colour that the
  monochrome pass removed, so "Late" and "Ready" read at a glance.
- They confirmed the look carries across the student home, cart and staff
  board mockups.

Chosen mockups (open in a browser; they were shown inside a frame that adds
its own styles, so treat them as visual reference, not production CSS):
`2026-11-30-premium-ui-mockups/` — `midnight-top.html` (option 3 "Solid
colour" is the chosen top), `colour.html` (option 1 "Cobalt" chosen),
`screens.html` (home, cart, staff board; status option A chosen).

## Goals

1. A new visual identity applied to **every screen** of the Flutter app
   (student and staff), plus the **admin dashboard** (`admin/`), the **guide
   site** (`docs/site/`, `tool/guide/`), the **app icon** and the **splash**.
2. The Midnight structure on screens where it fits (see Screens), and the same
   tokens, type and components everywhere else, so the product reads as one.
3. Status is quick to read: small semantic colour plus the existing label and
   icon.
4. Everything that works today keeps working: ordering, live updates, push,
   QR hand-over, late pickup, invite codes, 2× text, screen readers, dark mode.

## Non-goals

- No changes to behaviour, data, the database, routes or which tabs exist.
- No new features. (Stall photos don't exist in the data; don't add them.)
- No change to the copy except where a new layout needs a short label
  (e.g. a greeting on the home top).

## Anti-goals (a failure even if it "works")

- Gradients, glass/blur effects, grain or glow: the owner rejected them.
- Colour everywhere. Cobalt is the one brand colour; green/amber/red appear
  only as small status dots, chips and the "Late" signal, never as big fills.
- A generic stock-Material look (default NavigationBar, tinted M3 surfaces,
  square-ish buttons).
- Losing accessibility: contrast below WCAG AA, tap targets below 48dp (64dp
  for staff actions), text that clips or overflows at 2×, broken reduced
  motion.
- Breaking the test suites or shipping screens the tests no longer cover.

## Constraints

- Flutter 3.50 / Dart 3.14, `material_ui` package (never
  `package:flutter/material.dart`), Riverpod 3 codegen, go_router.
- Fonts and icons are bundled (works offline): Plus Jakarta Sans and
  Phosphor are already in `assets/fonts` with constants in
  `lib/core/theme/app_icons.dart`. **Add Instrument Serif Regular**
  (OFL, from `google/fonts` `ofl/instrumentserif`, a static TTF) the same way,
  with its licence file.
- Status tones are centralised in `lib/core/theme/status_colors.dart`
  (`StatusTone`, `context.tone()`, `ToneChip`), the theme in
  `lib/core/theme/app_theme.dart`, tokens in `tokens.dart`, the tab shell in
  `lib/core/widgets/app_shell.dart`. Build on these rather than around them.
- Existing tests: 457 Flutter tests (including `test/a11y` large-text,
  tap-target, label and contrast checks in light and dark), 183 database checks,
  51 Deno tests. The database and Deno suites are unaffected; the Flutter ones
  must all pass at the end, updated where layouts change.
- Another session has uncommitted edits in `docs/site/index.html`,
  `docs/site/system.html`, `tool/guide/*`, `docs/FLUTTER_GUIDE.md` and
  `lib/features/auth/presentation/auth_controller.dart`. Don't overwrite or
  commit them; coordinate (or do the guide-site restyle last, once that work
  has landed).
- Commits: Conventional Commits, small and focused, no AI attribution.

## Approaches considered

1. **New building blocks, then rebuild each screen on them** *(chosen)*.
   Tokens and fonts first, then a small set of shared components, then each
   screen in turn, then admin, guide, icon and splash. Logic, providers and
   repositories are untouched; each screen's tests are updated as it changes,
   so the app works at every step.
2. **Theme-only reskin**: swap colours and fonts, keep today's layouts.
   Rejected: none of the Midnight layout (cobalt top, sheet, big serif time,
   floating nav) would appear, and the owner said everything feels off.
3. **Rewrite all screens from scratch**. Rejected: high risk to working
   behaviour and the 2× text work, and all 457 tests redone for no gain.

The owner picked approach 1.

## The design

### Colour (decided: cobalt + small status colours; exact values are my calls)

| Token | Light | Dark | Use |
|---|---|---|---|
| `cobalt` | `#1F3FBF` | `#1F3FBF` (top areas), `#6F8BFF` (buttons/links on dark surfaces) | brand: top areas, primary buttons, selected nav pill, selected slot, links |
| `onCobalt` | `#FFFFFF` | `#FFFFFF` | text/icons on cobalt |
| `cobaltSoft` | `#E7ECFB` | `#1C2547` | action-tile icon wells, "New" chip, selected-row tint |
| `ink` | `#0B0D12` | `#F5F6F8` | main text; the black "Place order" / "Hand over" bar (light) |
| `surface` | `#FFFFFF` | `#0F1218` | sheets, cards, page |
| `surfaceSoft` | `#F3F4F7` | `#181C24` | tiles, stall rows, steppers, page behind cards (staff board) |
| `line` | `#ECEEF2` | `#252A35` | dividers |
| `mute` | `#6B7280` | `#9AA1AE` | secondary text |
| `ok` / `okText` / `okSoft` | `#12A150` / `#0E7A3D` / `#E3F5EA` | `#3CCB7F` / `#7FE3AA` / `#12301F` | ready, collected, quiet |
| `warn` / `warnText` / `warnSoft` | `#B8790C` / `#8A5A00` / `#FBF0DC` | `#F0B341` / `#F6CF80` / `#33260B` | preparing, busy, delayed |
| `bad` / `badText` / `badSoft` | `#D23C2A` / `#B3261E` / `#FDE8E5` | `#FF6B5A` / `#FFA597` / `#3A1512` | late, cancelled, no-show, very busy, full, errors |

- Dots use the base status colour (non-text, ≥3:1). Chips use `*Soft` fill
  with `*Text` text (≥4.5:1). Never put status-coloured text on white except
  the `*Text` shades.
- The builder may adjust any value to meet AA in both themes; keep the hues.

**Status mapping** (replaces today's grey tiers in `StatusColors`):
placed/accepted → cobalt-soft "Received"; preparing → warn; ready → ok;
collected → ok (muted); cancelled/no_show → bad; late pickup → bad chip
"Late N min"; stall Quiet → ok, Busy → warn, Very busy → bad; slot Full → mute
(disabled), "N left" → mute text; errors → bad.

### Type (my call, shown in every mockup)

- **Instrument Serif** (regular only) for the big moments, never below 24px:
  the ready time, order numbers (`#A042`), screen/hero titles ("Your order",
  "What's for lunch?"), stall name on the staff board.
- **Plus Jakarta Sans** for everything else, weights 500–800. Small uppercase
  "kicker" labels (11–12px, letter-spacing ~1px) above sections and in tops.
- Keep `fontFamilyFallback` so "฿" and Thai render.

### Shape and depth (my call)

- Buttons are **pills** (stadium). Primary: cobalt fill. Strong commit actions
  where cobalt is already around (checkout "Place order"): ink fill.
  Secondary: `surfaceSoft` fill, ink text. No outlined buttons except where a
  form needs a quiet option.
- Sheet top radius 26; cards 20; tiles 14; chips and inputs pill / 14.
- Flat: no elevation on cards. Only the floating nav and sticky bottom bars
  (checkout, cart bar) get a soft shadow.

### Shared components

| Component | What it is |
|---|---|
| `CobaltTop` + sheet scaffold | Cobalt top area (status-bar safe) holding a kicker, a serif headline or big time, optional trailing chip; a white `surface` sheet with 26 radius overlapping it by ~30dp, scrolling content inside. |
| `FloatingPillNav` | Replaces the stock `NavigationBar` in `AppShell`: a white pill with soft shadow, floating above the bottom inset; selected destination is a cobalt pill (icon + label), others mute. Content gets bottom padding so nothing hides under it. **Shown only on the tab root screens** (Stalls, Orders, Profile; Board, Menu, Capacity, staff Profile). Screens opened inside a tab (stall menu, cart, tracker, join staff, staff order detail, scan) hide it, as iOS apps do, and use their own bottom bar (cart pill, checkout bar) or none. Routes and tabs don't change; only the bar's visibility does. *(my call)* |
| `ActionTile` | Square-ish `surfaceSoft` tile, small cobalt icon well, uppercase label (Show QR / Reorder / Cancel). |
| Pill buttons | Primary / ink / soft variants via theme, min height 48 (64 on staff actions). |
| `StatusDot`, `StatusChip` | Dot + label, and soft chip, driven by `StatusTone`. |
| Pill quantity stepper, slot chip | As in the cart mockup; selected slot cobalt. |
| Kicker label | The small uppercase section label. |

### Screens

Student
- **Stalls home**: cobalt top with greeting kicker + serif "What's for
  lunch?"; if the student has an active order, a translucent-white row in the
  top showing `#A042 · stall`, status and the serif ready time (taps to the
  tracker). With several active orders it shows the one ready soonest, and
  the kicker reads "2 active orders" (tapping goes to the Orders tab). *(my
  call)* Sheet lists stalls as `surfaceSoft` rows: icon tile (Phosphor icon
  on `cobaltSoft`, no photos), name, description, busy dot + label and earliest
  pickup; closed stalls dimmed with "opens 13:00".
- **Stall menu**: cobalt top with stall name (serif), description and busy
  dot; sheet with category kickers and dish rows; sold-out dishes dimmed with a
  chip. Cart bar floats as a pill (the tab nav is hidden here, so they never
  stack). On the home screen, where the nav shows, the cart pill sits just
  above the nav when the cart has items. *(my call)*
- **Cart**: white page, serif "Your order", pill steppers, pickup-time slot
  chips (selected cobalt, full dimmed), payment row, ink pill "Place order ·
  12:50 · ฿120" bar.
- **Order tracker**: the chosen Midnight screen: cobalt top with stall kicker,
  serif `#A042`, kicker "Preparing · ready at", big serif time, line with
  minutes left, a **three-part** progress bar matching the existing three
  steps (Received → Preparing → Ready; keys and "Step N of 3" stay); sheet
  with action tiles for what's possible today: **Show QR** while active,
  **Cancel** only while placed, **Reorder** only once the order is finished
  (collected, cancelled, not collected), as the Orders tab does today. No new
  behaviour. *(my calls; the mockup's four segments and Reorder on an active
  order were illustrative)* The QR stays its own
  full-contrast card (shown from "Show QR" or inline when ready, builder's
  call). Late → bad chip in the top. Delayed → warn note.
- **Orders**: serif title, active orders first as cards with status chip and
  serif time, past orders as rows with Reorder.
- **Profile, sign-in, join staff, splash**: same tokens; sign-in gets a
  cobalt top with the wordmark.

Staff
- **Board**: cobalt top with serif stall name, Scan pill (white on cobalt,
  48dp), and the big 64dp **Scan QR** button stays at the bottom in thumb
  reach, sitting above the floating nav (both exist today; keys `scan-action`
  and `scan-fab` stay). *(my call)* Tab pills (New / Preparing / Ready with counts; wide layout keeps columns);
  `surfaceSoft` page with white order cards: serif number, chip (New cobalt-soft,
  Late bad), meta line, note, big pill action (cobalt; "Hand over" ink).
  Paused banner as a warn-soft row.
- **Order detail, scan, menu control, capacity (with invite codes)**: same
  language; scan result uses ok/bad soft panels.

Elsewhere
- **Admin dashboard** (`admin/src/styles.css` + small markup tweaks): cobalt
  for primary buttons, active stall row and active tab; serif for page titles
  and big codes; status chips with the same tokens; light + dark.
- **Guide site** (`tool/guide/template.html`, rebuilt into `docs/site/`):
  cobalt accent for links and the active contents item, serif headings. Do
  this after the other session's guide edits land.
- **App icon / splash** (`tool/icon/render_icon_test.dart`, pubspec config):
  white "q" mark on cobalt; splash cobalt with white mark in both themes.

### Dark mode (my call)

Kept. Cobalt tops stay cobalt; sheets and pages use the dark `surface`;
primary buttons and links on dark surfaces use the lighter cobalt.

### Motion (my call)

No new animation beyond what exists. Keep reduced-motion handling.

## Verification

- `flutter analyze` clean; all Flutter tests pass (updated for new layouts),
  including every `test/a11y` check in light and dark at 2× text.
- Database and Deno suites still pass (untouched).
- `flutter test tool/screenshots` regenerated; review each in light and dark.
- Run on the iOS simulator and click through student and staff flows.
- Admin builds (`npm run build`, `npm test`) and is redeployed; guide rebuilt
  and redeployed once its other edits land.

## Left to the builder

- Exact pixel values for spacing/sizes within the shapes above; exact dark
  colours within AA.
- Which Phosphor icon represents each stall (by name keywords or a neutral
  default) and each action.
- How to restructure widget code per screen, and the order screens are done in
  (student first is suggested).
- Whether the tracker shows the QR inline when ready or behind "Show QR".
- How to update each test (keys may stay or change; behaviour assertions
  must stay).
