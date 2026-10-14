# SafeShare — AI-Powered Message Scam Detection App

SafeShare is a university Final Year Project (FYP) Android application engineered to help smartphone users identify fraudulent messages, social engineering attacks, credential phishing, and suspicious links delivered via WhatsApp, Google Messages (SMS), and other messaging services.

Rather than relying on intrusive cloud surveillance or private database extraction, SafeShare operates strictly within Android's privacy and sandboxing model. It utilizes an Android `NotificationListenerService` to capture available notification preview text, parses links and language locally using a testable heuristics engine, and records all scan history locally in SQLite.

---

## 1. System Architecture

```
                                  [ Android OS ]
                                         │
                        Incoming WhatsApp / SMS Notification
                                         │
                                         ▼
                     ┌───────────────────────────────────────┐
                     │     SafeShareNotificationListener     │
                     │    (Android NotificationListener)     │
                     └───────────────────┬───────────────────┘
                                         │
               ┌─────────────────────────┴─────────────────────────┐
               ▼ (When app terminated)                             ▼ (When app active)
  ┌─────────────────────────┐                         ┌─────────────────────────┐
  │   SafeShareDbHelper     │                         │   Method/EventChannel   │
  │ (Native SQLite Storage) │                         │  (Foreground Stream)    │
  └────────────┬────────────┘                         └────────────┬────────────┘
               │                                                   │
               └─────────────────────────┬─────────────────────────┘
                                         ▼
                         ┌───────────────────────────────┐
                         │   ThreatAnalyzer (Dart)       │
                         │  • Credential/OTP Theft       │
                         │  • Urgent Payment Pressures   │
                         │  • Fake Lottery/Prizes        │
                         │  • IP/Suspicious URLs         │
                         │  • Untrusted APK Prompts      │
                         └───────────────┬───────────────┘
                                         ▼
                         ┌───────────────────────────────┐
                         │   Local SQLite (safeshare.db) │
                         │   Scan Records & Attachments  │
                         └───────────────┬───────────────┘
                                         ▼
                         ┌───────────────────────────────┐
                         │   Flutter UI Presentation     │
                         │   • Security Overview         │
                         │   • Real-Time Monitoring Bar  │
                         │   • Search & Filter History   │
                         │   • Evidence & Audit Details  │
                         │   • Local Attachment Scanner  │
                         └───────────────────────────────┘
```

### Key Engineering Decisions:
1. **Background Resilience**: Notifications captured while the Flutter UI is dead or terminated are persisted natively by `SafeShareDbHelper.kt` into the shared SQLite database (`safeshare.db`). When the user opens SafeShare, `NotificationProvider` syncs and evaluates all pending background entries.
2. **Real-Time Responsiveness**: When SafeShare is in the foreground, `MainActivity.kt` routes events through an `EventChannel` directly into Dart for instant on-screen threat analysis.
3. **No False Promises**: Android notifications often conceal content (e.g. "2 new messages" or "New message"). SafeShare explicitly categorizes these as **Not scanned** with transparent explanations rather than fabricating message contents.

---

## 2. Directory Structure

```
FYP_CYB/
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml              # Permissions & NotificationListenerService declaration
│       └── kotlin/com/safeshare/app/safeshare/
│           ├── MainActivity.kt              # Platform Channel bridge & Share Intent handler
│           ├── SafeShareDbHelper.kt         # Shared SQLite background persistence helper
│           └── SafeShareNotificationListener.kt # Android NotificationListenerService
├── lib/
│   ├── app.dart                             # App entry point, MultiProvider & Theme
│   ├── main.dart                            # Flutter main initialization
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart              # Editorial cybersecurity palette
│   │   │   ├── app_spacing.dart             # Standardized 4/8/12/16/24/32px scale
│   │   │   └── app_strings.dart             # Disclaimers and labels
│   │   ├── theme/
│   │   │   └── app_theme.dart               # Restrained Material 3 typography & styling
│   │   ├── utils/
│   │   │   └── date_formatter.dart          # Relative and audit timestamp formatting
│   │   └── widgets/
│   │       ├── confirmation_dialog.dart     # Safety confirmation dialog
│   │       ├── empty_state_view.dart        # Clean empty state representations
│   │       ├── risk_status_label.dart       # Semantic risk badges (text + icon + color)
│   │       └── scan_record_tile.dart        # Information-dense notification card
│   ├── data/
│   │   ├── database/
│   │   │   └── app_database.dart            # SQLite schema migrations & index management
│   │   ├── models/
│   │   │   ├── attachment_record.dart       # File inspection model
│   │   │   ├── risk_level.dart              # 5 primary risk categories
│   │   │   └── scan_record.dart             # Message scan record model
│   │   └── repositories/
│   │       ├── scan_repository.dart         # Database queries, metrics, and deduplication
│   │       └── settings_repository.dart     # Persistence for app preferences
│   ├── features/
│   │   ├── attachment_scanner/
│   │   │   └── attachment_scanner_screen.dart # File picker & magic-byte inspector
│   │   ├── dashboard/
│   │   │   ├── dashboard_screen.dart        # Security overview & evaluation trigger
│   │   │   └── widgets/
│   │   │       ├── monitoring_status_card.dart # Live Android permission status
│   │   │       └── summary_metric_strip.dart # 4-category summary counter
│   │   ├── message_details/
│   │   │   └── message_details_screen.dart  # Evidence breakdown & technical audit trail
│   │   ├── navigation/
│   │   │   └── main_nav_screen.dart         # Persistent 3-tab navigation
│   │   ├── onboarding/
│   │   │   └── onboarding_screen.dart       # Privacy walkthrough & permission setup
│   │   ├── scan_history/
│   │   │   ├── scan_history_screen.dart     # Search, filter, and history list
│   │   │   └── widgets/
│   │   │       └── scan_filter_sheet.dart   # Filter modal bottom sheet
│   │   └── settings/
│   │       └── settings_screen.dart         # App toggles, storage info & limitations
│   ├── providers/
│   │   ├── attachment_provider.dart         # Attachment inspection state
│   │   ├── notification_provider.dart       # Live stream & background sync state
│   │   ├── scan_history_provider.dart       # Search & filter history state
│   │   └── settings_provider.dart           # App preferences state
│   └── services/
│       ├── attachment_scanner.dart          # Magic bytes, SHA-256, & double-ext checks
│       ├── notification_bridge.dart         # MethodChannel & EventChannel interfaces
│       ├── threat_analyzer.dart             # Rule-based heuristics engine
│       └── url_analyzer.dart                # IP, shortener, and typosquatting analyzer
└── test/
    ├── attachment_scanner_test.dart         # Unit tests for magic bytes & double extensions
    ├── scan_record_model_test.dart          # Unit tests for serialization & conversions
    ├── threat_analyzer_test.dart            # Unit tests for scam categories & benign messages
    ├── url_analyzer_test.dart               # Unit tests for URL heuristics & IP parsing
    └── widget_test.dart                     # UI smoke tests
```

---

## 3. Technology Stack & Prerequisites

- **Flutter SDK**: 3.47.5 (Channel stable)
- **Dart SDK**: 3.13.4
- **Java**: 17 LTS
- **Android Gradle Plugin (AGP)**: 9.1.0
- **Kotlin**: 2.4.0
- **Compile / Target SDK**: Android 34+
- **Minimum SDK**: Android 24 (Android 7.0+)

---

## 4. Setup and Installation

### Step 1: Clone and Navigate to the Repository
```bash
cd c:\Users\javee\OneDrive\Desktop\FYP_CYB
```

### Step 2: Install Flutter Dependencies
```bash
flutter pub get
```

### Step 3: Run Static Analysis
Ensure zero warnings or lint errors:
```bash
flutter analyze
```

### Step 4: Run the Automated Unit & Widget Tests
Execute all 23 automated tests:
```bash
flutter test
```

### Step 5: Build or Run the Android Application
To build the debug APK:
```bash
flutter build apk --debug
```
The compiled APK will be located at:
`build\app\outputs\flutter-apk\app-debug.apk`

To launch on a connected physical Android device or emulator:
```bash
flutter run
```

---

## 5. Enabling Android Notification Access

Due to Android security regulations, an application cannot grant itself notification access. The user must explicitly enable SafeShare:

1. Launch **SafeShare**.
2. Complete or review the **Onboarding** screen.
3. Tap **Open Android Settings** (or tap **Enable in Settings** on the Dashboard).
4. In Android's **Device & app notifications** screen, find and select **SafeShare**.
5. Toggle **Allow notification access** to **ON**.
6. Return to SafeShare. SafeShare's status card will immediately switch from `Notification Access Needed` (Amber) to `Monitoring Active` (Restrained Green).

---

## 6. Threat Detection Engine

SafeShare's local detection engine implements transparent, explainable heuristic scoring.

### 5 Result Categories:
1. **Suspicious**: Several strong threat indicators found (score $\ge 50$ or multiple high-risk triggers).
2. **Caution**: One or more indicators require user attention (score $20-49$).
3. **No known threat detected**: No configured scam pattern was found (score $< 20$).
4. **Not scanned**: Content was unavailable (preview hidden by Android, or empty notification).
5. **Scan error**: Local analysis failed and should be retried.

### Detection Rules:
- **Credentials & OTP Theft**: Detects patterns demanding OTPs, 6-digit codes, passwords, ATM PINs, CVVs, or seed phrases.
- **Urgent Payment Pressure**: Identifies threats of account suspension, legal action, immediate transfer demands, and penalty fees.
- **Fake Prize & Lottery Bait**: Identifies lottery claims, cash giveaways, and unexpected prize notifications.
- **Delivery Impersonation**: Catches courier impersonation (FedEx, DHL, USPS, UPS) asking for customs clearance or redelivery fees.
- **Untrusted APK Prompts**: Flags messages urging users to download and install third-party `.apk` files or enable unknown sources.
- **Direct IP URLs**: Recognizes URLs pointing directly to numeric IPv4 addresses (e.g. `http://192.168.1.1/login`), a classic phishing indicator.
- **Brand Mimicking / Typosquatting**: Flags deceptive subdomains imitating PayPal, WhatsApp, Google, Amazon, etc.
- **URL Shorteners**: Notes concealed destinations (`bit.ly`, `tinyurl.com`, `t.co`) without marking as malicious on shortening alone.

---

## 7. Attachment Scanner

SafeShare provides local file inspection accessible via the **Scan Document or APK File** card or by sharing a file into SafeShare from any Android app using Android's native share menu.

### Inspection Capabilities:
- **Magic Byte Verification**: Verifies true file signatures against declared extensions (e.g. `%PDF-` for PDFs, `\x89PNG` for PNG images, `MZ` for Windows PE executables, `PK\x03\x04` for APK/ZIP).
- **Double Extension Detection**: Catches deceptive filenames like `invoice.pdf.apk` or `receipt.png.exe`.
- **Executable Risk Warnings**: Explains the risks of installing unverified APKs outside the Google Play Store.
- **Integrity Checksum**: Computes local SHA-256 hash for audit trails.
- **Honest Labelling**: Never claims a file is "malware-free" based merely on metadata checks.

---

## 8. Manual Testing Guide (10 Test Scenarios)

Follow these 10 steps to demonstrate the application to university FYP supervisors or evaluators:

1. **Install and Launch**:
   Install the APK (`flutter run` or `adb install app-debug.apk`). Launch SafeShare and observe the Onboarding screen.
2. **Permission Check**:
   Confirm that when notification access is disabled, the Dashboard displays an Amber warning (`Notification Access Needed`). Tap **Enable in Settings**, grant permission, return to the app, and confirm it turns Green (`Monitoring Active`).
3. **Normal Benign Conversation**:
   Tap the test tube icon (🔬) on the top right of the Dashboard and select **3. Normal Benign Conversation** (`"Hey, are we still meeting for lunch today? Location: maps.google.com"`).
   - **Expected**: Status is `No known threat detected`. Shows 0 threat indicators.
4. **Credential / OTP Theft Scenario**:
   Select **1. Critical OTP / Credential Theft** (`"URGENT: Your WhatsApp account will be suspended in 24 hours. Enter your 6-digit verification code: http://192.168.1.1/verify-account"`).
   - **Expected**: Status is `Suspicious`. Risk score is $\ge 50$. Explains: requests OTP, urgent suspension threat, direct IP address in link.
5. **Fake Lottery Scenario**:
   Select **2. Fake Lottery / Prize Scam** (`"Congratulations! You have won \$10,000 cash reward. Claim at bit.ly/prize-claim"`).
   - **Expected**: Status is `Caution / Suspicious`. Flags lottery bait and URL shortener.
6. **Hidden Notification Preview**:
   Select **4. Hidden Preview Notification** (`"2 new messages"`).
   - **Expected**: Status is `Not scanned`. Explains that Android concealed message content.
7. **Inspection of Details**:
   Tap any record in **Recent Activity**. Observe the full evidence breakdown, matched rules, URL list, and technical audit trail (timestamps, package names, engine version).
8. **Attachment Inspection**:
   Tap **Scan File** on the Dashboard. Select a PDF or APK file.
   - **Expected**: File size, MIME type, SHA-256 checksum, and magic-byte confirmation appear immediately.
9. **Search & Filter History**:
   Navigate to the **History** tab. Type a search query (e.g. "OTP" or "lunch"). Tap the filter icon to isolate only `Suspicious` records. Verify filters work and can be reset.
10. **Persistence & Lifecycle**:
    Close the SafeShare app completely from Android Recents. Re-open SafeShare.
    - **Expected**: All scan records, history, and metrics persist accurately from SQLite.

---

## 9. Privacy, Security & Platform Limitations

- **Zero Remote Exfiltration**: All notification text and file metadata are parsed strictly on-device. No data leaves the phone without explicit user consent.
- **Android Sandboxing Respect**: SafeShare does not attempt to break Android application sandboxing, bypass system permissions, or read other apps' internal private SQLite databases.
- **Preview Dependency**: SafeShare can only inspect what the operating system delivers to `NotificationListenerService`. If a user disables notification previews for WhatsApp in Android settings, SafeShare marks notifications as `Not scanned`.
- **Attachment Interception Limit**: Android's `NotificationListenerService` does not provide the binary file of an attachment sent in WhatsApp. Attachments can only be scanned when the user explicitly shares the file or selects it via the file picker.
- **No Absolute Guarantees**: As emphasized in university cybersecurity curricula, automated heuristic rules cannot guarantee safety. Clear disclaimers remind users to verify sender identity before replying.

---

## 10. Future Extensibility (ML & Backend)

The codebase has been designed with modular software architecture principles to support future FYP extensions:
- **Pluggable ML Classifier**: `ThreatAnalyzerInterface` can be implemented with TensorFlow Lite (`tflite_flutter`) to evaluate lightweight BERT or DistilBERT models locally.
- **FastAPI Threat Intelligence Backend**: `UrlReputationProvider` and `AntivirusScannerProvider` interfaces are prepared to query an external Python FastAPI backend or Google Safe Browsing API.
- **OCR Text Extraction**: Image attachments can be processed using on-device ML Kit OCR to extract text from screenshots of suspicious conversations.
