# Google Play Release Plan

**Goal:** Ship Vehicle Logbook 1.0.0 (13) to Google Play.

**Context:** Personal developer account, so production access needs a closed test
with at least 12 testers opted in for at least 14 days.

## Decisions

| Topic | Choice | Why / alternative rejected |
|---|---|---|
| Application ID | `com.siddhu.petrollog` | Matches iOS. Permanent after first upload. |
| Font | Bundle Space Grotesk Regular, disable runtime fetching | Adding `INTERNET` would contradict the offline privacy policy. |
| Signing | Upload key created by the owner; Play App Signing | Password never leaves the owner. |
| First upload | Manual in Play Console | CI automation not worth it for a first launch. |

## Tasks

- [ ] Font: `test/theme/app_theme_font_test.dart` (red), then `assets/fonts/SpaceGrotesk-Regular.ttf`, `pubspec.yaml`, `lib/main.dart`
- [ ] App ID: `android/app/build.gradle.kts`, move `MainActivity.kt`
- [ ] Signing: `android/key.properties` (ignored) read by Gradle; `tools/create_upload_keystore.sh`
- [ ] Adaptive icon: generator function in `tools/generate_app_store_assets.py`
- [ ] Docs: `docs/ARCHITECTURE.md`, `okf/`
- [ ] Verify: `flutter test`, `flutter analyze`, `flutter build appbundle --release`, run on emulator offline
- [ ] Store assets: `output/play_store/` (icon, feature graphic, screenshots, listing text)
- [ ] Play Console: create app, forms, internal test, closed test, production application
