# Offline Ludo (Flutter / Android)

A complete, ad-free, 100% offline 4-player classic Ludo game built in Flutter — no backend, no ads, and zero internet required.

## Features

- **Classic 15×15 Board:** Blue (You), Red (P2), Green (P3), and Yellow (P4) with 4 colored start squares, 4 safe star squares, directional home-lane entry arrows, colored home lanes, and center home triangles.
- **Smooth Gameplay:** Animated dice roll, step-by-step hopping token movement, active turn indicator arrows, and automatic multi-token cell offset/stacking.
- **Two Game Modes:**
  - **You vs 3 AI Bots** (deterministic priority: capture opponent → reach home → land on safe star → open token on 6 → advance furthest token).
  - **Pass & Play** for 2, 3, or 4 players on one device (2P: Blue vs Green; 3P: Blue, Red, Green).
- **1-Step Undo (Previous Move Revert):**
  - Captures a full snapshot right before each human move.
  - Restores exact board positions (including captured opponent tokens, yard unlocks, and home-entry/win updates) while keeping the exact same dice roll value (no re-roll).
  - Default **1 charge per player per match**, switchable to **1 per turn** in the bottom-left menu.
  - Strictly single-step (no chaining); disabled once the next player rolls.
  - Includes a **~2.2s grace window** with a visual countdown ring before AI rolls so you have time to tap Undo.
- **Offline Synthesized SFX:** 10 lightweight PCM `.wav` effects under `assets/sounds/` (~164 KB total), generated reproducibly with `python3 tools/generate_sounds.py` and played locally with `audioplayers` low-latency pools.
- **Local Save & Resume:** Ongoing match state, remaining Undo counts, rule settings, and sound preference persist automatically via `SharedPreferences`.

## Commands

```bash
# Regenerate bundled offline WAV sound effects
python3 tools/generate_sounds.py

# Install dependencies, analyze, and test
flutter pub get
flutter analyze
flutter test

# Build release Android APK
flutter build apk --release
```

Output APK: `build/app/outputs/flutter-apk/app-release.apk`

## CI / Release Signing

Pushing to `main` triggers [`.github/workflows/build_release_apk.yml`](.github/workflows/build_release_apk.yml), which analyzes, tests, builds the release APK, and uploads it as the `ludo-offline-release-apk` artifact.

By default, `android/app/build.gradle.kts` uses debug signing for release builds so CI succeeds without secrets. For Play Store publishing, generate a release keystore and supply `storeFile`, `storePassword`, `keyAlias`, and `keyPassword` via `android/key.properties` / GitHub Actions Secrets.
