# Vision Voice Assistant 🎙️👁️

A complete voice-controlled AI assistant for blind and visually impaired users.

This project is now available in **two fully functional editions**:
1. **React / Web Edition (Laptop & Mobile Web)**: Runs in any modern browser (Chrome, Edge, Safari) with `npm run dev`. Works hands-free on your laptop using your laptop's webcam and microphone, AND on your mobile phone via local Wi-Fi.
2. **Flutter / Android Native Edition**: Standalone APK that installs directly onto Android smartphones with offline TensorFlow Lite and Google ML Kit OCR.

---

## 🚀 Quick Start: Running on your Laptop & Mobile Browser

### Step 1: Start the Web App
Open PowerShell or your terminal in this directory:
```powershell
npm run dev
```

### Step 2: Open on your Laptop
Open your browser and navigate to:
```
http://localhost:5173
```
- Allow **Camera** and **Microphone** permissions when prompted.
- The assistant will greet you:  
  *"Welcome to Vision Voice Assistant. I am here to help you understand your surroundings. Say Help to hear available commands."*
- It immediately starts listening for your voice commands.

### Step 3: Open on your Mobile Phone
Because Vite is configured with `host: true`, you can use it on your phone simultaneously:
1. Find your laptop's local IP address (e.g., in PowerShell run `ipconfig`).
2. On your mobile phone (connected to the same Wi-Fi network), open Chrome or Safari and visit:
   ```
   http://<YOUR-LAPTOP-IP>:5173
   ```
   *(Example: `http://192.168.1.15:5173`)*
3. You now have the voice assistant running directly on your phone's camera and microphone without needing to compile an APK!

---

## 🗣️ Supported Voice Commands (Both Web & Android)

The entire application is operable hands-free using these voice commands:

| Voice Command | Action Performed |
| :--- | :--- |
| **"Open Camera"** | Launches live camera stream. |
| **"Read Text"** | Captures image, extracts text with OCR, reads aloud, and saves to history. |
| **"Identify Objects"** | Detects objects and announces names with spatial positions (*"A chair is detected on your left"*). |
| **"What is this?"** | Real-time target object identification in camera view. |
| **"Describe Surroundings"** | Synthesizes a scene description (*"There is a table in front of you, a chair on your right, and a person on your left"*). |
| **"Take Picture"** | Captures a high-resolution photo with spoken confirmation. |
| **"Repeat"** | Re-announces the last spoken speech output. |
| **"Pause"** | Pauses ongoing speech output. |
| **"Resume"** | Resumes paused speech. |
| **"Stop"** | Emergency stop halting all active speech and camera processing. |
| **"Help"** | Reads out the interactive voice command guide. |
| **"Read History"** | Retrieves and reads the latest saved result and count. |
| **"Next Result"** | Steps forward to the next history item. |
| **"Previous Result"** | Steps backward to the previous history item. |
| **"Clear History"** | Clears all stored database records with spoken confirmation. |
| **"Go Back"** | Returns to the previous screen. |
| **"Exit Application"** | Safely exits and closes the app. |

---

## 📱 Compiling the Native Android APK (Flutter)

If you also wish to compile the standalone native Android APK:
1. Ensure the Flutter SDK is installed on your laptop (`flutter doctor`).
2. Run:
   ```powershell
   flutter pub get
   flutter build apk --release
   ```
3. Install the APK on your Android device:
   ```powershell
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```

---

## ♿ Accessibility & High-Contrast Design
- **WCAG AAA Contrast**: Deep charcoal background (`#121212`), high-visibility canary yellow (`#FFD700`), and electric cyan (`#00E5FF`).
- **Hands-Free Priority**: Acoustic interlock prevents the microphone from capturing speech synthesis output (no echo/feedback loops).
- **Tactile & Large Targets**: Minimum 56px touch targets for low-vision users.
