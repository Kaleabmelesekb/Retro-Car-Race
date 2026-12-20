# APEX '89 - THE ROAD NEVER ENDS.

Retro arcade racer in Godot 4.3 (GDScript, 2D renderer, segment-based pseudo-3D road). 640x360, integer scaling.
All art and audio are generated procedurally by the Python scripts in `tools/` (no external assets).

## Features
- 6 cars, 6 tracks, Arcade (APEX Cup + quick race, 8 cars, 4 AI personalities), Time Attack (ghost, splits), Endless Highway, Free Drive
- Drifting with multiplier and exit boost, near misses, overtakes, traffic
- Garage (buy cars with credits), records, stats, 15 achievements, JSON saves with backup
- Settings: volumes, fullscreen/window size, quality, steering, key rebinding, touch controls
- Keyboard (WASD/arrows, Space handbrake, Esc pause), gamepad, Android touch controls

## Android test build
GitHub Actions (`.github/workflows/android.yml`) builds a signed debug APK on every push.
Open the Actions tab, pick the latest run, download the `apex89-android-debug-apk` artifact, install the APK.

## Run / export locally
1. Open the folder in Godot 4.3 once (or `godot --headless --import`) so assets import.
2. Export presets for Android, Windows and Linux are in `export_presets.cfg`.

## Verification status (honest)
- The Android CI run imports the project and exports an APK with no script errors logged.
- The game has NOT been played or tested on a device by the author; gameplay balance, physics feel and
  UI layout are unverified. Expect bugs - please report them.
- Known limitations: no gamepad rebinding, no paint customisation, AI is simple, tracks untuned.

Regenerate assets: `python3 tools/gen_assets.py && python3 tools/gen_audio.py && python3 tools/gen_data.py`
