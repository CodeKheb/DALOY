# Node Telemetry Contract (ESP32 → Firebase)

Developer handoff contract for the two Firebase calls a DALOY sensor node makes:

1. **Sign in** to Firebase Authentication and obtain an ID token.
2. **Renew** that ID token from the refresh token before its 3600-second lifetime ends.
3. **Write telemetry** to Firebase Realtime Database using the current token.

Scope is deliberately narrow: node-side authentication and node-side telemetry publishing. Flutter reads, passability classification, freshness evaluation, and dashboard behavior are out of scope for this document.

Machine-readable payload shapes live in [`firebase/dtos/node-telemetry/`](../firebase/dtos/node-telemetry/).

---

## 1. Conventions

| Item | Value |
| --- | --- |
| Database base URL | `{{RTDB_BASE_URL}}` — `https://<project-id>-default-rtdb.<region>.firebasedatabase.app` |
| Authentication endpoint | `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword` |
| Credential transport for database writes | `?auth={{ID_TOKEN}}` query parameter on every write |
| Content type | `application/json` on all requests |
| Node identity | Firebase Authentication account per node (`NODE-001`, `NODE-002`, `NODE-003` each have their own) |
| Point binding | `pointId` is a **path segment**, never a payload field. It is derived from the authenticated account by Security Rules |

`readings/{pointId}` and `latestReadings/{pointId}` are the only telemetry paths a node may touch, and only for its own assigned point.

### Placeholders used in this document

`{{FIREBASE_API_KEY}}`, `{{NODE_EMAIL}}`, `{{NODE_PASSWORD}}`, `{{NODE_AUTH_UID}}`, `{{FIREBASE_PROJECT_ID}}`, `{{ID_TOKEN}}`, `{{REFRESH_TOKEN}}`, `{{RTDB_BASE_URL}}`, `{{POINT_ID}}`, `{{NODE_ID}}`, `{{READING_ID}}`, `{{WATER_LEVEL_CM}}`, `{{MEASURED_AT_MS}}`.

No API key, password, email, UID, or token may be committed to the repository. Per-node credentials belong in the untracked `firmware/src/web/secrets.h` (see `secrets.h.example`), the same place `firebase.cpp` already reads `FIREBASE_API_KEY`, `FIREBASE_DB_URL`, `FIREBASE_USER_EMAIL`, and `FIREBASE_USER_PASSWORD`.

---

## 2. Step 1 — Node sign-in (request DTO)

`POST` to the Identity Toolkit password sign-in endpoint, with the project API key in the query string.

```http
POST https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={{FIREBASE_API_KEY}}
Content-Type: application/json

{
  "email": "{{NODE_EMAIL}}",
  "password": "{{NODE_PASSWORD}}",
  "returnSecureToken": true
}
```

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `email` | string | yes | The node's own Firebase Authentication account. One account per physical node. |
| `password` | string | yes | Node account password. Provisioned per device, never shared between nodes. |
| `returnSecureToken` | boolean | yes | Must be `true`; otherwise no `idToken` / `refreshToken` is returned. |

The API key identifies the Firebase project. It is **not** an authorization secret — Security Rules decide what the resulting token may do.

### Response DTO — success

```json
{
  "kind": "identitytoolkit#VerifyPasswordResponse",
  "localId": "{{NODE_AUTH_UID}}",
  "email": "{{NODE_EMAIL}}",
  "displayName": "",
  "idToken": "{{ID_TOKEN}}",
  "registered": true,
  "refreshToken": "{{REFRESH_TOKEN}}",
  "expiresIn": "3600"
}
```

| Field | Type | Meaning | Node usage |
| --- | --- | --- | --- |
| `kind` | string | Fixed marker `identitytoolkit#VerifyPasswordResponse` | Informational |
| `localId` | string | Firebase Authentication UID of the node | Must equal `devices/{nodeId}/authUid`; never sent in a payload |
| `email` | string | Account email | Informational |
| `displayName` | string | Empty unless set | Ignored |
| `idToken` | string | JWT bearer credential | Used as `?auth=` on database writes |
| `registered` | boolean | Account is registered | Informational |
| `refreshToken` | string | Long-lived token | Stored per device; used to renew `idToken` |
| `expiresIn` | string (seconds, quoted) | ID token lifetime, currently `"3600"` | Renew before expiry; `firebase.cpp` refreshes through its library's `UserAuth` path |

Notes:

- `expiresIn` is a **string**, not a number. Parse it as text.
- `idToken` is a JWT and concatenates the account's identity with its expiry. It is a credential: never log it in full, never store it in the repository.
- After sign-in the node is authenticated but **not yet authorized** to write. Authorization is granted only if `devices/{nodeId}/isActive` is `true` and the account role resolves to `device` for the assigned point. A signed-in, inactive node must expect `Permission denied` (Section 4).
- `refreshToken` is the long-lived credential used to renew `idToken`; the exchange is specified in Section 3. It is at least as sensitive as the password: store it per device in untracked storage (`secrets.h` or NVS), never in the repository.
- Nothing about telemetry publishing is retried differently on a renewed token: only the `?auth=` value changes.

### Response DTO — failure

```json
{
  "error": {
    "code": 400,
    "message": "INVALID_LOGIN_CREDENTIALS",
    "errors": [
      { "message": "INVALID_LOGIN_CREDENTIALS", "domain": "global", "reason": "invalid" }
    ]
  }
}
```

`error.message` is the machine-readable code (for example wrong password, disabled account, malformed request). This shape is Firebase's documented error envelope; it was not captured from this project.

---

## 3. Token renewal (before `expiresIn` elapses)

`idToken` is short-lived. Once it expires, every database write fails, so the node must renew it from the stored `refreshToken` rather than waiting for the first rejection.

```http
POST https://securetoken.googleapis.com/v1/token?key={{FIREBASE_API_KEY}}
Content-Type: application/json

{
  "grant_type": "refresh_token",
  "refresh_token": "{{REFRESH_TOKEN}}"
}
```

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `grant_type` | string | yes | Literal `refresh_token`. Not a placeholder — it is a fixed protocol value. |
| `refresh_token` | string | yes | The value last returned by sign-in or by a previous renewal. Never a node password. |

The endpoint is a different host from sign-in (`securetoken.googleapis.com`, not `identitytoolkit.googleapis.com`) but uses the same project API key. The same exchange is documented as a form-encoded body (`grant_type=refresh_token&refresh_token=...` with `application/x-www-form-urlencoded`); both encodings carry the same two values.

### Response DTO — success

```json
{
  "access_token": "{{ID_TOKEN}}",
  "expires_in": "3600",
  "token_type": "Bearer",
  "refresh_token": "{{REFRESH_TOKEN}}",
  "id_token": "{{ID_TOKEN}}",
  "user_id": "{{NODE_AUTH_UID}}",
  "project_id": "{{FIREBASE_PROJECT_ID}}"
}
```

| Field | Type | Meaning | Node usage |
| --- | --- | --- | --- |
| `access_token` | string | JWT, identical to `id_token` | Interchangeable with `id_token`; either works as `?auth=` |
| `expires_in` | string (seconds, quoted) | Lifetime of the new token from now, `"3600"` | Restart the renewal timer from the moment the response arrived |
| `token_type` | string | Always `Bearer` | Informational |
| `refresh_token` | string | **Rotated** refresh token | Persist immediately; the previous value must not be reused |
| `id_token` | string | New JWT bearer credential | Use as `?auth=` on later writes |
| `user_id` | string | Firebase Authentication UID of the node | Same identity as sign-in's `localId`; still never sent in a payload |
| `project_id` | string | Firebase project ID | Informational; sanity-check it matches the node's project |

Notes:

- `expires_in` is a string here too. It is a **duration**, not a deadline — add it to the local clock.
- `refresh_token` is rotated on every successful call. A node that keeps using the old token after a renewal can be locked out and need a full password sign-in, so the new value must be written to non-volatile storage **before** the response is discarded.
- `user_id` must equal the UID from sign-in and `devices/{nodeId}/authUid`; a changed identity means the credentials are for the wrong account.
- A renewal returns a token with the same authorization as before. It does **not** make an inactive device able to write: rules still deny until `devices/{nodeId}/isActive` is `true`.

### Renewal policy

| Situation | Action |
| --- | --- |
| Normal operation | Renew proactively at about 80% of `expires_in` (roughly every 48 minutes for `"3600"`), not at the last second |
| Write returns HTTP 401 `Auth token is expired` | Renew once, then replay the write with the new token |
| Renewal itself fails (network, 5xx) | Retry with backoff; keep publishing nothing rather than sending writes with a known-expired token |
| Renewal fails with `TOKEN_EXPIRED`, `INVALID_REFRESH_TOKEN`, or `USER_DISABLED` | `refreshToken` is unusable — fall back to a full sign-in (Section 2), which returns a fresh pair |
| Concurrent renewals | Serialize them: one renewal at a time, and have every caller wait for its result, because each call rotates the refresh token |

Sync the node clock before relying on timers (NTP is already available for `measuredAt`); a large clock jump is a reason to renew immediately.

### Response DTO — failure

```json
{
  "error": {
    "code": 400,
    "message": "TOKEN_EXPIRED",
    "status": "INVALID_ARGUMENT"
  }
}
```

This is the secure-token service's documented error envelope; it was not captured from this project and differs in shape from the sign-in error (no `errors[]` array). Treat any error from this call as "renewal did not happen" and fall back to sign-in.

> Firmware note: `firmware/src/web/firebase.cpp` delegates renewal to the FirebaseClient library's `UserAuth` helper, which performs this exchange internally. The DTO above is the wire contract for that helper or for a direct implementation; no firmware change is implied by this section.

---

## 4. Step 3 — Telemetry write (request DTO)

A single authenticated multi-path `PATCH` at the database root. `PATCH` merges, so the call writes two locations without replacing unrelated data.

```http
PATCH {{RTDB_BASE_URL}}/.json?auth={{ID_TOKEN}}
Content-Type: application/json

{
  "readings/{{POINT_ID}}/{{READING_ID}}": {
    "nodeId": "{{NODE_ID}}",
    "waterLevelCm": {{WATER_LEVEL_CM}},
    "measuredAt": {{MEASURED_AT_MS}},
    "receivedAt": { ".sv": "timestamp" }
  },
  "latestReadings/{{POINT_ID}}": {
    "nodeId": "{{NODE_ID}}",
    "waterLevelCm": {{WATER_LEVEL_CM}},
    "measuredAt": {{MEASURED_AT_MS}},
    "receivedAt": { ".sv": "timestamp" }
  }
}
```

| Payload field | Type | Required | Notes |
| --- | --- | --- | --- |
| `nodeId` | string | yes | Must match the node bound to the authenticated account. A mismatched `nodeId` is a spoofing attempt and must be denied by rules. |
| `waterLevelCm` | number | yes | Measured water **depth** in centimeters. Non-negative, fractional values are valid. |
| `measuredAt` | integer | yes | Epoch milliseconds from the node's NTP clock, taken when the sample was measured. |
| `receivedAt` | object | yes | Written as the server-value sentinel `{ ".sv": "timestamp" }`. The node must **not** send a client timestamp here; the server substitutes its own. |
| `{{READING_ID}}` | path key | yes | RFC 4122 v4 UUID, unique per reading. Present only in the path. |
| `{{POINT_ID}}` | path key | yes | The node's assigned point. Present only in the path. |

Design points the implementation depends on:

- **History and latest are written together.** Both locations are addressed in one multi-path update so a successful write cannot leave history and latest disagreeing.
- **`receivedAt` is server-assigned.** This keeps arrival time independent of any node clock error. `measuredAt` and `receivedAt` must stay distinct: an offline-queued reading keeps its original `measuredAt` while `receivedAt` reflects when it actually reached the cloud.
- **Ordering is enforced by rules, not by the payload.** The `latestReadings/{pointId}` write is accepted only when the incoming `measuredAt` is newer than the stored one. The node must not rely on this call to detect a rejected stale sample — it should read the response status.
- **Retries must use a new `READING_ID`.** Replaying a committed reading ID is denied by the current rules, so a timeout does not mean "resend the same body". Confirm with the rules owner before changing retry behavior.
- **Two equivalent encodings exist.** The body above uses path-key + nested-object form (`"readings/POINT-003/<id>": { ... }`) and matches the captured working request. `firmware/src/web/firebase.cpp` instead emits fully flattened multipath keys (`"readings/POINT-001/<id>/nodeId": ...`). Both produce the same database state, which matters because `JsonWriter` in the firmware's FirebaseClient library would otherwise re-nest the paths.

### Response DTO — success

`PATCH` echoes the subtree that was written.

```json
{
  "readings": {
    "POINT-001": {
      "00000000-0000-4000-8000-000000000000": {
        "nodeId": "NODE-001",
        "waterLevelCm": 12.5,
        "measuredAt": 1700000000000,
        "receivedAt": 1700000000198
      }
    }
  },
  "latestReadings": {
    "POINT-001": {
      "nodeId": "NODE-001",
      "waterLevelCm": 12.5,
      "measuredAt": 1700000000000,
      "receivedAt": 1700000000198
    }
  }
}
```

The node should treat a 2xx with both `readings` and `latestReadings` present as success. `receivedAt` in the echo is the resolved server epoch in milliseconds; the difference from `measuredAt` is a usable end-to-end latency figure for the research evaluation. The values above are illustrative — the original capture came from a `POINT-001` write and does not correspond to the `POINT-003` request sample.

### Response DTO — failure

```json
{ "error": "Permission denied" }
```

Returned when the token is invalid or expired, the device is inactive, `nodeId` does not match the authenticated binding, the target `pointId` is not the node's assigned point, the reading ID already exists, or the payload contains a field the rules do not allow. The node cannot distinguish these causes from the response body; it can only log and retry after re-authenticating.

---

## 5. Contract invariants

1. Identity comes from the token, never from the payload. `pointId` is never accepted as a body field.
2. `measuredAt` (node clock, sample time) and `receivedAt` (server time, arrival) are always separate fields with separate provenance.
3. Each reading ID is written once. History is append-only from the node's perspective.
4. Latest is a single record per point, overwritten only by a strictly newer `measuredAt`.
5. A device is independently operable: one node's failure to sign in or publish must not block the others.
6. No client-side check substitutes for Security Rules. A `200` is the only proof the write was authorized.

---

## 6. Open issues and known conflicts

These are unresolved and must not be silently decided in code.

| Item | Status |
| --- | --- |
| `telemetryUUID` | `firebase/schema/readingTelemetry.json` and `firmware/src/web/firebase.cpp` include a `telemetryUUID` string alongside the four fields above. The captured working request and successful response contain **no** `telemetryUUID`, and `firebase/security-rules-tests/README.md` records that the current rules reject it (and expect a numeric `sequenceNumber`), which would deny every firmware publish. Either the field is dropped from the schema and firmware, or the rules are updated to validate it. |
| Duplicate-reading handling | Rules currently deny a replayed reading ID rather than treating it as idempotent. A firmware retry path that reuses IDs will fail silently at the rule layer. |
| Token refresh exchange | Wire shape is specified in Section 3 from Firebase's documented API, not from a capture of this project. Worth confirming against a real device, particularly refresh-token rotation and its persistence in NVS. |
| Payload `sequenceNumber` | Named in project documentation and asserted by the rules tests, but absent from both the captured request and the current schema sample. |
| `receivedAt` clock authority | Captured behavior shows server-time substitution. Any offline queue design must keep this field server-assigned while preserving the original `measuredAt`. |
| Rule version | The rules exercised by the capture are unknown; the rules-test harness is the reference for expected authorizations. |

Do not change these without coordinating firmware, schema, Security Rules, and the Flutter models together (AGENTS.md §10.3).

---

## 7. Related files

| Path | Purpose |
| --- | --- |
| `firebase/dtos/node-telemetry/` | Request/response DTO payloads for this contract |
| `firebase/schema/readingTelemetry.json` | Per-reading field sample |
| `firebase/schema/readings.json`, `latestReadings.json` | Path envelopes for history and latest |
| `firebase/schema/devices.json`, `accountRoles.json` | Device-to-point and role bindings the rules read |
| `firmware/src/web/firebase.cpp` | Current node implementation of both steps |
| `firebase/security-rules-tests/` | Authorization behavior and known rule gaps |
