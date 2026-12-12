---
type: Reference
title: Platform & Build Matrix
description: Supported target platforms and their release build commands, plus the static product website.
tags: [reference, build, platforms]
timestamp: 2026-12-12T00:00:00Z
---

# Build Matrix

One Dart codebase ships to all app platforms; the platform folders contain only native
configuration.

| Platform | Status | Build Command |
|---|---|---|
| Android | Supported (min API 24, target API 36, `com.siddhu.petrollog`) | `flutter build appbundle --release` |
| iOS | Supported (iOS 15.0+, `com.siddhu.petrollog`) | `flutter build ipa --release` |
| macOS | Supported | `flutter build macos --release` |
| Web | Supported | `flutter build web --release` |
| GitHub Pages product site | Supported | Static site served from `docs/` |

# Android signing

Release builds use the upload key named in `android/key.properties` (not in git), created by
`tools/create_upload_keystore.sh`. Without it they fall back to the debug key, which Google
Play rejects.

# Development commands

```bash
flutter test              # all tests — see Testing Strategy
flutter test --coverage   # with coverage report
flutter analyze           # static analysis
dart format lib test      # format before commit
```

The public product website and store-review legal pages (privacy, support, terms,
data-control) are static HTML/CSS under `docs/`. See [Testing Strategy](/reference/testing-strategy.md).

# Citations

[1] [ARCHITECTURE.md §10](https://github.com/neotamizhan/petrol_log/blob/main/docs/ARCHITECTURE.md)
