#include "firebase.h"

#include "daloy_config.h"
#include "secrets.h"

#include <FirebaseClient.h>
#include <WiFiClientSecure.h>

#if !defined(FIREBASE_API_KEY) || !defined(FIREBASE_DB_URL) || !defined(FIREBASE_USER_EMAIL) || !defined(FIREBASE_USER_PASSWORD)
#error "Missing Firebase credentials. Add FIREBASE_API_KEY, FIREBASE_DB_URL, FIREBASE_USER_EMAIL and FIREBASE_USER_PASSWORD to src/web/secrets.h (see secrets.h.example)."
#endif

// --- FirebaseClient v2.x objects -------------------------------------------
// The v2 API is builder-style: an SSL client, an async/sync client wrapper,
// the auth object, the app, and the service instance. This is not the old
// Firebase-ESP-Client API (FirebaseData / Firebase.begin), so do not copy code
// written for that library.
static WiFiClientSecure ssl_client;
static AsyncClientClass aClient(ssl_client);

// Token TTL in seconds; must stay below 3600. app.loop() refreshes it.
static UserAuth user_auth(FIREBASE_API_KEY, FIREBASE_USER_EMAIL,
                          FIREBASE_USER_PASSWORD, 3000);

static FirebaseApp app;
static RealtimeDatabase Database;

// Guards app.loop() before initializeApp() has ever run (e.g. no Wi-Fi at boot).
static bool initialized = false;

bool firebaseBegin(uint32_t awaitMs) {
  // DEV ONLY: skips certificate verification. Before handing this node over,
  // load the CA chain with ssl_client.setCACert(...) instead.
  ssl_client.setInsecure();

  // Keep a blocked request from stalling the sample loop for long.
  aClient.setSyncSendTimeout(8);
  aClient.setSyncReadTimeout(8);

  Firebase.printf("FirebaseClient v%s\n", FIREBASE_CLIENT_VERSION);

  initializeApp(aClient, app, getAuth(user_auth), awaitMs);
  initialized = true;

  app.getApp<RealtimeDatabase>(Database);
  Database.url(FIREBASE_DB_URL);

  if (app.ready()) {
    Serial.println("Firebase auth OK");
  } else {
    Serial.printf("Firebase auth failed: %s\n", firebaseLastError().c_str());
  }
  return app.ready();
}

bool firebaseReady() {
  return initialized && app.ready();
}

void firebaseLoop() {
  if (!initialized) {
    return;
  }
  // Handles token refresh and async result plumbing.
  app.loop();
}

String firebaseLastError() {
  return aClient.lastError().message();
}

// ---------------------------------------------------------------------------
// JSON payload
// ---------------------------------------------------------------------------
// The multi-path PATCH body keys are database PATHS, e.g.
//   "readings/POINT-001/<id>/waterLevelCm"
// JsonWriter in this library splits paths into nested objects, which is not
// what a multipath update needs, so the body is formatted explicitly. Numbers
// are formatted with snprintf to avoid float/64-bit formatting surprises.
static void appendReadingFields(String &out, const String &prefix,
                                const Reading &r) {
  char waterLevel[16];
  char measuredAt[24];

  snprintf(waterLevel, sizeof(waterLevel), "%.2f", r.waterLevelCm);
  snprintf(measuredAt, sizeof(measuredAt), "%lld", (long long)r.measuredAt);

  out += "\"" + prefix + "/nodeId\":\"" NODE_ID "\",";
  out += "\"" + prefix + "/waterLevelCm\":" + waterLevel + ",";
  out += "\"" + prefix + "/measuredAt\":" + measuredAt + ",";
  // Server timestamp: RTDB replaces {".":"sv"} with server time.
  out += "\"" + prefix + "/receivedAt\":{\".sv\":\"timestamp\"},";
  out += "\"" + prefix + "/telemetryUUID\":\"" + r.telemetryUUID + "\"";
}

static String buildMultipathBody(const Reading &r) {
  String historyPrefix = "readings/" POINT_ID "/" + r.readingId;
  String latestPrefix = "latestReadings/" POINT_ID;

  String body = "{";
  appendReadingFields(body, historyPrefix, r);
  body += ",";
  appendReadingFields(body, latestPrefix, r);
  body += "}";
  return body;
}

bool publishReading(const Reading &reading, uint32_t *rttMs) {
  if (!firebaseReady()) {
    Serial.println("Publish skipped: app not ready (auth)");
    return false;
  }

  const String body = buildMultipathBody(reading);

  const uint32_t start = millis();
  // PATCH "/" with path-keys = one atomic multipath update.
  const bool ok = Database.update<object_t>(aClient, "/", object_t(body));
  const uint32_t elapsed = millis() - start;

  if (rttMs != nullptr) {
    *rttMs = elapsed;
  }

  if (!ok) {
    Serial.printf("Publish failed (%lu ms): %s\n", (unsigned long)elapsed,
                  firebaseLastError().c_str());
  }
  return ok;
}
