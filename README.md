## Medication Reminder HCI Prototype (Flutter)

**Goal**: a very simple, elderly-friendly, *prototype-only* medication reminder that runs on **Android, iOS, and Web** from a single Flutter codebase.

This app demonstrates:
- **Voice-based reminder** using text-to-speech (TTS)
- **Voice input** using speech-to-text (STT) - speak "I took it", "Not yet", or "Remind me later"
- **Big buttons** for: **I Took It / Not Yet / Remind Me Later** (fallback if voice fails)
- **Duplicate confirmation prevention** (popup if user confirms twice)
- **Simple snooze flow** (10–15 second demo delay)
- **In-memory medication log** (no backend/database)
- **Simulated caregiver alert** (log entry only, no network)

Everything is local and in-memory. No real notifications, no real alerts, and no real scheduling.

---

### 1. Tech stack

- **Flutter** (single codebase)
- **Android / iOS / Web** targets
- **Packages**:
  - `provider` – simple state management
  - `flutter_tts` – text-to-speech
  - `speech_to_text` – speech recognition (Android, iOS, Web)

All data (log, state) is stored in memory.

---

### 2. Project structure

- `lib/main.dart` – app entry, theme, routing, providers
- `lib/screens/home_screen.dart` – **Home** with:
  - **Start Assistant**
  - **Trigger Reminder (Demo)**
  - **View Log**
- `lib/screens/reminder_screen.dart` – **Reminder** UI + flows:
  - TTS prompt: “It’s time to take your medication.”
  - Big buttons: **I Took It / Not Yet / Remind Me Later**
  - Duplicate confirmation popup
  - Snooze + Not Yet flows (10–15s demo timers)
- `lib/screens/log_screen.dart` – **Medication log** (scrollable list)
- `lib/components/primary_button.dart` – large, high-contrast buttons
- `lib/services/tts_service.dart` – TTS wrapper (slower speech for elderly users)
- `lib/services/speech_service.dart` – speech recognition service (listens for voice commands)
- `lib/states/med_state.dart` – in-memory state + log

---

### 3. How to create and run the Flutter project

From this folder (`/Users/vidhipalan/HCI_Project`), run:

```bash
flutter create .
```

> This will generate the Android, iOS, Web, and other Flutter boilerplate around the files already provided here.

Then run:

```bash
flutter pub get
```

#### Run on Android

1. Connect an Android device (or start an emulator).
2. Run:

```bash
flutter run -d android
```

#### Run on iOS

1. Open an iOS simulator or connect a physical device.
2. On macOS, run:

```bash
flutter run -d ios
```

> For physical iOS devices you may need Xcode signing; for an HCI demo, the simulator is usually enough.

#### Run on Web

1. Enable web support if not enabled:

```bash
flutter config --enable-web
```

2. Run in Chrome:

```bash
flutter run -d chrome
```

> **Note**: On Web, the browser will ask for microphone permission when you tap the microphone button. Click "Allow" to enable voice input.

---

### 4. Interaction flow (for your HCI demo)

- **Home screen**
  - **Start Assistant**
    - Speaks a short greeting.
    - Triggers a new medication reminder.
    - Navigates to the **Reminder** screen.
  - **Trigger Reminder (Demo)**
    - Logs a new reminder for “Blood Pressure Pill”.
    - Speaks: “It is time to take your medication.”
    - Navigates to the **Reminder** screen.
  - **View Log**
    - Opens a simple, scrollable log showing:
      - Time
      - Status (Triggered / Confirmed / Snoozed / Pending / Alert)
      - Label + method (e.g., “Button tap (demo)”).

- **Reminder screen**
  - Shows text: **"It's time to take your medication."**
  - **Automatically speaks** the reminder when screen appears
  - **Voice input** (microphone button):
    - Tap microphone to start listening
    - Speak: **"I took it"** / **"Not yet"** / **"Remind me later"**
    - Shows **"Heard: [your speech]"** on screen in real-time
    - Processes command automatically
    - Falls back to buttons if voice recognition fails
  - Multimodal feedback:
    - On-screen message
    - TTS voice output
    - Visual feedback (shows what was heard)
    - Clear colors and large fonts
  - Three big buttons (always available as fallback):
    - **I Took It (green)**
      - First press:
        - Logs a **Confirmed** entry with timestamp.
        - Speaks: “Great! I have logged this medication at \<time\>.”
        - Shows a big green checkmark + confirmation time on screen.
      - Second or later press:
        - Shows popup:
          - “You already confirmed this dose earlier at \<time\>. Do you want to update it?”
        - Options:
          - **Keep Previous**
            - Keeps older time; TTS: “Keeping your previous confirmation.”
          - **Update Time**
            - Updates confirmation time to now and logs again.
    - **Not Yet (orange)**
      - Logs **Pending** (“Not yet (still pending)”).
      - Speaks: “No problem. I will remind you again soon.”
      - Schedules a new reminder in **~15 seconds** (demo).
    - **Remind Me Later (blue)**
      - Logs **Snoozed**.
      - Speaks: “Okay, I will remind you shortly.”
      - Schedules a new reminder in **~10 seconds**.

- **Caregiver alert simulation**
  - If the user snoozes / delays **twice or more** for the same dose, and has **not confirmed**:
    - The app adds a log entry:
      - “Caregiver would be notified (simulation).”
    - No actual network or notification is used.

---

### 5. Accessibility & elderly-friendly design choices

- **Very large text** (base body ≥ 20–22pt, buttons ≥ 22pt).
- **Very large buttons** with full-width layout and high contrast.
- **One clear task per screen** (Home / Reminder / Log).
- **Consistent language**:
  - “Take medication”
  - “I Took It”
  - “Not Yet”
  - “Remind Me Later”
- **Multimodal feedback**:
  - Visual text
  - Color + icon (checkmark)
  - Voice (TTS) for all key actions
  - Voice input (STT) - speak responses naturally
  - Shows what was heard on screen
- No hidden gestures or complex menus.
- **Voice commands recognized**:
  - **"I took it"**, **"Yes"**, **"Done"**, **"Taken"** → Confirms medication
  - **"Not yet"**, **"Not now"**, **"Wait"** → Marks as pending
  - **"Remind me later"**, **"Snooze"**, **"Later"** → Snoozes reminder

---

### 6. What is intentionally NOT implemented

To keep this a **simple HCI prototype**, the app does **NOT** include:

- Real background scheduling or alarms
- Real caregiver messaging or notifications
- Any backend, database, or authentication
- Machine learning or prediction
- Multi-language support
- Wearable integration or sensor data

Everything important to your study is visible in the UI and log.


