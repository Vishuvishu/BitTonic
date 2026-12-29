# Quickstart Validation Guide: BitTonic Eye Breaks & Trackpad Gestures

**Feature**: `001-eye-breaks-trackpad`  
**Related docs**: [plan.md](plan.md) · [data-model.md](data-model.md) · [contracts/core-protocols.md](contracts/core-protocols.md) · [contracts/release-contract.md](contracts/release-contract.md)

Use this guide once the `macos/` scaffold is implemented (during `/speckit-implement`) to verify every user story and release requirement end-to-end.

---

## Prerequisites

- macOS 13.0 (Ventura) or newer (MacBook with built-in trackpad recommended for Trackpad Customizer tests)
- Xcode 15+ (with Command Line Tools)
- Optional: `brew install create-dmg` for styled `.dmg` window previews

---

## 1. Automated Core Unit Tests

Verify pure domain logic (`EyeBreakEngine`, `MascotRegistry`, `ToneRegistry`, `HUDCoordinator`, `GestureZoneClassifier`, `EdgeSwipeAccumulator`, `DoubleTapDetector`):

```bash
swift test --package-path macos
```

**Expected outcome**: All unit tests pass without requiring GUI, permissions, or trackpad hardware.

---

## 2. Run the macOS App

Open `macos/BitTonic.xcodeproj` in Xcode (or build/run via SwiftPM) and launch **BitTonic**.

---

## 3. End-to-End Validation Scenarios

### Scenario A — Onboarding & Persistence (US1)
1. Delete existing preferences (if any): `rm -f ~/Library/Application\ Support/BitTonic/preferences.json`.
2. Launch BitTonic.
3. Confirm all 5 mascots (**Pip**, **Nori**, **Kibo**, **Pebble**, **Sprite**) and all 4 tones (**Gentle**, **Playful**, **Coach**, **Minimal**) are selectable with previews.
4. Pick a mascot and tone and finish onboarding.
5. Quit and relaunch BitTonic.

**Expected**: Onboarding does not repeat; chosen mascot and tone persist in `preferences.json` (matching [contracts/preferences-schema.json](contracts/preferences-schema.json)).

### Scenario B — 20-20-20 Top-Bar HUD Flow (US2)
1. Set `workIntervalSeconds` to `60` (or trigger **Start Break Now** from menu bar).
2. Keep focus in a text editor or terminal.
3. Confirm a compact popup drops below the top status bar showing your selected mascot, tone message, **Play**, **Snooze**, and **Skip** without stealing keyboard focus.
4. Click **Play**.
5. Observe the 20-second animation around the top bar and countdown readout.
6. Wait for `0s`.

**Expected**: Completion chime plays (when sound enabled), celebratory animation plays (~1.5s), popup collapses smoothly, and a fresh work cycle restarts automatically. Verify **Snooze**, **Skip**, and **idle reset** (sleep/lock or idle > threshold) also behave cleanly.

### Scenario C — Trackpad Edge Gestures: Brightness & Volume (US3)
1. Enable **Trackpad Customizer** in Preferences and grant required macOS permissions when guided.
2. Hold `Cmd + Option` and swipe vertically along the **leftmost** trackpad edge.
3. Hold `Cmd + Option` and swipe vertically along the **rightmost** trackpad edge.
4. Release `Cmd + Option` and use the left/right edges normally for scrolling and cursor movement.

**Expected**: Left edge smoothly adjusts display brightness with a top-bar brightness meter; right edge smoothly adjusts volume with a top-bar volume meter; normal trackpad usage with modifiers released has zero interference.

### Scenario D — Double-Tap Action X / Action Y (US4)
1. Bind left-edge double-tap to **Mute/Unmute** and right-edge double-tap to **Start Eye Break Now**.
2. Hold `Cmd + Option` and double-tap left edge → verify audio toggles mute with top-bar confirmation chip.
3. Hold `Cmd + Option` and double-tap right edge → verify eye-break prompt appears immediately.
4. Press `Cmd + Option + I` while lightly resting a palm on the trackpad → verify no misfire.

**Expected**: Each double-tap fires once per gesture with zero unintended shortcut collisions.

### Scenario E — Permission Fallback & Privacy Check (US5)
1. Revoke BitTonic's Input Monitoring / Accessibility permission in System Settings.
2. Relaunch BitTonic and trigger **Start Break Now** from the menu bar.
3. Verify zero outbound network activity during normal use (e.g., via Activity Monitor / firewall monitor).

**Expected**: Trackpad module shows clear permission guidance while 100% of 20-20-20 eye-break features continue working with zero crashes and zero network calls.

---

## 4. Validate `.dmg` Release Packaging

Local packaging test:

```bash
chmod +x scripts/build-dmg.sh
bash scripts/build-dmg.sh --app <path/to/BitTonic.app> --version 0.1.0 --out dist
(cd dist && shasum -a 256 -c BitTonic-0.1.0-macOS.dmg.sha256)
```

**Expected**:
- `dist/BitTonic-0.1.0-macOS.dmg` mounts cleanly with `BitTonic.app` and an `/Applications` link.
- Checksum verification prints `BitTonic-0.1.0-macOS.dmg: OK`.
- GitHub Actions dry run (`Actions → Release macOS DMG → Run workflow` with `skip_release: true`) produces the same artifacts on `macos-latest`.
