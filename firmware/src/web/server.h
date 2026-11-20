#pragma once

#include <Arduino.h>

// Connects (or reconnects) to Wi-Fi. Bounded wait so a dead AP cannot wedge
// the node forever. Returns true once connected.
bool connectWiFi(uint32_t timeoutMs = 20000);

bool isWiFiConnected();

// Configures SNTP and waits up to timeoutMs for a plausible epoch.
// Returns true when the clock looks valid.
bool syncTime(uint32_t timeoutMs = 15000);

// True when the system clock has been set (roughly 2023 or later).
bool isClockValid();

// Current wall-clock time in epoch milliseconds. Only meaningful when
// isClockValid() is true.
int64_t nowMs();
