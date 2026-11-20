# Mobile DTOs

Request and response payload shapes exchanged between the DALOY Flutter application and Firebase for the mobile **read** flow only. Nothing in this folder is a write contract.

Full field semantics, mapping rules, and known schema conflicts: [docs/mobile-dto-contract.md](../../../docs/mobile-dto-contract.md).

The mobile sign-in call uses the same endpoint and credential shape as the sensor nodes. The token-refresh exchange is identical too, so it is not duplicated here: use [`../node-telemetry/tokenRefreshRequest.json`](../node-telemetry/tokenRefreshRequest.json) and [`../node-telemetry/tokenRefreshResponseOk.json`](../node-telemetry/tokenRefreshResponseOk.json).

## Files

| File | Direction | Purpose |
| --- | --- | --- |
| `signInRequest.json` | App → Firebase Authentication | Password sign-in request |
| `signInResponseOk.json` | Firebase Authentication → App | Token response (`idToken`, `refreshToken`, `expiresIn`) |
| `signInResponseError.json` | Firebase Authentication → App | Error envelope (documented shape, not a captured response) |
| `monitoringPointsRequest.json` | App → Realtime Database | `GET /monitoringPoints.json` |
| `monitoringPointsResponse.json` | Realtime Database → App | Map keyed by `pointId` |
| `latestReadingRequest.json` | App → Realtime Database | `GET /latestReadings/{pointId}.json` |
| `latestReadingResponse.json` | Realtime Database → App | Latest accepted reading for one point, or `null` |
| `historicalReadingsRequest.json` | App → Realtime Database | `GET /readings/{pointId}.json` ordered by `measuredAt` |
| `historicalReadingsResponse.json` | Realtime Database → App | Map keyed by reading ID |
| `thresholdsRequest.json` | App → Realtime Database | `GET /thresholds.json` |
| `thresholdsResponse.json` | Realtime Database → App | Deployed `/thresholds/current` record |
| `accountRoleRequest.json` | App → Realtime Database | `GET /accountRoles/{uid}.json` for the signed-in user |
| `accountRoleResponseUser.json` | Realtime Database → App | Regular mobile user role record |
| `accountRoleResponseDevice.json` | Realtime Database → App | Sensor-node role record (not a mobile account) |
| `readDeniedResponse.json` | Realtime Database → App | Rule rejection |
| `authExpiredResponse.json` | Realtime Database → App | Expired or invalid token |

## Conventions

- `{{PLACEHOLDER}}` marks a value supplied at call time. No real credentials, UIDs, tokens, emails, project API keys, or database hostnames belong in this folder.
- Requests are `GET` with no body. The ID token travels in the `auth` query parameter, never in an `Authorization` header and never in a DTO field.
- Responses are the raw subtree Firebase stores at the requested path. There is no `{ "success": true, "data": ... }` wrapper.
- `pointId`, `readingId`, and the account `uid` are path segments. They are never fields inside the stored objects.
- Response samples use illustrative identifiers (`POINT-001` / `NODE-001`) and the project's placeholder configuration values, matching `firebase/schema/`.
- JSON has no comments, so nullability, types, and constraints are documented in the contract, not inline.
