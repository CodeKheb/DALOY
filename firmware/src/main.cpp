#include <Arduino.h>

#include "daloy_config.h"
#include "web/firebase.h"
#include "web/server.h"
#include "ultrasonicSensor.h"
#include "uuidGenerator.h"

static UltrasonicSensor waterSensor(PIN_TRIG, PIN_ECHO);

static uint32_t lastSampleMs = 0;
static uint32_t lastAuthAttemptMs = 0;

static constexpr uint32_t AUTH_RETRY_INTERVAL_MS = 30000;

static void onNetworkUp() {
#if !defined(FIREBASE_CONNECTIVITY_TEST_ONLY)
  // measuredAt depends on this clock; do not publish bogus epochs.
  syncTime(15000);
#endif
  lastAuthAttemptMs = 0;  // allow an immediate auth attempt if needed
}

void setup() {
  Serial.begin(115200);
  delay(300);
  Serial.println();
  Serial.println("DALOY node starting");
  Serial.printf("nodeId=%s pointId=%s\n", NODE_ID, POINT_ID);

#if !defined(FIREBASE_CONNECTIVITY_TEST_ONLY)
  waterSensor.begin();
#else
  Serial.println("CONNECTIVITY TEST ONLY: sensor sampling and RTDB operations disabled");
#endif

  if (connectWiFi(20000)) {
    onNetworkUp();
    firebaseBegin();
    lastAuthAttemptMs = millis();
#if defined(FIREBASE_CONNECTIVITY_TEST_ONLY)
    if (firebaseReady()) {
      Serial.println("Firebase Authentication succeeded; no RTDB operation attempted");
    }
#endif
  } else {
    Serial.println("No Wi-Fi yet; will retry from loop()");
  }
}

void loop() {
  // Auth refresh / library housekeeping.
  firebaseLoop();

  if (!isWiFiConnected()) {
    if (!connectWiFi(10000)) {
      Serial.println("Still offline");
      delay(5000);
      return;
    }
    onNetworkUp();
  }

#if defined(FIREBASE_CONNECTIVITY_TEST_ONLY)
  if (!firebaseReady() &&
      millis() - lastAuthAttemptMs >= AUTH_RETRY_INTERVAL_MS) {
    lastAuthAttemptMs = millis();
    Serial.println("Retrying Firebase Authentication...");
    firebaseBegin();
    if (firebaseReady()) {
      Serial.println("Firebase Authentication succeeded; no RTDB operation attempted");
    }
  }
  delay(50);
  return;
#endif

  if (!firebaseReady() &&
      millis() - lastAuthAttemptMs >= AUTH_RETRY_INTERVAL_MS) {
    lastAuthAttemptMs = millis();
    firebaseBegin();
  }

  if (millis() - lastSampleMs < SAMPLE_INTERVAL_MS) {
    return;
  }
  lastSampleMs = millis();

  if (!isClockValid()) {
    Serial.println("Clock invalid; skipping publish");
    syncTime(10000);
    return;
  }

  float depthCm = 0.0f;
  if (!waterSensor.readWaterLevelCm(MOUNT_HEIGHT_CM, depthCm)) {
    // Recommended handling for now: a failed ping is not water data, so it is
    // not written. See the open question about surfacing sensor faults.
    Serial.println("Sensor reading invalid; not publishing");
    return;
  }

  Reading reading;
  reading.waterLevelCm = depthCm;
  reading.measuredAt = nowMs();
  reading.telemetryUUID = generateUuid();

  // The readingId must exist before the request so history and latest can be
  // written in one multipath update. It is not a Firebase push ID; clients
  // should treat it as an opaque key. Using the UUID keeps history keys unique
  // across reboots, where the old per-boot counter restarted at 0.
  reading.readingId = reading.telemetryUUID;

  uint32_t rttMs = 0;
  const bool ok = publishReading(reading, &rttMs);

  Serial.printf("%s waterLevelCm=%.2f measuredAt=%lld uuid=%s in %lu ms\n",
                ok ? "SENT  " : "FAILED",
                reading.waterLevelCm,
                (long long)reading.measuredAt,
                reading.telemetryUUID.c_str(),
                (unsigned long)rttMs);
}
