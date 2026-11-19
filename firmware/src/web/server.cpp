#include "server.h"

#include "secrets.h"

#include <WiFi.h>
#include <time.h>
#include <sys/time.h>

// Anything before ~2023-11 means SNTP has not landed yet.
static constexpr time_t MIN_VALID_EPOCH = 1700000000;

bool connectWiFi(uint32_t timeoutMs) {
  if (WiFi.status() == WL_CONNECTED) {
    return true;
  }

  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  Serial.print("Connecting to Wi-Fi");
  const uint32_t start = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - start < timeoutMs) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("Connected, IP: %s\n", WiFi.localIP().toString().c_str());
    return true;
  }

  Serial.println("Wi-Fi connect timed out");
  return false;
}

bool isWiFiConnected() {
  return WiFi.status() == WL_CONNECTED;
}

bool isClockValid() {
  return time(nullptr) >= MIN_VALID_EPOCH;
}

bool syncTime(uint32_t timeoutMs) {
  configTime(0, 0, "pool.ntp.org", "time.google.com");

  Serial.print("Syncing time");
  const uint32_t start = millis();
  while (!isClockValid() && millis() - start < timeoutMs) {
    delay(250);
    Serial.print(".");
  }
  Serial.println();

  if (isClockValid()) {
    Serial.printf("Time synced: %lld ms since epoch\n", (long long)nowMs());
    return true;
  }

  Serial.println("Time sync timed out");
  return false;
}

int64_t nowMs() {
  struct timeval tv;
  gettimeofday(&tv, nullptr);
  return (int64_t)tv.tv_sec * 1000LL + tv.tv_usec / 1000;
}
