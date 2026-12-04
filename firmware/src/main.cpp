#include <Arduino.h>

#include "daloy_config.h"
#include "ultrasonicSensor.h"

#if !defined(SENSOR_TEST_ONLY)
#include "web/firebase.h"
#include "web/server.h"
#include "uuidGenerator.h"
#endif

static UltrasonicSensor waterSensor(PIN_TRIG, PIN_ECHO);

#if !defined(SENSOR_TEST_ONLY)
static constexpr uint32_t STATUS_LED_PULSE_MS = 120;

static void indicatePublishResult(bool succeeded) {
  const uint8_t pulseCount = succeeded ? 1 : 2;
  for (uint8_t pulse = 0; pulse < pulseCount; ++pulse) {
    digitalWrite(PIN_STATUS_LED, HIGH);
    delay(STATUS_LED_PULSE_MS);
    digitalWrite(PIN_STATUS_LED, LOW);
    if (pulse + 1 < pulseCount) {
      delay(STATUS_LED_PULSE_MS);
    }
  }
}
#endif

#if defined(SENSOR_TEST_ONLY)
static uint32_t lastSensorTestMs = 0;
static constexpr uint32_t SENSOR_TEST_INTERVAL_MS = 1000;
#else
static uint32_t lastSampleMs = 0;
static uint32_t lastAuthAttemptMs = 0;
#if defined(FIREBASE_DUMMY_PUBLISH_ONCE)
static bool dummyPublishAttempted = false;
#endif

static constexpr uint32_t AUTH_RETRY_INTERVAL_MS = 30000;
#endif
#if defined(FIREBASE_DUMMY_PUBLISH_ONCE)
static constexpr float DUMMY_WATER_LEVEL_CM = 12.34f;
#endif

#if !defined(SENSOR_TEST_ONLY)
static void onNetworkUp() {
#if !defined(FIREBASE_CONNECTIVITY_TEST_ONLY)
  // measuredAt depends on this clock; do not publish bogus epochs.
  syncTime(15000);
#endif
  lastAuthAttemptMs = 0;  // allow an immediate auth attempt if needed
}
#endif

#if defined(FIREBASE_DUMMY_PUBLISH_ONCE)
static void publishDummyOnce() {
  if (dummyPublishAttempted || !firebaseReady()) {
    return;
  }

  if (!isClockValid() && !syncTime(10000)) {
    Serial.println("Clock invalid; dummy publish postponed");
    return;
  }

  // Set before sending so a failed request cannot cause repeated synthetic writes.
  dummyPublishAttempted = true;

  Reading reading;
  reading.readingId = generateUuid();
  reading.waterLevelCm = DUMMY_WATER_LEVEL_CM;
  reading.measuredAt = nowMs();

  uint32_t rttMs = 0;
  const bool ok = publishReading(reading, &rttMs);
  indicatePublishResult(ok);
  Serial.printf("DUMMY %s waterLevelCm=%.2f measuredAt=%lld readingId=%s in %lu ms\n",
                ok ? "SENT" : "FAILED",
                reading.waterLevelCm,
                (long long)reading.measuredAt,
                reading.readingId.c_str(),
                (unsigned long)rttMs);
}
#endif

void setup() {
  Serial.begin(115200);
  delay(300);
  Serial.println();
  Serial.println("DALOY node starting");
  Serial.printf("nodeId=%s pointId=%s\n", NODE_ID, POINT_ID);

#if defined(SENSOR_TEST_ONLY)
  Serial.println("SENSOR TEST ONLY: Wi-Fi and Firebase disabled; reporting local ultrasonic readings");
  waterSensor.begin();
#else
  pinMode(PIN_STATUS_LED, OUTPUT);
  digitalWrite(PIN_STATUS_LED, LOW);
#if !defined(FIREBASE_CONNECTIVITY_TEST_ONLY) && \
    !defined(FIREBASE_DUMMY_PUBLISH_ONCE)
  waterSensor.begin();
#else
#if defined(FIREBASE_CONNECTIVITY_TEST_ONLY)
  Serial.println("CONNECTIVITY TEST ONLY: sensor sampling and RTDB operations disabled");
#else
  Serial.println("DUMMY PUBLISH TEST: one synthetic RTDB write will be attempted");
#endif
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
#if defined(FIREBASE_DUMMY_PUBLISH_ONCE)
    publishDummyOnce();
#endif
  } else {
    Serial.println("No Wi-Fi yet; will retry from loop()");
  }
#endif
}

void loop() {
#if defined(SENSOR_TEST_ONLY)
  if (millis() - lastSensorTestMs < SENSOR_TEST_INTERVAL_MS) {
    return;
  }
  lastSensorTestMs = millis();

  float distanceCm = 0.0f;
  if (!waterSensor.readDistanceCm(distanceCm)) {
    Serial.println("SENSOR INVALID: no valid echo in 2-400 cm range");
    return;
  }

  const float depthEstimateCm = MOUNT_HEIGHT_CM - distanceCm;
  Serial.printf("SENSOR OK medianDistanceCm=%.2f depthEstimateCm=%.2f mountHeightCm=%.1f (not published)\n",
                distanceCm, depthEstimateCm, MOUNT_HEIGHT_CM);
#else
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

#if defined(FIREBASE_DUMMY_PUBLISH_ONCE)
  if (!firebaseReady() &&
      millis() - lastAuthAttemptMs >= AUTH_RETRY_INTERVAL_MS) {
    lastAuthAttemptMs = millis();
    Serial.println("Retrying Firebase Authentication...");
    firebaseBegin();
  }
  publishDummyOnce();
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
  reading.readingId = generateUuid();
  reading.waterLevelCm = depthCm;
  reading.measuredAt = nowMs();

  // The readingId must exist before the request so history and latest can be
  // written in one multipath update. The UUID is only a path key; the deployed
  // rules reject telemetryUUID as a field inside the reading object.

  uint32_t rttMs = 0;
  const bool ok = publishReading(reading, &rttMs);
  indicatePublishResult(ok);

  Serial.printf("%s waterLevelCm=%.2f measuredAt=%lld readingId=%s in %lu ms\n",
                ok ? "SENT  " : "FAILED",
                reading.waterLevelCm,
                (long long)reading.measuredAt,
                reading.readingId.c_str(),
                (unsigned long)rttMs);
#endif
}
