#pragma once

#include <Arduino.h>

// HC-SR04 driver.
//
// Wiring: TRIG -> GPIO directly (3.3 V output is enough to trigger the module).
//         ECHO -> GPIO through a voltage divider, e.g. 1k in series and 2k to
//                 GND, because ECHO idles at 5 V and ESP32 pins are not 5 V
//                 tolerant. Feed the 3.3 V junction into the GPIO.
//
// The sensor must be mounted facing straight down, with a clear cone to the
// road surface: mountHeightCm is the distance from the sensor face to the dry
// road surface, so waterLevelCm = mountHeightCm - distance.
class UltrasonicSensor {
 public:
  UltrasonicSensor(uint8_t trigPin, uint8_t echoPin);

  void begin();

  // Median of up to ULTRASONIC_SAMPLES valid pings. Returns false when every
  // ping failed or was out of range.
  bool readDistanceCm(float &outDistanceCm);

  // Depth in cm. Returns false for invalid readings; a slightly negative depth
  // (dry road, within tolerance) is clamped to 0.
  bool readWaterLevelCm(float mountHeightCm, float &outDepthCm);

 private:
  static constexpr float MIN_DISTANCE_CM = 2.0f;    // HC-SR04 blind zone
  static constexpr float MAX_DISTANCE_CM = 400.0f;  // datasheet max range
  static constexpr float NOISE_TOLERANCE_CM = 5.0f;
  static constexpr unsigned long ECHO_TIMEOUT_US = 30000;  // ~5 m round trip
  static constexpr uint8_t SAMPLE_COUNT = 5;
  static constexpr uint16_t INTER_PING_DELAY_MS = 60;  // avoids echo overlap

  float pingOnceCm();

  uint8_t _trigPin;
  uint8_t _echoPin;
};
