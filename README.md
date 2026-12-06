# DALOY — Disaster-Aware Location and Open-Road Yielding System

**DALOY** is a sensor-based flood monitoring and road passability advisory system modeled for flood-prone roads in **Sibacan, Balanga City, Bataan**.

Roadside water-level sensors send live measurements to the cloud, and the DALOY mobile app turns them into clear road advisories—**Safe**, **Caution**, or **Not Passable**—so commuters can compare roads and pick safer routes.

---

## How It Works

1. **Measure** — Three independent roadside sensor units measure floodwater depth (in centimeters) every ~10 seconds using sound waves.
2. **Send** — Each sensor connects over Wi-Fi and securely uploads its reading to Firebase.
3. **Classify** — The Flutter mobile app turns the raw depth into **Safe** (all vehicles), **Caution** (heavy vehicles only), or **Not Passable** (impassable to all), and flags outdated readings as **Stale**.
4. **Guide** — Users see color-coded roads on an interactive map, check 24-hour / 7-day / 30-day water-level history, and get offline-ready **flood-aware directions** that avoid flooded streets.

---

## Core Technologies

| Component | Role in DALOY |
|---|---|
| **HC-SR04 Ultrasonic** | Non-contact sensor that measures water level using sound waves |
| **ESP32** | Wi-Fi microcontroller board that reads the sensor and sends updates |
| **PlatformIO** | Tool used to build and upload ("flash") firmware onto the ESP32 |
| **Firebase** | Cloud realtime database and authentication for live data and history |
| **Flutter** | Mobile app framework for the map, road statuses, charts, and routing |
| **OpenStreetMap** | Supplies the Sibacan road network for highlighting and local rerouting |
| **CARTO Basemap** | Provides clean Light and Dark map background tiles (with offline bundle) |

---

## Project Folders

- `firmware/` — ESP32 + HC-SR04 PlatformIO project
- `firebase/` — Database schemas, security rules, and rule tests
- `flutter/` — DALOY Android mobile application
- `docs/` — System flow guide, capstone demo walkthrough, and data contracts

---

## Guides & Visual Documentation

New to DALOY or preparing for a demo? Start with the plain-English walkthrough:

- **PDF Handout:** [docs/daloy-system-flow-guide.pdf](docs/daloy-system-flow-guide.pdf)
- **Web / Printable View:** [docs/daloy-system-flow-guide.html](docs/daloy-system-flow-guide.html)
- **Markdown Guide:** [docs/daloy-system-flow-guide.md](docs/daloy-system-flow-guide.md)

---

## Quick Setup

> Keep real Wi-Fi passwords, device credentials, and Firebase config values out of version control.

### Mobile App (`flutter/`)
1. Copy `flutter/.env.example` to `flutter/.env` and fill in your Firebase project settings.
2. Run:
   ```bash
   cd flutter
   flutter pub get
   flutter run
   ```

### Sensor Firmware (`firmware/`)
1. Copy `firmware/src/web/secrets.h.example` to `firmware/src/web/secrets.h` and add your Wi-Fi and device account details.
2. Open `firmware/` in **PlatformIO** (VS Code) and upload the `esp32dev` environment to your ESP32 board.

---

## Prototype Safety Note

DALOY is a research prototype. Current water-depth thresholds are model-scale test values and are not officially validated; official road-closure advisories remain the responsibility of local government authorities (such as the DRRMO).

---

## Team

- **Research Team:** Sofia Gavreel L. Navarro, Anica Morell P. Panganiban, Charmelle B. Servera
- **Development Team:** Josh Ryle R. Santeno, Wren Daniel C. Tulio, Kherbin Clloyde B. Buenaventura
- **Research Adviser:** Mary Vi Dela Cruz
- **Institution:** Balanga City National Science High School
