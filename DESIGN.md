# DALOY — Design System & Technical Specifications

> **Project Title:** Development of a Sensor-Based Flood Monitoring App and Road Passability Advisory System  
> **Acronym:** DALOY (*Filipino for "flow"*)  
> **Target Audience:** Commuters, motorists, local residents, and disaster response personnel.  
> **Design Tone:** Smooth modern transit utility with a serious public-safety character.  
> **Visual Reference:** [FloodAlert / PegelAlarm: Waterlevel Alerts](https://play.google.com/store/apps/details?id=at.pegelalarm.app), HazardHunterPH, FEMA App, and Material Design 3.

---

## 1. System Architecture & Context

### 1.1 End-to-End Data Pipeline
```
[Water Level Sensor] ──> [ESP32 Microcontroller] ──(Wi-Fi)──> [Firebase Realtime DB] ──> [DALOY Flutter App]
```

### 1.2 Current Phase
- **Frontend Focus:** Exclusive implementation of the Flutter mobile client using mock data and decoupled repositories.
- **Backend Readiness:** Clean separation of data models, repositories, and UI to allow plug-and-play Firebase Realtime Database integration later without screen refactoring.
- **No official thresholds assumed:** All water levels and flood stage limits use clearly labeled illustrative mock telemetry.
- **Mock Data Location:** All mock sensor stations are located in barangay Sibacan, Balanga City, Bataan, Philippines. Coordinates and station names reflect real monitored crossings in this area.

---

## 2. Core Domain Models & Rules

### 2.1 Road Passability Conditions
| Condition | Advisory Meaning | Visual Severity | Action for Commuter |
| :--- | :--- | :--- | :--- |
| **Safe** | Passable to all vehicle types (light & heavy). | Normal / Green | Proceed as normal. |
| **Caution** | Passable to **heavy vehicles only** (buses, trucks, high-clearance SUVs). Impassable to light vehicles (sedans, motorcycles, tricycles). | Warning / Amber | Light vehicles must divert. |
| **Not Passable** | Completely impassable to **all vehicles**. Hazardous flood depth or high velocity. | Critical Danger / Red | Do not attempt to cross. Use alternate routes. |

### 2.2 Data Freshness (Strict Separation Principle)
Data freshness is strictly segregated from road passability status.
- **Current:** Telemetry received within the acceptable freshness window (e.g., $< 15$ minutes). Full confidence.
- **Stale:** Telemetry timestamp exceeds the fresh threshold.
  > [!IMPORTANT]
  > **Critical Safety Rule:** A stale **Safe** reading must NEVER be displayed as confirmation that a road is currently safe. Stale readings must display an explicit warning tag and desaturated status cues.
- **Unavailable:** Sensor offline, network packet loss, or station under maintenance. Water level displayed as `-- cm` with an offline badge.

---

## 3. Brand Identity & Visual Language

### 3.1 Tone & Personality
- **Tone:** Smooth, modern transit utility with a serious, reliable civic-safety tone.
- **Visual Feel:** Clean, uncluttered, high-legibility cards, crisp hydro-spatial mapping, and high-contrast alert indicators.

### 3.2 Logo & Top Search Presentation
- **Main Shell Header:** No persistent top app bar across the three primary tabs (`Map`, `Monitoring`, `History`). On the Map screen, a floating search pill occupies the top safe area with the compact DALOY logo badge on the left and *"Search..."* prompt. Monitoring and History use their large screen titles inside the top safe area.
- **Settings Entry:** A separate circular Settings island (`Icons.settings_outlined`) sits to the right of the floating bottom dock.
- **Logo Asset:** Placeholder custom icon widget in initial implementation. The finalized `.png` / `.svg` vector asset will be provided by the user and dropped into assets.

---

## 4. Color Palette (FloodAlert / PegelAlarm Inspired)

Directly modeled after the functional, high-clarity hydrological palette of **FloodAlert (PegelAlarm)**, balancing deep water blues with standard emergency alert gradations:

### 4.1 Primary Brand & Surface Colors
| Token Name | Hex Code | Visual Preview / Description | Usage |
| :--- | :--- | :--- | :--- |
| `primary` | `#0277BD` | Hydro Blue | Top App Bar, active navigation tabs, primary CTA buttons |
| `primaryContainer` | `#E1F5FE` | Soft Water Tint | Selected chip backgrounds, active card highlight borders |
| `primaryDark` | `#01579B` | Deep Oceanic Blue | Status bar, elevated headers, high-contrast badges |
| `secondary` | `#0097A7` | River Cyan | Secondary actions, water trend graphs, live indicators |
| `background` | `#F4F7F9` | Crisp Ice Cool Gray | Main screen scaffold background |
| `surface` | `#FFFFFF` | Pure White | Elevated cards, bottom sheets, dialogs |
| `surfaceVariant` | `#EDF2F7` | Subtle Slate | Card borders, dividers, unselected tab items |
| `textPrimary` | `#0F172A` | Slate Ink | High-emphasis headings, location names, primary numbers |
| `textSecondary` | `#475569` | Cool Slate | Timestamps, subtitles, secondary metadata |
| `textMuted` | `#94A3B8` | Muted Gray | Inactive labels, disabled hints |

### 4.2 Road Condition Alert Colors (Functional Tiers)
| Status | Badge Background | Text / Icon Color | Border / Accent | Semantic Meaning |
| :--- | :--- | :--- | :--- | :--- |
| **Safe** | `#DCFCE7` (Mint Green 100) | `#15803D` (Forest Green 700) | `#86EFAC` | Passable to all vehicles |
| **Caution** | `#FEF3C7` (Amber 100) | `#B45309` (Deep Amber 700) | `#FDE68A` | Passable to heavy vehicles only |
| **Not Passable** | `#FEE2E2` (Crimson 100) | `#B91C1C` (Signal Red 700) | `#FCA5A5` | Impassable to all vehicles |

### 4.3 Data Freshness Indicators
| State | Badge Style | Icon / Indicator | Behavior |
| :--- | :--- | :--- | :--- |
| **Current** | Subtle Teal / Emerald dot | `Icons.check_circle_outline` or live dot | Normal display |
| **Stale** | Desaturated gray-amber badge (`#F5F5F4` / `#78716C`) | `Icons.warning_amber_rounded` | Shows "Stale Data — Verify Condition" notice |
| **Unavailable** | Muted gray dashed pill (`#F1F5F9` / `#64748B`) | `Icons.cloud_off_rounded` | Shows "Offline" with last known timestamp |

---

## 5. Typography System (Hybrid Academic-Utility)

Based on **Alternative 1**, DALOY uses a hybrid typographical hierarchy that combines academic research authority on titles with high-speed commuter legibility for telemetry:

### 5.1 Font Families
- **Display & Headings:** `Inter` (with fallback to `sans-serif`).
  - Used for: App bar title ("DALOY"), screen headings, station names on cards, dialog titles.
  - Conveys: Modern, clean transit-utility feel with high legibility at small sizes.
- **Body, Numbers & Metadata:** Clean Sans-Serif (`Roboto` / `Inter` / system default sans-serif).
  - Used for: Water depth readouts (e.g., `42 cm`), road passability badges (`Safe`, `Caution`, `Not Passable`), timestamps, coordinate data, chart axes, navigation bar labels.
  - Conveys: High-clarity, instant readability, and glanceability in outdoor commuter conditions.
- **Font Size Scaling:** Disabled. All text sizes are fixed in `sp` and do not scale with the device's system font size setting, ensuring uniform typography across all devices and users.

### 5.2 Typographic Hierarchy
| Style Role | Font Family | Size (sp) | Weight | Line Height | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `displayLarge` | Inter | 32 | Bold (700) | 1.2 | Prominent page titles, hero headers |
| `headlineMedium` | Inter | 22 | Bold (700) | 1.25 | Location / station names on cards |
| `titleLarge` | Inter | 18 | SemiBold (600) | 1.3 | Top app bar title, section headers |
| `titleMedium` | Sans-Serif | 16 | Medium (500) | 1.3 | Card subtitles, sheet headers |
| `bodyLarge` | Sans-Serif | 15 | Regular (400) | 1.4 | Paragraph text, About descriptions |
| `bodyMedium` | Sans-Serif | 14 | Regular (400) | 1.4 | List items, secondary info |
| `labelLarge` | Sans-Serif | 14 | SemiBold (600) | 1.2 | Primary action buttons, tab labels |
| `labelMedium` | Sans-Serif | 12 | SemiBold (600) | 1.2 | Road condition badges, chart labels |
| `labelSmall` | Sans-Serif | 11 | Regular (400) | 1.2 | Timestamps, freshness indicators |
| `numericTelemetry` | Sans-Serif | 24 | Bold (700) | 1.1 | Water level readings (`42 cm`) |

---

## 6. Spacing Scale, Dimensions & Card Geometry

### 6.1 "Breathy & Spacious" Layout Scale
In accordance with user direction, the interface employs a spacious, breathy rhythm that avoids visual congestion and facilitates rapid scanning:

| Token Name | Value | Usage |
| :--- | :--- | :--- |
| `spaceXs` | 4 dp | Micro gaps (icon-to-text in badges) |
| `spaceSm` | 8 dp | Tight element pairing |
| `spaceMd` | 16 dp | Intermediate spacing |
| `spaceLg` | 20 dp | **Standard screen margin** & internal card padding |
| `spaceXl` | 24 dp | Vertical separation between dashboard sections |
| `space2Xl`| 32 dp | Major component group separations |

### 6.2 Border Radii (Smooth Transit — Option A)
- **Cards & Containers:** `16 dp` corner radius (`BorderRadius.circular(16)`).
- **Status Badges & Pills:** `12 dp` or capsule (`BorderRadius.circular(20)`).
- **Interactive Buttons:** `12 dp` corner radius.
- **Modal Bottom Sheets:** `24 dp` top corner radius (`BorderRadius.vertical(top: Radius.circular(24))`).

### 6.3 Card Style: Hybrid (Outline + Ambient Elevation)
- **Surface:** Pure White (`#FFFFFF`).
- **Border:** 1 dp crisp slate outline (`#E2E8F0`).
- **Elevation:** Subtle ambient drop shadow (`elevation: 2.0`, shadow color `Color(0x0D0F172A)`).
- **Visual Outcome:** Structured, tactile, and distinct from the `#F4F7F9` scaffold background without feeling heavy.

### 6.4 Floating Island Dock & Settings Island
- **Floating Pill Dock:** Pure White (`#FFFFFF`) capsule (`62 dp` height) inset within `20 dp` horizontal margins and floating `16 dp` above the bottom safe area, with a `1 dp` border (`#E2E8F0`) and soft ambient shadow.
- **Interaction Style:** Active destination highlights with a soft Hydro Blue pill (`#E1F5FE`), Primary Hydro Blue (`#0277BD`) icon, and bold label.
- **Inactive Items:** Neutral Cool Slate (`#475569`).
- **Destinations:** `Map`, `Monitoring`, `History` (persistent labels for instant recognition).
- **Settings Circle Island:** Separate `62 dp` Pure White (`#FFFFFF`) circular button positioned `12 dp` to the right of the pill dock with matching border and shadow, opening `/settings`.
- **Auto-Collapse Behavior:** When an active route summary card or a station detail modal sheet is open on the Map screen, the floating dock collapses into a compact circular toggle button (`44 dp`) on the right edge (tucked below the Recenter button) so bottom popups and cards remain unobstructed; tapping it expands/hides the dock on demand, and the station modal sheet renders on the root navigator above the shell.

### 6.5 Marker Animation Behavior (Map Tab)
- **Safe Stations:** Static, solid marker pin (Emerald Green `#15803D`) with clear water icon.
- **Dangerous Stations (Caution & Not Passable):**
  - **Core Pin:** High-visibility amber/red marker with alert glyph.
  - **Animated Pulse Halo:** Continuous 1.8-second loop. Expands outward from $1.0\times$ to $2.5\times$ radius while smoothly fading opacity from $0.6 \rightarrow 0.0$ to create a radar alert pulse.
  - **Zero Heavy Dependencies:** Handled using native Flutter `AnimationController`.

### 6.6 Orientation Constraint
- **Portrait/Vertical Only:** The application supports portrait orientation exclusively. Device rotation to landscape/horizontal is locked; the UI remains vertical on all screen orientations.

---

## 7. Information Architecture & Navigation (Map-First Redesign)

The application employs a **Map-First Experience** where the primary landing screen is an immersive interactive map, complemented by a dedicated Monitoring feed and historical analytics:

```mermaid
graph TD
  Root[DALOY Application Shell]
  Root --> BottomDock[Floating Island Dock: 3 Tabs + Circular Settings Island]

  BottomDock --> Tab1[Map Screen - Default Landing]
  BottomDock --> Tab2[Monitoring Screen - Card Feed]
  BottomDock --> Tab3[History Screen - Analytics & Charts]
  BottomDock --> Settings[Settings Screen]

  Tab1 --> FloatSearch[Top Floating Search Bar: Logo + Search Placeholder]
  FloatSearch -->|Tap| SearchView[Dedicated Search Screen]
  SearchView --> SummaryBar[Compact Summary Bar: Total, Safe, Caution, Impassable, Stale]
  SearchView --> SearchList[Status-Dot Minimalist Results List]
  SearchList -->|Select Station| Tab1

  Tab1 -->|Marker Tap or Search Select| BottomSheet[Station Modal Bottom Sheet]
  BottomSheet -->|View History CTA| HistoryDetail[Station History Detail Screen]
  Tab2 -->|Card Tap| Tab1
```

### 7.1 Primary Landing Screen: Map-First Overview
- **Landing Default:** Launching DALOY opens directly into the full-bleed **Map** viewport (`/map`), extending behind the status bar and centered on barangay Sibacan, Balanga City, Bataan (14.6896° N, 120.5464° E) at zoom level 16 to frame all active sensor nodes clearly.
- **Top Search Bar (Replaces Top Bar):** Positioned over the top of the map directly below the status bar safe area:
  - **Left:** Compact DALOY logo icon badge (without text).
  - **Middle / Right:** Search placeholder *"Search..."* and search icon.
- **Top Context Chips:** The `'Sibacan Road · Balanga City'` pill and compact floating offline pill (when offline) sit directly below the floating search bar.
- **Camera State Preservation:** Camera position (pan/zoom) is preserved when switching between bottom tabs.
- **Floating Recenter Button:** Located at bottom-right (`Icons.my_location_rounded`), resets viewport to frame all stations in barangay Sibacan, Balanga City, Bataan.
- **Sibacan Boundary Border:** A translucent Hydro Blue polygon outline (`#0277BD`, 2.0px stroke, 8% fill) traces the exact barangay boundary (sourced from `assets/sibacan_boundary.geojson`, OpenStreetMap relation 3547957 / PSGC 0300803017). Always visible; never obscures markers or labels.
- **Map Scrolling:** Unrestricted — users may pan and zoom freely across the map. No boundary restrictions are enforced in this version.
- **Marker Animation:**
  - `Safe`: Static green pin with water drop icon.
  - `Caution` & `Not Passable`: Soft 2.0-second radar pulse ($1.0\times \rightarrow 2.0\times$, opacity $0.45 \rightarrow 0.0$) ensuring high visibility without visual clutter.
- **Station Selection:** Tapping a marker or choosing a result in Search zooms the camera to the coordinate and slides up the **Modal Bottom Sheet**.

---

### 7.2 Dedicated Search Experience
Accessed by tapping the floating search bar on the Map screen.

**Layout (top to bottom):**
1. **Search Input Bar** — Full-width text field with back arrow `←` on the left and a clear `✕` button on the right when text is present. Autofocuses immediately on open.
2. **Compact Horizontal Summary Bar (Always Visible)** — Two rows inside a card, dot-separated, no emojis, no capsule containers:
   - **Row 1:** `● 1 Safe   ● 1 Caution`
   - **Row 2:** `● 1 Impassable   ● 1 Stale` (Stale shown only when data freshness requires caution)
   - Each item: colored dot + count + label. Updates reactively as the query filters the list.
3. **Result Rows (Plain List, No Card Boxes)** — Results are plain rows separated by hairline dividers. No elevation, no surface color, no border radius:
   - **Line 1:** Station / Road name in Inter SemiBold.
   - **Line 2 (Subtitle):** `Municipality · water level · time ago`. All on one line, clean and scannable. If stale, the timestamp reads `3h ago (Stale)` as plain text.
   - No status dots, no status words, no emojis in the row. The user reaches the full condition detail via the bottom sheet after tapping.
4. **Empty State** — Plain centered message when no stations match the query:  
   *"No monitored road matches '[query]'."*  
   Followed by a small muted note: *"DALOY currently monitors 3 sensor crossings in barangay Sibacan, Balanga City, Bataan."*  
   A plain text button: `Clear Search`.

**Selection Action:** Tapping any row closes the search screen, returns to the Map, animates the camera to that station, and opens its detail bottom sheet.

---

### 7.2.1 Future Feature: Search Scope Limitation (Not Implemented)
**Planned but not yet implemented.** Future versions may restrict search results to barangay Sibacan, Balanga City, Bataan only. Users would be able to pick a location/destination only within Sibacan. Auto-calculation of pathing between Sibacan locations is a further future consideration and is not part of the current scope.

**Current behavior:** Search is not geographically restricted; results are limited to the 3 mock stations configured in the app.

---

### 7.3 Monitoring Screen (Linear Minimalist Card Architecture)
- **Tab Placement:** Second destination in bottom navigation bar (`Monitoring`).
- **Linear Reading Hierarchy (Zero Top-Right Clutter, Zero Capsules, Zero Emojis):**
  1. **Line 1 (Location Name):** Clean title in Inter Bold (`headlineMedium`, 20 sp). Nothing in the top-right corner to allow full breathing room.
  2. **Line 2 (Area / Municipality):** Muted city / barangay subtitle (`bodyMedium`, Inter Regular).
  3. **Line 3 (Passability Guidance):** Plain colored text without pill background, border, or emojis:
     - `Passable to all vehicles` (Forest Green `#15803D`)
     - `Passable to heavy vehicles only` (Alert Amber `#B45309`)
     - `Impassable to all vehicles` (Signal Crimson `#B91C1C`)
  4. **Line 4 (Mini-Map Preview):** Clean ~120 dp rounded mini-map snapshot positioned **above the water level**, stripped of all overlay chips, labels, or decorative tags.
  5. **Line 5 (Telemetry & Bottom-Right Timestamp Footer):**
     - **Bottom-Left:** Prominent numeric water level readout (`42.0 cm` in Inter Bold) + rate trend (`Rising`). No unicode arrow emojis.
     - **Bottom-Right:** Relative time elapsed (`4m ago`, or `3h ago (Stale)` if stale) in clean muted typography. Zero emojis.
- **Strict Stale Rule:** If data is stale, the bottom-right timestamp reads `3h ago (Stale)` and the passability text is desaturated to prevent false confirmation of safety.
- **Interaction:** Tapping anywhere on the card switches immediately to the **Map** tab, focused on that station with its detail bottom sheet presented.

---

### 7.4 Map Station Detail Modal (De-cluttered)
The modal bottom sheet that appears when a marker is tapped or a search result is selected.

**Layout (top to bottom, nothing nested in colored boxes):**
1. **Drag handle** — Centered pill at the top.
2. **Station Name** — Inter Bold, 20 sp. Full width.
3. **Municipality** — Inter Regular, muted slate color.
4. **Passability advisory** — Plain colored text. No background capsule, no border, no emoji:
   - `Passable to all vehicles` (Forest Green `#15803D`)
   - `Passable to heavy vehicles only` (Amber `#B45309`)
   - `Impassable to all vehicles` (Crimson `#B91C1C`)
5. **Stale notice (if applicable)** — Shown only when data is stale. Plain prose, muted amber color, no warning box or emoji:  
   *"Data is stale (updated 3h ago). Field conditions may have changed."*
6. **Unboxed metric row** — Three values displayed inline without container borders:  
   `42.0 cm` &nbsp;·&nbsp; `Normal Stage` &nbsp;·&nbsp; `Rising`
7. **Primary action button** — `View Historical Readings`. Clean, standard M3 filled button. No icon arrows.

---

### 7.5 History Tab & Detail Analytics (Zero Capsules, Linear Layout)
- **Tab Placement:** Third destination in bottom navigation bar (`History`).
- **Station List Cards:**
  - Follows the same clean linear structure as the Monitoring cards. No capsule badges, no divider lines, no emoji:
    - **Line 1:** Station Name (Inter Bold)
    - **Line 2:** Area / Municipality (Inter Regular, muted)
    - **Line 3:** Passability guidance in plain colored text (same color rules as Monitoring)
    - **Line 4 (Footer Row):** Current water level (`42.0 cm`) and 24h peak (`Peak: 58.0 cm`) on the left; relative timestamp (`4m ago` or `3h ago (Stale)`) on the right.
  - The entire card is a single clean touch target. No buttons or chevrons inside the card.
- **Detail Screen (`StationHistoryDetailScreen` → title "Analytics"):**
  - **Linear header:** Station Name (Inter Bold) → Area/Municipality (Inter Regular, muted) → Passability guidance in plain colored text (no capsule, no border, no emoji)
  - **Water-Level Chart Card:** `fl_chart` curve with gradient fill and dashed threshold lines. Choice chips (24h / 7d / 30d) inside the card header. Increased internal padding so content doesn't crowd the edges.
  - **Telemetry Log Table:** Toggleable with an arrow-down indicator. Collapsed by default; tapping expands to show clean rows: depth value · plain status text · timestamp. No colored pill containers around status words. Zero emojis.

---

### 7.6 Settings & About
- Accessed via the circular Settings island on the right side of the floating bottom dock.
- Settings menu with general preferences placeholders and an About DALOY tile.
- About screen contains structured academic research documentation in clean typography.

---

## 8. Technical Stack & Architecture

### 6.1 Evaluated Flutter Packages
- **State Management:** Riverpod (`flutter_riverpod`) — for reactive, testable state without boilerplate.
- **Routing:** GoRouter (`go_router`) — declarative navigation with deep-linking support across tabs.
- **Map Engine:** `flutter_map` + `latlong2` — OpenStreetMap tile rendering without Google Play Services or paid API keys.
- **Charts:** `fl_chart` — smooth, customizable water level trend visualizations.
- **SVG Rendering:** `flutter_svg` — crisp rendering of vector logos and weather/water icons.

### 6.2 Proposed Directory Organization
```
flutter/lib/
  main.dart
  app/
    app.dart
    router.dart
  config/
    app_colors.dart      // Centralized design tokens for colors
    app_sizes.dart       // Padding, radius, card dimensions, elevation
    app_typography.dart  // Font families, weights, text styles
    app_strings.dart     // Centralized UI strings, labels, and placeholders
    app_theme.dart       // Material 3 ThemeData definition
  core/
    models/
      monitoring_station.dart
      water_reading.dart
      road_condition.dart
      data_freshness.dart
    widgets/
      road_condition_badge.dart
      freshness_badge.dart
      station_mini_map.dart
      animated_danger_marker.dart
  features/
    home/
      screens/home_screen.dart
      widgets/station_card.dart
    map/
      screens/map_screen.dart
      widgets/station_bottom_sheet.dart
    history/
      screens/history_screen.dart
      screens/station_history_detail_screen.dart
      widgets/water_level_chart.dart
    settings/
      screens/settings_screen.dart
      screens/about_screen.dart
  data/
    mock/
      mock_stations.dart
      mock_readings.dart
    repositories/
      station_repository.dart
```

---

## 7. Approved Decisions Log

| Date | Category | Approved Decision | Status |
| :--- | :--- | :--- | :--- |
| Nov 20, 2026 | **Visual Identity** | Modern transit utility with serious public-safety character. | Approved |
| Nov 20, 2026 | **App Bar** | Option 1: `[Placeholder Logo Icon] DALOY` on left; Settings icon on right. User to provide asset later. | Approved |
| Nov 20, 2026 | **Color Palette** | FloodAlert / PegelAlarm inspired palette (Hydro Blue `#0277BD`, Slate background, standard Green/Amber/Red safety tiers). | Approved |
| Nov 20, 2026 | **Typography** | Under evaluation (Times New Roman vs. Modern Sans / Serif pairings). | Open |
| Nov 20, 2026 | **Component Specs** | Spacing, border radius, card elevation, and badge style. | Open |
