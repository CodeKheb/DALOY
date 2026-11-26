#include "ultrasonicSensor.h"

// Speed of sound ~343 m/s at 20 C = 0.0343 cm/us. The HC-SR04 datasheet
// formula (us / 58) is the same number rounded; temperature drift is ~0.6%
// per C, which is under the 1 cm target at model scale.
static constexpr float CM_PER_US_ROUND_TRIP = 0.0343f / 2.0f;

UltrasonicSensor::UltrasonicSensor(uint8_t trigPin, uint8_t echoPin)
    : _trigPin(trigPin), _echoPin(echoPin) {}

void UltrasonicSensor::begin() {
  pinMode(_trigPin, OUTPUT);
  digitalWrite(_trigPin, LOW);
  pinMode(_echoPin, INPUT);
}

float UltrasonicSensor::pingOnceCm() {
  digitalWrite(_trigPin, LOW);
  delayMicroseconds(2);
  digitalWrite(_trigPin, HIGH);
  delayMicroseconds(10);
  digitalWrite(_trigPin, LOW);

  const unsigned long durationUs =
      pulseIn(_echoPin, HIGH, ECHO_TIMEOUT_US);
  if (durationUs == 0) {
#if defined(SENSOR_TEST_ONLY)
    Serial.println("PING timeout: no HIGH echo pulse detected");
#endif
    return -1.0f;  // no echo / timeout
  }

  const float distanceCm = (float)durationUs * CM_PER_US_ROUND_TRIP;
#if defined(SENSOR_TEST_ONLY)
  const bool inRange = distanceCm >= MIN_DISTANCE_CM &&
                       distanceCm <= MAX_DISTANCE_CM;
  Serial.printf("PING durationUs=%lu distanceCm=%.2f %s\n",
                durationUs, distanceCm,
                inRange ? "IN RANGE" : "OUT OF RANGE (2-400 cm)");
#endif
  return distanceCm;
}

bool UltrasonicSensor::readDistanceCm(float &outDistanceCm) {
  float samples[SAMPLE_COUNT];
  uint8_t count = 0;

  for (uint8_t i = 0; i < SAMPLE_COUNT; i++) {
    const float distance = pingOnceCm();
    if (distance >= MIN_DISTANCE_CM && distance <= MAX_DISTANCE_CM) {
      samples[count++] = distance;
    }
    delay(INTER_PING_DELAY_MS);
  }

  if (count == 0) {
    return false;
  }

  // Insertion sort, then take the median: rejects the occasional long echo
  // from the model's walls that a plain mean would drag upward.
  for (uint8_t i = 1; i < count; i++) {
    const float key = samples[i];
    int8_t j = (int8_t)i - 1;
    while (j >= 0 && samples[j] > key) {
      samples[j + 1] = samples[j];
      j--;
    }
    samples[j + 1] = key;
  }

  outDistanceCm = samples[count / 2];
  return true;
}

bool UltrasonicSensor::readWaterLevelCm(float mountHeightCm,
                                        float &outDepthCm) {
  float distanceCm = 0.0f;
  if (!readDistanceCm(distanceCm)) {
    return false;
  }

  float depthCm = mountHeightCm - distanceCm;

  if (depthCm < 0.0f) {
    // Sensor sees farther than the mount height. A few cm is normal noise on a
    // dry road, so call it dry; anything larger means a bad baseline or a
    // stray echo, and is rejected rather than reported as water.
    if (depthCm < -NOISE_TOLERANCE_CM) {
      return false;
    }
    depthCm = 0.0f;
  }

  outDepthCm = depthCm;
  return true;
}
