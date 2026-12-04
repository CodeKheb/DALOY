> **Feature ID:** FIRM-001
> **Feature Area:** ESP32 Firmware
> **Status:** `IMPLEMENTED`
> **Last Edited:** 2026-12-01
> **Author:** Codex

## Overview

Provide a local visual acknowledgment when firmware receives a successful result from its Firebase Realtime Database write. The LED reports the write result; it does not indicate sensor validity, Wi-Fi alone, or application display state.

## Design Decisions

| Decision | Choice | Notes |
|---|---|---|
| LED pin | GPIO 13 | External LED with a series current-limiting resistor; distinct from TRIG 26 and ECHO 27. |
| Success indication | One brief pulse | Trigger only when `publishReading()` returns true. |
| Failure indication | Two brief pulses | Trigger when `publishReading()` returns false. |
| Scope | Actual and dummy RTDB publish paths | Connectivity-only and sensor-only modes do not indicate a database write. |

## Constraints

- Preserve the telemetry contract and existing Firebase authorization (AGENTS.md §§5–6).
- The LED indicates the firmware's observed RTDB write result, not end-user safety status or app display (AGENTS.md §§3.3, 13).
- Use an available ESP32 GPIO and a current-limiting resistor.

## Affected Files

| File | Change |
|---|---|
| `firmware/include/daloy_config.h` | Modified: status LED pin assignment. |
| `firmware/src/main.cpp` | Modified: setup and publish-result indication. |
| `firmware/plan.md` | Modified: wiring and behavior notes. |

## Tasks

### T1 — Indicate Firebase publish result
`STATUS: DONE` · `LAST EDITED: 2026-12-01`

Configure the external status LED and signal successful and failed RTDB publish attempts.

**Acceptance criteria:**
- Successful RTDB write produces one short LED pulse.
- Failed RTDB write produces two short LED pulses.
- No pulse is emitted for Wi-Fi/auth-only activity or invalid sensor readings.
- Firmware compiles for the regular, dummy-publish, connectivity-only, and sensor-only environments.

## Open Questions

| # | Question | Impact |
|---|---|---|
| 1 | None for this implementation. GPIO 13 is reserved for the external status LED. | Wire external LED and series resistor to GPIO 13. |

## Relationship to AGENTS.md

- §10.2: keep the implementation focused and preserve existing firmware conventions.
- §10.3 and §11: do not alter the Firebase telemetry schema.
- §13: LED must not imply that a road condition is safe.
