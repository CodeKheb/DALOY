# AGENTS.md — DALOY Project Instructions

> **Project:** DALOY — Development of a Sensor-Based Flood Monitoring App and Road Passability Advisory System  
> **Document purpose:** Provide project context, architectural constraints, implementation guidance, and development rules to AI coding agents.  
> **Status:** Working implementation baseline. Some requirements remain subject to researcher/client confirmation.

---

## 1. Project Overview

DALOY (Disaster-Aware Location and Open-Road Yielding System) is a sensor-based flood monitoring and road passability advisory prototype modeled around flood-prone locations in Sibacan, Balanga City, Bataan.

The system collects water-level measurements from independent ESP32 sensor nodes, synchronizes telemetry through Firebase Realtime Database, and presents the information through a Flutter mobile application.

The application classifies monitored roads into three passability statuses:

- **Safe** — Passable to all vehicles.
- **Caution** — Passable to heavy vehicles only.
- **Not Passable** — Impassable to all vehicles.

The purpose is to help users compare conditions across multiple monitored locations and make informed route decisions.

### Primary system flow

`ESP32 Sensor Nodes → Firebase Realtime Database → Flutter Application → Local Cache and Passability Dashboard`

The initial architecture does not require a separate Express, Spring Boot, or FastAPI backend.

Do not introduce additional backend infrastructure unless a concrete requirement cannot be handled safely or appropriately by the existing Firebase architecture.

---

## 2. Technology Stack

| Component | Technology | Responsibility |
|---|---|---|
| Sensor hardware | ESP32-WROOM-32 | Collect and transmit water-level measurements |
| Sensor firmware | PlatformIO | Configure, compile, flash, and maintain ESP32 firmware |
| Water-level sensing | Final sensor model to be confirmed | Measure water level |
| Cloud database | Firebase Realtime Database | Store telemetry and system configuration |
| Authentication | Firebase Authentication | Authenticate users and sensor nodes |
| Database authorization | Firebase Realtime Database Security Rules | Restrict access based on authenticated identity |
| Mobile application | Flutter | Display readings, classify passability, and manage local data |
| Local persistence | Not yet finalized | Cache readings and configuration for offline use |

Do not assume an additional framework, library, database, or service is part of the project unless it is confirmed in the repository or project documentation.

---

## 3. Confirmed Architecture Decisions

### 3.1 Sensor-node arrangement

The current implementation baseline contains **three independent sensor nodes**, each assigned to one monitoring point.

| Device ID | Monitoring Point |
|---|---|
| NODE-001 | POINT-001 |
| NODE-002 | POINT-002 |
| NODE-003 | POINT-003 |

Each node consists of:
- One ESP32 microcontroller.
- One water-level sensor.
- One power source.
- Firmware for measurement, identification, timestamping, and transmission.

Each sensor node must operate independently. A failure or disconnection affecting one node must not prevent the other nodes from transmitting.

### 3.2 Device identity versus monitoring-point identity

These identifiers represent different things:

- `nodeId`: Identifies the physical ESP32 device.
- `pointId`: Identifies the physical road-monitoring location.

A sensor device can be replaced without changing the identity of its monitoring point.

For the current prototype, each node has a fixed monitoring-point assignment.

Do not allow a device to freely select or impersonate another monitoring point by changing a field in its telemetry payload. The authenticated device identity must determine which point it is authorized to write to.

### 3.3 Classification responsibility

Passability classification belongs to the Flutter application.

Firebase stores:
- Raw sensor measurements.
- Monitoring-point information.
- Device information.
- Threshold configuration.

Flutter evaluates the latest usable measurement against the configured thresholds and determines the displayed passability status.

Do not treat a status value sent by an ESP32 as authoritative.

### 3.4 Historical and latest readings

Keep historical telemetry separate from the latest reading for each monitoring point.

- Historical readings support research analysis, flood-profile comparisons, and performance evaluation.
- Latest readings support efficient dashboard updates.

A new reading should update the latest-reading record only if it is newer than the currently accepted reading.

---

## 4. Firebase Realtime Database Structure

The following structure represents the current project schema.

```text
DALOY_DATABASE/
│
├── accountRoles/
│   └── {authUid}/
│       └── role
│
├── devices/
│   └── {nodeId}/
│       ├── authUid
│       ├── isActive
│       ├── lastSeenAt
│       └── pointId
│
├── monitoringPoints/
│   └── {pointId}/
│       ├── isActive
│       ├── latitude
│       ├── longitude
│       ├── name
│       └── roadName
│
└── thresholds/
    └── current/
        ├── cautionMaxExclusiveCm
        ├── isOfficiallyValidated
        ├── safeMaxExclusiveCm
        ├── unit
        ├── version
        └── warningMaxExclusiveCm
```

### 4.1 Account roles

The current role structure is:

| Role | Purpose |
|---|---|
| `device` | Identifies authenticated sensor-node accounts |
| `user` | Identifies ordinary application-user accounts |

The database uses the Firebase Authentication UID as the key under `accountRoles`.

Example structure:

```text
accountRoles/
  {FIREBASE_AUTH_UID}/
    role: device
```

Actual Firebase Authentication UIDs must not be hardcoded into this document, source code, committed configuration files, or public repository documentation.

The actual UID values belong in Firebase and appropriately restricted deployment records.

Do not invent additional roles or assume that the `user` role automatically has administrative privileges.

Administrative permissions must be explicitly defined and enforced through Firebase Security Rules or an approved trusted administrative mechanism.

### 4.2 Device registry

The current device-to-point assignments are:

| Node ID | Authentication reference | Point ID | Initial active state |
|---|---|---|---|
| NODE-001 | Firebase-managed UID | POINT-001 | false |
| NODE-002 | Firebase-managed UID | POINT-002 | false |
| NODE-003 | Firebase-managed UID | POINT-003 | false |

The `authUid` field associates a device with its Firebase Authentication account.

Example structure:

```text
devices/
  NODE-001/
    authUid: {FIREBASE_AUTH_UID}
    isActive: false
    lastSeenAt: 0
    pointId: POINT-001
```

Do not copy actual authentication UIDs into shared documentation or commit them to source control.

All three devices currently have `lastSeenAt: 0` and `isActive: false` in the supplied initial configuration. These are initial configuration values, not evidence of a device failure.

### 4.3 Monitoring points

| Point ID | Name | Road Name | Coordinates | Active |
|---|---|---|---|---|
| POINT-001 | Monitoring Point 1 | TBD | 0, 0 | false |
| POINT-002 | Monitoring Point 2 | TBD | 0, 0 | false |
| POINT-003 | Monitoring Point 3 | TBD | 0, 0 | false |

The coordinates and road names are placeholders.

Do not use `0, 0` as actual map coordinates or present these locations as real monitoring locations.

### 4.4 Threshold configuration

The supplied threshold configuration is:

| Field | Current Value |
|---|---:|
| `safeMaxExclusiveCm` | 5 |
| `cautionMaxExclusiveCm` | 10 |
| `warningMaxExclusiveCm` | 15 |
| `unit` | cm |
| `version` | 1 |
| `isOfficiallyValidated` | false |

**Important: These values are not officially validated.**

The schema contains three threshold boundaries, while the proposal defines three passability statuses. Their exact mathematical relationship has not yet been fully established.

Agents must:
- Preserve the existing field names.
- Preserve the `isOfficiallyValidated` field.
- Avoid silently replacing the values.
- Avoid assuming that `warningMaxExclusiveCm` directly corresponds to a particular passability status.
- Avoid implementing or presenting these values as officially approved road-safety guidance.
- Keep threshold evaluation configurable rather than hardcoding values throughout the application.

The classification boundaries and their relationship to the three statuses must be confirmed before the feature is considered finalized.

---

## 5. Authentication and Authorization

Firebase Authentication is the current recommended authentication mechanism.

Each ESP32 node has its own Firebase Authentication identity.

The intended device mapping is:

`Authenticated UID → Device Registry → Assigned Node ID → Assigned Point ID`

### 5.1 Device authentication

Each device must authenticate independently.

The intended process is:

1. ESP32 connects to Wi-Fi.
2. ESP32 reads its provisioned device configuration.
3. ESP32 authenticates using its assigned Firebase Authentication credentials.
4. Firebase returns an authentication token.
5. ESP32 uses the token when accessing Firebase Realtime Database.
6. Firebase Security Rules validate the authenticated identity and authorize the requested operation.
7. The device refreshes its token when necessary.

### 5.2 Credential handling

Never:
- Commit device passwords or Wi-Fi credentials to the repository.
- Embed Firebase Admin SDK service-account credentials in ESP32 firmware.
- Treat the Firebase project API key as a secret or as sufficient authorization.
- Give every sensor node the same unrestricted credentials.
- Allow unauthenticated writes to telemetry paths.
- Include actual Firebase Authentication UIDs in shared project instructions unnecessarily.

The Firebase API key identifies the project; authentication and Security Rules provide access control.

### 5.3 Device provisioning

The project uses one shared PlatformIO firmware codebase.

Each physical device must receive its own configuration, including:
- Device ID.
- Assigned monitoring-point ID.
- Firebase Authentication credentials.
- Deployment Wi-Fi credentials.

The exact provisioning mechanism must be agreed upon by the project team.

Do not assume that a generic firmware binary automatically gives each board a unique identity. Unique device configuration must be supplied during the initial setup.

The Firebase configuration and device-to-point assignments are managed separately from the common firmware source.

### 5.4 Database security requirements

Firebase Realtime Database Security Rules must enforce the following:

1. Unauthenticated clients cannot write telemetry.
2. A device can only write to its assigned monitoring point.
3. A device cannot modify another device's registry entry.
4. A device cannot change its own role or authorization mapping.
5. Ordinary users cannot modify sensor telemetry.
6. Ordinary users cannot change thresholds or monitoring-point configuration unless explicitly authorized.
7. Deactivated devices cannot submit new telemetry.
8. Administrative access must be explicitly restricted.

The `accountRoles` and `devices` records are data used for authorization. Their existence alone does not enforce security.

Never assume that client-side checks are sufficient authorization.

---

## 6. Sensor Telemetry Contract

A sensor measurement should contain the following logical fields:

| Field | Purpose |
|---|---|
| `readingId` | Unique identifier for the measurement |
| `nodeId` | Transmitting ESP32 |
| `pointId` | Monitored location |
| `waterLevelCm` | Measured water level in centimeters |
| `measuredAt` | Time the measurement was taken |
| `receivedAt` | Time the measurement reached the cloud |
| `sequenceNumber` | Optional per-device ordering and duplicate-handling value |

The proposal explicitly requires a measurement, point identifier, and timestamp. The additional fields are recommended for synchronization and traceability.

### Timestamp rules

`measuredAt` and `receivedAt` must remain distinct.

A measurement may be taken while the ESP32 is offline and uploaded later. Its arrival time must not replace its original measurement time.

### Reading rules

- Each measurement must have a unique identifier.
- Duplicate submissions must not create duplicate historical records.
- Out-of-order readings may be retained in history.
- An older measurement must not overwrite a newer latest-reading record.
- A device must not be able to submit telemetry for a different point by changing its payload.

Do not invent a final Firebase path for historical or latest readings if the repository has not established it. The architecture expects separate historical and latest-reading representations, but the exact implementation path must remain consistent across firmware, database rules, and Flutter.

---

## 7. Flutter Application Responsibilities

Flutter is responsible for the mobile application's presentation, application logic, and data access.

The application should separate these responsibilities rather than placing all Firebase access and business logic directly inside UI widgets.

### Presentation

Responsible for:
- Dashboard screens.
- Monitoring-point information.
- Water-level display.
- Passability status indicators.
- Connectivity indicators.
- Stale-data warnings.

### Application logic

Responsible for:
- Passability classification.
- Reading freshness evaluation.
- Handling unavailable readings.
- Coordinating synchronization and application state.

### Data access

Responsible for:
- Firebase Realtime Database access.
- Retrieving monitoring-point information.
- Retrieving latest readings and thresholds.
- Local persistence and cache retrieval.
- Synchronization with Firebase.

Use repositories or an equivalent data-access abstraction where appropriate.

### Classification and freshness are separate

A reading can have a passability classification and a freshness state.

Freshness states:

| State | Meaning |
|---|---|
| Current | Measurement is within the configured freshness window |
| Stale | Measurement is older than the allowed freshness window |
| Unavailable | No usable measurement exists |

A stale reading must never be presented as a current road condition.

For example, a previously Safe reading that has become stale must visibly indicate that its information is outdated.

Do not invent the final freshness interval. The proposal gives approximately 10 seconds as an example sampling interval, but it does not establish the maximum age of a valid reading.

---

## 8. Offline Behavior and Synchronization

There are two independent offline scenarios.

### 8.1 ESP32 loses connectivity

Recommended behavior:

1. Continue scheduled sensor measurements.
2. Temporarily queue unsent readings.
3. Retry transmission after connectivity returns.
4. Preserve the original `measuredAt` timestamp.
5. Upload queued readings without treating them as newly measured.
6. Prevent duplicate historical records.
7. Update the latest-reading record only when the incoming measurement is newer.

The persistence mechanism and queue capacity have not yet been finalized.

### 8.2 Flutter loses connectivity

Recommended behavior:

1. Synchronize readings and configuration while online.
2. Cache the latest retrieved data locally.
3. Display cached data when offline.
4. Preserve original measurement timestamps.
5. Clearly label cached or stale information.
6. Synchronize again after connectivity returns.

Never fabricate a current measurement or passability status when no usable reading exists.

### 8.3 Synchronization principles

- Historical readings should remain historically accurate.
- Duplicate submissions should be idempotent.
- Late-arriving measurements should not replace newer latest readings.
- Cached data must retain its original timestamp.
- Connectivity state and sensor freshness must not be treated as the same thing.

---

## 9. Routing Scope

The current baseline is a multi-point road passability advisory system.

Supported functionality:
- Monitor multiple road locations.
- Display water-level readings.
- Classify road passability.
- Allow users to compare monitored road conditions.

Not yet established:
- Automatic alternative-route computation.
- Road-network graph construction.
- Route optimization.
- Turn-by-turn navigation.

Do not independently add a routing engine or claim that DALOY calculates the safest route unless the researchers explicitly confirm this requirement and the team approves the additional architecture.

---

## 10. Development Rules for AI Agents

### 10.1 Understand before changing

Before implementing a feature:

1. Inspect the existing repository structure.
2. Read relevant project documentation and specifications.
3. Identify existing conventions and dependencies.
4. Understand how the affected component interacts with Firebase, firmware, or Flutter.
5. Identify whether the requested behavior is a confirmed requirement or an assumption.

Do not replace an existing architecture simply because another approach is more familiar.

### 10.2 Keep changes focused

- Avoid unrelated refactoring.
- Avoid introducing unnecessary dependencies.
- Avoid duplicating business logic.
- Avoid adding infrastructure without a concrete need.
- Preserve established naming conventions.
- Keep hardware, database, and mobile responsibilities separated.

### 10.3 Protect the database contract

Before changing Firebase paths or fields, consider the impact on:
- ESP32 firmware.
- Firebase Security Rules.
- Flutter models.
- Flutter repositories.
- Existing database records.

A schema change must be coordinated across all affected components.

Do not rename fields or change their types without documenting the migration and updating every dependent component.

### 10.4 Security is not optional

Never solve a development problem by:
- Disabling database Security Rules.
- Allowing unrestricted writes.
- Exposing service-account credentials.
- Hardcoding production secrets.
- Trusting client-provided device identities without authentication and authorization.

If a feature requires privileged database operations, explain why and propose a trusted mechanism rather than silently bypassing the rules.

### 10.5 Testing expectations

Where applicable, validate:

**Sensor firmware**
- Sensor reading and calibration.
- Device identity.
- Point assignment.
- Authentication.
- Token refresh.
- Connectivity recovery.
- Duplicate and out-of-order readings.

**Firebase**
- Authorized device writes.
- Unauthorized device writes.
- Device deactivation.
- User read permissions.
- Restricted administrative operations.

**Flutter**
- Correct threshold evaluation.
- Freshness handling.
- Offline cache behavior.
- Reconnection and synchronization.
- Missing or invalid data.
- Multiple monitoring points.

Do not claim a feature is tested or working unless it has actually been verified.

### 10.6 Communicate uncertainty

When requirements are incomplete:
- State what is known.
- Identify what is unknown.
- Explain the implementation impact.
- Ask for clarification when the decision affects safety, security, or data compatibility.

Do not silently invent requirements to make implementation easier.

---

## 11. Proposal Requirements vs. Engineering Recommendations

Agents must distinguish between what the research proposal explicitly establishes and what the architecture adds.

### Established by the proposal

- ESP32-based sensor nodes.
- Water-level measurements.
- Firebase as the cloud database direction.
- Flutter mobile application.
- Application-side passability classification.
- Three passability statuses: Safe, Caution, and Not Passable.
- Local application caching.
- Multiple monitoring points.
- Sensor measurement at fixed intervals, with approximately 10 seconds as an example.
- Research evaluation of measurement accuracy, transmission time, and classification accuracy.

### Current architecture decisions or recommendations

- Three independent sensor nodes, based on the current database configuration.
- Separate `nodeId` and `pointId`.
- Individual Firebase Authentication identities for sensor nodes.
- Firebase Realtime Database Security Rules for authorization.
- Separate historical and latest-reading records.
- Unique reading identifiers.
- Separate measurement and receipt timestamps.
- Explicit freshness states.
- Sensor-side retry queues.
- Duplicate and out-of-order reading handling.
- A structured Flutter data-access layer.

These recommendations should be implemented consistently with the approved project architecture, but they must not be misrepresented as requirements explicitly written in the research proposal.

---

## 12. Unresolved Decisions and Known Limitations

The following must remain visible during development.

| Item | Current status |
|---|---|
| Sensor model | Proposal contains conflicting analog and ultrasonic descriptions |
| Three-node configuration | Current working baseline |
| Monitoring-point coordinates | Placeholder values |
| Monitoring-point road names | TBD |
| Passability threshold values | Not officially validated |
| Exact meaning of three threshold fields | Requires confirmation |
| Freshness interval | Not finalized |
| ESP32 offline queue persistence | Not finalized |
| Device provisioning workflow | Must be agreed upon |
| Local Flutter persistence technology | Not finalized |
| Administrative role and permissions | Not fully defined |
| Automatic route computation | Not included in current baseline |

### Sensor-model conflict

The proposal's materials list identifies an analog water-level sensor, while its procedures describe an ultrasonic sensor such as the HC-SR04.

Do not assume either model is final until the hardware team confirms the actual component.

### Threshold validation

The current database explicitly states:

`isOfficiallyValidated: false`

This is intentional and must not be removed or changed simply to make the application appear complete.

### Routing limitations

The proposal discusses route decision support, but the current implementation baseline does not establish an automatic routing algorithm.

---

## 13. Safety and Reliability Requirements

DALOY deals with flood conditions. Even as a simulated prototype, the application must avoid misleading users.

- Never present stale measurements as current.
- Never invent missing sensor readings.
- Never treat missing data as a Safe condition.
- Never silently substitute unvalidated thresholds.
- Clearly distinguish sensor connectivity from road passability.
- Preserve measurement timestamps.
- Display unavailable or stale states explicitly.

For hardware work:
- Keep electronics protected from water.
- Use appropriate waterproof enclosures and sealed cable entries.
- Use low-voltage power sources as described in the proposal.
- Keep water-handling equipment separate from exposed wiring.
- Inspect enclosures and wiring before testing.
- Drain and dry the model after testing sessions.

DALOY is a research prototype, not a certified flood-warning or emergency-navigation system. Do not claim that its advisories guarantee road safety.

---

## 14. Expected Agent Behavior

When assigned a task, the agent should:

1. Understand the requested feature and its place in DALOY.
2. Inspect the relevant existing implementation and documentation.
3. Follow this architecture unless a documented decision supersedes it.
4. Identify affected components and data contracts.
5. Implement the smallest maintainable change.
6. Preserve authentication and authorization boundaries.
7. Test the behavior where possible.
8. Report changed components, validation performed, and remaining limitations.

When a requested change conflicts with this document, do not silently choose one direction. Explain the conflict and request confirmation if it affects architecture, security, safety, or database compatibility.

**Primary engineering principle: Keep DALOY simple, consistent, secure, and faithful to its research objectives.**

---

## 15. Spec-Driven Development

Non-trivial features in DALOY are planned and tracked through **specification files**
located in `flutter/specs/`.

### 15.1 What a spec is

A spec is a Markdown file that records:

- The confirmed design decisions for a feature.
- The tasks required to implement it, each with its own status marker.
- The constraints that apply, cross-referenced to this document.
- Open questions that must be resolved before the feature is complete.

### 15.2 Spec file location and naming

```
flutter/specs/<AREA>-<NNN>-<short-slug>.md
```

Area prefixes: `MAP`, `AUTH`, `DASH`, `DATA`, `FIRM`, `DB`.

### 15.3 Status markers

**Overall spec status** (in the spec header):

| Value | Meaning |
|---|---|
| `PLANNED` | Designed; not yet started |
| `IN PROGRESS` | At least one task is being actively worked on |
| `IMPLEMENTED` | All tasks done; pending validation |
| `APPROVED` | Reviewed, validated, and accepted |
| `SUPERSEDED` | Replaced by another spec |
| `ABANDONED` | Cancelled; reason documented |

**Per-task status** (in each task heading):

| Value | Meaning |
|---|---|
| `PLANNED` | Not yet started |
| `IN PROGRESS` | Being actively worked on |
| `DONE` | Completed and verified against acceptance criteria |
| `BLOCKED` | Cannot proceed; blocker identified |
| `SKIPPED` | Intentionally omitted; reason documented |

Each task heading and the spec header also carry a `LAST EDITED: YYYY-MM-DD` marker
that must be updated whenever the task or spec changes.

### 15.4 Agent rules for specs

1. **Before implementing any non-trivial feature**, check `flutter/specs/` for an
   existing spec. If one exists, read it in full before writing any code.
2. **If no spec exists** for a requested feature, create one (or confirm with the
   user that a spec is not required) before writing code.
3. **Update status markers** as you work. Set a task to `IN PROGRESS` before
   starting it; set it to `DONE` only after verifying its acceptance criteria.
4. **Never mark a task DONE** unless it has been verified. Never mark the overall
   spec `IMPLEMENTED` unless all tasks are `DONE`.
5. **Never implement a feature that conflicts with its spec** without surfacing the
   conflict to the user and updating the spec.
6. **Specs must not contradict this document.** If a spec would require violating
   a rule in AGENTS.md, surface the conflict before proceeding.

### 15.5 Skill reference

The `daloy-spec` skill (`.agents/skills/daloy-spec/SKILL.md`) contains detailed
step-by-step workflows for creating, implementing, and updating specs. Load that skill
when performing any spec-related task.