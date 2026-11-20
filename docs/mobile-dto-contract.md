# Mobile Data Contract (Flutter → Firebase Realtime Database)

Developer handoff contract for the five read operations the DALOY Flutter application performs against Firebase Realtime Database, plus the authentication calls those reads depend on.

Scope is deliberately narrow: **mobile reads and the derived models the app builds from them**. Firmware publishing, Security Rules authoring, administrative writes, and route computation are out of scope.

Machine-readable payload shapes live in [`firebase/dtos/mobile/`](../firebase/dtos/mobile/). The node-side counterpart is [`docs/node-telemetry-contract.md`](node-telemetry-contract.md).

---

## 1. Conventions

| Item | Value |
| --- | --- |
| Database base URL | `{{RTDB_BASE_URL}}` — `https://<project-id>-default-rtdb.<region>.firebasedatabase.app` |
| Transport | `GET` with no request body |
| Credential transport | `?auth={{ID_TOKEN}}` query parameter on every request |
| Response format | The raw JSON stored at the requested path |
| Response wrapper | **None.** There is no custom API envelope and no separate application backend |
| Identity source | The Firebase Authentication session, never a value read from the payload |
| Path-key fields | `pointId`, `readingId`, and the account `uid` are path segments only |

`firebase/dtos/mobile/` holds JSON payload samples rather than Dart classes, matching the convention already used by `firebase/schema/` and `firebase/dtos/node-telemetry/`. The Flutter data layer maps these shapes into types of its own; the shapes themselves are the contract.

### Placeholders used in this document

`{{RTDB_BASE_URL}}`, `{{ID_TOKEN}}`, `{{REFRESH_TOKEN}}`, `{{FIREBASE_API_KEY}}`, `{{MOBILE_USER_EMAIL}}`, `{{MOBILE_USER_PASSWORD}}`, `{{AUTH_UID}}`, `{{POINT_ID}}`, `{{LIMIT_TO_LAST}}`, `{{READING_ID}}`, `{{WATER_LEVEL_CM}}`, `{{MEASURED_AT_MS}}`, `{{RECEIVED_AT_MS}}`.

No ID token, refresh token, API key, UID, or database hostname may be committed to the repository or pasted into this document.

### Types

| Contract type | JSON representation |
| --- | --- |
| String | JSON string |
| Double | JSON number (may be written as a whole number, e.g. `5` rather than `5.0`) |
| Integer | JSON whole number |
| Boolean | JSON boolean |
| Timestamp | JSON number — **unit not enforced by the rules; see Section 12** |
| Absent record | HTTP 200 with body `null` |

---

## 2. Authentication

The app must hold a valid Firebase Authentication ID token before any read succeeds. The mobile app uses the same two Firebase endpoints as the sensor nodes — same base URLs, same credential shape — so only the files differ in which folder they live in:

| Step | Endpoint | DTO |
| --- | --- | --- |
| Sign in | `POST https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={{FIREBASE_API_KEY}}` | `firebase/dtos/mobile/signIn*` |
| Renew | `POST https://securetoken.googleapis.com/v1/token?key={{FIREBASE_API_KEY}}` | `firebase/dtos/node-telemetry/tokenRefresh*` |

The refresh exchange is not duplicated in the mobile folder; its shape is identical and [`docs/node-telemetry-contract.md`](node-telemetry-contract.md) Section 3 covers it in full.

### Sign-in exchange

```http
POST https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={{FIREBASE_API_KEY}}
Content-Type: application/json

{
  "email": "{{MOBILE_USER_EMAIL}}",
  "password": "{{MOBILE_USER_PASSWORD}}",
  "returnSecureToken": true
}
```

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `email` | string | yes | The app user's own account |
| `password` | string | yes | Supplied by the user. Never stored in the repository, never logged |
| `returnSecureToken` | boolean | yes | Must be `true`, or no `idToken` / `refreshToken` is returned |

Success response:

```json
{
  "kind": "identitytoolkit#VerifyPasswordResponse",
  "localId": "{{AUTH_UID}}",
  "email": "{{MOBILE_USER_EMAIL}}",
  "displayName": "",
  "idToken": "{{ID_TOKEN}}",
  "registered": true,
  "refreshToken": "{{REFRESH_TOKEN}}",
  "expiresIn": "3600"
}
```

| Field | Type | Mobile usage |
| --- | --- | --- |
| `kind` | string | Informational |
| `localId` | string | The `{{AUTH_UID}}` used for `GET /accountRoles/{uid}.json`; never taken from user input |
| `email` | string | Informational |
| `displayName` | string | Informational; may be empty |
| `idToken` | string | Sent as `?auth=` on every read in Sections 4–8 |
| `registered` | boolean | Informational |
| `refreshToken` | string | Persisted in secure storage only; renews `idToken` (Section 2 renewal rules) |
| `expiresIn` | string (seconds, quoted) | Start the renewal timer from this value, not from a hardcoded 3600 |

Failure response (`signInResponseError.json`) is the standard Identity Toolkit envelope:

```json
{
  "error": {
    "code": 400,
    "message": "INVALID_LOGIN_CREDENTIALS",
    "errors": [{ "message": "INVALID_LOGIN_CREDENTIALS", "domain": "global", "reason": "invalid" }]
  }
}
```

`error.message` is the machine-readable code. Show a generic sign-in failure to the user; do not reveal whether the email exists. This shape is Firebase's documented envelope, not a capture from this project.

**Signing in is not the same as being authorized.** A valid token with no `accountRoles/{uid}` record still fails every read — see the role-record note below.

Token rules that affect the mobile layer:

- `expiresIn` is a **string** of seconds (`"3600"`). Renew proactively at roughly 80% of the lifetime, not after the first failed read.
- The refresh call **rotates** `refresh_token`; persist the new value before discarding the response, or the next renewal fails and the user must sign in again.
- A read that fails with `{"error": "Auth token is expired"}` (Section 9) is recoverable: renew once, then replay the read. Any other `Permission denied` body is not a token problem and must not trigger a renewal loop.

### Role record before the first read

Every read path in this contract is gated on `accountRoles/{uid}/role` being `user` or `admin`. A freshly created account with no role record is signed in but authorized for nothing, and every read returns `Permission denied` even though the token is valid.

The rules permit an account to create its **own** role document exactly once, and only with `role: "user"`. The app must therefore complete that step (through the Firebase SDK, not through the read endpoints in this contract) before treating `Permission denied` as a configuration fault. Do not assume a role record exists just because sign-in succeeded.

---

## 3. Read sequence

Reads are per path, because Firebase Security Rules do not filter: permission on `/readings/{pointId}` does not grant permission on `/readings`. The dashboard therefore fetches in this order.

| # | Call | Required for | Rules grant |
| --- | --- | --- | --- |
| 1 | `GET /monitoringPoints.json` | Map, dashboard, point list | `user` or `admin` |
| 2 | `GET /thresholds.json` | Passability classification | `user` or `admin` |
| 3 | `GET /latestReadings/{pointId}.json` | One call per point returned by step 1 | `user` or `admin` |
| 4 | `GET /readings/{pointId}.json` | History charts, on demand | `user` or `admin` |
| 5 | `GET /accountRoles/{uid}.json` | Confirming the app's own role | Own record, or `admin` |

`/devices` is **not** part of mobile retrieval. It is readable only by `admin`, and ordinary users must never be shown device registry contents.

For live dashboard updates, use Realtime Database listeners on `latestReadings/{pointId}` rather than polling. The payload shapes are identical to the REST responses below.

---

## 4. Monitoring points

```http
GET {{RTDB_BASE_URL}}/monitoringPoints.json?auth={{ID_TOKEN}}
```

Realized as `monitoringPointsRequest.json` → `monitoringPointsResponse.json`.

| Field | Type | Nullable | Notes |
| --- | --- | --- | --- |
| `pointId` | String | No | **Child key**, not a stored field. Becomes the DTO's `pointId` |
| `name` | String | Confirm | Display name |
| `roadName` | String | Confirm | Currently `"TBD"` in the deployed data |
| `latitude` | Double | Confirm | **Placeholder `0.0`** in the deployed data |
| `longitude` | Double | Confirm | **Placeholder `0.0`** in the deployed data |
| `isActive` | Boolean | Confirm | Baseline is `false` for all three points |

Mapping requirements:

1. Iterate the returned map; use each key as `pointId`.
2. Map each value into a monitoring-point DTO. Do not expect `pointId` inside the value.
3. Treat a `null` body as an empty collection, never as one imaginary point.
4. Do not assume IDs are sequential or contiguous.
5. Treat `0,0` coordinates as "not yet surveyed". Do not plot them as a real location, and do not label a point as a real road until `roadName`/coordinates are confirmed.
6. `isActive` describes the monitoring point, **not** sensor connectivity and not road passability. Do not derive either from it.

**Deployed data has no `nodeId` on a monitoring point.** The device-to-point mapping lives in `devices/{nodeId}/pointId`, which ordinary users cannot read. The proposed mobile spec (`MonitoringPointDto.nodeId`) expects that field to exist on the point. It does not, so the mobile DTO must omit it — see Section 12.

---

## 5. Latest readings

```http
GET {{RTDB_BASE_URL}}/latestReadings/{{POINT_ID}}.json?auth={{ID_TOKEN}}
```

Realized as `latestReadingRequest.json` → `latestReadingResponse.json`.

| Field | Type | Nullable | Notes |
| --- | --- | --- | --- |
| `pointId` | String | No | **From the request path**, not from the response body |
| `nodeId` | String | No | Transmitting sensor node |
| `waterLevelCm` | Double | No | Non-negative water depth in centimeters |
| `measuredAt` | Integer | No | Epoch milliseconds when the sample was taken (node clock) |
| `receivedAt` | Integer | No | Epoch milliseconds when Firebase accepted the write (server clock) |
| `sequenceNumber` | Integer | Yes | Optional. **Currently absent from every write the firmware makes** |

Mapping requirements:

1. Attach the requested `pointId` to the parsed record.
2. Never substitute `receivedAt` for `measuredAt`. Freshness is evaluated from `measuredAt`; `receivedAt − measuredAt` is the transport/queue delay.
3. A `null` body means **unavailable**. It must never become `waterLevelCm: 0`, and it must not be classified as Safe.
4. Rules require `nodeId`, `waterLevelCm`, `measuredAt`, `receivedAt`. A record missing any of them is a contract violation, not an empty reading — reject it or show it as unavailable, never fill in a value.
5. Rules reject unknown fields, so any extra field in the record (for example `telemetryUUID`) indicates rules and firmware disagree; do not silently ignore it as if it were part of the contract.

---

## 6. Historical readings

```http
GET {{RTDB_BASE_URL}}/readings/{{POINT_ID}}.json?orderBy=%22measuredAt%22&limitToLast={{LIMIT_TO_LAST}}&auth={{ID_TOKEN}}
```

Realized as `historicalReadingsRequest.json` → `historicalReadingsResponse.json`.

| Parameter | Required | Notes |
| --- | --- | --- |
| `pointId` (path) | Yes | One point per request; never fetch `/readings.json` |
| `orderBy` | Yes | `"measuredAt"` — the quoted child name is URL-encoded as `%22measuredAt%22` |
| `limitToLast` | Yes in practice | Recommended `50` for chart windows |
| `startAt` / `endAt` | No | Optional epoch-millisecond window bounds |
| `auth` | Yes | Must accompany every query parameter |

Response fields per child record: `nodeId`, `waterLevelCm`, `measuredAt`, `receivedAt`, and optional `sequenceNumber` — same shapes and meanings as Section 5. The map is keyed by reading ID, so:

1. Each child key is a `readingId` (an RFC 4122 v4 UUID in current writes).
2. Each DTO carries the requested `pointId` as context; neither ID appears in the stored object.
3. Sort by `measuredAt` in the app as well. `orderBy` gives Firebase's order, which is only meaningful with a matching index (below).
4. Do not drop out-of-order or duplicate-timestamp readings from the model. History records what happened; the chart may coalesce for display.

Two constraints worth stating plainly:

- **Ordering is not indexed yet.** The published rules declare no `.indexOn` for `measuredAt`. Firebase still returns data, but it flags an unspecified index and cost grows with the point's history. Adding `.indexOn: "measuredAt"` under `readings/$pointId` is a rules change requiring coordination (Section 12).
- **History is read whole per point.** The `.read` grant is on `readings/$pointId`, so `limitToLast` is the only server-side truncation available. Keep windows small.

---

## 7. Thresholds

```http
GET {{RTDB_BASE_URL}}/thresholds.json?auth={{ID_TOKEN}}
```

Realized as `thresholdsRequest.json` → `thresholdsResponse.json`.

The response contains a `current` child; the config record itself is `/thresholds/current`.

| Field | Type | Nullable | Notes |
| --- | --- | --- | --- |
| `version` | Integer | No | Configuration version, currently `1` |
| `unit` | String | No | `"cm"` |
| `safeMaxExclusiveCm` | Double | No | Lower boundary, currently `5` |
| `cautionMaxExclusiveCm` | Double | No | Middle boundary, currently `10` |
| `warningMaxExclusiveCm` | Double | No | Third boundary, currently `15` |
| `isOfficiallyValidated` | Boolean | No | **Currently `false`. Must be preserved and surfaced** |

Mapping requirements:

1. Read `current`; ignore anything else under `/thresholds` unless a versioning scheme is later approved.
2. Carry `isOfficiallyValidated` into the domain model and show unvalidated-threshold state to the user. Do not drop the field, and do not flip it to `true`.
3. Keep the `*ExclusiveCm` semantics: a value **equal to** `safeMaxExclusiveCm` is already outside Safe.
4. Never hardcode fallback thresholds. A missing or malformed record means classification is unavailable (Section 10), not "use 5 and 10".
5. Do not map `warningMaxExclusiveCm` onto a passability status. Its relationship to the three statuses is unresolved (Section 12).

**Field-name conflict:** the proposed mobile spec names these `safeMaxCm` / `cautionMaxCm` and adds `updatedAt`. The deployed schema and rules use `safeMaxExclusiveCm` / `cautionMaxExclusiveCm` / `warningMaxExclusiveCm` / `isOfficiallyValidated`, and have no `updatedAt`. This contract follows the deployed names; see Section 12.

---

## 8. Account role

```http
GET {{RTDB_BASE_URL}}/accountRoles/{{AUTH_UID}}.json?auth={{ID_TOKEN}}
```

Realized as `accountRoleRequest.json` → `accountRoleResponseUser.json` or `accountRoleResponseDevice.json`.

| Field | Type | Nullable | Notes |
| --- | --- | --- | --- |
| `role` | String (enum) | No | `"user"`, `"admin"`, or `"device"` — no other value is allowed by the rules |
| `nodeId` | String | Yes | Present **only** for `device`; forbidden for `user`/`admin` |
| `pointId` | String | Yes | Present **only** for `device`; forbidden for `user`/`admin` |

Mapping requirements:

1. `uid` comes from the authenticated session. Never read another user's record on behalf of the UI.
2. The app will normally see `user` or `admin`. `device` is a sensor-node account and must not be presented as a mobile account type, nor treated as an operator.
3. `admin` is not implied by a `user` role, by a missing record, or by any client check. Administrative capability comes only from the rules evaluating `role === 'admin'`.
4. A `null` body means **no role record**, which is an unresolved authorization state: reads will fail, and the app should say so rather than defaulting to any role.
5. An unrecognized `role` string is a contract violation; treat it as unresolved, not as `user`.

---

## 9. Errors and empty responses

| Scenario | Body | Handling |
| --- | --- | --- |
| Success | Stored JSON | Map to the DTO (Sections 4–8) |
| Absent record | `null` | Absent — empty collection or unavailable reading. Never fabricate values |
| Expired/invalid token | `{"error": "Auth token is expired"}` | Renew once, replay; on repeat failure sign in again |
| Rules denial | `{"error": "Permission denied"}` | Stop. Not recoverable by retrying; report authorization failure |
| 5xx / timeout | Anything | Serve cache and mark data as cached; retry with backoff |
| Malformed JSON, wrong root type | — | Parsing failure. Drop the response, keep prior cache, surface a data-contract error |
| Missing required fields | — | Reject the individual record; do not substitute defaults |

Do not branch only on the HTTP status code. Realtime Database denials surface as `Permission denied` in the body, while the numeric status for a denial is not consistently `403` across causes; the `error` string is the reliable signal.

Tokens appear in the URL of every request. Never log a full request URL, an `auth` parameter, or an error report containing either.

---

## 10. Derived models (not transmitted)

These exist only inside the app. They are **not** Firebase payloads, have no DTO file in `firebase/dtos/mobile/`, and must never be written back to the database.

### PassabilityStatus

| Value | Meaning |
| --- | --- |
| `SAFE` | Passable to all vehicles |
| `CAUTION` | Passable to heavy vehicles only (proposal definition) |
| `NOT_PASSABLE` | Impassable to all vehicles |

Computed from `LatestReadingDto.waterLevelCm` against `/thresholds/current`, using the exclusive boundaries in Section 7. Classification is Flutter's responsibility; no stored status field exists and none may be trusted if one appears.

### ReadingFreshness

| Value | Meaning |
| --- | --- |
| `CURRENT` | `measuredAt` is inside the approved freshness window |
| `STALE` | `measuredAt` is older than that window |
| `UNAVAILABLE` | No usable reading (`null` body, or a record failing validation) |

Freshness is independent of passability: a reading can be `SAFE` and `STALE`. A stale reading must never be presented as a current road condition, and `UNAVAILABLE` must never render as `SAFE`. The freshness window itself is **not approved** (Section 12); until it is, the app must keep it configurable and label readings as unvalidated rather than inventing a duration.

### MonitoringPointStatus (dashboard row)

| Field | Type | Notes |
| --- | --- | --- |
| `monitoringPoint` | MonitoringPoint DTO | From Section 4 |
| `latestReading` | LatestReading DTO? | `null` when unavailable |
| `passabilityStatus` | PassabilityStatus? | `null` when it cannot be computed (no reading or no thresholds) |
| `freshness` | ReadingFreshness | Always present |
| `isOfflineData` | Boolean | True when the row is served from local cache |

Keep `passabilityStatus` and `freshness` out of the raw reading DTOs. A cached row keeps its original `measuredAt`; caching does not refresh freshness.

---

## 11. Contract invariants

1. The ID token lives in the `auth` query parameter only — never in a header, a DTO field, a log line, or the repository.
2. `pointId` and `readingId` are path keys. Neither appears inside a stored object.
3. Responses are raw subtrees. No envelope, no synthetic success flag.
4. `null` means absent. It never means zero, Safe, or current.
5. `measuredAt` and `receivedAt` stay distinct; only `measuredAt` determines freshness.
6. Missing configuration never becomes default values: no invented thresholds, no invented freshness window.
7. Classification and freshness are computed in Flutter and never read from the database.
8. `/devices` is out of scope for mobile reads; device identity is not displayed to ordinary users.
9. A read is authorized only when the rules say so. A cached or assumed role is not authorization.

---

## 12. Open issues and known conflicts

These are unresolved. Do not settle them silently in client code.

| Item | Status |
| --- | --- |
| Threshold field names | Proposed mobile spec uses `safeMaxCm`/`cautionMaxCm` + `updatedAt`; deployed schema uses `safeMaxExclusiveCm`/`cautionMaxExclusiveCm`/`warningMaxExclusiveCm`/`isOfficiallyValidated` with no `updatedAt`. This contract follows the deployed schema; the spec text needs correcting or the schema needs a coordinated migration (AGENTS.md §4.4, §10.3). |
| `MonitoringPointDto.nodeId` | Proposed spec expects `nodeId` on a monitoring point. It is not stored there and cannot be joined from `devices` by an ordinary user. Either the field is dropped from the mobile DTO or `monitoringPoints` gains a `nodeId` — a schema change that must be coordinated with firmware, rules, and Flutter. |
| `warningMaxExclusiveCm` | Third boundary with no established mapping to the three passability statuses. Never classify with it until the boundaries are confirmed. |
| Threshold values | `isOfficiallyValidated: false`. The current numbers are placeholders, not road-safety guidance, and must stay visibly unvalidated. |
| Timestamp unit | Rules only assert `isNumber`. Epoch **milliseconds** is assumed here and matches firmware `measuredAt` plus server `receivedAt`; confirm against real records before shipping date formatting. |
| `sequenceNumber` | Allowed and typed by the rules, but the current firmware writes none. Treat as optional and expect it to be absent; do not synthesize it. |
| `telemetryUUID` | Present in the firmware contract, absent from the captured payloads, and rejected as an unknown field by the current rules. If it ever appears in `readings`, mobile parsing must be revisited with the node contract. |
| Historical indexing | No `.indexOn` for `measuredAt` in the published rules; ordered history reads report an unspecified index and degrade as data grows. |
| Freshness window | Not approved. No duration may be hardcoded. |
| Monitoring-point coordinates and road names | Placeholders (`0,0`, `"TBD"`). Not real locations. |
| Role record timing | Self-registration (`role: user`) is one-shot per account; the app must ensure it happened before reads, and a missing record must be reported as unresolved authorization rather than retried forever. |
| Administrative permissions | An `admin` role grants broad read/write across points, devices, roles, and thresholds. Admin capability is not fully specified for the mobile UI, so the app must not infer extra privileges beyond what it does today. |

---

## 13. Related files

| Path | Purpose |
| --- | --- |
| `firebase/dtos/mobile/` | Mobile sign-in and read DTO payloads |
| `firebase/dtos/node-telemetry/` | Sign-in and token-refresh DTOs shared with the mobile app |
| `docs/node-telemetry-contract.md` | Node-side publishing contract |
| `firebase/schema/monitoringPoints.json`, `threshold.json`, `accountRoles.json` | Deployed record shapes the DTOs mirror |
| `firebase/schema/readings.json`, `latestReadings.json` | Path envelopes for history and latest |
| `firebase/security-rules-tests/rules/database.rules.json` | Local copy of the published rules that gate every read here |
| `firebase/security-rules-tests/README.md` | Authorization behavior and known rule gaps |
| `flutter/lib/main.dart` | Current app entry point; no data layer exists yet |

---

## 14. Definition of done

- Each of the five reads has a request and response shape matching the deployed paths.
- `pointId`, `readingId`, and `uid` are supplied by path, never expected in the body.
- `null` bodies and missing required fields are handled without inventing values.
- History maps a keyed object into a collection ordered by `measuredAt`.
- Thresholds use the deployed field names, preserve `isOfficiallyValidated`, and never fall back to hardcoded numbers.
- Roles are read from the signed-in user's own record; `device` is not treated as a mobile account.
- Passability and freshness stay in the app-side domain layer, separate from raw response DTOs.
- Every request carries `auth`; no token is logged, committed, or embedded in a DTO.
- The unresolved items in Section 12 remain visible in code and UI, not quietly decided.
