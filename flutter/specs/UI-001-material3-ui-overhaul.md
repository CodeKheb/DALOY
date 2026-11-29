# UI-001 — Material 3 (Material You) UI Overhaul

> **Feature ID:** UI-001
> **Feature Area:** UI / Design System
> **Status:** `IMPLEMENTED`
> **Last Edited:** 2026-11-29
> **Author:** ryles (via /grill-me & visualizer review)

---

## Overview

Overhaul DALOY's visual design system into an expressive **Material 3 (Material You)** UI with automatic system-adaptive Light and Dark modes (`ThemeMode.system`) plus a user-accessible **Dark Mode** switch in Settings (`themeModeProvider`). The redesign introduces a hydro-blue seeded tonal surface hierarchy (`surface`, `surfaceContainerLow`, `surfaceContainerHigh`, `surfaceContainerHighest`) that replaces rigid `1 px` card borders with soft tonal separation, expressive rounded geometry (`22 dp` cards, `28 dp` bottom sheets with drag handles, `16 dp` squircle FABs), M3 tonal status pills and segmented buttons (`24h / 7d / 30d`), solid floating chrome with zero Dark Mode drop shadows, unified `Inter` typography with tabular numeric figures, and CARTO Voyager / Dark Matter basemaps authenticated via `CARTO_API_KEY` from `.env`.

This spec is **purely a visual and presentation overhaul** (plus the requested Dark Mode appearance switch in Settings). It explicitly does **not** add new functional features, modify Firebase schemas or Security Rules, alter sensor telemetry or passability classification logic, or change routing, search, or navigation behavior.

---

## Design Decisions

| Decision | Choice | Notes |
|---|---|---|
| Visual aesthetic | Material 3 (Material You) · Hydro-seeded tonal UI | Replaces rigid Swiss `1 px` card borders with hydro-tinted tonal container hierarchy (`surface` → `surfaceContainerLow` → `surfaceContainerHigh`), expressive pill CTAs, and M3 tonal status badges |
| Color mode & toggle | System-adaptive (`ThemeMode.system`) + Settings Dark Mode switch | Defaults to OS appearance via `themeModeProvider` (`StateProvider<ThemeMode>`); Dark Mode `SwitchListTile` in Settings switches between `ThemeMode.dark` and `ThemeMode.light` |
| Light tonal palette | Hydro M3 Light (`#F7FAFD` canvas, `#EFF5FB` low, `#E3EEF8` high, `#D9E6F2` highest) | `primary: #006494`, `onPrimary: #FFFFFF`, `primaryContainer: #CBE6FF`, `onPrimaryContainer: #001E30`, `secondaryContainer: #D4E4F2`, `onSecondaryContainer: #0F1D27`, `onSurface: #171C20`, `onSurfaceVariant: #41484D`, `outlineVariant: #C1C7CE` |
| Dark tonal palette | Hydro M3 Dark (`#101418` canvas, `#181C20` low, `#22272D` high, `#2C3138` highest) | `primary: #8ECDFF`, `onPrimary: #00344F`, `primaryContainer: #004B70`, `onPrimaryContainer: #CBE6FF`, `secondaryContainer: #354958`, `onSecondaryContainer: #D4E4F2`, `onSurface: #E0E3E8`, `onSurfaceVariant: #C1C7CE`, `outlineVariant: #41474D` |
| Semantic status palette | WCAG AA tonal containers + foreground colors in Light & Dark | Light: Safe `#146C2E`/`#C4EED0`, Caution `#9A4D00`/`#FFDFBA`, Not Passable `#BA1A1A`/`#FFDAD6`, Stale `#9A4D00`/`#EFECE6`. Dark: Safe `#6DD58C`/`#0F381E`, Caution `#FFB95C`/`#472A00`, Not Passable `#FFB4AB`/`#5C1111`, Stale `#FFB95C`/`#2A2722` |
| Theme token architecture | `ThemeExtension<DaloyColors>` (`context.daloyColors`) + M3 `ColorScheme` | Always falls back to `DaloyColors.light` when `Theme.of(context).extension<DaloyColors>()` is absent so isolated widget tests never throw |
| Surface geometry & elevation | Expressive M3 shapes, tonal separation, Light-only soft shadows | `22 dp` cards (`elevation: 0` in Dark, soft tonal `elevation: 1` / `0x0F001E30` in Light, no heavy borders), `28 dp` sheets with M3 drag handle, `16 dp` squircle FABs |
| Floating overlay chrome | Solid `surfaceContainerHigh` + zero frosted blur + zero Dark Mode shadow | **No `BackdropFilter` blur** (explicitly rejected as muddy/grayish). Light Mode uses subtle soft shadow (`blurRadius: 12`, `offset: (0, 4)`, `0x1F001E30`); **Dark Mode uses zero `boxShadow`** (`Colors.transparent`) and relies on tonal contrast + subtle `outlineVariant` border only where needed |
| Typography | Unified `Inter` (bundled; zero new font assets) | Removes `Inter` / `Roboto` split; applies `FontFeature.tabularFigures()` to water levels, timestamps, search counts, and chart axes; adds `microLabel` (`10 sp`, `w600`, tracked uppercase) |
| Navigation shell | M3 Floating Island Dock + circular Settings button | Solid `surfaceContainerHigh` pill dock (`58–62 dp`), `primaryContainer` / `onPrimaryContainer` active pill, `secondaryContainer` / `onSecondaryContainer` circular Settings button; preserves Map auto-collapse (`CollapsedDockButton` as `16 dp` squircle) |
| Map basemap tiles | CARTO Voyager (`rastertiles/voyager`) in Light / CARTO Dark Matter (`dark_all`) in Dark | Configured via `Env.cartoTileUrl(isDark:)` in `lib/config/env.dart`, reading `CARTO_API_KEY` from `.env` and appending **`?key=<CARTO_API_KEY>`** (note: CARTO requires `?key=`, not `?api_key=`). Attribution updated to `© OpenStreetMap · CARTO` |
| Passability & freshness cues | M3 tonal status pills + explicit guidance text | Monitoring and History cards show M3 tonal pill badges (`Safe`, `Caution`, `Not Passable`, `Stale (Unconfirmed)`, `Unavailable`) paired with desaturated/caution guidance when stale. Stale `Safe` readings must **never** render as confirmed green `Safe` |
| Monitoring & History polish | Tonal telemetry strip & M3 segmented range buttons | `StationCard` embeds a `surfaceContainerHigh` (`16 dp` radius) telemetry footer strip with `WATER LEVEL` / `UPDATED` micro-labels and tabular figures; `WaterLevelChart` uses an M3 segmented `24h / 7d / 30d` selector (`SegmentedButton` or M3 pill group) |
| Motion & animations | Preserve all existing animations & micro-interactions | Keep `FloatingIslandDock` press scale (`AnimatedScale`), sliding active pill (`AnimatedPositioned`), and auto-collapse slide/fade (`AnimatedSlide` + `AnimatedOpacity`); Map marker camera animations, `AnimatedDangerMarker` radar pulse, `RoadLegendBadge` `AnimatedCrossFade`, `StationBottomSheet` / `RouteSummaryCard` slide transitions, and `InkWell` card ripples |
| Documentation sync | Update `DESIGN.md` as part of this spec | Align `DESIGN.md` with the Material 3 tonal tokens, Dark Mode switch, CARTO Voyager / Dark Matter basemaps, and unified `Inter` typography |

---

## Constraints

- **No new functional features (except Settings Dark Mode toggle):** Zero changes to repositories, DTOs, Firebase paths, passability classification thresholds, freshness intervals, routing logic, or navigation routes (see AGENTS.md §1, §3.3, §10.2, §10.3).
- **Strict safety & freshness separation:** Never present a stale `Safe` reading as confirmed current `Safe`, never treat missing data as `Safe`, and keep passability and freshness visually distinct in both Light and Dark modes (see AGENTS.md §7, §13).
- **Preserve unvalidated threshold notices:** Keep `isOfficiallyValidated == false` informational notes visible and legible in both themes (see AGENTS.md §4.4, §12).
- **No `BackdropFilter` / frosted blur:** Keep floating chrome solid `surfaceContainerHigh` with zero shadows in Dark Mode.
- **No new font or package dependencies:** Reuse the bundled `Inter` font family and existing packages (`flutter_dotenv`, `flutter_riverpod`, `flutter_map`, `fl_chart`) only (see AGENTS.md §2, §10.2).
- **Clean layer separation:** Keep theme tokens in `lib/config/` and presentation inside `lib/core/widgets/` and `lib/features/*/`; do not leak UI concerns into `lib/core/domain/` or `lib/data/` (see AGENTS.md §7).
- **Portrait orientation & uniform scale:** Preserve portrait lock and `TextScaler.noScaling`.
- **Existing test assertions:** Preserve exact labels/tooltips asserted by `flutter/test/widget_test.dart`: `AppStrings.searchPlaceholder`, `AppStrings.navMap`, `AppStrings.navMonitoring`, `AppStrings.navHistory`, `AppStrings.actionViewHistory`, `'Sibacan Bridge Crossing'`, `'Monitored Roadways'`, `'Historical Readings'`, `AppStrings.navSettings`, `'Show navigation'`, `'Hide navigation'`, and `'Close'`.

---

## Affected Files

| File | Change |
|---|---|
| `flutter/lib/config/app_colors.dart` | **Modified** — define Material 3 Light & Dark tonal `DaloyColors` (`ThemeExtension<DaloyColors>` + `context.daloyColors` / `context.isDarkMode`) |
| `flutter/lib/config/app_sizes.dart` | **Modified** — update M3 radii (`radiusLg = 22.0`, `radiusSheet = 28.0`, `radiusFab = 16.0`), keep spacing scale |
| `flutter/lib/config/app_typography.dart` | **Modified** — unify on `Inter`, add `microLabel`, enable `FontFeature.tabularFigures()` on telemetry/metadata styles, remove light-only hardcoded text colors |
| `flutter/lib/config/app_theme.dart` | **Modified** — expose `themeModeProvider` (`StateProvider<ThemeMode>`), `lightTheme`, and `darkTheme` with M3 `ColorScheme`, `DaloyColors`, tonal `CardThemeData`, and theme-aware `AppBarTheme` / `DividerThemeData` |
| `flutter/lib/config/env.dart` | **Modified** — add `cartoApiKey` (`optional('CARTO_API_KEY')`) and `cartoTileUrl({required bool isDark})` appending `?key=...` |
| `flutter/.env.example` | **Modified** — document `CARTO_API_KEY=` |
| `flutter/lib/app/app.dart` | **Modified** — wrap `_DaloyMaterialApp` inside `ProviderScope` to watch `themeModeProvider`, wire `lightTheme`/`darkTheme`/`themeMode`, and use `TextScaler.noScaling` |
| `flutter/lib/app/startup_error_app.dart` | **Modified** — align startup error screen with M3 Light/Dark themes |
| `flutter/lib/core/models/road_condition.dart` | **Modified** — add `colorFor(DaloyColors)`, `containerColorFor(DaloyColors)`, `borderColorFor(DaloyColors)` |
| `flutter/lib/core/models/data_freshness.dart` | **Modified** — add `colorFor(DaloyColors)` |
| `flutter/lib/core/widgets/floating_surface.dart` | **New** (optional helper) — reusable solid M3 floating surface (`surfaceContainerHigh`, optional subtle border, Light-only soft shadow / zero Dark shadow) |
| `flutter/lib/core/widgets/floating_island_dock.dart` | **Modified** — M3 tonal dock (`surfaceContainerHigh`, `primaryContainer` active pill), `secondaryContainer` Settings circle, `16 dp` squircle `CollapsedDockButton`, zero Dark Mode shadows, all animations preserved |
| `flutter/lib/core/widgets/daloy_app_bar.dart` | **Modified** — M3 theme-aware app bar |
| `flutter/lib/core/widgets/offline_banner.dart` | **Modified** — M3 theme-aware compact & full-width cached-data banner |
| `flutter/lib/core/widgets/freshness_badge.dart` | **Modified** — M3 theme-aware freshness label & tabular timestamps |
| `flutter/lib/core/widgets/road_condition_badge.dart` | **Modified** — M3 tonal pill styling using `DaloyColors` with strict stale `Safe` override |
| `flutter/lib/core/widgets/station_mini_map.dart` | **Modified** — use `Env.cartoTileUrl(isDark: context.isDarkMode)`, `16 dp` inner radius, and theme-aware marker/placeholder |
| `flutter/lib/core/widgets/animated_danger_marker.dart` | **Modified** — M3 contrast over CARTO Voyager & Dark Matter tiles with radar pulse preserved |
| `flutter/lib/features/home/screens/home_screen.dart` | **Modified** — M3 `surface` background, micro-label header, and legible unvalidated threshold note in Light & Dark |
| `flutter/lib/features/home/widgets/station_card.dart` | **Modified** — M3 tonal `surfaceContainerLow` card (`22 dp` radius), M3 tonal status pill + guidance, CARTO mini-map, and `surfaceContainerHigh` (`16 dp` radius) telemetry strip |
| `flutter/lib/features/map/screens/map_screen.dart` | **Modified** — `Env.cartoTileUrl(isDark: context.isDarkMode)` basemap, M3 SearchBar pill, `secondaryContainer` context chip, `16 dp` squircle Recenter FAB (`primaryContainer`), `© OpenStreetMap · CARTO` attribution, and theme-aware road/route casings |
| `flutter/lib/features/map/widgets/road_legend_badge.dart` | **Modified** — M3 `surfaceContainerHigh` pill & expanded legend card preserving `AnimatedCrossFade` |
| `flutter/lib/features/map/widgets/station_bottom_sheet.dart` | **Modified** — M3 `28 dp` sheet with drag handle, tonal telemetry, and full-width M3 filled pill CTA (`View Historical Readings`), preserving `'Close'` and `AppStrings.actionViewHistory` |
| `flutter/lib/features/map/widgets/route_summary_card.dart` | **Modified** — M3 `28 dp` sheet with drag handle, tonal route status & endpoint timeline, and M3 squircle/circle GPS button |
| `flutter/lib/features/history/screens/history_screen.dart` | **Modified** — M3 tonal `surfaceContainerLow` cards (`22 dp`) with tonal status pills and tabular telemetry |
| `flutter/lib/features/history/screens/station_history_detail_screen.dart` | **Modified** — M3 tonal header card, `surfaceContainerHigh` 3-column stats strip, and log entries |
| `flutter/lib/features/history/widgets/water_level_chart.dart` | **Modified** — M3 segmented `24h / 7d / 30d` control (`SegmentedButton` or matching segmented group), M3 `primary` curve, and Light/Dark gridlines & tooltips |
| `flutter/lib/features/search/screens/search_screen.dart` | **Modified** — M3 SearchBar input, tonal summary card, and theme-aware result rows |
| `flutter/lib/features/settings/screens/settings_screen.dart` | **Modified** — add `APPEARANCE` Dark Mode `SwitchListTile` wired to `themeModeProvider`, tonal M3 cards, and update Map Source subtitle to `'CARTO Voyager / Dark Matter (OSM data)'` |
| `flutter/lib/features/settings/screens/about_screen.dart` | **Modified** — M3 tonal cards and typography |
| `DESIGN.md` | **Modified** — sync design system documentation to Material 3 tonal system |

---

## Tasks

### T1 — Material 3 Tokens, Dual Theme, `themeModeProvider` & Typography
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Define M3 Light and Dark tonal palettes in `app_colors.dart` via `ThemeExtension<DaloyColors>` (including `surface`, `surfaceLow`, `surfaceHigh`, `surfaceHighest`, `outlineVariant`, `primaryContainer`/`onPrimaryContainer`, `secondaryContainer`/`onSecondaryContainer`, semantic containers/foregrounds, and `overlayShadow` set to `Colors.transparent` in Dark Mode). Unify `app_typography.dart` on `Inter` with `FontFeature.tabularFigures()` and `microLabel`. Update `app_sizes.dart` with M3 radii (`22 dp` cards, `28 dp` sheets, `16 dp` FABs). Build `AppTheme.lightTheme` and `AppTheme.darkTheme` plus `themeModeProvider` in `app_theme.dart`, wire `_DaloyMaterialApp` inside `ProviderScope` in `app.dart`, and add `colorFor`/`containerColorFor`/`borderColorFor` helpers on `RoadCondition` and `DataFreshness`.

**Acceptance criteria:**
- `DaloyColors.light` and `DaloyColors.dark` implement the exact M3 tonal tokens and fallback cleanly when absent in isolated tests.
- `themeModeProvider` defaults to `ThemeMode.system` and drives `MaterialApp.router.themeMode`.
- All `AppTypography` styles use `Inter` (no `Roboto` references) with tabular figures on numeric telemetry and metadata.
- Dark Mode `overlayShadow` is transparent and cards rely on tonal surface separation rather than drop shadows.

### T2 — `Env.cartoTileUrl` & `.env.example` Configuration
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Add `cartoApiKey` (`optional('CARTO_API_KEY')`) and `cartoTileUrl({required bool isDark})` to `flutter/lib/config/env.dart`, returning `https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png` in Light Mode and `https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png` in Dark Mode, appending `?key=${Uri.encodeQueryComponent(apiKey)}` when `CARTO_API_KEY` is configured. Document `CARTO_API_KEY=` in `flutter/.env.example`.

**Acceptance criteria:**
- `Env.cartoTileUrl(isDark: false)` points to `rastertiles/voyager` and `Env.cartoTileUrl(isDark: true)` points to `dark_all`.
- When `CARTO_API_KEY` is present in `.env`, `?key=...` (never `?api_key=`) is appended cleanly.
- `flutter/.env.example` documents `CARTO_API_KEY=` without exposing secrets.

### T3 — Core Shared Widgets, M3 Dock & `StationMiniMap`
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Update `FloatingIslandDock`, `CollapsedDockButton`, `DaloyAppBar`, `OfflineBanner`, `FreshnessBadge`, `RoadConditionBadge`, `StationMiniMap`, `AnimatedDangerMarker`, and `StartupErrorApp` to Material 3 tonal styling (`surfaceContainerHigh`, `primaryContainer`, `secondaryContainer`, `16 dp` squircle `CollapsedDockButton`, zero Dark Mode shadows, zero `BackdropFilter`). Wire `StationMiniMap` to `Env.cartoTileUrl(isDark: context.isDarkMode)`. Preserve all dock press (`AnimatedScale`), sliding indicator (`AnimatedPositioned`), and auto-collapse animations.

**Acceptance criteria:**
- `FloatingIslandDock` and circular Settings button render with M3 tonal colors, zero `BackdropFilter`, Light-only soft shadow, and zero shadow in Dark Mode.
- `FloatingIslandDock` press, sliding pill, and auto-collapse animations remain intact.
- `StationMiniMap` switches between CARTO Voyager and Dark Matter automatically with theme brightness.

### T4 — Monitoring Screen & M3 `StationCard`
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Migrate `HomeScreen` and `StationCard` to M3 tonal surfaces: `surfaceContainerLow` card (`22 dp` radius), M3 tonal status pill badge (`Safe`, `Caution`, `Not Passable`, `Stale (Unconfirmed)`, `Unavailable`) paired with passability guidance, CARTO Voyager / Dark Matter mini-map (`16 dp` radius), and a `surfaceContainerHigh` (`16 dp` radius) telemetry strip displaying `WATER LEVEL`, tabular depth, trend icon, and `UPDATED` timestamp. Keep stale `Safe` readings visibly flagged as stale/unconfirmed.

**Acceptance criteria:**
- `StationCard` uses M3 tonal surface layering (`surfaceContainerLow` + `surfaceContainerHigh` telemetry strip) with zero harsh `1 px` card borders.
- Stale `Safe` readings never display as confirmed green `Safe`.
- `InkWell` card ripple and navigation to `/map` remain intact; `'Monitored Roadways'` heading and unvalidated threshold note remain visible in Light and Dark modes.

### T5 — Map Screen Basemap & M3 Floating Overlays
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Wire `MapScreen` `TileLayer` to `Env.cartoTileUrl(isDark: context.isDarkMode)`. Restyle the top floating SearchBar (`surfaceContainerHigh`, `primaryContainer` logo badge), `'Sibacan Road · Balanga City'` tonal chip (`secondaryContainer`), `RoadLegendBadge`, `16 dp` squircle Recenter FAB (`primaryContainer`), `StationBottomSheet` (`28 dp` sheet with M3 drag handle and full-width filled pill CTA `View Historical Readings`), `RouteSummaryCard` (`28 dp` sheet with M3 drag handle), and `© OpenStreetMap · CARTO` attribution. Preserve all camera animations, danger radar pulses, `AnimatedCrossFade`, sheet transitions, and routing logic.

**Acceptance criteria:**
- `MapScreen` renders CARTO Voyager in Light Mode and CARTO Dark Matter in Dark Mode with `?key=` when configured.
- All map overlays use solid M3 tonal surfaces with zero Dark Mode drop shadows.
- `widget_test.dart` assertions (`AppStrings.searchPlaceholder`, `'Sibacan Bridge Crossing'`, `AppStrings.actionViewHistory`, `'Close'`, `'Show navigation'`, `'Hide navigation'`) continue to pass.

### T6 — History, Analytics Chart & Search Overhaul
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Migrate `HistoryScreen`, `StationHistoryDetailScreen`, `WaterLevelChart`, and `SearchScreen` to M3 tonal surfaces and `Inter` tabular typography. Restyle `WaterLevelChart` range buttons as an M3 segmented `24h / 7d / 30d` control (`SegmentedButton` or matching segmented group), and ensure `fl_chart` gridlines, threshold lines, curves, and tooltips read crisply in both Light and Dark modes.

**Acceptance criteria:**
- `HistoryScreen` cards display M3 tonal status pills and tabular telemetry; `'Historical Readings'` heading remains intact.
- `WaterLevelChart` displays an M3 segmented `24h / 7d / 30d` selector and readable Light/Dark chart styling.
- `SearchScreen` SearchBar, tonal status summary card, and result rows adapt cleanly to Light and Dark modes.

### T7 — Settings Dark Mode Switch, About Screen & `DESIGN.md` Sync
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Convert `SettingsScreen` to `ConsumerWidget` and add an `APPEARANCE` M3 tonal card with a `Dark Mode` `SwitchListTile` controlling `themeModeProvider` (`ThemeMode.dark` / `ThemeMode.light`, initially following `ThemeMode.system`), update the Map Source subtitle to `'CARTO Voyager / Dark Matter (OSM data)'`, migrate `AboutScreen` to M3 tonal cards, and sync `DESIGN.md` to document the Material 3 design system.

**Acceptance criteria:**
- Toggling Dark Mode in `SettingsScreen` immediately switches app surfaces, `FloatingIslandDock`, and CARTO Voyager / Dark Matter basemaps between Light and Dark.
- `AboutScreen` cards and typography adapt cleanly to Light and Dark modes.
- `DESIGN.md` accurately reflects the Material 3 tonal palette, typography, CARTO basemaps, and Settings Dark Mode switch without contradicting `AGENTS.md`.

### T8 — Verification & Regression Check
`STATUS: DONE` · `LAST EDITED: 2026-11-29`

Run `flutter analyze` and `flutter test` across `flutter/` and audit `lib/core/widgets/`, `lib/features/`, and `lib/app/` for any leftover light-only hardcoded `AppColors.*` or `Colors.black` / `Colors.white` text/surface references that break Dark Mode. Update this spec's task statuses to `DONE` and overall status to `IMPLEMENTED`.

**Acceptance criteria:**
- `flutter analyze` reports zero errors and zero new warnings.
- `flutter test` passes all unit and widget tests (including a test or verification of `themeModeProvider` toggling if added).
- Audit confirms both Light and Dark modes maintain clear contrast and safety/freshness separation on every screen.

---

## Open Questions

| # | Question | Impact |
|---|---|---|
| — | None currently open (all M3 decisions confirmed via `/grill-me` and `daloy-ui-visualizer.html`). | — |

---

## Relationship to AGENTS.md

- **§2 (Technology Stack):** Reuses Flutter, `flutter_map`, `fl_chart`, `flutter_dotenv`, and bundled `Inter` font with zero new dependencies.
- **§3.3 (Classification responsibility):** Strictly presentation-only; does not alter `PassabilityClassifier` or move classification logic.
- **§4.4 & §12 (Unvalidated thresholds):** Preserves `isOfficiallyValidated == false` notices across Light and Dark themes.
- **§7 (Flutter Application Responsibilities):** Keeps theming and UI inside `lib/config/`, `lib/core/widgets/`, and `lib/features/*/`, preserving separation of presentation, domain, and data layers; maintains explicit separation between passability and freshness (`Current`, `Stale`, `Unavailable`).
- **§10.2 & §10.3 (Keep changes focused & Protect database contract):** Zero changes to Firebase paths, DTOs, repositories, or ESP32 firmware.
- **§13 (Safety and Reliability Requirements):** Ensures high-contrast, unambiguous cues for `Safe`, `Caution`, `Not Passable`, `Stale`, and `Unavailable` in both Light and Dark modes, never presenting stale or missing data as confirmed `Safe`.
