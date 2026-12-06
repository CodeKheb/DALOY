# DALOY — Simple System Flow & Capstone Demo Guide

> **Project Name:** DALOY (*Disaster-Aware Location and Open-Road Yielding System*)  
> **Study Area:** Sibacan, Balanga City, Bataan  
> **For:** Grade 12 Research Team — Balanga City National Science High School  
> **Purpose:** An easy-to-read walkthrough of how DALOY works, what each tool does, and how to present it confidently during your capstone demo.

---

## 1. What Is DALOY? (The 30-Second Summary)

During heavy rain in **Sibacan, Balanga City**, people often hear that a barangay is flooded—but they still do not know **which exact roads are safe to drive through**.

**DALOY solves this in 4 simple steps:**

- **1. Measure** — Small sensors placed above the road measure how deep the floodwater is (in centimeters) every 10 seconds.
- **2. Send** — Each sensor connects to Wi-Fi and sends its reading to an online cloud database.
- **3. Decide** — The DALOY mobile app turns that water depth into a clear label: **Safe**, **Caution**, or **Not Passable**.
- **4. Guide** — Users see color-coded roads on a map, check flood history, and get **flood-aware directions** that avoid flooded streets.

---

## 2. The 7 Main Tools We Used (No Jargon!)

For your defense, you only need to know **what each tool is** and **its one simple job**:

- **HC-SR04 Ultrasonic Sensor** *(Water-Level Detector)*
  - Uses sound waves (like a bat or submarine sonar) to measure how far the water is below the sensor.
  - Because it uses sound, the sensor **never has to touch the dirty floodwater**.

- **ESP32** *(The Sensor's Mini-Brain)*
  - A small circuit board with built-in Wi-Fi.
  - Reads the sensor, calculates water depth, sends it online, and blinks a small indicator light.

- **PlatformIO** *(Programming Tool for the ESP32)*
  - The computer software used to write and upload ("flash") instructions onto the ESP32 boards.

- **Firebase** *(Online Cloud Database)*
  - Stores the latest water levels, past flood history, and road settings in the cloud.
  - Automatically sends updates to phones within seconds—no need to keep pressing refresh.
  - Protects the data so only authorized sensors can upload readings.

- **Flutter** *(Mobile App Framework)*
  - Used to build the DALOY Android app.
  - Displays the map, decides if a road is Safe / Caution / Not Passable, checks if data is still fresh, and finds alternate routes.

- **OpenStreetMap** *(Road Map Data)*
  - Supplies the actual street lines and intersections of Sibacan, Balanga City.
  - Stored inside the app so DALOY can highlight flooded roads and plan detours even without internet.

- **CARTO Basemap** *(Visual Map Background)*
  - Provides the clean, easy-to-read background map images (Light and Dark themes) behind the roads and pins.
  - Key areas of Balanga and Sibacan are saved inside the app so the map loads quickly even on weak signal.

> **Easy way to remember OpenStreetMap vs. CARTO:**  
> **CARTO** is the neat background picture of the map. **OpenStreetMap** gives the app the actual road lines so it can color-code flooded streets and calculate detours.

---

## 3. How Everything Connects (Visual Guides)

### Visual 1 — Simple End-to-End Flow

```mermaid
flowchart LR
    A["1. Roadside Sensor<br/>HC-SR04 + ESP32<br/>Measures water every 10s"] --> B["2. Firebase Cloud<br/>Checks permission<br/>Saves latest + history"]
    B --> C["3. Flutter Mobile App<br/>Classifies Safe / Caution /<br/>Not Passable + Freshness"]
    C --> D["4. Map & Directions<br/>CARTO + OpenStreetMap<br/>Avoids flooded roads"]
```

### Visual 2 — System Architecture Blueprint

Below is the full architecture diagram showing the three main layers of DALOY (**Sensor Hardware**, **Firebase Cloud**, and **Flutter Mobile App**):

![DALOY System Architecture Diagram](assets/system-architecture-diagram.png)

**How to explain this diagram in 3 quick points:**

- **Left (Sensor Layer):** Each sensor unit works on its own. It measures water depth and sends it over Wi-Fi.
- **Middle (Firebase Cloud):** Checks that the message comes from a real DALOY sensor, then saves it in two places: one for **live updates** and one for **history charts**.
- **Right (Flutter App):** Receives the reading, checks if it is recent, classifies road passability, and displays it on the map and list screens (with offline backup).

> **Quick note on updates since this diagram was drawn:**
> - The water sensor is now finalized as the **HC-SR04 Ultrasonic Sensor** (with a small status LED light).
> - **CARTO Basemap**, **OpenStreetMap roads**, and **flood-aware directions** were added to the mobile app.
> - The app now uses signed-in user accounts instead of anonymous access.
> - The ESP32 local offline queue shown at bottom-left is a planned field upgrade; in the current demo, if Wi-Fi drops, the sensor keeps trying to reconnect and resumes sending live data automatically once Wi-Fi returns.

---

## 4. Step-by-Step: From Water to Phone Screen

### Step 1 — Measuring the Water (Hardware)

- DALOY uses **3 separate sensor units**, each assigned to one monitoring location (**Point 1, Point 2, and Point 3**).
- Because each unit is independent, **if one sensor breaks or loses power, the other two keep working**.
- Every **10 seconds**, the HC-SR04 takes **5 quick distance readings**.
- It picks the **middle value** out of the 5 readings so a random ripple or echo will not cause a wrong number.
- It calculates water depth with one simple formula:

> **Water Depth = Sensor Height Above Road − Measured Distance to Water**

*(In our tabletop prototype, the sensor sits 30 cm above the dry road surface. If a reading fails or gets no clear echo, the sensor skips it instead of sending fake numbers.)*

---

### Step 2 — Sending Safely to Firebase (Cloud)

- Before uploading, the ESP32 checks its **Wi-Fi connection** and syncs the **exact time**.
- Each sensor logs into Firebase with its **own private device account**.
- Firebase checks its security rules to make sure:
  - Only active DALOY sensors can upload water readings.
  - Sensor 1 can **only** update Point 1 (it can never mix up or overwrite another road).
  - Phone users can **only view** data—nobody can fake flood levels from the app.
- Firebase saves the reading in **two separate places** at once:
  - **Latest Reading** — immediately updates the map and dashboard.
  - **History Log** — keeps past readings for charts and research analysis.
- **LED Light Check on the Sensor:**
  - **1 quick blink** = Reading sent successfully.
  - **2 quick blinks** = Send failed (usually Wi-Fi disconnected).

---

### Step 3 — Deciding Road Passability (Inside the Flutter App)

The **mobile app**—not the sensor—decides whether a road is Safe, Caution, or Not Passable. That way, if local officials ever change the water-depth rules, updating Firebase updates **every phone instantly** without reprogramming the hardware.

| Road Status | Color | What It Means for Drivers | Prototype Test Depth* |
|---|---|---|---|
| **Safe** | Green | Passable to all vehicles (motorcycles, cars, trucks) | Below **5 cm** |
| **Caution** | Amber | Passable to heavy vehicles only (trucks, buses) | **5 cm** to under **10 cm** |
| **Not Passable** | Red | Impassable to all vehicles | **10 cm** and above |
| **Unavailable** | Gray | No reading yet — never guessed as "Safe" | No valid data |

> **\*Honest Prototype Note:** The 5 cm and 10 cm cutoffs are small test values made for our tabletop model. The app shows an **"Unofficial thresholds"** label to be transparent—official road closures always belong to local authorities like the DRRMO.

---

### Step 4 — Checking If Data Is Fresh (Safety First)

What if a road was "Safe" 30 minutes ago, but the sensor lost Wi-Fi and the road flooded?

- DALOY runs a live timer based on **when the water was actually measured**.
- **Current:** The reading is recent and shown in its normal color (**Green, Amber, or Red**).
- **Stale:** Too much time has passed with no new update. The road turns **dashed gray** on the map with a warning (*"Conditions may have changed"*).
- **Unavailable:** No reading has arrived yet. Never labeled as Safe.

```mermaid
flowchart TD
    A["New Reading Arrives"] --> B{"Is the reading recent?"}
    B -- "No / Missing" --> C["STALE or UNAVAILABLE<br/>Dashed Gray + Warning"]
    B -- "Yes (Current)" --> D{"Check Water Depth"}
    D -- "Under 5 cm" --> E["SAFE (Green)<br/>Normal route"]
    D -- "5 to under 10 cm" --> F["CAUTION (Amber)<br/>App prefers safer detour"]
    D -- "10 cm or deeper" --> G["NOT PASSABLE (Red)<br/>App avoids & reroutes"]
```

---

### Step 5 — Map, Flood-Aware Directions & Offline Backup

- **Interactive Map (CARTO + OpenStreetMap):**
  - Shows Sibacan, Balanga City with highlighted road stretches around each sensor.
  - Supports **Light and Dark mode**.
- **Flood-Aware Directions (Works Right on the Phone):**
  - Tap a destination on the map, then tap a starting point (or tap **Use My GPS**).
  - DALOY automatically **avoids Red (Not Passable) roads** whenever an alternate public street exists.
  - It prefers safer streets over **Amber (Caution)** stretches.
  - If a sensor reading changes live, **the route updates automatically**.
  - If *all* public roads are blocked, DALOY shows a clear warning (and only then mentions if a gated/private road bypass exists).
- **History Charts:**
  - View water levels over **24 hours**, **7 days**, or **30 days**, including highest water depth and whether water is rising or falling.
- **Offline Protection:**
  - **If the phone loses signal:** Saved readings and pre-bundled map tiles still open, with an **"Offline — showing saved data"** banner.
  - **If a sensor loses Wi-Fi:** The other two sensors keep working, and the silent sensor automatically turns **Stale** on the app.

---

## 5. 5-Minute Live Capstone Demo Guide

### Quick Setup Checklist (15 Minutes Before Demo)

- [ ] **Wi-Fi / Hotspot ON** — Matches the Wi-Fi name and password saved on the ESP32.
- [ ] **Sensors Powered** — Plugged into stable USB power / power bank; wires kept dry.
- [ ] **LED Blinking Once** — 1 quick blink every ~10 seconds confirms live Firebase uploads.
- [ ] **Water Test Ready** — Container or test board ready under the HC-SR04 sensor.
- [ ] **Phone Ready** — Charged, high brightness, Do Not Disturb ON, DALOY app open.
- [ ] **Optional Laptop Backup** — Firebase Realtime Database open in case panelists want to see live cloud numbers.

---

### Step-by-Step Demo Script

#### Part 1 — Show the Sensor Hardware (~1 min)
- **Do:** Point to the ESP32 + HC-SR04 above your dry model road and wait for 1 LED blink.
- **Say:**
  - *"This is one of DALOY's independent sensor units using an **HC-SR04 ultrasonic sensor** and an **ESP32** board programmed with **PlatformIO**."*
  - *"Every 10 seconds, it uses 5 sound waves to measure distance without touching the water, picks the middle value to avoid errors, and calculates water depth."*
  - *"That single LED blink confirms the reading just arrived in **Firebase**."*

#### Part 2 — Show Live Color Changes (~1 min)
- **Do:** Show **Safe (Green)** while dry. Slowly add water (or raise a flat card under the sensor) past **5 cm** and **10 cm**.
- **Say:**
  - *"The sensor only sends raw centimeters to Firebase. Our **Flutter** app translates it live—first into **Caution** for heavy vehicles only, and now **Not Passable** in red."*

#### Part 3 — Show Automatic Flood Rerouting (~1.5 min)
- **Do:** On the Map, tap a Destination and Start point across the monitored road. Trigger a **Not Passable** reading and let the route redraw itself.
- **Say:**
  - *"Our map uses **CARTO** for the clean background and **OpenStreetMap** for the actual Sibacan streets, saved right inside the phone."*
  - *"As soon as this road turned **Not Passable**, DALOY automatically rerouted us to an open street—no paid Google Maps routing API needed."*

#### Part 4 — Show History Trends (~45 sec)
- **Do:** Open the **History** tab and tap **24H / 7D / 30D**.
- **Say:**
  - *"Firebase keeps a separate history log so users and researchers can see peak water levels and whether the flood is rising or going down."*

#### Part 5 — Show Offline & Safety Features (~45 sec)
- **Do:** Turn on Airplane Mode (or unplug one sensor) to show the **Offline banner** and **Stale** status.
- **Say:**
  - *"Even if mobile signal drops during a storm, the bundled map and saved data still work with a clear offline notice. And if a sensor stops reporting, DALOY marks it **Stale** in dashed gray so it never falsely tells a driver a flooded road is Safe."*

---

## 6. Easy Answers to Common Panel Questions

- **Q1: Why use an HC-SR04 ultrasonic sensor instead of a submerged sensor?**
  - It measures from above using sound waves, so it **never touches dirty floodwater or debris**.
  - For real outdoor deployment later, it can be swapped for a waterproof ultrasonic sensor without changing the app or cloud.

- **Q2: Why does the Flutter app decide Safe/Caution/Not Passable instead of the ESP32?**
  - Updating depth rules in Firebase updates **every phone immediately**.
  - Nobody has to climb up and reprogram every sensor on the street.

- **Q3: Why does the app say "Unofficial thresholds"?**
  - Our prototype uses small test depths (**5 cm** and **10 cm**) for tabletop demonstrations.
  - We display that label to be honest and safe—official road closures must be validated by local authorities like the DRRMO.

- **Q4: What if one sensor breaks or loses Wi-Fi?**
  - All 3 nodes are independent, so **the other 2 keep working normally**.
  - The silent sensor's road turns **Stale (dashed gray)** so drivers know it is not live.

- **Q5: What if the user's phone has no internet during a storm?**
  - The phone shows the last saved readings from its local cache plus pre-bundled **CARTO** and **OpenStreetMap** map data.
  - An offline warning banner stays visible, and old readings turn **Stale** automatically.

- **Q6: How does rerouting work without Google Maps API?**
  - Sibacan's streets from **OpenStreetMap** are stored directly inside the app.
  - The app computes the shortest safe path locally on the phone—fast, free, and offline-ready.

- **Q7: What is the difference between OpenStreetMap and CARTO?**
  - **CARTO** = the clean background map images (Light/Dark).
  - **OpenStreetMap** = the actual street lines and intersections used for highlighting and rerouting.

- **Q8: Can someone tamper with or fake flood data?**
  - No. Every sensor has its own Firebase login and can only update its own assigned location.
  - Mobile app users have **read-only** access.

- **Q9: How do you avoid false alarms from water ripples?**
  - Each sensor takes **5 quick pings** and chooses the **middle (median) value**, ignoring random spikes.
  - Invalid or out-of-range readings are skipped.

- **Q10: Why use Firebase instead of building a custom server?**
  - Firebase pushes live updates to phones in seconds, includes built-in security and offline caching, and requires no separate server maintenance.

---

## 7. Mini Glossary (Quick Reminders)

- **HC-SR04 Ultrasonic:** Non-contact water sensor that measures distance using sound waves.
- **ESP32:** Small computer chip with built-in Wi-Fi that runs each sensor unit.
- **PlatformIO:** Computer tool used to write and upload code to the ESP32.
- **Firebase:** Cloud database that stores readings and pushes live updates to phones.
- **Flutter:** Framework used to build the DALOY mobile app.
- **CARTO Basemap:** Visual map background images (Light and Dark styles).
- **OpenStreetMap:** Open street data providing Sibacan's road shapes and intersections.
- **Freshness (Current vs. Stale):** Tells you if a reading is recent enough to trust right now.
- **Median Filter:** Picking the middle reading out of 5 to ignore sudden glitches.
- **Offline Cache:** Saved copy of map tiles and recent readings kept on the phone when signal drops.

---

### Credits
- **Research Team:** Sofia Gavreel L. Navarro • Anica Morell P. Panganiban • Charmelle B. Servera
- **Development Team:** Josh Ryle R. Santeno • Wren Daniel C. Tulio • Kherbin Clloyde B. Buenaventura
- **Research Adviser:** Mary Vi Dela Cruz
- **School:** Balanga City National Science High School
