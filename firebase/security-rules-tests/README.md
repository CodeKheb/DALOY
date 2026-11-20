# DALOY Realtime Database rules tests

Standalone Node.js security-rules harness for the Firebase Local Emulator Suite, `@firebase/rules-unit-testing`, and Vitest. It tests a local copy of DALOY's exact published Realtime Database rules using synthetic identities and data.

## Safety boundary

- The project ID is fixed to `demo-daloy-rtdb-rules-tests`, and the database emulator binds to `127.0.0.1:9000`.
- `npm test` starts only the Realtime Database emulator. It does not initialize Firebase Admin, contact a Firebase project, or deploy rules.
- No real user or device IDs, credentials, production project ID, or database data are used.
- Do not run `firebase deploy` from this folder.
- The local rules copy is ignored by Git. Handle it as private project material.

## Setup

Requirements: a recent Node.js, npm, and Java runtime (the Realtime Database emulator runs on Java).

1. Copy the currently published rule JSON from Firebase Console → Realtime Database → Rules into `rules/database.rules.json`. Do not edit or reconstruct it. See [rules/README.md](rules/README.md).
2. Install dependencies once with `npm install`.
3. Run `npm test`.

If the rules file is missing or invalid, the run stops before starting the emulator with a clear message. For manual emulator inspection, use `npm run emulators`; this also uses the demo project ID.

Vitest prints readable test names and failure details to the terminal and writes a JSON report to `reports/results.json`.

## Fixture identities

The suite seeds three synthetic device identities and expected node-to-point assignments:

| Synthetic device | Point | State |
| --- | --- | --- |
| NODE-001 | POINT-001 | Active |
| NODE-002 | POINT-002 | Active |
| NODE-003 | POINT-003 | Inactive |

It also seeds a regular mobile user and administrator. All seeded state exists only inside the local emulator and is reset before each test.

## Coverage

Tests cover mobile self-registration as `user`, privilege escalation denial, mobile reads of monitoring points, current thresholds, historical readings, and latest readings, plus mobile write denials. Device tests cover inactive-device denial, active writes to each assigned point, cross-point denial, node identity spoofing, and configuration write denials. Schema cases follow the supplied rules: required `nodeId`, `waterLevelCm`, `measuredAt`, and `receivedAt`; numeric values; optional numeric `sequenceNumber`; non-negative water level; and rejection of unknown fields. Role-document cases cover the required `role` field, mandatory `nodeId`/`pointId` for `device`, forbidden `nodeId`/`pointId` for `user` and `admin`, rejection of unknown fields, admin provisioning of a device, and a newly provisioned device publishing once its role and device records agree. History checks cover duplicate IDs and older/newer latest timestamps. Admin tests exercise reading and managing points, device configuration, and thresholds.

## Rule-dependent behavior and limitations

The supplied rules define `pointId` and `readingId` as database path keys, not telemetry fields. The test payloads now match those exact rules. The DALOY system specification had proposed including both IDs in the payload, so the harness explicitly checks that the supplied rules reject them as unknown fields.

Device authorization reads `accountRoles/{uid}/nodeId` and `/pointId` and cross-checks them against `devices/{nodeId}`. The rules in this revision validate those two role-document fields and allow an administrator to write them, so device provisioning from an authenticated client is possible. Earlier rules rejected the same fields, which made the required device data unwritable through the client API; that inconsistency is resolved.

The cross-check happens only when telemetry is written. Nothing validates `accountRoles/{uid}/nodeId` against the `devices` registry at provisioning time, so a typo or a mismatched assignment is accepted silently and then locks the device out of telemetry.

Realtime Database rules authorize each operation; they do not transform a device write into an atomic history-plus-latest update. The suite checks history and latest paths independently. It cannot prove that application writes update both records atomically or that a client retry is idempotent.

## Firmware contract mismatch (blocking for device publishes)

The rules in this revision still validate a numeric `sequenceNumber` and reject every unknown field. The firmware in `firmware/src/web/firebase.cpp` publishes `telemetryUUID` (a v4 UUID string) and no `sequenceNumber`, and `firebase/schema/readingTelemetry.json` is the agreed contract, so **every device publish is denied by these rules**. `tests/rules-hardening.test.js` pins this denial so the gap cannot close silently. Aligning the rules means adding a string `telemetryUUID` validate rule (and deciding whether `sequenceNumber` stays); that change belongs in the console rules, not in this harness.

## Uncovered behavior recorded by the hardening suite

`tests/rules-hardening.test.js` pins down behavior the primary suite does not assert. A passing "allows" case there documents a gap, not an endorsement:

- `devices`, `monitoringPoints`, and `thresholds` have no `.validate`, so a string `isActive` or inverted thresholds are accepted and fail silently later. Device records must therefore be written carefully: `accountRoles` is validated, `devices` is not.
- An administrator can demote a device to `user`, which deletes `nodeId`/`pointId` from the role document and revokes its telemetry. This is intended as revocation, but it is also one keystroke away from an accidental outage.
- The `accountRoles/{uid}` cross-check against `devices/{nodeId}` happens only at telemetry write time, so an invalid `nodeId` is stored without error and the device silently fails every publish.
- Deleting a role document is allowed for an administrator and bypasses `newValue.hasChildren(['role'])` style validation, so a malformed or missing document is a silent lockout.
- No upper bound on `waterLevelCm`, and no bound or freshness check on `measuredAt`/`receivedAt`.
- `latestReadings` ordering can be poisoned: a device publishing a far-future `measuredAt` blocks every later update to that point, because new writes must be strictly newer.
- History immutability is device-only; an administrator can overwrite or delete committed readings.
- `devices`, `monitoringPoints`, and `thresholds` have no `.validate`, so a string `isActive` or inverted thresholds are accepted and fail silently later.
- An administrator writing only `{ role: "device" }` to a role document is now denied by validation, so `nodeId`/`pointId` cannot be dropped by accident.
- Retrying a committed reading ID is denied, so device retries must generate a new ID.
- Self-registration accepts any authenticated account with no email, provider, or verification constraint.
- `readings` and `latestReadings` have no write rule on the `{pointId}` parent, so even administrators cannot replace a point's data in one write.

The emulator results describe only the supplied rules semantics. Inspect the Emulator Suite rule evaluation output before changing production rules.
