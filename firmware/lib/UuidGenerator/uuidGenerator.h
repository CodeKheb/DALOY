#pragma once

#include <Arduino.h>

// RFC 4122 version 4 (random) UUID as a 36-char lowercase string:
//   xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
// Uses the ESP32 hardware RNG (esp_random()), not the Arduino PRNG, so values
// never repeat after a reboot and two nodes cannot generate the same UUID.
// No network or clock dependency, safe to call from loop().
String generateUuid();
