# Tasks: BitTonic Eye Breaks & Trackpad Gestures

**Input**: Design documents from `/specs/001-eye-breaks-trackpad/`  
**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/core-protocols.md](contracts/core-protocols.md), [contracts/preferences-schema.json](contracts/preferences-schema.json), [contracts/release-contract.md](contracts/release-contract.md), [quickstart.md](quickstart.md)

**Tests**: Focused headless unit tests in `macos/Tests/BitTonicCoreTests/` are included for pure domain logic (`BitTonicCore`) as specified in `plan.md` (`swift test --package-path macos`).

**Organization**: Tasks are grouped by user story in priority order (`US1`–`US5`) so each story is independently implementable and testable.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story label (`[US1]`, `[US2]`, `[US3]`, `[US4]`, `[US5]`) — used in Phases 3–7 only
- Every task includes exact repository-relative file paths

## Path Conventions

- Core pure-Swift library: `macos/Sources/BitTonicCore/`
- macOS platform adapters: `macos/Sources/BitTonicPlatformMac/`
- SwiftUI + AppKit desktop app: `macos/Sources/BitTonicApp/`
- Unit tests: `macos/Tests/BitTonicCoreTests/`
- Release & CI scripts: `.github/workflows/`, `scripts/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Repository hygiene, open-source essentials, and initial Swift Package scaffold for BitTonic on macOS 13+.

- [X] T001 [P] Add MIT open-source license in `LICENSE` and Swift/macOS/dist ignore rules in `.gitignore`
- [ ] T002 [P] Mark `scripts/build-dmg.sh` executable and verify local CLI usage flags (`--app`, `--version`, `--name`, `--out`) in `scripts/build-dmg.sh`
- [X] T003 Create Swift 5.10+ package manifest defining targets `BitTonicCore`, `BitTonicPlatformMac`, `BitTonicApp`, and `BitTonicCoreTests` with minimum platform `.macOS(.v13)` in `macos/Package.swift`
- [X] T004 [P] Create macOS app bundle metadata with `LSUIElement = true`, bundle ID `dev.bittonic.app`, version placeholders, and usage metadata in `macos/Info.plist`
- [X] T005 [P] Add GitHub Actions PR/push CI workflow running `swift test --package-path macos` on `macos-latest` in `.github/workflows/ci.yml`
- [X] T006 [P] Create minimal app entry point shell compiling cleanly under SwiftPM in `macos/Sources/BitTonicApp/BitTonicApp.swift`

**Checkpoint**: `swift build --package-path macos` and `swift test --package-path macos` succeed on a clean checkout.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared domain models, cross-platform JSON preferences storage, protocol boundaries, and HUD priority coordinator required before all user stories.

**⚠️ CRITICAL**: Complete this phase before starting User Story phases (`US1`–`US5`).

- [X] T007 [P] Create core IDs, enums, and value types (`MascotID`: `pip|nori|kibo|pebble|sprite`, `ToneID`: `gentle|playful|coach|minimal`, `DistanceUnit`: `feet|meters`, `ModifierKey`: `command|option|control|shift`, `GestureTrigger`, `TrackpadAction`, `PermissionStatus`, `ControlResult`) in `macos/Sources/BitTonicCore/Models/CoreTypes.swift`
- [X] T008 [P] Create `UserPreferences`, `EyeBreakConfig` (`workIntervalSeconds` default `1200` range `60...7200`, `breakDurationSeconds` default `20` range `5...120`, `idleResetSeconds` default `300` range `30...1800`, `snoozeDurationSeconds` default `180` range `60...900`, `soundVolume` range `0.0...1.0`), `TrackpadConfig` (`enabled` default `false`, `modifierChord` default `["command", "option"]`, `edgeZoneWidth` default `0.18` range `0.08...0.30`, `swipeSensitivity` default `1.0` range `0.4...2.5`), and `TrackpadGestureRule` (5 default rules) matching `contracts/preferences-schema.json` in `macos/Sources/BitTonicCore/Models/UserPreferences.swift`
- [X] T009 [P] Define pure domain/platform protocols (`PreferencesStoreProtocol`, `EyeBreakEngineProtocol`, `HUDCoordinatorProtocol`, `TrackpadInputProviderProtocol`, `GestureRecognizerProtocol`, `SystemControlProviderProtocol`, `IdleMonitorProviderProtocol`, `SoundPlayerProviderProtocol`, `PermissionsProviderProtocol`) matching `contracts/core-protocols.md` in `macos/Sources/BitTonicCore/Contracts/Protocols.swift`
- [X] T010 [P] Create `HUDState` enum (`hidden`, `meter`, `actionToast`, `eyeBreakPrompt`, `eyeBreakCountdown`, `eyeBreakCelebrate`) and priority arbitration constants in `macos/Sources/BitTonicCore/Models/HUDState.swift`
- [X] T011 Implement atomic `JSONPreferencesStore` (`schemaVersion = 1`, safe fallback on corrupt JSON, path `~/Library/Application Support/BitTonic/preferences.json`, range clamping) in `macos/Sources/BitTonicCore/Storage/JSONPreferencesStore.swift` (depends on T008, T009)
- [X] T012 Implement `HUDCoordinator` priority arbitration (`eyeBreakCountdown`/`eyeBreakCelebrate` priority `4`, `meter`/`actionToast` priority `3` auto-hide `1.2s`, `eyeBreakPrompt` priority `2`, `hidden` priority `0`, restoring prompt after transient feedback) in `macos/Sources/BitTonicCore/HUD/HUDCoordinator.swift` (depends on T009, T010)
- [X] T013 [P] Add unit tests for `JSONPreferencesStore` (defaults, round-trip persistence, corrupt JSON recovery, schema v1 validation) and `HUDCoordinator` (priority override & prompt restoration) in `macos/Tests/BitTonicCoreTests/FoundationTests.swift` (depends on T011, T012)
- [X] T014 Create `AppCoordinator` skeleton wiring `JSONPreferencesStore` and `HUDCoordinator` into the SwiftUI app lifecycle in `macos/Sources/BitTonicApp/AppCoordinator.swift` (depends on T006, T011, T012)

**Checkpoint**: Foundation compiles, `FoundationTests` pass, and preferences load/save cleanly with zero AppKit imports inside `BitTonicCore`.

---

## Phase 3: User Story 1 - First-Launch Onboarding with Mascot & Tone Selection (Priority: P1)

**Goal**: First-time users choose one of the five desk buddies (**Pip**, **Nori**, **Kibo**, **Pebble**, **Sprite**) and a reminder tone (**Gentle**, **Playful**, **Coach**, **Minimal**), preview sample messages, and persist selections across restarts.

**Independent Test**: Delete `preferences.json`, launch BitTonic, pick a mascot and tone during onboarding, complete onboarding, relaunch, and confirm onboarding does not repeat and both selections persist (and remain editable in Preferences).

- [X] T015 [P] [US1] Create `MascotProfile` model and built-in `MascotRegistry` with all 5 desk buddies (`pip`, `nori`, `kibo`, `pebble`, `sprite`), taglines, `defaultSoundId`, `accentColorHex`, and `supportedStates` (`idle`, `prompt`, `active`, `celebrate`) in `macos/Sources/BitTonicCore/EyeBreak/MascotRegistry.swift`
- [X] T016 [P] [US1] Create `ReminderTone` model and built-in `ToneRegistry` with 4 tones (`gentle`, `playful`, `coach`, `minimal`), varied `promptTemplates` supporting `{distance}` and `{duration}` tokens, and `completionTemplates` in `macos/Sources/BitTonicCore/EyeBreak/ToneRegistry.swift`
- [X] T017 [P] [US1] Add unit tests verifying all 5 mascots, all 4 tones, template token substitution (`20 ft` / `6 m`, `20s`), and non-empty message lists in `macos/Tests/BitTonicCoreTests/RegistryTests.swift` (depends on T015, T016)
- [X] T018 [P] [US1] Build reusable SwiftUI vector/`Canvas` mascot views supporting `idle`, `prompt`, `active`, and `celebrate` states for **Pip**, **Nori**, **Kibo**, **Pebble**, and **Sprite** in `macos/Sources/BitTonicApp/HUD/MascotView.swift`
- [X] T019 [US1] Build first-launch `OnboardingView` (mascot picker cards, live tone message previewer, "Start BitTonic" action setting `onboardingCompleted = true` and saving preferences) in `macos/Sources/BitTonicApp/Onboarding/OnboardingView.swift` (depends on T015, T016, T018)
- [X] T020 [US1] Build Preferences tab for switching Mascot & Tone anytime without repeating onboarding in `macos/Sources/BitTonicApp/Preferences/MascotPreferencesView.swift` (depends on T015, T016, T018)
- [X] T021 [US1] Wire first-launch onboarding window check (`!preferences.onboardingCompleted`) and live mascot/tone updates into `macos/Sources/BitTonicApp/AppCoordinator.swift` (depends on T014, T019, T020)

**Checkpoint**: User Story 1 works standalone — fresh launch opens onboarding, selections persist in `preferences.json`, and mascots/tones are switchable anytime.

---

## Phase 4: User Story 2 - 20-20-20 Eye-Break Top-Bar Popup & Animated Countdown (Priority: P1) 🎯 MVP

**Goal**: Track continuous active screen time (pausing/resetting on idle, sleep, or lock), drop a cute non-focus-stealing popup below the top status bar every 20 minutes, run a Play-triggered 20-second animated countdown around the top bar, play a completion chime and celebration animation, and restart the next cycle.

**Independent Test**: Lower `workIntervalSeconds` to `60` (or trigger Start Break Now), confirm the popup appears below the status bar without stealing keyboard focus, click Play, observe the 20s animated countdown and completion sound/celebration, and verify Snooze, Skip, and idle/sleep reset behavior.

### Core Engine & Tests

- [X] T022 [P] [US2] Create `BreakSession` runtime model and `BreakPhase` enum (`working`, `idle`, `paused`, `prompting`, `snoozed`, `breaking`, `celebrating`) in `macos/Sources/BitTonicCore/Models/BreakSession.swift`
- [X] T023 [US2] Implement `EyeBreakEngine` state machine (1s `tick`, idle reset at `idleResetSeconds`, sleep/lock & wake/unlock handling, guarded `playBreak` preventing double starts, `startBreakNow`, `snoozeBreak`, `skipBreak`, `setPaused`, `breaksCompletedToday` midnight reset, full-screen suppression handling) in `macos/Sources/BitTonicCore/EyeBreak/EyeBreakEngine.swift` (depends on T009, T015, T016, T022)
- [X] T024 [P] [US2] Add unit tests covering full `working → prompting → breaking → celebrating → working` flow, duplicate Play click guard, Snooze expiration, Skip reset, idle reset, sleep/wake duration reset, and midnight counter reset in `macos/Tests/BitTonicCoreTests/EyeBreakEngineTests.swift` (depends on T023)

### macOS Platform Adapters

- [X] T025 [P] [US2] Implement `IdleMonitor` using `CGEventSource.secondsSinceLastEventType`, `NSWorkspace` sleep/wake notifications, screen lock/unlock distributed notifications, and heuristic full-screen frontmost detection in `macos/Sources/BitTonicPlatformMac/IdleMonitor.swift`
- [ ] T026 [P] [US2] Add original lightweight bundled chime audio assets (`.caf`/`.m4a`, e.g., `chime_soft`, `chime_sparkle`, `chime_bell`, `chime_minimal`) in `macos/Sources/BitTonicApp/Resources/Sounds/`
- [X] T027 [P] [US2] Implement `SoundPlayer` using `AVAudioPlayer` with `NSSound` fallback, honoring `soundEnabled` and `soundVolume` (`0.0...1.0`) safely with no-op on missing file in `macos/Sources/BitTonicPlatformMac/SoundPlayer.swift` (depends on T026)

### Top-Bar HUD Panel, Animations & Preferences

- [X] T028 [US2] Implement non-activating, borderless, floating `HUDPanelController` (`NSPanel` joining all Spaces, `fullScreenAuxiliary`, centered below active/primary display status bar and MacBook notch using `NSScreen.safeAreaInsets.top` / `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`) in `macos/Sources/BitTonicApp/HUD/HUDPanelController.swift`
- [X] T029 [US2] Build `HUDContainerView` rendering `eyeBreakPrompt` (mascot + tone message + **Play**, **Snooze**, **Skip**), `eyeBreakCountdown` (20s animated perimeter progress bar/glow + mascot animation + remaining seconds), and `eyeBreakCelebrate` (sparkle/hop celebration for ~1.5s) in `macos/Sources/BitTonicApp/HUD/HUDContainerView.swift` (depends on T010, T018, T028)
- [X] T030 [P] [US2] Build Eye Breaks preferences view (enable/disable toggle, work interval, break duration, idle reset, snooze duration, feet/meters units, sound toggle/picker/volume, preview sound button, full-screen suppression toggle) in `macos/Sources/BitTonicApp/Preferences/EyeBreakPreferencesView.swift` (depends on T008, T027)
- [X] T031 [US2] Wire 1-second timer scheduler, `IdleMonitor`, `EyeBreakEngine`, `SoundPlayer`, `HUDCoordinator`, and `HUDPanelController` together inside `macos/Sources/BitTonicApp/AppCoordinator.swift` (depends on T021, T023, T025, T027, T028, T029)

**Checkpoint**: MVP Complete (`US1` + `US2`)! BitTonic delivers the full 20-20-20 eye-break companion experience end-to-end with zero OS permissions required.

---

## Phase 5: User Story 3 - Modifier-Activated Trackpad Edge Gestures (Brightness & Volume) (Priority: P2)

**Goal**: While holding `Cmd + Option` (configurable), swiping vertically on the leftmost trackpad edge smoothly adjusts display brightness and on the rightmost edge adjusts system volume, showing sleek top-bar meter HUD feedback — with 0% interference when modifiers are released.

**Independent Test**: Enable Trackpad Customizer with permissions granted, hold `Cmd + Option`, swipe up/down on left edge (brightness changes + top-bar meter), repeat on right edge (volume changes + top-bar meter), release modifiers and verify normal scrolling/pointer use is completely unaffected.

### Pure Gesture Pipeline & Tests

- [X] T032 [P] [US3] Implement `TouchFrame` / `TouchContact` / `RecognizedGesture` models and `GestureZoneClassifier` (left edge `0.0...edgeZoneWidth`, right edge `(1.0 - edgeZoneWidth)...1.0`, center remainder) in `macos/Sources/BitTonicCore/Gestures/GestureZoneClassifier.swift`
- [X] T033 [US3] Implement `EdgeSwipeAccumulator` with micro-jitter deadzone, palm rejection (`majorAxis` threshold), `swipeSensitivity` multiplier (`0.4...2.5`), and `invertSwipeDirection` support emitting `edgeSwipe(side:normalizedDeltaY:)` in `macos/Sources/BitTonicCore/Gestures/EdgeSwipeAccumulator.swift` (depends on T032)
- [X] T034 [P] [US3] Add unit tests for zone classification, edge width bounds, deadzone filtering, direction inversion, sensitivity scaling, palm rejection, and modifier-inactive pass-through in `macos/Tests/BitTonicCoreTests/EdgeSwipeTests.swift` (depends on T032, T033)

### macOS Trackpad & System Control Adapters

- [X] T035 [P] [US3] Implement `ModifierMonitor` using `NSEvent` global/local monitors for `.flagsChanged` and `.keyDown`, tracking exact configured modifier chord (`["command", "option"]` default) and flagging shortcut collisions when typing keys are pressed in `macos/Sources/BitTonicPlatformMac/ModifierMonitor.swift`
- [X] T036 [P] [US3] Implement `TrackpadEngine` conforming to `TrackpadInputProviderProtocol` with isolated `MultitouchSupport` bridge, graceful `isHardwareAvailable` check on mouse-only Macs, and safe start/stop lifecycle in `macos/Sources/BitTonicPlatformMac/TrackpadEngine.swift`
- [X] T037 [P] [US3] Implement `DisplayBrightness` (`DisplayServicesSetBrightness` / `DisplayServicesGetBrightness` with CoreDisplay fallback returning `.unsupported` gracefully on external displays without native control) in `macos/Sources/BitTonicPlatformMac/DisplayBrightness.swift`
- [X] T038 [P] [US3] Implement `SystemAudio` using CoreAudio (`kAudioHardwareServiceDeviceProperty_VirtualMainVolume`, `kAudioDevicePropertyMute`) for default output device volume read/write in `macos/Sources/BitTonicPlatformMac/SystemAudio.swift`

### HUD Meter & Wiring

- [X] T039 [US3] Add sleek Brightness & Volume meter view (including graceful unsupported-display state) to `macos/Sources/BitTonicApp/HUD/HUDMeterView.swift` and render it in `macos/Sources/BitTonicApp/HUD/HUDContainerView.swift` (depends on T029)
- [X] T040 [US3] Wire `ModifierMonitor`, `TrackpadEngine`, `EdgeSwipeAccumulator`, `DisplayBrightness`, `SystemAudio`, and `HUDCoordinator.presentMeter` into `macos/Sources/BitTonicApp/AppCoordinator.swift` (depends on T031, T033, T035, T036, T037, T038, T039)

**Checkpoint**: Left/right edge brightness and volume swipes work smoothly under `Cmd + Option` with zero interference when modifiers are released.

---

## Phase 6: User Story 4 - Configurable Double-Tap Trackpad Actions (Priority: P2)

**Goal**: Users bind configurable double-tap slots (`leftEdgeDoubleTap`, `rightEdgeDoubleTap`, `centerDoubleTap`) to built-in actions (`toggleMute`, `mediaPlayPause`, `startEyeBreakNow`, `toggleEyeBreakPause`, `lockScreen`, `none`) triggered while holding the configured modifier chord.

**Independent Test**: Assign distinct actions (e.g., Mute/Unmute and Start Eye Break Now) to left and right double-tap slots, hold `Cmd + Option`, double-tap each zone, verify each action fires once with a subtle top-bar confirmation toast, and verify `none` or disabled slots do nothing.

- [X] T041 [P] [US4] Implement `DoubleTapDetector` (tap down/up max duration, inter-tap window `<= 280 ms`, minimal travel distance, per-zone emission of `doubleTap(zone:)`) in `macos/Sources/BitTonicCore/Gestures/DoubleTapDetector.swift` (depends on T032)
- [X] T042 [US4] Implement unified `GestureRecognizer` combining `EdgeSwipeAccumulator` + `DoubleTapDetector` with modifier-gate reset and `TrackpadConfig.rules` matching in `macos/Sources/BitTonicCore/Gestures/GestureRecognizer.swift` (depends on T033, T041)
- [X] T043 [P] [US4] Add unit tests for double-tap timing window, single-tap non-trigger, drift rejection, center vs edge zone mapping, and `reset()` on modifier release in `macos/Tests/BitTonicCoreTests/DoubleTapTests.swift` (depends on T041, T042)
- [X] T044 [P] [US4] Implement `SystemActions` (`mediaPlayPause` via NX media key event, `lockScreen` via `SACLockScreenImmediate` with safe fallback) and integrate with `SystemAudio.toggleMute()` in `macos/Sources/BitTonicPlatformMac/SystemActions.swift`
- [X] T045 [US4] Add compact `actionToast` confirmation chip view (icon + short label) to `macos/Sources/BitTonicApp/HUD/HUDContainerView.swift` (depends on T039)
- [X] T046 [US4] Build visual `TrackpadPreferencesView` (master enable toggle, modifier chord selector, interactive mini-trackpad edge-width slider, sensitivity slider, invert swipe toggle, per-gesture enable switches, and double-tap Action X/Y dropdown bindings) in `macos/Sources/BitTonicApp/Preferences/TrackpadPreferencesView.swift` (depends on T008)
- [X] T047 [US4] Route `GestureRecognizer` double-tap outputs through an action dispatcher (`toggleMute`, `mediaPlayPause`, `startEyeBreakNow`, `toggleEyeBreakPause`, `lockScreen`, `none`) with `HUDCoordinator.presentActionToast` feedback in `macos/Sources/BitTonicApp/AppCoordinator.swift` (depends on T040, T042, T044, T045, T046)

**Checkpoint**: Edge swipes AND configurable double-tap Action X / Action Y bindings all work seamlessly together with visual customization.

---

## Phase 7: User Story 5 - Permission Guidance, Privacy Controls & Background Management (Priority: P3)

**Goal**: Provide clear passive permission guidance for Trackpad Customizer (never blocking 20-20-20 eye breaks), full menu-bar quick controls, launch-at-login toggle, and strictly local privacy guarantees.

**Independent Test**: Revoke Accessibility/Input Monitoring permissions, launch BitTonic, verify guided setup explains why permissions are needed while 20-20-20 eye breaks stay 100% functional; verify all menu bar controls and quit flow work cleanly with zero outbound network requests.

- [X] T048 [P] [US5] Implement `PermissionsManager` conforming to `PermissionsProviderProtocol` (`AXIsProcessTrusted`, `CGPreflightListenEventAccess`, deep-link openers for macOS System Settings Privacy panes without force-prompting) in `macos/Sources/BitTonicPlatformMac/PermissionsManager.swift`
- [X] T049 [P] [US5] Build `PermissionsGuideView` (plain-language explanations for Input Monitoring & Accessibility, live status badges, "Open System Settings" buttons, and note that eye breaks need zero permissions) in `macos/Sources/BitTonicApp/Preferences/PermissionsGuideView.swift` (depends on T048)
- [X] T050 [P] [US5] Build `MenuBarController` (`NSStatusItem` displaying live remaining time, **Start Break Now**, **Pause/Resume Reminders**, **Toggle Trackpad Gestures**, **Preferences…**, and **Quit BitTonic**) in `macos/Sources/BitTonicApp/MenuBar/MenuBarController.swift`
- [X] T051 [P] [US5] Build `GeneralPreferencesView` (Launch at Login synced via `SMAppService.mainApp`, Reset to Defaults, local-only privacy summary showing path to `preferences.json`, app version readout) in `macos/Sources/BitTonicApp/Preferences/GeneralPreferencesView.swift` (depends on T011)
- [X] T052 [US5] Assemble tabbed `PreferencesWindowView` (`General`, `Eye Breaks`, `Mascots`, `Trackpad`, `Permissions`) and integrate `MenuBarController`, `PermissionsManager`, and graceful trackpad-disabled fallback in `macos/Sources/BitTonicApp/Preferences/PreferencesWindowView.swift` and `macos/Sources/BitTonicApp/AppCoordinator.swift` (depends on T020, T030, T046, T047, T048, T049, T050, T051)

**Checkpoint**: All 5 user stories (`US1`–`US5`) are complete, independently testable, privacy-safe, and gracefully handle denied permissions or missing trackpad hardware.

---

## Phase 8: Polish, Release Verification & Cross-Cutting Concerns

**Purpose**: Verify full quality bar, `.dmg` release pipeline, documentation, and open-source contributor readiness.

- [X] T053 [P] Add edge-case hardening across multi-monitor display switching, rapid Play/Snooze/Skip clicks, and mouse-only desktop detection in `macos/Sources/BitTonicApp/HUD/HUDPanelController.swift` and `macos/Sources/BitTonicPlatformMac/TrackpadEngine.swift`
- [X] T054 [P] Add GitHub community files (`.github/ISSUE_TEMPLATE/bug_report.md`, `.github/ISSUE_TEMPLATE/feature_request.md`, and `CONTRIBUTING.md` covering adding a new mascot, tone, or tonic module)
- [ ] T055 Run full unit test suite (`swift test --package-path macos`) and verify all checks in `specs/001-eye-breaks-trackpad/quickstart.md` (Scenarios A–E)
- [ ] T056 Verify local `.dmg` packaging and checksum verification (`bash scripts/build-dmg.sh --app <built.app> --version 0.1.0 --out dist` and `shasum -a 256 -c`) plus a dry-run check of `.github/workflows/release.yml` (`skip_release: true`)
- [X] T057 [P] Update `README.md` roadmap checkboxes, screenshot/GIF placeholders, and install notes to reflect completed v0.1.0 release

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: No dependencies — start immediately
- **Phase 2 (Foundational)**: Depends on Phase 1 — **blocks** all user stories
- **Phase 3 (US1 — Onboarding, Mascots & Tones)**: Depends on Phase 2
- **Phase 4 (US2 — 20-20-20 Eye Breaks & HUD)**: Depends on Phase 2 + reuses `MascotRegistry`/`ToneRegistry`/`MascotView` from US1 (note: core `EyeBreakEngine`, `IdleMonitor`, `SoundPlayer`, and `HUDPanelController` can be built in parallel with US1!)
- **Phase 5 (US3 — Trackpad Brightness/Volume)**: Depends on Phase 2 (and integrates HUD meter into `HUDContainerView` from US2)
- **Phase 6 (US4 — Double-Tap Actions)**: Depends on US3 gesture zone base (`T032`, `T033`) and `HUDContainerView` (`T039`)
- **Phase 7 (US5 — Permissions, Menu Bar & General Prefs)**: `PermissionsManager`, `MenuBarController`, and `GeneralPreferencesView` can start right after Phase 2; final `PreferencesWindowView` assembly (`T052`) follows US1–US4 views
- **Phase 8 (Polish & Release)**: Depends on desired stories being complete (can run a `.dmg` milestone release right after Phase 4 MVP too!)

### Parallel Opportunities

- **Phase 1**: `T001`, `T002`, `T004`, `T005`, `T006` run in parallel alongside `T003`
- **Phase 2**: `T007`, `T008`, `T009`, `T010` all run in parallel before `T011`/`T012`
- **Phase 3 (US1)**: `T015`, `T016`, `T018` in parallel → `T017`, `T019`, `T020` in parallel → `T021`
- **Phase 4 (US2)**: `T022`, `T025`, `T026`, `T028` in parallel → `T023`, `T027`, `T030` → `T024`, `T029` → `T031`
- **Phase 5 (US3)**: `T032`, `T035`, `T036`, `T037`, `T038` all in parallel! → `T033` → `T034`, `T039` → `T040`
- **Phase 6 (US4)**: `T041`, `T044`, `T046` in parallel → `T042`, `T045` → `T043`, `T047`
- **Phase 7 (US5)**: `T048`, `T050`, `T051` in parallel → `T049` → `T052`

---

## Implementation Strategy

### Recommended Incremental Delivery

1. **MVP Milestone (`v0.1.0`)**: Phase 1 (Setup) → Phase 2 (Foundational) → Phase 3 (`US1`) → Phase 4 (`US2`) + minimal menu bar from `T050` → cut your first `.dmg` GitHub Release!
2. **Developer Power-User Milestone (`v0.2.0`)**: Phase 5 (`US3` Brightness & Volume edge swipes) → Phase 6 (`US4` Double-Tap Action X/Y) → Phase 7 (`US5` Permissions Guide & full Preferences).
3. **Public Launch Polish (`v1.0.0`)**: Phase 8 (Edge-case hardening, community templates, full `quickstart.md` pass, CI & signed/unsigned `.dmg` release).

---

## Notes

- All `[P]` tasks touch distinct files and have no incomplete dependencies within their wave.
- `BitTonicCore` must never import `AppKit`, `SwiftUI`, `CoreAudio`, `CoreGraphics`, or private macOS frameworks.
- Tagging `vX.Y.Z` automatically triggers `.github/workflows/release.yml` to build and attach `BitTonic-<version>-macOS.dmg` + `.sha256` to GitHub Releases.
