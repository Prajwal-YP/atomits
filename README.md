# Atomits

A sleek, offline-first Android **Habits Scorecard** app inspired by *Atomic Habits*. Track your habits with **`+`**, **`=`**, and **`-`** signs, check in daily with streaks and heatmaps, protect private cards behind fingerprint/device-lock frosted blur, and transfer individual habits or full backups between phones — with zero login and zero internet permission.

## Download APK

Go to the [**Releases**](https://github.com/Prajwal-YP/atomits/releases) page and download:

- **`Atomits-v1.0.0-arm64.apk`** *(~18 MB — recommended for most modern Android phones)*
- **`Atomits-v1.0.0.apk`** *(~51 MB — universal fallback for any Android phone)*

> Android may prompt you to allow **"Install unknown apps"** for your browser or Files app when sideloading the APK.

## Features (v1.0.0)

- **Habit Track Sheet (`+` / `=` / `-` + Daily Check-In):** Score each habit, log daily completions, view 7-day dot streaks, filter by `All`, `+`, `=`, `-`, or `Locked`, and browse the last 7 days.
- **Habit Detail & Heatmap:** View current streak, best streak, 30-day consistency %, and tap days on the monthly calendar heatmap.
- **Independent Per-Card Privacy Blur:**
  - Enable Privacy Lock separately on any habit card you want hidden.
  - Locked cards automatically re-blur every time you close, minimize, or reopen Atomits.
  - Tap to unblur using fingerprint, face unlock, or device PIN/pattern/password.
  - Disabling Privacy Lock for a card requires identity verification.
  - Optional Android `FLAG_SECURE` screenshot/recent-apps block in Settings.
- **Theme Studio (Glossy & Lightweight):** Swipe live between **Obsidian Aurora**, **Pure AMOLED Black**, **Rose Gold Luxe**, **Midnight Sapphire**, and **Pearl Glass** (light mode), customize **Accent Glow** orbs, and toggle smooth aurora animations and glass reflections.
- **Local Profile Onboarding (No Login):** Stores Name, Gender, and optional Date of Birth on-device only.
- **Transfer & Backup (Single Habit or Full Backup):**
  - Optional **AES-256-GCM** password-encrypted `.ahb` export/import via Android Share Sheet (**Quick Share**, WhatsApp, Files, etc.) with **Merge**, **Skip Duplicates**, or **Replace All** preview.
  - Built-in **Direct Bluetooth Transfer** between paired Android phones.
  - Requires biometric/device lock verification before exporting any locked habit.
- **Strictly Offline:** Zero `INTERNET` permission in the release APK.

## Build From Source

Requires Flutter 3.x and Android SDK (minSdk 24).

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
# or universal APK:
flutter build apk --release
```

*(Note: release APKs in v1.0.0 are currently signed with the default debug keystore for personal sideloading. Configure a dedicated signing keystore in `android/app/build.gradle.kts` before distributing publicly or publishing to the Play Store.)*
