# Implementation Plan: BitTonic Eye Breaks & Trackpad Gestures

**Branch**: `001-eye-breaks-trackpad` | **Date**: 2026-12-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-eye-breaks-trackpad/spec.md`

## Summary

BitTonic is an open-source, local-first macOS desk companion (built with future Windows expansion in mind) combining:
1. **20-20-20 Eye-Break Companion** — continuous active screen-time tracker with a cute, non-focus-stealing top-bar HUD below the status bar/notch, selectable desk-buddy mascots (`Pip`, `Nori`, `Kibo`, `Pebble`, `Sprite`), selectable reminder tones (`Gentle`, `Playful`, `Coach`, `Minimal`), a Play-triggered 20-second animated countdown, completion chime, and celebration animation.
2. **Developer Trackpad Customizer** — modifier-gated (`Cmd + Option`) left-edge swipe for brightness, right-edge swipe for volume, and configurable double-tap slots (Action X / Action Y), isolated behind swappable platform input/control protocols.
3. **Automated `.dmg` Release System** — GitHub Actions workflow (`.github/workflows/release.yml`) and `scripts/build-dmg.sh` producing versioned drag-and-drop `.dmg` installers and SHA-256 checksums for GitHub Releases, with optional Apple Developer ID signing and notarization.

## Technical Context

**Language/Version**: Swift 5.10+ (macOS app, core logic, and unit tests); Bash for release packaging  
**Primary Dependencies**: SwiftUI, AppKit (`NSPanel`, `NSStatusItem`, `NSWorkspace`), `AVFoundation`/`NSSound`, `CoreAudio`, `CoreGraphics` (`CGEventSource`), `ServiceManagement` (`SMAppService`), isolated `MultitouchSupport` / `DisplayServices` bridges inside `BitTonicPlatformMac` only (zero third-party runtime packages for MVP)  
**Storage**: Versioned local JSON file at `~/Library/Application Support/BitTonic/preferences.json` (`Codable`, atomic writes, `schemaVersion: 1`)  
**Testing**: `XCTest` / Swift Testing via `swift test --package-path macos` covering pure `BitTonicCore` logic + manual E2E checks in [quickstart.md](quickstart.md)  
**Target Platform**: macOS 13.0 (Ventura)+, Apple Silicon & Intel (`arm64` + `x86_64` Universal Binary); architecture kept portable for future Windows client  
**Project Type**: Native desktop menu-bar application + modular core library + GitHub Actions `.dmg` release pipeline  
**Performance Goals**: Idle CPU < 1%; HUD feedback & trackpad brightness/volume updates < 100 ms (`SC-004`); break prompt accuracy within ±2 s (`SC-002`); smooth 60+ fps top-bar animations  
**Constraints**: Zero accounts, zero telemetry, zero outbound network requests (`SC-007`); non-activating HUD must never steal keyboard focus; 0% trackpad interference when modifier keys are not held (`SC-005`); 20-20-20 module requires zero OS permissions (`SC-006`)  
**Scale/Scope**: Single-user local desktop utility; 5 built-in mascots, 4 reminder tones, 2 core modules (Eye Breaks + Trackpad Customizer), 5 default trackpad gesture rules, versioned `.dmg` releases

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> **Note**: `.specify/memory/constitution.md` currently contains the default Spec Kit placeholder template (no project-specific principles ratified yet). Planning therefore applies the repository's documented open-source engineering principles from `README.md` as baseline gates:

| Gate | Status | Notes |
| :--- | :--- | :--- |
| **Local-first & zero telemetry** | PASS | JSON file storage only; zero analytics or network dependencies |
| **Modular separation (`BitTonicCore` vs platform)** | PASS | Zero AppKit/macOS imports in `BitTonicCore`; all OS APIs behind protocols in [contracts/core-protocols.md](contracts/core-protocols.md) |
| **Testability of core domain logic** | PASS | Timer state machine, idle reset, HUD priority queue, and gesture zone/double-tap math are pure Swift with headless `swift test` coverage |
| **Non-intrusive & permission-safe** | PASS | Non-activating `NSPanel`; eye breaks require zero OS permissions; trackpad permissions requested only when user enables the module |
| **Reproducible `.dmg` release pipeline** | PASS | Already scaffolded in `.github/workflows/release.yml` + `scripts/build-dmg.sh` |

**Post-Design Re-check**: All gates pass cleanly after Phase 1 design (`data-model.md`, `contracts/*`, `quickstart.md`).

## Project Structure

### Documentation (this feature)

```text
specs/001-eye-breaks-trackpad/
├── plan.md                              # This file (/speckit-plan output)
├── research.md                          # Phase 0 technical decisions & trade-offs
├── data-model.md                        # Phase 1 domain entities & state machine
├── quickstart.md                        # Phase 1 runnable validation scenarios
├── contracts/
│   ├── core-protocols.md                # BitTonicCore ↔ platform adapter contracts
│   ├── preferences-schema.json          # Cross-platform versioned JSON schema
│   └── release-contract.md              # Automated .dmg release pipeline contract
├── checklists/
│   └── requirements.md                  # Spec Kit validation checklist
└── tasks.md                             # Phase 2 output (/speckit-tasks — not created yet)
```

### Source Code (repository root)

```text
BitTonic/
├── README.md
├── LICENSE                              # To add (MIT recommended) before public push
├── .github/
│   └── workflows/
│       └── release.yml                  # Automated tag-driven macOS .dmg build & release
├── scripts/
│   └── build-dmg.sh                     # Drag-and-drop .dmg + SHA-256 packager
├── specs/
│   └── 001-eye-breaks-trackpad/         # Spec Kit artifacts (see above)
└── macos/                               # To be scaffolded in /speckit-implement
    ├── Package.swift                    # Defines BitTonicCore, BitTonicPlatformMac, BitTonicApp, BitTonicCoreTests
    ├── Info.plist                       # App bundle metadata (LSUIElement=true menu-bar app)
    ├── Sources/
    │   ├── BitTonicCore/                # Pure Swift (zero AppKit/UI imports)
    │   │   ├── Models/                  # UserPreferences, MascotProfile, ReminderTone, BreakSession, GestureRule, HUDState
    │   │   ├── EyeBreak/                # EyeBreakEngine, MascotRegistry, ToneRegistry
    │   │   ├── Gestures/                # GestureZoneClassifier, EdgeSwipeAccumulator, DoubleTapDetector, GestureRecognizer
    │   │   ├── HUD/                     # HUDCoordinator (priority queue & arbitration)
    │   │   └── Storage/                 # JSONPreferencesStore (schema v1, atomic writes)
    │   ├── BitTonicPlatformMac/         # macOS adapters implementing core-protocols.md
    │   │   ├── IdleMonitor.swift        # CGEventSource + NSWorkspace + lock/unlock + fullscreen detection
    │   │   ├── TrackpadEngine.swift     # Isolated MultitouchSupport reader behind TrackpadInputProviderProtocol
    │   │   ├── ModifierMonitor.swift    # NSEvent global/local flagsChanged + typing-collision guard
    │   │   ├── DisplayBrightness.swift  # DisplayServices / CoreDisplay bridge + unsupported-display result
    │   │   ├── SystemAudio.swift        # CoreAudio default output volume & mute
    │   │   ├── SystemActions.swift      # Media play/pause, lock screen dispatcher
    │   │   ├── SoundPlayer.swift        # AVAudioPlayer / NSSound chime playback
    │   │   └── PermissionsManager.swift # Passive checks + System Settings deep links
    │   └── BitTonicApp/                 # SwiftUI + AppKit desktop shell
    │       ├── BitTonicApp.swift        # Entry point, lifecycle, SMAppService login item
    │       ├── AppCoordinator.swift     # Wires Core + Platform + UI together
    │       ├── Onboarding/              # First-launch mascot & tone selection views
    │       ├── HUD/                     # Non-activating NSPanel, notch geometry, mascot/countdown/meter views
    │       ├── MenuBar/                 # NSStatusItem menu & live remaining time
    │       ├── Preferences/             # General, Eye Breaks, Mascots & Tones, Trackpad, Permissions
    │       └── Resources/               # Mascot visuals (Pip, Nori, Kibo, Pebble, Sprite) & bundled chimes
    └── Tests/
        └── BitTonicCoreTests/           # Unit tests for timer, idle/sleep, HUD priority, gesture math, storage
```

**Structure Decision**: A single Swift package (`macos/Package.swift`) with three library/executable targets (`BitTonicCore`, `BitTonicPlatformMac`, `BitTonicApp`) plus `BitTonicCoreTests`. This works natively with the existing `.github/workflows/release.yml` (SwiftPM mode), keeps Xcode optional for contributors, enforces a strict boundary around macOS-specific/private frameworks, and keeps future `windows/` parity clean.

## Phase Breakdown (for `/speckit-tasks`)

1. **Setup & Technical Spike**: Add `LICENSE`/`.gitignore`, scaffold `macos/Package.swift` + minimal `BitTonicApp` menu-bar shell; spike non-activating notch `NSPanel` positioning and `MultitouchSupport` availability on target macOS.
2. **Core Domain & Unit Tests (`BitTonicCore`)**: Implement models, `JSONPreferencesStore`, `MascotRegistry` (5 mascots), `ToneRegistry` (4 tones), `EyeBreakEngine`, `HUDCoordinator`, and `GestureRecognizer` with full `BitTonicCoreTests`.
3. **20-20-20 MVP (`BitTonicPlatformMac` + `BitTonicApp`)**: `IdleMonitor`, `SoundPlayer`, `NSStatusItem` menu, `NSPanel` top-bar HUD, 5 mascot animations, countdown/celebration flow, Onboarding, and Eye-Break Preferences.
4. **Trackpad Customizer**: `ModifierMonitor`, `TrackpadEngine`, `DisplayBrightness`, `SystemAudio`, `SystemActions`, `PermissionsManager`, brightness/volume HUD meters, double-tap Action X/Y bindings, and visual Trackpad Preferences.
5. **Polish, CI & Release**: PR test workflow, full [quickstart.md](quickstart.md) verification, README polish, and first tagged `.dmg` release (`v0.1.0`) via `.github/workflows/release.yml`.

## Complexity Tracking

No Constitution Check violations. Keeping `BitTonicCore`, `BitTonicPlatformMac`, and `BitTonicApp` as separate SwiftPM targets is the simplest structure that guarantees:
- Headless unit testing without UI or permissions
- Isolation of private macOS trackpad/brightness bindings
- Direct compatibility with future cross-platform ports (Windows/Linux)
