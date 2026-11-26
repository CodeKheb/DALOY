# MAP-001 — Road Network Overlay

> **Feature ID:** MAP-001
> **Feature Area:** Map / Visualization
> **Status:** `IN PROGRESS`
> **Last Edited:** 2026-11-26
> **Author:** ryles (via /grill-me session)

---

## Overview

Add a road network overlay to the existing `flutter_map` viewport, visually distinguishing monitored national/provincial roads from the surrounding OpenStreetMap base tiles. The overlay draws:

1. A **mapped road network overlay** emphasizing Sibacan Road and local streets within the Sibacan barangay boundary.
2. A **status segment** — a short, thick highlighted polyline centered on each active sensor node's coordinates — color-coded by that node's current passability classification.
3. A **compact legend badge** overlaid on the map explaining the status colors.

This feature is display-only. It does not change classification logic, Firebase paths, or the sensor telemetry contract.

---

## Design Decisions (confirmed via /grill-me)

| Decision | Choice | Notes |
|---|---|---|
| Road scope | Sibacan Road and its monitored stretch | Do not frame the overview around the entire barangay boundary |
| Road geometry source | Bundled local GeoJSON asset | Same pattern as `sibacan_boundary.geojson` |
| Road line coloring | Mapped roads = blue with white casing; segments = status color | Passability colors only on sensor-node segments |
| Segment coverage | ~100-200 m stretch centered on each node | Only for stations with `hasSurveyedLocation == true` |
| Stale / Unavailable display | Dashed / animated polyline pattern | Never silently show a stale reading as current |
| Legend | Compact chip/badge overlaid on map | Bottom-left, stacked above OSM attribution |
| Passability-to-segment mapping | Each segment takes the nearest node's status | One segment per active, surveyed station |

---

## Constraints

- Sensor node coordinates are **currently placeholders (0, 0)**. Status segments will only render when `station.hasSurveyedLocation == true`.
- The road GeoJSON is sourced from OpenStreetMap and includes OSM way IDs and ODbL attribution. It is mapped data, not a field survey of sensor placements.
- Passability classification remains entirely in Flutter (see AGENTS.md §3.3). The road overlay reads existing `station.displayedCondition` — it does not introduce new classification logic.
- Threshold values remain `isOfficiallyValidated: false`. The overlay must not imply greater authority than the underlying data supports.
- Never treat a stale or unavailable reading as Safe. The dashed-segment style must be visually distinct from any status color.

---

## Affected Files

| File | Change |
|---|---|
| `assets/sibacan_roads.geojson` | **New** — bundled OSM road network for Sibacan |
| `pubspec.yaml` | Register `assets/sibacan_roads.geojson` |
| `lib/features/map/screens/map_screen.dart` | Load road GeoJSON, add PolylineLayers, add legend widget |
| `lib/features/map/widgets/road_legend_badge.dart` | **New** — compact legend overlay widget |

No Firebase schema changes. No new pub.dev packages required (flutter_map already supports PolylineLayer).

---

## Tasks

### T1 — Generate placeholder road GeoJSON asset
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Create `assets/sibacan_roads.geojson` containing approximate LineString geometry for the
national road running through Sibacan, Balanga City, Bataan. Coordinates are approximated
around the known center `(14.6896, 120.5464)` and must be clearly marked as placeholder data.

**Acceptance criteria:**
- File is valid GeoJSON with `FeatureCollection` root.
- At least one `Feature` with `geometry.type == "LineString"`.
- Each feature has a `properties.name` field (e.g., `"MacArthur Highway (Placeholder)"`).
- File is registered in `pubspec.yaml` under `flutter.assets`.

---

### T2 — Register asset and load road geometry in MapScreen
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Extend `MapScreen` to load `sibacan_roads.geojson` during `initState`, parsing all
`LineString` and `MultiLineString` features into a `List<List<LatLng>>` (one list per line).

**Acceptance criteria:**
- Road geometry loads without blocking the UI (async, like `_loadSibacanBoundary`).
- Parse errors are caught and logged; a missing or malformed GeoJSON must not crash the map.
- Parsed polylines are stored in state and trigger a `setState` rebuild.

---

### T3 — Render road polyline layer
`STATUS: IN PROGRESS` · `LAST EDITED: 2026-11-26`

Add a `PolylineLayer` to the `FlutterMap` children (positioned below the existing
`PolygonLayer` and `MarkerLayer`) that draws the mapped road network distinctly over the tiles and boundary fill.

**Visual spec:**
- White casing: `7.0` logical pixels; road line: primary blue at `4.5` logical pixels.
- Render order: above the base tiles and boundary polygon, below status segments and markers.

**Acceptance criteria:**
- Road lines are visible on the map at zoom levels 14-18.
- Lines do not occlude sensor markers.

---

### T4 — Compute and render status segments
`STATUS: IN PROGRESS` · `LAST EDITED: 2026-11-26`

For each `MonitoringStation` where `hasSurveyedLocation == true`, project the station onto
the nearest mapped road geometry and generate a short polyline following that road for
approximately 100-200 m around the projected point. Never synthesize a fixed north-south
direction for the segment. Render these segments above the neutral road layer.

**Color mapping:**

| Condition | Color |
|---|---|
| Safe | `AppColors.safe` (green) |
| Caution | `AppColors.caution` (yellow/amber) |
| Not Passable | `AppColors.danger` (red) |
| Stale | Dashed pattern, grey |
| Unavailable | Dashed pattern, grey |

**Stale / Unavailable rendering:**
Use a repeated short-segment trick (alternating drawn/gap segments) to simulate a dashed
polyline. Animate the phase offset using a `Ticker` or `AnimationController` for a subtle
moving-dash effect.

**Acceptance criteria:**
- Segments only render for stations with real coordinates.
- Stale and Unavailable states produce a visually distinct dashed/animated style.
- Status colors update in real time as `stationsProvider` emits new values.
- No segment renders for placeholder (0, 0) coordinates.

---

### T5 — Road legend badge widget
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Create `lib/features/map/widgets/road_legend_badge.dart`. The badge is a compact floating
card overlaid in the map's bottom-left corner, stacked above the existing OSM attribution chip.

**Visual spec:**
- Three rows: Safe (green dot), Caution (amber dot), Not Passable (red dot).
- One additional row: Dashed line icon + "Data unavailable / stale".
- Font: `AppTypography.labelSmall` or equivalent small size.
- Background: `AppColors.surface` with slight opacity.
- Collapsible: a small expand/collapse toggle so it does not permanently occupy map space.

**Acceptance criteria:**
- Badge is positioned without overlapping the recenter FAB or the search bar.
- Badge collapses to an icon when tapped.
- Badge content matches the actual colors used in T4.

---

### T6 — Replace placeholder road GeoJSON with mapped data
`STATUS: IN PROGRESS` · `LAST EDITED: 2026-11-26`

The synthetic line was replaced with Sibacan Road and local streets exported from the
OpenStreetMap map API. The geometry is mapped data, not field-surveyed sensor placement.
Confirm the overlay visually against the base tiles and retain OSM attribution.

**Acceptance criteria:**
- Road lines visually align with the actual roads visible on the OSM base tile.
- GeoJSON identifies OSM way IDs and includes ODbL attribution.
- Road names match confirmed monitoring-point `roadName` values from Firebase.

### T7 — Scope map to Sibacan and keep road lines visible
`STATUS: IN PROGRESS` · `LAST EDITED: 2026-11-26`

Frame the overview around the Sibacan Road geometry, identify the road in the map UI,
and make the road overlay visually distinct from the OpenStreetMap tile styling. The
road geometry is mapped data and is not a substitute for a field survey.

**Acceptance criteria:**
- The initial overview fits the Sibacan Road geometry and barangay boundary with room for map controls.
- The map visibly identifies Sibacan Road, Balanga City.
- The Sibacan barangay boundary remains visible beneath the road overlays.
- The road overlay is clearly visible above the base tiles and below markers.
- Road geometry source and attribution remain visible in the asset metadata.

---

## Open Questions

| # | Question | Impact |
|---|---|---|
| OQ-1 | What is the exact road name for each monitoring point? (roadName is TBD in Firebase) | Affects legend labels and GeoJSON properties.name |
| OQ-2 | Will all three sensor nodes be on the same road, or different roads? | Affects whether one or multiple road polylines are needed |
| OQ-3 | What is the finalized freshness interval? | Determines when a segment transitions from status color to dashed/grey |
| OQ-4 | Should the legend badge be visible by default, or collapsed by default? | UX preference |

---

## Relationship to AGENTS.md

- **Section 3.3** — Classification stays in Flutter. This overlay reads `displayedCondition`; it does not reclassify.
- **Section 7** — Presentation layer only. No new repositories or Firebase access.
- **Section 9** — This is NOT route computation. The overlay shows road passability; it does not suggest alternative routes.
- **Section 12** — The placeholder coordinates and unvalidated thresholds remain. The overlay respects both limitations.
- **Section 13** — Stale data is never displayed as current. Unavailable is never presented as Safe.
