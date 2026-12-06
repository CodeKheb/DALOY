LOG.md MAINTENANCE RULE — READ THIS BEFORE EDITING

This file is the day-to-day progress record for the DALOY project. It is copied and pasted into Google Docs / DOCX for documentation, so it must stay clean, plain prose. When someone says "Update LOG.md", follow every rule below exactly.

HOW TO UPDATE

1. Read this entire file first. The rules are here; the log starts below the --- line.
2. Get the work that has happened with:
   git log --no-merges --date=short --pretty=format:'%ad%x09%s'
3. Compare those commits against the newest date in the log and ignore anything already written up. Nothing is written twice.
4. APPEND ONLY. Never rewrite, reword, reorder, merge, split, summarize, or delete any date or paragraph already in this file. Never regenerate the file from scratch. Existing entries are permanent records.
5. Add new entries at the bottom, in chronological order, after the last date.
6. If the newest date in the log already has a paragraph and later commits belong to that same date, add sentences to that existing paragraph instead of creating a second heading for the same date.
7. Update only the "Coverage:" line in the header to show the newest date. Nothing else in the header changes.
8. If a date had no real work, it gets no entry. No empty dates, no filler, no placeholders.

ENTRY FORMAT

- A date line written in full, for example "November 30, 2026", followed by a blank line and then one paragraph.
- One paragraph per day. Conversational, past tense, complete sentences, roughly two to four sentences. Longer only when a day genuinely had a lot of work.
- Fold everything from that day into flowing prose. No bullets, no numbering, no tables, no code blocks, no commit hashes, no timestamps, no icons or emojis.
- Plain text only. No markdown headings, no bold, no italics, no links, no horizontal rules inside the log body, so it pastes into a document without leftover symbols.
- Separate dates with a single blank line, exactly as the existing entries do.

WHAT TO WRITE AND WHAT TO LEAVE OUT

- Describe the achievement, not the activity: "the flood-aware router was built", never "four commits were made" or "files were edited".
- Never mention agents, AI, assistants, tooling, prompts, workflows, or automation.
- Never mention documentation or document changes. No file names ending in .md, no DESIGN.md, README, specification files, changelogs, rule files, or phrases like "documented", "updated the docs", or "added a spec". If a day's only work was documentation, that day gets no entry at all.
- Ignore merge commits, and ignore pure housekeeping such as "pulled from main", "initial commit", or a bare "Debloating".
- The author and committer never appear. If several people contributed, the work is simply described as the day's progress.
- Strip commit prefixes such as feat:, fix:, docs:, test:, refactor:, and rewrite the message as a normal sentence rather than pasting it verbatim.
- Stay consistent with the project's own vocabulary already used below: sensor node, monitoring point, passability, threshold, latest reading, Sibacan, Balanga, Firebase, ESP32, Flutter, Material 3.
- Never invent, assume, or embellish a feature that the commits do not show.

---
DALOY — Development Progress Log

Project: Development of a Sensor-Based Flood Monitoring App and Road Passability Advisory System
Coverage: November 18–December 6, 2026


November 18, 2026

The project repository was initialized, and the Flutter mobile application was created as the starting point for the DALOY system.


November 19, 2026

Work began on the hardware side, with the firmware directory initialized and the sensor library scaffolded for measuring flood depth. The initial threshold schema for flood detection was added, and a configuration template was prepared so that real credentials stay out of the repository.


November 20, 2026

This was the heaviest setup day, as the database contract and the firmware foundation came together. The JSON schemas for account roles, devices, monitoring points, readings, and thresholds were written, and a local security-rules test harness was put in place alongside hardened provisioning and role validation. On the firmware side, the node identity and sampling configuration were created, and Firebase integration was implemented with Wi-Fi management and reading publishing, including unique reading identifiers generated from the hardware random number generator. On the application side, the data transfer objects for authentication, data retrieval, and node telemetry were added, node and point identifiers were moved into the device role schema, and the map was set as the main screen.


November 21, 2026

Firebase Authentication was integrated into the Flutter application along with handling for connectivity problems, and unused application content was trimmed to keep the codebase focused.


November 22, 2026

The ultrasonic sensor class was implemented to produce distance and water-level readings, and a dummy telemetry publishing mode was added so the ESP32 could be tested against Firebase before the hardware arrives. Reading identifiers were standardized across the codebase, and the telemetry contract tests were tightened to require the expected fields and reject anything unknown.


November 24, 2026

A sensor-only test environment was added to validate HC-SR04 distance measurement in isolation from the rest of the system.


November 25, 2026

A problem in the route calculation was corrected, and the Analytics screen was temporarily trimmed to keep the application focused while the core features are being built.


November 26, 2026

The map work advanced significantly, with the Sibacan road-network overlay and its legend badge implemented, followed by the point-to-point flood-aware direction system. A local road graph, station snapping, and a flood-aware router were built, the directions interface was wired up, and the geolocator GPS service was added with the required platform permissions. The road network itself was expanded with surrounding corridors and private roads, the boundary and road overlays were refreshed, and the sensor test gained detailed logging and distance validation while the node's mount-height configuration was adjusted.


November 27, 2026

The application's navigation was restructured, replacing the app bar and bottom navigation with a floating island dock, and the map, station popup, and list screens were adapted to it. The widget smoke test was updated to match.


November 28, 2026

Slide and camera animations were introduced so route and station cards move smoothly, and the dock gained a sliding highlight, a press bounce, and shared toggle state. The smoke test was brought up to date with the floating card design.


November 29, 2026

The interface was overhauled around Material 3, beginning with light and dark theme tokens, dual theme support, and CARTO tile configuration. Shared widgets and the floating island dock were migrated, CARTO basemaps and Material 3 overlays were wired into the map screen, and the monitoring, history, search, and settings screens were redesigned. Tests were added to cover the theme, the tile configuration, and the stale-safe status badge.


November 30, 2026

Card shadow opacity and elevation were adjusted to give the interface better visual depth.


December 2, 2026

Offline basemap support was built for the Flutter application by bundling tiered Balanga and Sibacan map tiles, introducing a hybrid bundled-and-cached tile provider, and mounting the map in parallel with sensor synchronization so startup stays responsive. Tests were added to verify bundled tile bounds, hybrid provider behavior, and map startup. Horizontal layout overflows on narrow Android screens were also resolved across the monitoring station card, history cards, analytics statistics strip, map station sheet, search summary, about page, and status badges, backed by a narrow-screen widget test suite to guard against future layout regressions.


December 3, 2026

The history screen gained a 24-hour, 7-day, and 30-day range selector with peak level and trend rate statistics. The freshness window was reworked to be expressed in seconds, and a background timer was added so readings are re-evaluated as they go stale. Relative timestamps now tick on their own while the card's peak label was removed, keeping the status cards uncluttered.


December 4, 2026

The analytics chart was capped at a maximum of 30 cm so the readings stay readable. Light mode became the default theme and the chosen theme mode is now remembered between launches. On the firmware side, an external status LED was added to indicate the result of each Firebase publish.


December 5, 2026

Overlapping X-axis timestamps on dense analytics charts were fixed, and monitoring points are now sorted in natural 1, 2, 3 order across the screens.


December 6, 2026

The DALOY logo was applied throughout as the Android adaptive launcher icon and the iOS app icon, and the application name was updated in the labels and manifest. The About page was trimmed, placeholder research-team entries were replaced with the actual team, and the build is now presented as a release with the settings labels cleaned up to match.
