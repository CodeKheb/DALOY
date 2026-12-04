# DALOY — Firmware Plan & Current State

> **Audience:** human teammates and AI agents picking this up.
> **Scope of this file:** the ESP32 firmware in `firmware/` and the edge of the
> Firebase contract it produces. The Flutter app lives one level up at the repo
> root (`DALOY/`) and is out of scope here.
> **Status date:** 2026-11-19. MVP demo target: ~2026-12-02.

---

## 1. What this system is

A flood-monitoring node. An ESP32 with an HC-SR04 ultrasonic sensor measures the
distance from a fixed sensor down to the road surface, converts that to **water
depth in cm**, and writes the reading to Firebase Realtime Database over Wi-Fi.
A Flutter app reads those values and classifies each monitoring point as
**Safe / Caution / Warning / Not Passable** — the four bands implied by the
three cutoffs in `firebase/schema/threshold.json`.

There is **no backend server**. The ESP32 is the only writer of readings; the
app is a reader. Classification thresholds belong to the app, not the node; the
database only stores the current cutoff values.

Pipeline: `ESP32 → Wi-Fi → Firebase RTDB → Flutter`.

An external publish-status LED uses GPIO 13 and a series current-limiting
resistor to GND (GPIO 13 → resistor → LED anode; LED cathode → GND). A
successful RTDB write produces one 120 ms pulse; a failed write produces two.
This indicates the result returned by the Firebase write call, not merely Wi-Fi
or authentication, and does not imply the app has displayed the reading.

---

## 2. Current structure (what exists, what it does)

```
firmware/
├── platformio.ini                  PlatformIO env (esp32dev, arduino framework)
├── plan.md                         ← this file
├── include/
│   ├── daloy_config.h              Node identity, sampling, pins, mount height
│   └── header.h                    Empty placeholder (only `#pragma once`). Unused.
├── lib/
│   ├── UltrasonicSensor/
│   │   ├── ultrasonicSensor.h      HC-SR04 driver interface
│   │   └── ultrasonicSensor.cpp    Median-of-5 ping, distance → depth
│   └── UuidGenerator/
│       ├── uuidGenerator.h         UUID v4 interface
│       └── uuidGenerator.cpp       esp_random() → RFC 4122 v4 string
├── src/
│   ├── main.cpp                    setup() + loop(): the node state machine
│   └── web/
│       ├── server.h / server.cpp   Wi-Fi connect, NTP sync, clock validity, nowMs()
│       ├── firebase.h              `Reading` struct + publish/auth interface
│       ├── firebase.cpp            FirebaseClient v2 auth + multipath PATCH
│       ├── secrets.h.example       Credential template (committed)
│       └── secrets.h               REAL credentials — GITIGNORED, never commit
└── test/                           Empty (PlatformIO README only)
```

### File responsibilities

| File | Responsibility | Do not |
|---|---|---|
| `include/daloy_config.h` | All tunables and pin assignments in one place: `NODE_ID`, `POINT_ID`, `SAMPLE_INTERVAL_MS`, `PIN_TRIG`, `PIN_ECHO`, `MOUNT_HEIGHT_CM`, `ULTRASONIC_SAMPLES`. | Hardcode pins or IDs elsewhere. |
| `lib/UltrasonicSensor/*` | Owns triggering, timing, filtering, and the depth arithmetic. Returns `false` for invalid readings. | Publish from inside the driver. Touch Firebase. |
| `lib/UuidGenerator/*` | Owns RFC 4122 v4 UUID generation for the history `readingId`, using the ESP32 hardware RNG. | Seed a PRNG by hand, or reuse a UUID. |
| `src/web/server.*` | Network + time. Every blocking wait is **bounded** and returns status. `nowMs()` gives epoch ms. | Add unbounded `while (!WiFi.status())` loops. |
| `src/web/firebase.*` | Auth lifecycle, readiness, and the single multipath write. Owns the JSON shape. | Change field names/paths without updating the contract in §5. |
| `src/main.cpp` | Policy: when to sample, when to skip, telemetry UUID, logging. | Do heavy sensor/network work inline; call the modules. |

### Measured build footprint (last verified build)

```
RAM:   14.7%  (48,288 / 327,680 bytes)
Flash: 72.2%  (946,533 / 1,310,720 bytes)
```

Flash headroom is thin. Large libraries (TLS CA bundles, JSON frameworks,
OTA) will not fit comfortably. Keep additions small and measure.

---

## 3. Hardware & wiring

| Signal | ESP32 pin | Notes |
|---|---|---|
| HC-SR04 TRIG | GPIO 26 | 3.3 V output triggers it fine. |
| HC-SR04 ECHO | GPIO 27 | **5 V output — must go through a divider.** |
| HC-SR04 VCC | 5 V (VIN) | Do not power from 3.3 V; range degrades. |
| HC-SR04 GND | GND | Common ground with the ESP32. |

Required divider on ECHO (ESP32 pins are **not** 5 V tolerant):

```
ECHO ──[1k]──┬──> GPIO 27
             │
           [2k]
             │
            GND
```

5 V × 2k/(1k+2k) = 3.33 V at the GPIO. Skipping this is the most common way
these nodes die.

**Mounting:** sensor face pointing straight down, clear cone to the road,
away from walls (multipath echoes add distance and make the water look
shallower than it is). The HC-SR04 is **not waterproof** — for anything beyond
a table-top model it needs an enclosure or a waterproof unit (JSN-SR04T).

---

## 4. Decisions already made (and why) — do not re-litigate without a reason

These were deliberate. Changing them has downstream cost; if you think one is
wrong, say so in the PR description rather than silently changing it.

1. **FirebaseClient v2.2.13, not `Firebase-ESP-Client`.** The old library is the
   one with `FirebaseData` / `Firebase.begin()`. The v2 API is completely
   different and most copy-pasted tutorials target the old one.
   Pinned in `platformio.ini`; do not float the version.
2. **`ENABLE_USER_AUTH` and `ENABLE_DATABASE` live in `build_flags`,** not in a
   single `.cpp`. FirebaseClient v2 gates module code on these macros; defining
   them per-file gives you link errors and inconsistent struct layouts.
3. **The multipath JSON body is built as an explicit string.** `JsonWriter` in
   this library *splits* a path like `"a/b/c"` into nested JSON, which destroys
   the meaning of a path key. A PATCH to `/` with literal path keys is the only
   way to get "history + latest" in one atomic request.
4. **`readingId` is a node-generated UUID path key.** Atomicity requires the
   child key to exist before the request; a Firebase `push()` would be a second
   round trip and could land out of sync with the latest-value write. A UUID also
   removes the old `"<measuredAt>-<sequenceNumber>"` reboot hazard: the counter
   restarted at 0 and the rules deny overwriting a history child. Clients must
   treat the ID as **opaque**.
5. **No publish without a valid clock.** `measuredAt` comes from NTP;
   `isClockValid()` gates publishing so a 1970 timestamp is never written.
   RTDB rules accept a latest reading only when its `measuredAt` is newer;
   `receivedAt` records cloud arrival time and supports latency analysis.
6. **Invalid pings are not published.** "No echo" and out-of-range (>400 cm,
   <2 cm) are not water data. A small negative depth (dry road within 5 cm
   tolerance) is clamped to 0; larger negatives are rejected.
7. **Median, not mean, of 5 pings.** A single stray echo (wall, ripple) drags a
   mean badly at model scale; the median ignores it.
8. **Two distinct identities:** `nodeId` (physical device) vs `pointId`
   (monitoring location). Currently 1:1, but they are separate fields because
   the app groups by point and a node may be replaced.

---

## 5. The database contract (stable — changes require app-team notice)

Written as **one** PATCH to `/` per sample, so history and latest are atomic:

```json
{
  "readings/POINT-001/3f8a1c2e-9b4d-4c7a-8e12-5d6f7a8b9c0d": {
    "nodeId": "NODE-001",
    "waterLevelCm": 12.34,
    "measuredAt": 1790000000123,
    "receivedAt": { ".sv": "timestamp" }
  },
  "latestReadings/POINT-001": {
    "nodeId": "NODE-001",
    "waterLevelCm": 12.34,
    "measuredAt": 1790000000123,
    "receivedAt": { ".sv": "timestamp" }
  }
}
```

| Field | Type | Unit / meaning |
|---|---|---|
| `nodeId` | string | Physical device ID, `NODE_ID` in `daloy_config.h`. |
| `waterLevelCm` | number | **Water depth in cm** (mount height − measured distance). Not the raw distance. |
| `measuredAt` | integer | Epoch **milliseconds** from NTP, node clock. |
| `receivedAt` | integer | Server-side epoch **milliseconds**, resolved by RTDB from `{".sv":"timestamp"}`. |
| `readingId` | path key | RFC 4122 v4 UUID generated on the node; unique per reading and across reboots. It is not a field in the stored record. |

Path tree in full:

```
/monitoringPoints/<pointId>     static point metadata   ← firmware does NOT write; unseeded
/devices/<nodeId>               device metadata         ← firmware does NOT write; unseeded
/readings/<pointId>/<readingId> history, append-only    ← firmware writes
/latestReadings/<pointId>       most recent reading     ← firmware writes
/thresholds/current             Safe/Caution/Warning/Not Passable cutoffs
                                (firebase/schema/threshold.json)
                                ← NOT written, NOT read by firmware
```

Notes agents and the app team must not get wrong:

- `waterLevelCm` is **depth**, not distance-from-sensor.
- `measuredAt` is **ms**, not seconds. Node clock may drift; `receivedAt` is
  authoritative for ordering.
- `readingId` is opaque. Do not parse it. Do not sort by it.
- `latestReadings/<pointId>` carries the four required record fields:
  `nodeId`, `waterLevelCm`, `measuredAt`, and `receivedAt`.
- RTDB rules supplied on 2026-11-22 validate the four required fields, allow an
  optional numeric `sequenceNumber`, and reject unknown fields. The UUID belongs
  only in the history path key, not in the telemetry object.

### 5.1 `firebase/schema/` — sample documents, not validators

`firebase/schema/*.json` are example records, not JSON Schema and not rules.
They are the closest thing to an app-team-owned contract, so check any payload
change against them:

| File | Path it describes | Firmware writes it? |
|---|---|---|
| `readings.json` | `/readings/<pointId>/<readingId>` | yes |
| `latestReadings.json` | `/latestReadings/<pointId>` | yes |
| `devices.json` | `/devices/<nodeId>` | no |
| `monitoringPoints.json` | `/monitoringPoints/<pointId>` | no |
| `threshold.json` | `/thresholds/current` | no |
| `accountRoles.json` | `/accountRoles/<uid>` | no |

The deployed rules supplied on 2026-11-22 require the four record fields,
permit (but do not require) a numeric `sequenceNumber`, and reject unknown
fields. The firmware sends the four required fields and omits `sequenceNumber`.
It generates a UUID for the history `readingId` path only; `telemetryUUID` is
not sent as a record field. Do not add both fields or change this contract
without coordinating with the Firebase and Flutter owners.

Provisioning is not optional. The rules only authorize a device whose
`devices/<nodeId>` has `isActive: true`, whose `authUid` matches the signed-in
account, and whose `accountRoles/<uid>` carries `nodeId` + `pointId`. The schema
ships `isActive: false` and placeholder UIDs. The 2026-11-20 rules revision does
validate `nodeId`/`pointId` on a `device` role document and lets an
administrator write them, so provisioning an already-created device account
from an authenticated admin client is possible; accounts themselves still have
to be created out of band. `devices.lastSeenAt` is never written by this
firmware, and `devices` is admin-write/admin-read only, so the node cannot
update its own heartbeat.

---

## 6. Build, flash, verify

PlatformIO is **not** on PATH on the dev machine. Use the venv binary:

```bash
"$HOME/.platformio/penv/Scripts/pio.exe" run          # build only
"$HOME/.platformio/penv/Scripts/pio.exe" run -t upload
"$HOME/.platformio/penv/Scripts/pio.exe" device monitor
```

Serial monitor: **115200**. Expected boot log:

```
DALOY node starting
nodeId=NODE-001 pointId=POINT-001
Connecting to Wi-Fi......
Connected, IP: 192.168.1.42
Syncing time....
Time synced: 1790000000000 ms since epoch
FirebaseClient v2.2.13
Firebase auth OK
SENT   waterLevelCm=12.34 measuredAt=1790000000123 uuid=3f8a1c2e-9b4d-4c7a-8e12-5d6f7a8b9c0d in 412 ms
```

### Sensor-only test (no Wi-Fi or Firebase)

Use this environment to check HC-SR04 echoes and the distance-to-depth estimate
without initializing networking, Firebase Authentication, or RTDB:

```bash
pio run -e esp32dev-sensor-test
pio run -e esp32dev-sensor-test -t upload
pio device monitor -e esp32dev-sensor-test
```

It reports the median of five valid pings once per second. `depthEstimateCm`
uses `MOUNT_HEIGHT_CM`, which must be measured before treating it as a real
water depth. `SENSOR INVALID` means no ping landed in the driver's 2–400 cm
valid range. This environment does not include the Firebase or network source
files and never sends readings to the database.

Failure lines you will actually see, and what they mean:

| Line | Meaning |
|---|---|
| `Wi-Fi connect timed out` | Wrong SSID/password, or 2.4 GHz-only network (ESP32 has no 5 GHz). |
| `Time sync timed out` | No NTP route (captive portal / blocked UDP 123). Publishing is skipped until this works. |
| `Firebase auth failed: ...` | Wrong API key / email / password, or Email-Password provider not enabled. |
| `Publish failed (...): Permission denied` | Auth worked, **rules** denied the write. Fix in the console, not the firmware. |
| `Clock invalid; skipping publish` | NTP not landed yet. |
| `Sensor reading invalid; not publishing` | No echo, or distance outside 2–400 cm. |

### Building without real credentials (for CI / agents / fresh clones)

`secrets.h` is gitignored, so a fresh clone **fails to compile by design**
(`#error "Missing Firebase credentials..."` in `firebase.cpp`). To compile
without secrets, back up, substitute dummies, build, restore:

```bash
cp src/web/secrets.h /tmp/secrets.h.bak
trap 'cp /tmp/secrets.h.bak src/web/secrets.h; rm -f /tmp/secrets.h.bak' EXIT
sed -e 's/YourNetworkName/x/' -e 's/YourPassword/x/' \
    -e 's/YourWebApiKey/x/' -e 's#https://your-project-default-rtdb.region.firebasedatabase.app#https://x.firebaseio.com#' \
    -e 's/node-001@example.com/x@x.com/' -e 's/YourNodeAccountPassword/x/' \
    src/web/secrets.h.example > src/web/secrets.h
"$HOME/.platformio/penv/Scripts/pio.exe" run
```

**Always restore the real `secrets.h` afterwards.** A build success with dummy
keys proves the code compiles; it proves nothing about auth or the database.

### Environment notes

- OS is Windows; the shell is Git Bash. Use POSIX commands (`ls`, `mv`, `rm`),
  forward-slash paths.
- The existing source files were originally **CRLF**. They have been normalized
  to LF, which is why patch tools work. If you create files, keep LF.
- The project path contains a space (`My Drive/Arduino_Projects`) — quote paths.
- Nothing in this folder is committed yet: `git status` shows all firmware work
  as modified/untracked. `firmware/.gitignore` itself is **untracked**, so the
  `secrets.h` protection does not exist for anyone else until it is committed.
  Commit it early, before anything else.

---

## 7. FirebaseClient v2.2.13 API cheat-sheet (verified against the installed source)

The library is at `.pio/libdeps/esp32dev/FirebaseClient/` — read the real source
and `examples/` there instead of trusting blog posts.

```cpp
#include <FirebaseClient.h>
#include <WiFiClientSecure.h>

WiFiClientSecure ssl;
AsyncClientClass aClient(ssl);
UserAuth user_auth(API_KEY, EMAIL, PASSWORD, 3000);  // token TTL < 3600
FirebaseApp app;
RealtimeDatabase Database;

initializeApp(aClient, app, getAuth(user_auth), 120000);  // void, blocking
app.getApp<RealtimeDatabase>(Database);
Database.url(DB_URL);
app.ready();                       // processAuth() && authenticated
app.loop();                        // refresh tokens; call every loop()
Database.update<object_t>(aClient, "/", object_t(body));  // blocking PATCH
aClient.setSyncSendTimeout(8);     // seconds; must be called before first use
aClient.setSyncReadTimeout(8);
aClient.lastError().message();
```

Anti-patterns that will not compile or will not do what you expect:

```cpp
Firebase_ESP_Client.h     // wrong library
FirebaseData fbdo;        // v1 only
Firebase.begin(...)       // v1 only
fbdo.setJSON(...)         // v1 only
JsonWriter::create("a/b", v)  // splits path into nested objects — WRONG for multipath
Database.push(...) then Database.set(...)   // two requests, not atomic
```

---

## 8. Known limitations (be honest about these)

1. **Never run on hardware.** No physical test has happened. Timing, sensor
   behaviour, and RTT on real Wi-Fi are all unmeasured.
2. **Never talked to a real Firebase project.** Auth, rules, and permissions
   are unverified end to end.
3. **TLS is insecure:** `ssl_client.setInsecure()` — the certificate is not
   verified. Clearly marked DEV ONLY in `firebase.cpp`. Before this is more than
   a demo, load a CA with `ssl_client.setCACert(...)`.
4. **`MOUNT_HEIGHT_CM = 100.0f` is a placeholder.** Every depth value is wrong
   until it is replaced with a measured value. Nothing should be demoed on
   unmeasured numbers.
5. **`loop()` can block.** A publish can occupy the loop for up to the 8 s sync
   timeout, and a Wi-Fi retry adds a 10 s connect wait plus 5 s delay. At a 10 s
   sample interval this is survivable but not robust; a non-blocking redesign is
   a known follow-up, not a bug.
6. **Almost nothing survives reboot.** The history `readingId` UUID is generated per reading,
   so uniqueness no longer depends on saved state, but `MOUNT_HEIGHT_CM` is
   compiled in and there is no NVS usage yet.
7. **A dead sensor is invisible.** Since invalid readings are not published, a
   failed sensor looks identical to a node that is switched off. The app cannot
   distinguish them. Fixing this means a contract change (see §9).
8. **No tests.** `test/` is empty. The sensor math and the JSON builder are the
   two pure-logic candidates worth unit-testing first.

---

## 9. Open decisions — need a human answer, do not invent values

| # | Question | Blocks | Owner |
|---|---|---|---|
| O1 | Safe / Caution / Warning / Not Passable cutoffs in cm (values are seeded in `firebase/schema/threshold.json`, unvalidated) | App logic, and ownership of `/thresholds/current` | Project lead |
| O2 | Real `MOUNT_HEIGHT_CM` on the physical model | Every correct depth value | Hardware person |
| O3 | Number of nodes and monitoring points for the demo | Config, contract breadth, seeding | Project lead |
| O4 | Is `/thresholds/current` app-hardcoded or DB-driven? | Whether firmware/devops must seed it | App team |
| O5 | Seed `/monitoringPoints` and `/devices` manually, script, or skip for MVP? | App reading empty paths | Firebase owner |
| O6 | How to surface a sensor fault without breaking the contract (add `status` field? heartbeat?) | §8.7 | Team decision — contract change, notify app |
| O7 | Persist mount height / baseline in NVS? (the sequence counter is gone — UUIDs are generated per reading) | §8.6 | Deferred, recommended |
| O8 | Offline buffer for missed samples, or drop them? | Data gaps during Wi-Fi drop | Deferred for MVP |
| O9 | Real CA certificate vs `setInsecure()` for the demo | Security posture | Deferred, accepted risk for demo |
| O10 | **Resolved 2026-11-22:** deployed rules require four fields; UUID is the history path key; `sequenceNumber` is optional and omitted. | None for payload shape | Done |

---

## 10. Plan of action

### Phase 0 — Unblock the repo (do first, small)

- [ ] Commit `firmware/.gitignore` **before anything else** — the `secrets.h`
      exclusion does not exist for the team until it is tracked.
- [ ] Commit the firmware implementation as one reviewable change.
- [ ] Confirm nobody has ever committed `src/web/secrets.h`
      (`git log --all -- src/web/secrets.h` should be empty).
- **Done when:** a teammate can clone, add their own `secrets.h`, and build.

### Phase 1 — Hardware bring-up and calibration

- [ ] Wire TRIG/ECHO/VCC/GND with the ECHO divider from §3. Check the junction
      voltage with a multimeter (~3.3 V) before connecting the GPIO.
- [ ] Mount the sensor at a measured height; record it to 0.5 cm.
- [ ] Replace `MOUNT_HEIGHT_CM` with that measured value.
- [ ] Calibrate against known depths: flat road (expect ≈0), a 5 cm, 10 cm,
      and at least one depth near the Caution threshold. Record error per depth.
- [ ] Sanity-check the serial log for `SENT`/`FAILED` and field values.
- **Done when:** `waterLevelCm` tracks a ruler within ~1 cm across the range,
  and the log line matches the ruler.
- **Acceptance evidence:** a photo of the setup and a table of
  depth-set / depth-reported pairs.

### Phase 2 — Firebase end-to-end (highest risk)

- [ ] Firebase owner: create the project, enable Realtime Database, enable
      Email/Password auth, create one account per node.
- [x] Firebase rules were supplied and reviewed: device writes are scoped to
      the assigned point; records require `nodeId`, `waterLevelCm`,
      `measuredAt`, and `receivedAt`; `sequenceNumber` is optional.
- [ ] Add the four Firebase macros to the local `src/web/secrets.h`.
- [ ] Flash and watch the console. Expected: `Firebase auth OK`, then a `SENT`
      line every 10 s with an RTT in the log.
- [ ] Verify `/latestReadings/POINT-001` appears with all four required fields and that
      `receivedAt` is a number, not an object.
- [ ] Verify `/readings/POINT-001/<id>` accumulates one child per sample.
- [ ] Record publish RTT over ≥20 samples; the target is <1000 ms.
- **Done when:** the app teammate sees live values in the Flutter app,
  updating every 10 s, without refreshing.
- **If it fails:** read the printed error. `Permission denied` is a rules
  problem, not firmware. `connection refused` / timeout is normally a wrong
  `FIREBASE_DB_URL` region.

### Phase 3 — Make the contract durable

- [ ] Write the contract to a doc the app team owns (§5 is the current source).
- [ ] Add RTDB `.validate` rules for field names/types, so a wrong-shape write
      fails loudly instead of becoming `null` in Dart.
- [ ] Notify the app team explicitly: `readingId` is an opaque UUID path key,
      `waterLevelCm` is depth, `measuredAt` is ms, and records have four fields;
      `sequenceNumber` is optional and omitted (O10).
- [ ] Decide O5 and seed or deliberately skip the static paths.

### Phase 4 — Robustness (only if time remains before the demo)

Priority order, by demo risk:

1. NVS for mount height + sequence counter (O7).
2. Sensor-fault signal (O6) — requires contract change, so schedule the app
   notification with it.
3. CA certificate instead of `setInsecure()` (O9).
4. Non-blocking Wi-Fi/publish path (§8.5).
5. Offline buffering (O8).

---

## 11. Ground rules for agents working here

- **Do not invent numbers.** Thresholds, mount heights, node counts, and sample
  intervals are project decisions. If a value is unknown, add it to §9, leave a
  clearly-marked placeholder, and say so in your summary.
- **Never put real credentials in committed files.** `secrets.h` only. Extend
  `secrets.h.example` with placeholder names when you add a new secret.
- **The contract in §5 is stable.** If you must change it, say why and state
  exactly what the app team has to change.
- **Stay on FirebaseClient v2.2.13.** Do not add `Firebase-ESP-Client`. Do not
  unpin the version.
- **Say what is untested.** Compiling is not testing. Do not report a build
  success as if the hardware path works.
- **Verify with a build** using the dummy-secrets procedure (§6) and restore the
  real `secrets.h` afterwards. Report RAM/flash if you added anything large.
- **Keep `loop()` non-blocking-ish.** Any new wait must be bounded and must
  return a status.
- **Match existing style:** 2-space indent, `camelCase` for functions and
  variables, `UPPER_SNAKE` for macros/constants, comments explain *why*.
