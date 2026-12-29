# Phase 0 Research: BitTonic Eye Breaks & Trackpad Gestures

**Feature**: `001-eye-breaks-trackpad`  
**Date**: 2026-12-29

This document resolves all technical decisions for BitTonic's v1 macOS implementation and automated `.dmg` release pipeline.

---

## 1. Language, UI Framework & Modularity

- **Decision**: **Swift 5.10+** with **SwiftUI** for views/animations and **AppKit** for windowing/status-bar integration, organized into three modules inside `macos/`: `BitTonicCore` (pure Swift, zero UI/OS imports), `BitTonicPlatformMac` (macOS adapters), and `BitTonicApp` (SwiftUI/AppKit shell). Minimum target: **macOS 13.0 (Ventura)**.
- **Rationale**: Native Swift gives minimal memory/CPU footprint for a permanently running background companion, smooth 60–120 Hz ProMotion animations, first-class `SMAppService` launch-at-login support, and clean protocol boundaries that keep `BitTonicCore` unit-testable and mirrorable for future Windows/Linux ports.
- **Alternatives considered**:
  - *Electron / Tauri*: Cross-platform UI out of the box, but heavier idle memory (Electron) and awkward/fragile native integration for non-activating notch `NSPanel` overlays, `CoreAudio`, and raw multitouch trackpad events.
  - *Single monolithic Xcode target*: Faster to start, but couples timer/gesture math to AppKit and blocks headless `swift test` execution.

---

## 2. Top-Bar Popup & Notch-Friendly HUD Overlay

- **Decision**: Use a borderless, transparent, **non-activating `NSPanel`** (`styleMask: [.nonactivatingPanel, .borderless]`, `level: .statusBar` or `.floating`, `collectionBehavior: [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]`) hosting a SwiftUI `NSHostingView`. Position horizontally centered under the active or primary display's menu bar/notch using `NSScreen.safeAreaInsets.top`, `auxiliaryTopLeftArea`, and `auxiliaryTopRightArea`.
- **Rationale**: Matches macOS's native brightness/volume HUD feel, works on both notched MacBooks and external monitors, joins all Spaces, and **never steals keyboard focus** when a break popup appears while the user is coding or typing.
- **Alternatives considered**:
  - *Standard `NSWindow`*: Steals focus or triggers Space switching when shown.
  - *System Notifications (`UNUserNotificationCenter`)*: Cannot render custom animated 20-second countdown borders around the top bar or live mascot animations.
  - *`MenuBarExtra` popover*: Anchored to the status icon instead of centered under the status bar/notch, and closes automatically when clicking elsewhere.

---

## 3. Mascot & Countdown Animation Strategy

- **Decision**: Build initial animations for **Pip, Nori, Kibo, Pebble, and Sprite** as lightweight SwiftUI vector/`Canvas` components driven by a shared `MascotVisualState` (`idle`, `prompt`, `active`, `celebrate`), with a `TimelineView`/spring-animated progress ring or capsule border during the 20-second break.
- **Rationale**: Zero third-party runtime dependencies, razor-sharp at any Retina scale, small `.dmg` size, and straightforward for open-source contributors to add new mascots via PR.
- **Alternatives considered**:
  - *Bundled MP4/GIF sprites*: Larger assets, blurry scaling, awkward color theming for light/dark mode.
  - *Lottie / Rive*: Great polish option later, but adds external dependencies and binary weight before MVP validation.

---

## 4. Idle, Sleep & Screen Lock Detection

- **Decision**: Combine `CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .null)` (or specific keyboard/mouse/scroll event types) sampled once per second with `NSWorkspace` sleep/wake notifications (`willSleepNotification`, `didWakeNotification`) and distributed screen lock/unlock notifications (`com.apple.screenIsLocked`, `com.apple.screenIsUnlocked`). Detect full-screen active windows heuristically via `NSApp` / `CGWindowListCopyWindowInfo` or active display bounds check when suppression is enabled.
- **Rationale**: Accurate continuous active screen-time tracking with negligible CPU cost and **zero special permissions** required for the 20-20-20 module.
- **Alternatives considered**:
  - *Keystroke / global event tap for idle time*: Unnecessarily triggers Input Monitoring permission just to know the user is active.

---

## 5. Audio Feedback Engine

- **Decision**: Bundle short, original royalty-free chime files (`.caf` / `.m4a`) inside `BitTonicApp/Resources/Sounds/` and play via `AVAudioPlayer` (falling back to `NSSound` system chimes if custom audio is missing), respecting both the app's sound toggle/volume and system mute state.
- **Rationale**: Instant offline playback, minimal latency (<50 ms), zero network downloads, and clean open-source licensing.
- **Alternatives considered**:
  - *Streaming/downloaded sound packs*: Violates BitTonic's local-first, zero-network principle.

---

## 6. Trackpad Edge-Swipe & Double-Tap Input

- **Decision**: Abstract all raw trackpad touch input behind a `TrackpadInputProvider` protocol inside `BitTonicPlatformMac`, feeding normalized `(x, y, phase, size)` touch events into pure `BitTonicCore` classifiers (`GestureZoneClassifier`, `EdgeSwipeAccumulator`, `DoubleTapDetector`). For v1 direct `.dmg` distribution, implement the macOS provider using an isolated `MultitouchSupport.framework` binding gated strictly by active modifier keys (`Cmd + Option` by default). Include a passive hardware-presence check so mouse-only desktops run with zero errors.
- **Rationale**: Public AppKit `NSEvent` APIs do not expose absolute finger positions `(x, y)` on the trackpad surface, which are strictly required for left-edge vs. right-edge swipe zones. Isolating the private framework behind `TrackpadInputProvider` keeps `BitTonicCore` pure, testable, and future-proof (and makes swapping to a future public API or Windows Precision Touchpad adapter trivial).
- **Alternatives considered**:
  - *Public `NSEvent.addGlobalMonitorForEvents(.scrollWheel)`*: Cannot reliably distinguish whether a single finger is resting on the leftmost vs. rightmost edge of the trackpad.
  - *Accessibility-only synthetic gestures*: Insufficient fidelity for continuous edge strips.
- **Validation requirement**: During Phase 0/2 implementation spike, verify `MultitouchSupport` symbol behavior on the developer's current macOS version and document any macOS upgrade notes.

---

## 7. Modifier Gating & Shortcut Collision Prevention

- **Decision**: Monitor modifier flags (`NSEvent.addGlobalMonitorForEvents(matching: [.flagsChanged, .keyDown])`) plus local event monitoring to track exact active modifier state. Default chord is `Cmd + Option` (`[.command, .option]`). Clear/suppress pending edge gestures if non-modifier typing keys are pressed during the chord (e.g., `Cmd + Option + I`). Never swallow or block normal pointer/scroll events when the modifier chord is inactive.
- **Rationale**: Satisfies `SC-005` (0% interference when modifiers are not held) and avoids accidental brightness/volume jumps while using IDE shortcuts.
- **Alternatives considered**:
  - *Always-on edge strips*: Too many accidental palm triggers while typing or scrolling.

---

## 8. System Controls (Brightness, Volume, Mute, Media, Lock)

- **Decision**: Encapsulate system controls behind a `SystemControlProvider` protocol in `BitTonicPlatformMac`:
  - **Display Brightness**: Call `DisplayServicesSetBrightness` / `DisplayServicesGetBrightness` (with CoreDisplay fallback) for internal displays. Return a structured `.unsupportedDisplay` result on external monitors lacking native control so the HUD displays a graceful indicator instead of failing silently. External DDC/CI support is deferred to Phase 4.
  - **System Volume & Mute**: Use **CoreAudio** (`AudioObjectGetPropertyData` / `AudioObjectSetPropertyData` for `kAudioHardwareServiceDeviceProperty_VirtualMainVolume` and `kAudioDevicePropertyMute`) on the default output device.
  - **Media Play/Pause**: Emit standard NX media key event (`NX_KEYTYPE_PLAY`) via `CGEvent` / `NSEvent` system-defined event (requires Accessibility permission when posting events).
  - **Lock Screen**: Invoke `SACLockScreenImmediate` (or `pmset displaysleepnow` fallback).
- **Rationale**: Direct native APIs keep response latency well under the `100 ms` target (`SC-004`) without spawning subprocesses for every swipe tick.
- **Alternatives considered**:
  - *Shelling out to `osascript` / `brightness` CLI*: High latency (150–400 ms per step), fragile external dependencies, and jittery HUD updates.

---

## 9. Local Storage & Cross-Platform Config Schema

- **Decision**: Persist preferences as a **versioned JSON file** (`~/Library/Application Support/BitTonic/preferences.json`) modeled with `Codable` structs in `BitTonicCore` and backed by atomic writes (`schemaVersion: 1`). Keep mascot IDs, tone IDs, intervals, and gesture rule structures OS-agnostic (documented in `contracts/preferences-schema.json`).
- **Rationale**: Human-readable, easy to inspect/back up, schema-versioned for smooth upgrades, and directly reusable by a future Windows client.
- **Alternatives considered**:
  - *CoreData / SQLite*: Overkill for a small preferences document and adds unnecessary macOS-specific boilerplate.
  - *`UserDefaults` alone*: Harder for users to inspect, version, or share across future platforms.

---

## 10. Permissions & Privacy Model

- **Decision**: Request **zero permissions** at launch. Only guide users through macOS **Input Monitoring** and/or **Accessibility** permissions when they actively enable the Trackpad Customizer (or bind actions requiring synthetic key events). Use `AXIsProcessTrusted()` and `CGPreflightListenEventAccess()` for passive checks, with deep links to the corresponding System Settings Privacy panes. Zero network requests, zero analytics, zero accounts.
- **Rationale**: Protects trust with privacy-conscious open-source users and guarantees 20-20-20 eye breaks remain 100% usable even if trackpad permissions are declined (`SC-006`).
- **Alternatives considered**:
  - *Prompting for Accessibility on first launch*: High abandonment rate and scary for users who only want 20-20-20 eye breaks.

---

## 11. Build, Testing & `.dmg` Release Pipeline

- **Decision**:
  - **Unit Tests**: `XCTest` (or Swift Testing) in `macos/Tests/BitTonicCoreTests/` testing timer state transitions, idle/sleep resets, mascot/tone registries, HUD priority arbitration, edge-zone classification, swipe deadzone/sensitivity math, and double-tap detection.
  - **Release Packaging**: Automated GitHub Actions workflow (`.github/workflows/release.yml`) triggered on `v*.*.*` tags (plus manual `workflow_dispatch`), calling `scripts/build-dmg.sh` to package `BitTonic-<version>-macOS.dmg` (drag-and-drop `/Applications` symlink, `create-dmg` styling with `hdiutil` fallback) and `BitTonic-<version>-macOS.dmg.sha256`.
  - **Signing Strategy**: Ad-hoc signed by default for frictionless open-source releases; automatically switches to Developer ID signing + `notarytool` notarization + `stapler` stapling when Apple secrets are configured in GitHub repository secrets.
- **Rationale**: Already scaffolded in the repository and satisfies `FR-019` / `SC-009` with zero manual release steps.
- **Alternatives considered**:
  - *Mac App Store only*: Sandbox restrictions block the Trackpad Customizer's raw edge-gesture and global modifier capabilities.
  - *Manual `.dmg` uploads*: Error-prone and inconsistent across releases.
