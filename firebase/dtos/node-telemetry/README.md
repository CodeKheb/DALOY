# Node telemetry DTOs

Request and response payload shapes exchanged between an ESP32 sensor node and Firebase for the node-telemetry flow only.

Full field semantics, ordering rules, and known rule mismatches: [docs/node-telemetry-contract.md](../../../docs/node-telemetry-contract.md).

## Files

| File | Direction | Purpose |
| --- | --- | --- |
| `signInRequest.json` | Node → Firebase Authentication | Password sign-in request |
| `signInResponseOk.json` | Firebase Authentication → Node | Token response (`idToken`, `refreshToken`, `expiresIn`) |
| `signInResponseError.json` | Firebase Authentication → Node | Error envelope (documented shape, not a captured response) |
| `tokenRefreshRequest.json` | Node → Firebase Authentication | `refreshToken` → new `idToken` exchange (`grant_type=refresh_token`) |
| `tokenRefreshResponseOk.json` | Firebase Authentication → Node | New `id_token` / `access_token`, rotated `refresh_token`, `expires_in` |
| `telemetryWriteRequest.json` | Node → Realtime Database | Multi-path `PATCH` writing history + latest for one point |
| `telemetryWriteResponseOk.json` | Realtime Database → Node | Echo of the written paths, with `receivedAt` resolved |
| `telemetryWriteResponseDenied.json` | Realtime Database → Node | Rule rejection |

## Conventions

- `{{PLACEHOLDER}}` marks a value supplied at call time. No real credentials, UIDs, tokens, emails, or project API keys belong in this folder.
- JSON has no comments, so field types and constraints are documented in the contract, not inline.
- Points, nodes, and reading IDs in the response samples are illustrative (`POINT-001` / `NODE-001`), matching `firebase/schema/`.
