#include "uuidGenerator.h"

// esp_random() moved to its own header in newer ESP-IDF cores; esp_system.h
// still declares it on the older ones.
#if __has_include(<esp_random.h>)
#include <esp_random.h>
#else
#include <esp_system.h>
#endif

String generateUuid() {
  uint8_t bytes[16];
  for (uint8_t i = 0; i < sizeof(bytes); i += 4) {
    const uint32_t r = esp_random();
    bytes[i + 0] = (uint8_t)(r >> 24);
    bytes[i + 1] = (uint8_t)(r >> 16);
    bytes[i + 2] = (uint8_t)(r >> 8);
    bytes[i + 3] = (uint8_t)r;
  }

  // Version 4 (random) and RFC 4122 variant bits.
  bytes[6] = (uint8_t)((bytes[6] & 0x0F) | 0x40);
  bytes[8] = (uint8_t)((bytes[8] & 0x3F) | 0x80);

  char out[37];
  snprintf(out, sizeof(out),
           "%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-"
           "%02x%02x%02x%02x%02x%02x",
           (unsigned)bytes[0], (unsigned)bytes[1], (unsigned)bytes[2],
           (unsigned)bytes[3], (unsigned)bytes[4], (unsigned)bytes[5],
           (unsigned)bytes[6], (unsigned)bytes[7], (unsigned)bytes[8],
           (unsigned)bytes[9], (unsigned)bytes[10], (unsigned)bytes[11],
           (unsigned)bytes[12], (unsigned)bytes[13], (unsigned)bytes[14],
           (unsigned)bytes[15]);
  return String(out);
}
