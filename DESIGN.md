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

### 3.2 Logo & Top App Bar Presentation
- **App Bar Layout (Option 1):**
  - **Left:** `[Logo Icon Badge] DALOY`
  - **Right:** Settings Action Icon (Navigates to Settings / About)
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
| **Stale** | Desaturated gray-amber badge (`#F5F5F4` / `#78716C`) | `Icons.warning_amber_rounded` | Shows "⚠️ Stale Data — Verify Condition" banner |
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

### 6.4 Navigation Bar Appearance (FEMA Minimalist / Direct — Option 2)
- **Background:** Pure White (`#FFFFFF`) with a 1 dp top border (`#E2E8F0`).
- **Interaction Style:** Direct high-contrast icon and label transition to Primary Hydro Blue (`#0277BD`) when active (no background pill indicator), matching the clean, utilitarian FEMA style.
- **Inactive Items:** Neutral Cool Slate (`#64748B`).
- **Destinations:** `Home`, `Map`, `History` (persistent labels for instant recognition).

### 6.5 Marker Animation Behavior (Map Tab)
- **Safe Stations:** Static, solid marker pin (Emerald Green `#15803D`) with clear water icon.
- **Dangerous Stations (Caution & Not Passable):**
  - **Core Pin:** High-visibility amber/red marker with alert glyph.
  - **Animated Pulse Halo:** Continuous 1.8-second loop. Expands outward from $1.0\times$ to $2.5\times$ radius while smoothly fading opacity from $0.6 \rightarrow 0.0$ to create a radar alert pulse.
  - **Zero Heavy Dependencies:** Handled using native Flutter `AnimationController`.

---

## 7. Information Architecture & Navigation (Map-First Redesign)

The application employs a **Map-First Experience** where the primary landing screen is an immersive interactive map, complemented by a dedicated Monitoring feed and historical analytics:

```mermaid
graph TD
  Root[DALOY Application Shell]
  Root --> TopBar[Top App Bar: Logo + DALOY + Settings]
  Root --> BottomNav[Bottom Navigation Bar: 3 Tabs]

  BottomNav --> Tab1[Map Screen - Default Landing]
  BottomNav --> Tab2[Monitoring Screen - Card Feed]
  BottomNav --> Tab3[History Screen - Analytics & Charts]

  Tab1 --> FloatSearch[Floating Search Bar: Logo + Search Placeholder]
  FloatSearch -->|Tap| SearchView[Dedicated Search Screen]
  SearchView --> SummaryBar[Compact Summary Bar: Total, Safe, Caution, Impassable, Stale]
  SearchView --> SearchList[Status-Dot Minimalist Results List]
  SearchList -->|Select Station| Tab1

  Tab1 -->|Marker Tap or Search Select| BottomSheet[Station Modal Bottom Sheet]
  BottomSheet -->|View History CTA| HistoryDetail[Station History Detail Screen]
  Tab2 -->|Card Tap| Tab1
```

### 7.1 Primary Landing Screen: Map-First Overview
- **Landing Default:** Launching DALOY opens directly into the fullscreen **Map** viewport (`/map`), centered to frame all active sensor nodes.
- **Top App Bar:** Retains the persistent `DaloyAppBar` (`[Logo] DALOY` on left, Settings icon on right).
- **Floating Search Bar:** Positioned over the map directly below the top bar:
  - **Left:** Compact DALOY logo icon badge (without text).
  - **Right:** Search placeholder: *"Search monitored roads..."*.
- **Camera State Preservation:** Camera position (pan/zoom) is preserved when switching between bottom tabs.
- **Floating Recenter Button:** Located at bottom-right (`Icons.my_location_rounded`), resets viewport to frame all stations.
- **Marker Animation:**
  - `Safe`: Static green pin with water drop icon.
  - `Caution` & `Not Passable`: Soft 2.0-second radar pulse ($1.0\times \rightarrow 2.0\times$, opacity $0.45 \rightarrow 0.0$) ensuring high visibility without visual clutter.
- **Station Selection:** Tapping a marker or choosing a result in Search zooms the camera to the coordinate and slides up the **Modal Bottom Sheet**.

---

### 7.2 Dedicated Search Experience
Accessed by tapping the floating search bar:
- **Full-Screen Search View:** Clean transition with immediate back button `←` and search autofocus.
- **Compact Horizontal Summary Bar (Always Visible):**
  - Pinned directly beneath the search input.
  - Displays total count and active status tiers: e.g., `3 Monitored  •  🟢 1 Safe  •  🟡 1 Caution  •  🔴 1 Impassable  •  ⚠️ 1 Stale`.
- **Search Results (Status-Dot Minimalist — Option B):**
  - Leading 10 dp status indicator dot (`🟢`, `🟡`, `🔴`).
  - Station / Road name (Inter SemiBold) + Municipality subtitle.
  - Trailing water-level depth readout (`42.0 cm` in Inter bold).
  - Displays `⚠️ Stale` label only when data freshness requires caution.
  - Uncluttered, spacious 16 dp vertical padding between rows.
- **Empty State:** Friendly guidance explaining that DALOY currently monitors 3 sensor nodes with a `Clear Search` action.
- **Selection Action:** Selecting any result closes search, animates map camera to that station, and opens its detail bottom sheet.

---

### 7.3 Monitoring Screen (Linear Minimalist Card Architecture)
- **Tab Placement:** Second destination in bottom navigation bar (`Monitoring`).
- **Linear Reading Hierarchy (Zero Top-Right Clutter, Zero Capsules):**
  1. **Line 1 (Location Name):** Clean title in Inter Bold (`headlineMedium`, 20 sp). Nothing in the top-right corner to allow full breathing room.
  2. **Line 2 (Area / Municipality):** Muted city / barangay subtitle (`bodyMedium`, Inter Regular).
  3. **Line 3 (Passability Guidance):** Plain colored text without pill background or border:
     - `Passable to all vehicles` (Forest Green `#15803D`)
     - `Passable to heavy vehicles only` (Alert Amber `#B45309`)
     - `Impassable to all vehicles` (Signal Crimson `#B91C1C`)
  4. **Line 4 (Mini-Map Preview):** Clean ~120 dp rounded mini-map snapshot positioned **above the water level**, stripped of all overlay chips, labels, or decorative tags.
  5. **Line 5 (Telemetry & Bottom-Right Timestamp Footer):**
     - **Bottom-Left:** Prominent numeric water level readout (`42.0 cm` in Inter Bold) + subtle rate trend (`↗ Rising`).
     - **Bottom-Right:** Relative time elapsed (`4m ago`, or `⚠️ 3h ago` if stale) in clean muted typography.
- **Strict Stale Rule:** If data is stale, the bottom-right timestamp reads `⚠️ 3h ago (Stale)` and the passability text is desaturated to prevent false confirmation of safety.
- **Interaction:** Tapping anywhere on the card switches immediately to the **Map** tab, focused on that station with its detail bottom sheet presented.

---

### 7.4 History Tab & Detail Analytics (Linear Minimalist Cards)
- **Tab Placement:** Third destination in bottom navigation bar (`History`).
- **Station List Cards:**
  - Follows the same clean, linear structure without capsule badges or dividers:
    - **Line 1:** Station Name (Inter Bold)
    - **Line 2:** Area / Municipality
    - **Line 3:** Passability status text (colored plain text)
    - **Line 4 (Footer):** Current water level (`42.0 cm`) and 24h peak (`Peak: 58.0 cm`) on bottom-left; relative timestamp on bottom-right.
  - Entire card acts as a clean, unified touch target opening the analytics page.
- **Detail Screen:** Dedicated `StationHistoryDetailScreen` with stats header, time-range pills (24h/7d/30d), `fl_chart` curve with threshold lines, and timestamped telemetry logs.

---

### 7.5 Settings & About
- Accessed via top-right app-bar gear icon.
- Settings menu with academic research documentation ([AboutScreen]).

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
