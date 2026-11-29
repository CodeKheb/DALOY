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

## 4. Color Palette (Material 3 · Hydro-Seeded Light & Dark)

DALOY uses an expressive **Material 3 (Material You)** hydro-blue seeded tonal color system (`ThemeExtension<DaloyColors>` via `context.daloyColors`, where `ColorScheme`'s `surfaceContainerLow` / `surfaceContainerHigh` / `surfaceContainerHighest` map to `surfaceLow` / `surfaceHigh` / `surfaceHighest` on `DaloyColors`), defaulting to `ThemeMode.system` with a **Dark Mode** toggle in **Settings** (`themeModeProvider`). Tonal container layering (`surface` → `surfaceContainerLow` → `surfaceContainerHigh`) replaces rigid `1 dp` card outlines.

### 4.1 Tonal Surfaces, Accent & Outline Tokens
| Token Name | Light Hex | Dark Hex | Usage |
| :--- | :--- | :--- | :--- |
| `surface` | `#F7FAFD` | `#101418` | Main screen scaffold canvas |
| `surfaceContainerLow` | `#EFF5FB` | `#181C20` | Primary content cards (`StationCard`, History, Settings, About) |
| `surfaceContainerHigh` | `#E3EEF8` | `#22272D` | Telemetry strips, floating dock, SearchBar, Legend, sheets |
| `surfaceContainerHighest` | `#D9E6F2` | `#2C3138` | Inactive switch tracks, secondary icon wells |
| `outlineVariant` | `#C1C7CE` | `#41474D` | Sheet drag handles, segmented borders, subtle dividers |
| `onSurface` | `#171C20` | `#E0E3E8` | High-emphasis headings, station names, telemetry |
| `onSurfaceVariant` | `#41484D` | `#C1C7CE` | Timestamps, subtitles, secondary metadata |
| `textMuted` | `#6D767D` | `#8B9198` | Uppercase micro-labels, inactive hints |
| `primary` | `#006494` | `#8ECDFF` | Primary filled CTAs, Recenter/Nav accents, Sibacan boundary, chart line |
| `onPrimary` | `#FFFFFF` | `#00344F` | Text/icons on `primary` surfaces |
| `primaryContainer` | `#CBE6FF` | `#004B70` | Active dock pill indicator, SearchBar logo badge, Recenter FAB |
| `onPrimaryContainer` | `#001E30` | `#CBE6FF` | Text/icons on `primaryContainer` |
| `secondaryContainer` | `#D4E4F2` | `#354958` | Context chips, segmented active tabs, Settings circle, collapsed dock FAB |
| `onSecondaryContainer` | `#0F1D27` | `#D4E4F2` | Text/icons on `secondaryContainer` |

### 4.2 Road Condition Alert Colors (WCAG AA Tonal Tiers)
| Status | Light Text / Icon | Dark Text / Icon | Light Container | Dark Container | Semantic Meaning |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Safe** | `#146C2E` | `#6DD58C` | `#C4EED0` | `#0F381E` | Passable to all vehicles |
| **Caution** | `#9A4D00` | `#FFB95C` | `#FFDFBA` | `#472A00` | Passable to heavy vehicles only |
| **Not Passable** | `#BA1A1A` | `#FFB4AB` | `#FFDAD6` | `#5C1111` | Impassable to all vehicles |

### 4.3 Data Freshness Indicators
| State | Indicator | Behavior |
| :--- | :--- | :--- |
| **Current** | Teal/Emerald dot (`#006A60` Light / `#53DBC9` Dark) | Normal display |
| **Stale** | Amber tonal pill (`#EFECE6` / `#9A4D00` Light; `#2A2722` / `#FFB95C` Dark) | Shows `Stale (Unconfirmed)` pill; stale `Safe` readings never display as confirmed green `Safe` |
| **Unavailable** | Muted gray (`#6D767D` Light / `#8B9198` Dark) | Shows `Offline` / `-- cm` with last known timestamp |

---

## 5. Typography System (Unified `Inter`)

DALOY uses a unified **Inter** typographic system (`pubspec.yaml` bundled asset, zero external font dependencies) with tight-tracked bold headings, uppercase tracked micro-labels (`microLabel`), and `FontFeature.tabularFigures()` on all numeric telemetry, timestamps, and chart axes.

### 5.1 Font Family & Scaling
- **Unified Font:** `Inter` (with fallback to `sans-serif`) across all headings, body copy, telemetry numbers, badges, and navigation labels.
- **Tabular Figures:** Enabled on `telemetryLarge`, `labelMedium`, `labelSmall`, and chart/search numeric strings so live water-level updates never shift layout width.
- **Font Size Scaling:** Disabled (`TextScaler.noScaling`) for uniform telemetry legibility across devices.

### 5.2 Typographic Hierarchy
| Style Role | Font Family | Size (sp) | Weight | Line Height | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `displayLarge` | Inter | 28 | Bold (700) | 1.2 | Prominent page titles |
| `headlineMedium` | Inter | 20 | Bold (700) | 1.25 | Location / station names on cards |
| `titleLarge` | Inter | 18 | SemiBold (600) | 1.3 | Top app bar title, section headers |
| `titleMedium` | Inter | 16 | SemiBold (600) | 1.35 | Card subtitles, sheet headers |
| `bodyLarge` | Inter | 15 | Regular (400) | 1.5 | Paragraph text, About descriptions |
| `bodyMedium` | Inter | 13.5 | Regular (400) | 1.45 | List items, passability guidance, secondary info |
| `labelLarge` | Inter | 14 | SemiBold (600) | 1.2 | Primary action buttons, tab labels |
| `labelMedium` | Inter | 12 | SemiBold (600) | 1.2 | Road condition badges, chart labels (tabular) |
| `labelSmall` | Inter | 11 | Medium (500) | 1.2 | Timestamps, freshness indicators (tabular) |
| `microLabel` | Inter | 10 | SemiBold (600) | 1.2 | Uppercase tracked micro-labels (`WATER LEVEL`, `UPDATED`) |
| `telemetryLarge` | Inter | 24 | Bold (700) | 1.15 | Water level readings (`32.5 cm`, tabular) |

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

### 6.2 Border Radii (Material 3 Expressive)
- **Content Cards:** `22 dp` corner radius (`BorderRadius.circular(22)`).
- **Inner Containers & Squircle FABs:** `16 dp` corner radius (`BorderRadius.circular(16)`).
- **Status Pills & CTAs:** Full capsule (`BorderRadius.circular(999)` / `StadiumBorder`).
- **Tonal Context Chips:** `10 dp` corner radius (`BorderRadius.circular(10)`).
- **Modal Bottom Sheets & Map Cards:** `28 dp` corner radius (`BorderRadius.circular(28)`).

### 6.3 Card Style & Floating Chrome (Material 3 Tonal)
- **Content Cards (Monitoring, History, Search, Settings, About):** Tonal `surfaceContainerLow` surfaces (`#EFF5FB` Light / `#181C20` Dark) with zero `1 dp` card borders, soft Light-mode elevation (`0x0F001E30`), and zero drop shadows in Dark Mode.
- **Floating Chrome & Map Overlays:** Solid `surfaceContainerHigh` surfaces (`#E3EEF8` Light / `#22272D` Dark) with **no `BackdropFilter` frosted blur**, Light-only soft shadow (`blurRadius: 12`, `offset: (0, 4)`), and **zero drop shadows in Dark Mode** to prevent dark smudging over Dark Matter basemaps.
- **Map Basemaps:** CARTO Voyager (`rastertiles/voyager`) in Light Mode and CARTO Dark Matter (`dark_all`) in Dark Mode for both `MapScreen` and `StationMiniMap`, configured via `Env.cartoTileUrl` (`?key=<CARTO_API_KEY>`).

### 6.4 Floating Island Dock & Settings Island
- **Floating Pill Dock:** Solid `surfaceContainerHigh` capsule (`58–62 dp` height) inset within `20 dp` horizontal margins and floating `16 dp` above the bottom safe area.
- **Interaction Style:** Active destination highlights with a `primaryContainer` pill and `onPrimaryContainer` icon/label, preserving press scale (`AnimatedScale`) and sliding pill (`AnimatedPositioned`) animations.
- **Inactive Items:** Neutral `onSurfaceVariant` ink.
- **Destinations:** `Map`, `Monitoring`, `History` (persistent labels for instant recognition).
- **Settings Circle Island:** Separate `58–62 dp` circular button in `secondaryContainer` / `onSecondaryContainer` (`primaryContainer` when active) positioned `12 dp` to the right of the pill dock, opening `/settings`.
- **Auto-Collapse Behavior:** When an active route summary card or a station detail card is open on the Map screen, the floating dock slides/fades out (`AnimatedSlide` + `AnimatedOpacity`) and a compact `16 dp` squircle toggle button (`44 dp`, `secondaryContainer`) sits inline alongside the Recenter FAB above the active card.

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

### 7.3 Monitoring Screen (Material 3 Tonal Card Architecture)
- **Tab Placement:** Second destination in bottom navigation bar (`Monitoring`), headed by uppercase `SIBACAN FLOOD NETWORK` micro-label and `Monitored Roadways`.
- **Card Hierarchy (`surfaceContainerLow`, `22 dp` radius):**
  1. **Station Name:** Clean title in Inter Bold (`headlineMedium`).
  2. **Tonal Status Pill + Guidance:** M3 tonal status badge (`Safe`, `Caution`, `Not Passable`, `Stale (Unconfirmed)`, `Unavailable`) paired with passability guidance text.
  3. **Mini-Map Preview:** Clean ~125 dp `16 dp`-rounded CARTO Voyager / Dark Matter mini-map snapshot positioned **above the telemetry strip**, stripped of overlay chips.
  4. **Tonal Telemetry Strip (`surfaceContainerHigh`, `16 dp` radius):**
     - **Left:** Uppercase `WATER LEVEL` micro-label above prominent tabular numeric water level readout (`32.5 cm`) + trend icon (`Stable` / `Rising`).
     - **Right:** Uppercase `UPDATED` micro-label above relative time elapsed (`3m ago`, or `3h 25m ago (Stale)` if stale) in tabular typography.
- **Strict Stale Rule:** Stale `Safe` readings must display the amber `Stale (Unconfirmed)` pill and verification guidance—never a confirmed green `Safe` badge.
- **Interaction:** Tapping anywhere on the card preserves `InkWell` ripple feedback and switches immediately to the **Map** tab focused on that station.

---

### 7.4 Map Station Detail Card (M3 `28 dp` Floating Sheet)
The floating bottom card that appears when a marker is tapped or a search result / monitoring card is selected.

**Layout:**
- **M3 Drag Handle:** Centered `32 × 4 dp` pill in `outlineVariant` at the top of the `28 dp` card.
- **Top-Left (Telemetry & Trend):** `WATER LEVEL` micro-label, prominent tabular water level (`68.4 cm`), water stage (`Alert Level 1`), and trend indicator (`Rising`, `Stable`, `Receding`).
- **Top-Right (Station & Advisory):** Station Name with a compact close button (`✕`), passability advisory in semantic color, and conditional stale notice when data is stale.
- **Bottom CTA:** Full-width M3 filled pill button (`primary` / `onPrimary`) labeled `"View Historical Readings"` with trailing arrow.

---

### 7.5 History Tab & Detail Analytics (Material 3 Tonal Cards & Segmented Controls)
- **Tab Placement:** Third destination in bottom navigation bar (`History`).
- **Station List Cards (`surfaceContainerLow`, `22 dp`):**
  - Station Name (Inter Bold) → M3 tonal status pill + guidance → Footer row with current water level (`32.5 cm`), 24h peak (`Peak: 45.0 cm`), and relative timestamp (`3m ago` or `3h 25m ago (Stale)`).
- **Detail Screen (`StationHistoryDetailScreen` → title "Analytics"):**
  - **Header Card:** Station Name + `surfaceContainerHigh` 3-column stats strip (`Current`, `Peak (24h)`, `Trend Rate`).
  - **Water-Level Chart Card:** M3 `SegmentedButton` range selector (`24h`, `7d`, `30d`) with `secondaryContainer` active highlight above `fl_chart` curve (`primary`) and dashed threshold lines.
  - **Telemetry Log Table:** Toggleable list of timestamped readings inside a `surfaceContainerLow` card.

---

### 7.6 Settings & About
- Accessed via the `secondaryContainer` circular Settings island on the right side of the floating bottom dock.
- Includes an `APPEARANCE` **Dark Mode** `SwitchListTile` wired to `themeModeProvider` (defaulting to `ThemeMode.system`), `SYSTEM CONFIGURATION` metadata (`Map Source: CARTO Voyager / Dark Matter (OSM data)`), and an About DALOY tile.
- About screen presents structured academic research documentation inside M3 tonal cards.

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
