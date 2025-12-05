# MediCare AI - Medication Reminder HCI Prototype

**Goal**: A simple, elderly-friendly, *prototype-only* medication reminder that runs on **Android, iOS, and Web** from a single Flutter codebase.

This app demonstrates:
- **Voice-based reminder** using text-to-speech (TTS)
- **Voice input** using speech-to-text (STT) - speak "I took it", "Not yet", or "Remind me later"
- **Voice-based scheduling** - speak commands like "remind my bp medicine daily at 10AM"
- **Big buttons** for: **I Took It / Not Yet / Remind Me Later** (fallback if voice fails)
- **Duplicate confirmation prevention** (popup if user confirms twice)
- **Simple snooze flow** (10–15 second demo delay)
- **Persistent medication log** (saved locally using shared_preferences)
- **Caregiver dashboard** - view all logs and statistics
- **Simulated caregiver alert** (log entry only, no network)

Everything is local. No real notifications, no real alerts, and no real backend.

---

### 1. Tech stack

- **Flutter** (single codebase)
- **Android / iOS / Web** targets
- **Packages**:
  - `provider` – simple state management
  - `flutter_tts` – text-to-speech
  - `speech_to_text` – speech recognition (Android, iOS, Web)
  - `shared_preferences` – persistent local storage for logs

All data (logs, scheduled reminders) is stored locally using shared_preferences.

---

### 2. Project structure

- `lib/main.dart` – app entry, theme, routing, providers
- `lib/screens/landing_screen.dart` – **Landing page** with branding and "Try Demo" button
- `lib/screens/home_screen.dart` – **Home** with:
  - **Start Assistant** (shows intro message)
  - **Live Demo** - Trigger Reminder button
  - **Schedule Reminder (Voice)** - voice-based scheduling
  - **Schedule Reminder (Text)** - text-based scheduling
  - **View Log** - medication history
  - **Scheduled Reminders** list with delete functionality
  - **Login** button for caregiver access
- `lib/screens/reminder_screen.dart` – **Reminder** UI + flows:
  - TTS prompt: "It's time to take your medication."
  - Voice input with microphone button
  - Big buttons: **I Took It / Not Yet / Remind Me Later**
  - Duplicate confirmation popup
  - Snooze + Not Yet flows (10–15s demo timers)
- `lib/screens/log_screen.dart` – **Medication log** (scrollable list)
- `lib/screens/caregiver_screen.dart` – **Caregiver dashboard** with statistics and logs
- `lib/components/primary_button.dart` – large, high-contrast buttons
- `lib/services/tts_service.dart` – TTS wrapper (slower speech for elderly users)
- `lib/services/speech_service.dart` – speech recognition service (listens for voice commands)
- `lib/services/reminder_service.dart` – reminder scheduling and triggering
- `lib/services/log_storage_service.dart` – persistent log storage
- `lib/states/med_state.dart` – application state + log management
- `lib/models/scheduled_reminder.dart` – data model for scheduled reminders

---

### 3. Prerequisites

- **Flutter SDK** (3.0.0 or higher)
  - Install from: https://flutter.dev/docs/get-started/install
  - Verify installation: `flutter doctor`
- **Dart SDK** (comes with Flutter)
- **Android Studio** (for Android development) or **Xcode** (for iOS development on macOS)
- **Chrome** (for web development)

### 4. Setup Instructions

1. **Clone the repository**:
```bash
git clone https://github.com/vidhipalan/Medicare-AI-Agent.git
cd Medicare-AI-Agent
```

2. **Install dependencies**:
```bash
flutter pub get
```

3. **Enable web support** (if running on web):
```bash
flutter config --enable-web
```

### 5. Running the App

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

Run in Chrome:

```bash
flutter run -d chrome
```

> **Note**: On Web, the browser will ask for microphone permission when you tap the microphone button. Click "Allow" to enable voice input.

---

### 6. Interaction flow (for your HCI demo)

- **Landing Screen**
  - Shows "MediCare AI" branding
  - "AI Agents for Stevens Intelligence" heading
  - **Try Demo** button - navigates to Home Screen
  - **Login** button - navigates to Caregiver Dashboard

- **Home Screen**
  - **Start Assistant**
    - Shows friendly intro message
    - Speaks: "Hello! I'm your Medication Assistant."
    - Does NOT navigate to reminder screen (intro only)
  - **Live Demo** - Trigger Reminder button
    - Logs a new reminder for "Blood Pressure Pill"
    - Speaks: "It's time to take your medicine."
    - Navigates to the **Reminder** screen
  - **Schedule Reminder (Voice)**
    - Tap button and speak: "remind my bp medicine daily at 10AM"
    - Or: "remind me at 3:02 PM"
    - App parses medication name, time, and frequency
    - Speaks confirmation: "I will remind you at [time]"
    - Displays scheduled reminder in list
  - **Schedule Reminder (Text)**
    - Toggle text input field
    - Type: "remind my bp medicine daily at 10AM"
    - Same parsing and scheduling as voice
  - **Scheduled Reminders List**
    - Shows all scheduled reminders
    - Displays "Daily at [time]" or "One-time at [time]"
    - Delete button (red icon) to remove reminders
  - **View Log**
    - Opens a simple, scrollable log showing:
      - Time
      - Status (Triggered / Confirmed / Snoozed / Pending / Potential Missed)
      - Label + method (e.g., "Button tap", "Voice")
  - **Login** button
    - Navigates to Caregiver Dashboard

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
    - The app marks as "Potential Missed" in log
    - Adds a log entry: "Caregiver would be notified (simulation)."
    - App speaks the caregiver alert message
    - No actual network or notification is used.

- **Caregiver Dashboard**
  - Statistics cards:
    - Total Logs
    - Confirmed medications
    - Pending/Potential Missed
    - Scheduled Reminders
  - Recent Activity list
  - **View All Logs** button - opens full log screen
  - **Logout** button - returns to landing screen

---

### 7. Accessibility & elderly-friendly design choices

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
  - **"remind my [medicine] [daily/one-time] at [time]"** → Schedules reminder
    - Examples: "remind my bp medicine daily at 10AM"
    - "remind me at 3:02 PM"
    - "remind my vitamin at ten thirty two PM"

---

### 8. What is intentionally NOT implemented

To keep this a **simple HCI prototype**, the app does **NOT** include:

- Real background scheduling or alarms
- Real caregiver messaging or notifications
- Any backend, database, or authentication
- Machine learning or prediction
- Multi-language support
- Wearable integration or sensor data

Everything important to your study is visible in the UI and log.

---

### 9. Features Summary

- ✅ Voice-based medication reminders (TTS)
- ✅ Voice input for responses (STT)
- ✅ Voice-based scheduling ("remind my medicine at 10AM")
- ✅ Text-based scheduling (fallback)
- ✅ Persistent log storage (survives app restarts)
- ✅ Scheduled reminders (daily and one-time)
- ✅ Caregiver dashboard with statistics
- ✅ Duplicate confirmation prevention
- ✅ Snooze and "Not Yet" workflows
- ✅ Elderly-friendly UI (large buttons, high contrast)
- ✅ Cross-platform (Android, iOS, Web)

---

### 10. Troubleshooting

**Web microphone not working:**
- Make sure you clicked "Allow" when browser asked for microphone permission
- Check browser settings if permission was denied

**Voice commands not recognized:**
- Speak clearly and wait for the "Heard: ..." message
- Use buttons as fallback if voice recognition fails
- Check microphone permissions in device/browser settings

**Scheduled reminders not triggering:**
- Reminders check every 10 seconds (demo mode)
- Make sure the app is running when reminder time arrives
- One-time reminders are removed after confirmation

---


