#pragma once

#include <Arduino.h>

// One sensor reading as it appears in the database contract.
// See src/web/firebase.cpp for the exact JSON written for each field.
struct Reading {
  String readingId;       // local child key under /readings/<pointId>
  float waterLevelCm;     // water DEPTH in cm
  int64_t measuredAt;     // epoch ms from NTP
  String telemetryUUID;   // RFC 4122 v4 UUID, unique per reading
};

// Creates the TLS client, signs in with the node's Firebase Auth account and
// attaches the RealtimeDatabase instance. Blocking: waits up to awaitMs for
// sign-in. Returns app readiness.
bool firebaseBegin(uint32_t awaitMs = 120000);

bool firebaseReady();

// Must be called on every loop() iteration to run auth refresh/async tasks.
void firebaseLoop();

// Writes history + latest in a single multi-path PATCH. Blocking (sync call).
// On success rttMs receives the wall time the request took.
bool publishReading(const Reading &reading, uint32_t *rttMs = nullptr);

// Last transport error message from the library, for logging.
String firebaseLastError();
