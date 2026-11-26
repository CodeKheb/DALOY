# MAP-002 — Point-to-Point Flood-Aware Direction System

> **Feature ID:** MAP-002
> **Feature Area:** Map / Routing & Location
> **Status:** `IMPLEMENTED`
> **Last Edited:** 2026-11-26
> **Author:** ryles (via /grill-me session)

---

## Overview

Add an interactive, offline-capable point-to-point road direction system to `MapScreen` for the Sibacan, Balanga City road network. Users can tap any location near a mapped road in Sibacan to drop a destination pin, select a manual starting point on the map or switch to live GPS ("Use My GPS") for panel demonstrations, and view a highlighted road path computed over a local graph built from `assets/sibacan_roads.geojson`. The router evaluates live sensor-node passability statuses to avoid `Not Passable` segments when an alternate route exists, prefer safer corridors over `Caution` segments, and recalculate automatically when Firebase telemetry or GPS location updates.

This feature explicitly does **not** include turn-by-turn voice navigation, external routing APIs, routing outside the bundled Sibacan road network, or modifications to Firebase schemas or sensor classification thresholds.

---

## Design Decisions

| Decision | Choice | Notes |
|---|---|---|
| Routing engine | Local graph routing (Dijkstra / A*) on bundled `assets/sibacan_roads.geojson` | 100% offline, instant, no API keys; reliable for panel demo |
| Road network coverage | Expand `assets/sibacan_roads.geojson` with connecting/alternate streets around Sibacan (155 connected OSM ways) | Required so flood-aware rerouting has real alternate loops; roads outside the Sibacan boundary render in muted slate (`#64748B`) to distinguish them from inside-Sibacan blue roads |
| Flood-aware routing policy | Avoid `Not Passable` (block if alternate exists; if all paths are blocked, show shortest path flagged as impassable); penalize `Caution` so safer roads are preferred; never assume `Stale` / `Unavailable` is Safe (warn explicitly) | Preserves safety-first behavior and AGENTS.md §13 |
| Default start point & GPS | Manual start point by default, with a **Use My GPS** button to switch to live GPS | Avoids indoor GPS lock issues during panel demos while supporting outdoor/mock-GPS demos |
| Live updates | Continuous live GPS stream when **Use My GPS** is active (blue user dot + distance-filtered updates) + automatic route recalculation whenever `stationsProvider` emits new Firebase data | Demonstrates real-time rerouting when a sensor reading changes |
| Map interaction flow | Direct map tap anytime: tapping anywhere inside the Sibacan boundary (including off-road areas) or near a mapped outside road drops a Destination (B) pin and prompts for a Start (A) pin (tap map or tap **Use My GPS**) | Off-road taps keep their exact pin coordinate and connect to the nearest mapped road via a dashed line; tapping sensor markers still opens `StationBottomSheet` |
| Route polyline styling | Distinct high-contrast polyline (deep indigo/teal with white casing + directional chevrons/flow) layered above the blue base road overlay and below sensor status segments | Keeps green/amber/red/dashed sensor segments clearly legible on top |
| Route summary UI | Compact bottom summary card showing total distance, overall route passability advisory, reroute notice, stale/unavailable warnings, and quick actions (**Use My GPS**, **Swap**, **Clear**) | Collapses/dismisses cleanly on Clear; avoids overlapping map controls |

---

## Constraints

- **Offline-first & zero backend changes:** Routing runs entirely in Dart on the bundled GeoJSON graph. No external routing API, API keys, or Firebase schema changes (see AGENTS.md §1, §10.3).
- **Classification authority stays in Flutter:** The router consumes `station.displayedCondition` and `station.freshness` from existing domain models; it does not duplicate or alter threshold classification logic (see AGENTS.md §3.3).
- **Placeholder coordinates & unvalidated thresholds:** Stations with `(0, 0)` coordinates (`hasSurveyedLocation == false`) are ignored by the router. Thresholds remain `isOfficiallyValidated: false`; route advisories must not present unvalidated thresholds as official road-safety certification (see AGENTS.md §4.3, §4.4, §12).
- **Never mislead on safety:** Never treat `Stale` or `Unavailable` sensor segments as `Safe`. Never treat unmonitored road stretches as verified `Safe` — distinguish monitored-safe from unmonitored stretches in the advisory text. If every path crosses a `Not Passable` segment, explicitly warn that the route is impassable (see AGENTS.md §7, §13).
- **Clean layer separation:** Graph building, snapping, and shortest-path routing live in `lib/core/domain/` as pure Dart (unit-testable without Flutter/Firebase). GPS permission & stream handling live in `lib/core/location/`. Presentation and map rendering live in `lib/features/map/` (see AGENTS.md §7).
- **GPS fallback for demos:** Denied permissions, disabled location services, or GPS fixes outside the Sibacan road snap radius (e.g., > 300 m from any mapped road) must never crash or silently snap from kilometers away; show a clear non-blocking message and allow manual start-point selection.

---

## Affected Files

| File | Change |
|---|---|
| `flutter/assets/sibacan_roads.geojson` | **Modified** — expand OSM export to include connecting/alternate streets around Sibacan for rerouting |
| `flutter/pubspec.yaml` | **Modified** — add `geolocator` dependency for GPS location stream & permissions |
| `flutter/android/app/src/main/AndroidManifest.xml` | **Modified** — add `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` permissions |
| `flutter/ios/Runner/Info.plist` | **Modified** — add `NSLocationWhenInUseUsageDescription` |
| `flutter/lib/core/models/route_result.dart` | **New** — immutable domain models (`RoutePoint`, `RouteEndpointSource`, `RouteAdvisoryStatus`, `RouteResult`) |
| `flutter/lib/core/domain/road_graph.dart` | **New** — GeoJSON-to-graph builder, intersection splitting, and point-to-edge snapping |
| `flutter/lib/core/domain/flood_aware_router.dart` | **New** — Dijkstra/A* flood-aware pathfinder with `Not Passable` blocking, `Caution` penalty, and `Stale`/`Unavailable` flagging |
| `flutter/lib/core/location/location_service.dart` | **New** — Riverpod-friendly wrapper around `geolocator` for permissions and distance-filtered GPS stream |
| `flutter/lib/features/map/providers/route_controller.dart` | **New** — Riverpod state notifier managing Start/Destination pins, GPS mode, and live recalculation on `stationsProvider` updates |
| `flutter/lib/features/map/widgets/route_summary_card.dart` | **New** — compact bottom card with distance, passability advisory, reroute/stale notices, **Use My GPS**, **Swap**, and **Clear** |
| `flutter/lib/features/map/screens/map_screen.dart` | **Modified** — wire direct map tap, route polyline layer, Start/Destination/GPS markers, and `RouteSummaryCard` |
| `flutter/test/road_graph_test.dart` | **New** — unit tests for graph topology, intersection splitting, and snapping |
| `flutter/test/flood_aware_router_test.dart` | **New** — unit tests for shortest path, `Not Passable` rerouting, all-paths-blocked fallback, `Caution` preference, and `Stale`/`Unavailable` warnings |
| `flutter/test/route_controller_test.dart` | **New** — unit tests for direct tap flow, live sensor recalculation, and GPS permission / out-of-bounds handling |

---

## Tasks

### T1 — Expand `sibacan_roads.geojson` with connecting alternate streets
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Expand `flutter/assets/sibacan_roads.geojson` using OpenStreetMap data around Sibacan, Balanga City so that connecting streets and viable alternate corridors (loops/detours around Sibacan Road) are included alongside the existing 6 mapped roads. Retain OSM way IDs and ODbL copyright metadata.

**Acceptance criteria:**
- File remains valid GeoJSON (`FeatureCollection`) with OSM way IDs and ODbL attribution.
- At least one closed loop / alternate corridor exists in the Sibacan road network so flood-aware rerouting can be demonstrated and tested.
- Existing `MAP-001` road overlay continues to parse and render without regressions.

---

### T2 — Build local road graph and edge snapping (`road_graph.dart`)
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Implement a pure-Dart topological graph builder in `lib/core/domain/road_graph.dart` that parses `sibacan_roads.geojson` polylines into undirected weighted graph nodes and edges (weighted by geographic distance in meters). Shared coordinates (and endpoints within a configurable snap tolerance, e.g., 5 m) merge into intersection nodes so connected roads are traversable. Provide a `snapToRoad(LatLng tap, {double maxDistanceMeters})` method that projects any map tap onto the nearest road edge and returns a snapped coordinate + edge split reference (or `null` if outside the snap radius).

**Acceptance criteria:**
- All intersecting roads in `sibacan_roads.geojson` form connected graph components.
- Snapping a tap on or near a road returns the projected point on the exact road segment; snapping a tap farther than `maxDistanceMeters` returns `null`.
- Virtual start/end split nodes allow routing between arbitrary mid-segment points without mutating the base graph.
- Covered by unit tests in `flutter/test/road_graph_test.dart`.

---

### T3 — Implement flood-aware routing engine (`flood_aware_router.dart` & `route_result.dart`)
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Create `lib/core/models/route_result.dart` and `lib/core/domain/flood_aware_router.dart` implementing Dijkstra's algorithm over `RoadGraph` conditioned on active, surveyed `MonitoringStation` readings:
1. Project each surveyed station (`hasSurveyedLocation == true`) onto its nearest road stretch (~85 m half-length, matching `MAP-001` T4) and tag overlapping graph edges with the station's condition and freshness.
2. **Primary pass:** Block edges tagged `Not Passable` (current). Apply a penalty multiplier (e.g., `4.0x`) to edges tagged `Caution` (current) so safer paths are preferred. Keep `Stale` / `Unavailable` edges traversable (mild penalty, e.g., `1.5x`) and record them for explicit warnings.
3. **Fallback pass:** If no unblocked path exists, run shortest-path allowing `Not Passable` edges and return `isBlocked: true` so the UI displays an explicit impassable warning rather than silently failing or claiming passability.
4. Compare the selected path against the raw shortest path to set `reroutedAroundFlood: true` when a flooded segment was actively avoided.

**Acceptance criteria:**
- Returns accurate polyline geometry, total distance in meters, affected station summaries, `reroutedAroundFlood`, `isBlocked`, and `hasUnverifiedSegments` flags.
- Stations with `(0, 0)` placeholder coordinates never affect edge weights.
- `Stale` and `Unavailable` stations are never treated as `Safe` and always set `hasUnverifiedSegments: true` when crossed.
- Unit tests in `flutter/test/flood_aware_router_test.dart` verify: normal shortest path, `Not Passable` detour, all-paths-blocked fallback, `Caution` preference, `Stale`/`Unavailable` warning, and placeholder `(0, 0)` ignore.

---

### T4 — Add GPS location service and platform permissions
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Add `geolocator` to `pubspec.yaml` and configure Android (`AndroidManifest.xml`) and iOS (`Info.plist`) location permissions. Implement `lib/core/location/location_service.dart` encapsulating permission requests, location-service availability checks, and a distance-filtered live position stream (`distanceFilter: 5` meters) so `RouteController` can consume GPS updates cleanly and be mocked in tests.

**Acceptance criteria:**
- `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` declared in `AndroidManifest.xml`; `NSLocationWhenInUseUsageDescription` declared in `Info.plist`.
- Permission denial and disabled GPS return structured error states rather than throwing uncaught exceptions.
- Stream cancels cleanly when GPS mode is turned off or the route is cleared.

---

### T5 — Create `RouteController` state & live recalculation
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Implement a Riverpod controller (`lib/features/map/providers/route_controller.dart`) managing:
- `startPoint` (manual `LatLng` or live GPS `LatLng`), `startSource` (`manual` vs. `gps`), and `destinationPoint`.
- Direct-tap state transitions: first map tap sets `destinationPoint` and prompts for a start point; next map tap sets `startPoint` (or user taps **Use My GPS**). Tapping the Start slot in the card lets the user reposition Start; otherwise tapping updates Destination.
- Automatic route recomputation whenever `stationsProvider` emits new station data or the live GPS stream emits a new position within Sibacan's snap radius.
- Swap Start ↔ Destination (switches `startSource` to `manual` if GPS was active) and Clear actions.
- Out-of-bounds feedback when a manual tap or live GPS fix is outside the Sibacan road snap radius.

**Acceptance criteria:**
- Changing a station's condition in `stationsProvider` immediately recomputes the active route without user interaction.
- Activating **Use My GPS** when GPS is outside Sibacan shows a non-blocking notice and does not overwrite a valid manual start point with an invalid snap.
- Clearing the route stops the GPS stream and resets map state cleanly.

---

### T6 — Render route polyline, pins, GPS dot, and `RouteSummaryCard` on `MapScreen`
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Update `lib/features/map/screens/map_screen.dart` and create `lib/features/map/widgets/route_summary_card.dart`:
- Wire `MapOptions.onTap` to `RouteController.handleMapTap(latLng)`. Ensure sensor markers continue to capture their own taps and open `StationBottomSheet`.
- Render the highlighted route polyline in a dedicated `PolylineLayer` positioned **above** the blue base road overlay and **below** the `MAP-001` sensor status segments, using a high-contrast deep indigo/teal stroke with white casing and directional chevron markers / subtle flow animation. If `isBlocked == true`, style the route with a distinct warning/dashed treatment.
- Render distinct Start (A), Destination (B), and live blue GPS dot markers.
- Display `RouteSummaryCard` at the bottom of the map (coordinating layout with `RoadLegendBadge` and the Recenter FAB so nothing overlaps) showing:
  - Prompt state ("Tap a starting point on the map or Use My GPS") when only Destination is set.
  - Active route state: formatted distance, overall passability advisory badge, reroute notice (e.g., "Rerouted to avoid Not Passable road"), stale/unavailable sensor notice, and **Use My GPS**, **Swap**, and **Clear** buttons.

**Acceptance criteria:**
- Direct map tap in Sibacan drops a Destination pin immediately; second tap or **Use My GPS** highlights the road path.
- Tapping a sensor marker still opens `StationBottomSheet` without dropping a route pin.
- Route polyline is visually distinct from the primary blue base road overlay and does not obscure green/amber/red/dashed sensor status segments.
- No overlap between `RouteSummaryCard`, `RoadLegendBadge`, OSM attribution, and Recenter FAB on standard mobile screen sizes.
- `flutter analyze` and `flutter test` pass with zero errors.

---

### T7 — Private/service road dotted display and muted secondary fallback route
`STATUS: DONE` · `LAST EDITED: 2026-11-26`

Include connected `highway=service` roads inside the Sibacan area (including Eternal Shrine Memorial Park) in `assets/sibacan_roads.geojson` with `is_private: true`. Render private roads on `MapScreen` as dotted gray lines and add a legend entry in `RoadLegendBadge`. Enforce in `FloodAwareRouter` that private roads are **never** used for the primary route or primary flood detour; only when every public path is blocked (`isBlocked == true`), compute an optional `secondaryPrivateRoute` that avoids `Not Passable` segments via private roads, render it in a less saturated color beneath the primary route, and display an explicit access/gate notice in `RouteSummaryCard`.

**Acceptance criteria:**
- Private/service roads inside Sibacan render as dotted gray lines distinct from public Sibacan (blue) and outside-Sibacan (slate) roads.
- Primary routing and primary flood rerouting strictly exclude `isPrivate` edges.
- When all public paths are blocked and a private-road bypass exists, `secondaryPrivateRoute` is returned and rendered in a less saturated tone with an explicit private-access disclaimer.
- Covered by unit tests in `flutter/test/flood_aware_router_test.dart`.

---

## Open Questions

| # | Question | Impact |
|---|---|---|
| OQ-1 | What exact OSM bounding box around Sibacan should be exported into `sibacan_roads.geojson` to capture practical alternate routes without bloating the map overview? | Determines which connecting roads are available for T1 rerouting |
| OQ-2 | What snap radius should be used for manual taps (suggested: 100 m) vs. GPS fixes (suggested: 300 m)? | Controls tolerance for off-road taps and GPS drift near Sibacan edges |
| OQ-3 | Should `AGENTS.md §9` be updated now to record the researcher-confirmed flood-aware routing scope? | Keeps project-level documentation aligned with MAP-002 |

---

## Relationship to AGENTS.md

- **Section 1 (Primary system flow)** — No new backend introduced; routing runs locally in Flutter over bundled OSM road geometry and live Firebase telemetry.
- **Section 3.3 (Classification responsibility)** — Preserved; router consumes existing Flutter-classified `displayedCondition` and never trusts ESP32-sent status values.
- **Section 7 (Flutter responsibilities)** — Enforced; graph/routing logic is isolated in `lib/core/domain/`, GPS in `lib/core/location/`, and UI in `lib/features/map/`.
- **Section 9 (Routing scope)** — **Explicitly extended by researcher confirmation during `/grill-me`:** introduces local road-network graph construction and flood-aware alternative-route computation within Sibacan. Turn-by-turn voice navigation and external routing backends remain out of scope.
- **Section 12 (Unresolved decisions)** — Respects placeholder `(0, 0)` sensor coordinates (excluded from routing weights) and `isOfficiallyValidated: false` thresholds.
- **Section 13 (Safety and reliability)** — Never treats stale/unavailable data or unmonitored roads as verified `Safe`; explicitly warns when all paths cross a `Not Passable` segment.
