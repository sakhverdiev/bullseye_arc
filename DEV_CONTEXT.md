# Bullseye Arc — Dev Context & Handoff Notes

Read this file at the start of a new chat to immediately pick up where we left off.

## 1. User Preferences & Communication
- **Chat Language:** Always reply to the user in **concise Turkish**.
- **In-Game UI Language:** Keep all in-game UI text in **English**.
- **Git / GitHub:** User prefers not to deal with Git CLI manually — handle `git add` / `git commit` / `git push` directly from here when deploying updates.

## 2. Project Summary (`v1.0.0+1`)
- **App:** `Bullseye Arc` — 2D side-view neon arcade dart game built with **Flutter 3.50.3 (Dart 3.14.3)** + **Flame**.
- **Bundle / Application ID:** `com.bullseyearc.bullseyeArc`
- **Shipped v1.0.0 Features:**
  - Ballistic dart physics, 3D perspective dartboard, curved `HOLD` power gauge next to dart, dynamic zoom camera, responsive 9:16 mobile framing.
  - 2-layer parallax mountains/city, smooth Day → Sunset → Night cycle + manual `AUTO`/`DAY`/`NIGHT` HUD toggle.
  - Moving neon barrier (pierced & shattered during 3-bullseye Fire Mode) + floating Bonus Ring (+10 Gold).
  - Classic & 60s Time Attack modes, 6 procedural WAV SFX (`assets/audio/`), Shop (5 procedural dart styles + 4 trail colors), 3-slot Mini Missions (+50 Gold), 7-day Daily Login Reward, Lifetime Stats overlay, Pause menu + lifecycle auto-pause + `PopScope`, About/Privacy modal + local reset, first-throw Tutorial hint, store-safe Gold Continue (`30 GOLD`, `ENABLE_ADS=false`).
  - Procedural `1024×1024` icons & dark `#0F172A` splash screens for Android, iOS (15 opaque RGB icons), and Web PWA.
  - Verified baseline: `flutter analyze` → `No issues found!`, `flutter test` → `36/36` passing.
- **Flutter 3.50 Convention:** Always import `package:material_ui/material_ui.dart` instead of deprecated `package:flutter/material.dart`.

## 3. Local Windows Toolchain (Portable — No Android Studio)
All tools are installed locally and on the user's `PATH`:
- **MinGit:** `%USERPROFILE%\tools\MinGit\cmd` (includes `git-credential-manager.exe` 3.1.0, already signed in to GitHub)
- **Flutter SDK 3.50.3:** `%USERPROFILE%\flutter\bin`
- **OpenJDK 21 (`JAVA_HOME`):** `%USERPROFILE%\tools\jdk-21`
- **Android SDK (`ANDROID_HOME` / `ANDROID_SDK_ROOT`):** `%USERPROFILE%\AppData\Local\Android\Sdk`
- **Sandbox Note:** On Windows, `git`, `flutter`, and `dart` commands require `BypassSandbox: true`.

## 4. Release & Distribution Pipeline
- **GitHub Repo:** `https://github.com/sakhverdiev/bullseye_arc` (`main` branch, Public).
- **iOS (No Mac — GitHub Actions + Sideloadly):**
  - Workflow: `.github/workflows/build_ios_ipa.yml` runs on `macos-latest` on every push to `main` (or manual `workflow_dispatch`), executes `flutter test` + `flutter build ios --release --no-codesign`, packages `Payload/Runner.app` into `BullseyeArc-v1.0.0-unsigned.ipa`, and uploads artifact **`BullseyeArc-iOS-Unsigned-IPA`**.
  - User installs the `.ipa` on their iPhone via Windows **Sideloadly** (free Apple ID, 7-day re-sign; iPhone Developer Mode & Trust Developer are already configured).
  - When bumping versions (e.g. `v1.1.0`), update `pubspec.yaml` (`version:`) and the IPA filename in `.github/workflows/build_ios_ipa.yml`.
  - For docs-only commits where an iOS rebuild is unnecessary, include `[skip ci]` in the commit message.
- **Android (Local Signed Release):**
  - Signing files `android/upload-keystore.jks` and `android/key.properties` exist locally and are **gitignored** — **NEVER commit or push them**.
  - Built v1.0.0 outputs live in `..\release\` (`BullseyeArc-v1.0.0-release.apk` and `BullseyeArc-v1.0.0-playstore.aab`).
- **Web / PWA:**
  - `flutter build web --release` (`web/index.html` includes iOS Safari standalone & `-webkit-touch-callout: none` polish).
