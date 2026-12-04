#pragma once

#include <Arduino.h>

// ---------------------------------------------------------------------------
// Node identity
// ---------------------------------------------------------------------------
// nodeId identifies the physical device; pointId identifies the monitoring
// location. One node per point in the current design, but they are separate
// fields in the database contract and must not be conflated.
#define NODE_ID  "NODE-001"
#define POINT_ID "POINT-001"

// ---------------------------------------------------------------------------
// Sampling
// ---------------------------------------------------------------------------
constexpr uint32_t SAMPLE_INTERVAL_MS = 10000;  // ~every 10 s, per architecture draft

// ---------------------------------------------------------------------------
// HC-SR04 wiring
// ---------------------------------------------------------------------------
// ECHO is 5 V and the ESP32 is not 5 V tolerant. Use a divider on ECHO:
//   ECHO --[1k]--+--[2k]-- GND        (+ tap at the junction into the GPIO)
// TRIG can be driven directly from a 3.3 V GPIO.
// Both pins below are plain output/input-capable GPIOs (not strapping pins).
#define PIN_TRIG 26
#define PIN_ECHO 27

// External publish-status LED; connect through a current-limiting resistor.
#define PIN_STATUS_LED 13

// Height of the sensor face above the road surface at this point, in cm.
// This is the dry baseline used to convert distance -> water depth:
//   waterLevelCm = MOUNT_HEIGHT_CM - measured distance
// TODO: implement a proper mount height computer
constexpr float MOUNT_HEIGHT_CM = 30.0f;

// Number of pings averaged (median) per reading.
constexpr uint8_t ULTRASONIC_SAMPLES = 5;
