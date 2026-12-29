# Data Model: BitTonic Eye Breaks & Trackpad Gestures

**Feature**: `001-eye-breaks-trackpad`  
**Date**: 2026-12-29

All core domain entities live in `BitTonicCore` with zero UI/OS framework imports so they remain unit-testable and portable to future Windows/Linux clients.

---

## Entity Overview

```mermaid
erDiagram
    USER_PREFERENCES ||--|| EYE_BREAK_CONFIG : contains
    USER_PREFERENCES ||--|| TRACKPAD_CONFIG : contains
    USER_PREFERENCES }o--|| MASCOT_PROFILE : selects
    USER_PREFERENCES }o--|| REMINDER_TONE : selects
    TRACKPAD_CONFIG ||--o{ TRACKPAD_GESTURE_RULE : defines
    BREAK_SESSION ||--o| HUD_STATE : drives
    TRACKPAD_GESTURE_RULE }o--|| TRACKPAD_ACTION : dispatches
    TRACKPAD_ACTION ||--o| HUD_STATE : displays
```

---

## 1. `UserPreferences`

Persisted locally at `~/Library/Application Support/BitTonic/preferences.json`.

| Field | Type | Default | Validation / Notes |
| :--- | :--- | :--- | :--- |
| `schemaVersion` | `Int` | `1` | Must be `>= 1`; used for future migrations |
| `onboardingCompleted` | `Bool` | `false` | Shows mascot & tone onboarding when `false` |
| `selectedMascotId` | `MascotID` | `"pip"` | One of `pip`, `nori`, `kibo`, `pebble`, `sprite` |
| `selectedToneId` | `ToneID` | `"gentle"` | One of `gentle`, `playful`, `coach`, `minimal` |
| `launchAtLogin` | `Bool` | `false` | Synced with OS login item service |
| `eyeBreak` | `EyeBreakConfig` | see below | Module 1 settings |
| `trackpad` | `TrackpadConfig` | see below | Module 2 settings |

---

## 2. `EyeBreakConfig`

| Field | Type | Default | Validation / Notes |
| :--- | :--- | :--- | :--- |
| `enabled` | `Bool` | `true` | Independent toggle for 20-20-20 module |
| `workIntervalSeconds` | `Int` | `1200` (20 min) | Range: `60...7200` (allows short dev testing) |
| `breakDurationSeconds` | `Int` | `20` | Range: `5...120` |
| `idleResetSeconds` | `Int` | `300` (5 min) | Range: `30...1800` |
| `snoozeDurationSeconds` | `Int` | `180` (3 min) | Range: `60...900` |
| `distanceUnit` | `DistanceUnit` | `"feet"` | `"feet"` (shows `20 ft`) or `"meters"` (shows `6 m`) |
| `soundEnabled` | `Bool` | `true` | Plays completion chime when `true` |
| `soundId` | `String` | `"chime_soft"` | Bundled chime identifier |
| `soundVolume` | `Double` | `0.7` | Range: `0.0...1.0` |
| `pauseDuringFullScreen` | `Bool` | `true` | Suppresses prompts during full-screen apps/video |

---

## 3. `TrackpadConfig` & `TrackpadGestureRule`

### `TrackpadConfig`

| Field | Type | Default | Validation / Notes |
| :--- | :--- | :--- | :--- |
| `enabled` | `Bool` | `false` | Opt-in so permissions are only requested when enabled |
| `modifierChord` | `[ModifierKey]` | `["command", "option"]` | Non-empty set when enabled (`command`, `option`, `control`, `shift`) |
| `edgeZoneWidth` | `Double` | `0.18` | Normalized trackpad width (`0.08...0.30`) per side |
| `swipeSensitivity` | `Double` | `1.0` | Multiplier (`0.4...2.5`) |
| `invertSwipeDirection` | `Bool` | `false` | Reverses vertical swipe up/down sign |
| `rules` | `[TrackpadGestureRule]` | 5 default rules | See default rule table below |

### `TrackpadGestureRule`

| Field | Type | Notes |
| :--- | :--- | :--- |
| `id` | `String` | Unique stable rule identifier |
| `enabled` | `Bool` | Per-gesture toggle |
| `trigger` | `GestureTrigger` | `leftEdgeSwipe`, `rightEdgeSwipe`, `leftEdgeDoubleTap`, `rightEdgeDoubleTap`, `centerDoubleTap` |
| `action` | `TrackpadAction` | Action dispatched when trigger fires |

### Default `rules`

| `id` | `trigger` | Default `action` | Default `enabled` |
| :--- | :--- | :--- | :--- |
| `left_brightness` | `leftEdgeSwipe` | `adjustBrightness` | `true` |
| `right_volume` | `rightEdgeSwipe` | `adjustVolume` | `true` |
| `left_double_tap` | `leftEdgeDoubleTap` | `toggleMute` | `true` |
| `right_double_tap` | `rightEdgeDoubleTap` | `startEyeBreakNow` | `true` |
| `center_double_tap` | `centerDoubleTap` | `none` | `false` |

### `TrackpadAction` (Enum)

- `adjustBrightness` (continuous delta)
- `adjustVolume` (continuous delta)
- `toggleMute`
- `mediaPlayPause`
- `startEyeBreakNow`
- `toggleEyeBreakPause`
- `lockScreen`
- `none`

---

## 4. `MascotProfile` (Built-In Registry)

| Field | Type | Description |
| :--- | :--- | :--- |
| `id` | `MascotID` | `pip`, `nori`, `kibo`, `pebble`, `sprite` |
| `displayName` | `String` | Human-readable name (`Pip`, `Nori`, `Kibo`, `Pebble`, `Sprite`) |
| `tagline` | `String` | Short onboarding description |
| `defaultSoundId` | `String` | Paired chime ID when user selects this mascot |
| `accentColorHex` | `String` | Brand tint used in HUD animation ring |
| `supportedStates` | `[MascotVisualState]` | `idle`, `prompt`, `active`, `celebrate` |

---

## 5. `ReminderTone` (Built-In Registry)

| Field | Type | Description |
| :--- | :--- | :--- |
| `id` | `ToneID` | `gentle`, `playful`, `coach`, `minimal` |
| `displayName` | `String` | Label shown in onboarding & preferences |
| `promptTemplates` | `[String]` | Varied prompt messages (support `{distance}` and `{duration}` tokens) |
| `completionTemplates` | `[String]` | Varied celebration messages |

---

## 6. `BreakSession` (Runtime State Machine)

Not persisted across full app quits except optional daily summary count.

| Field | Type | Description |
| :--- | :--- | :--- |
| `phase` | `BreakPhase` | `working`, `idle`, `paused`, `prompting`, `snoozed`, `breaking`, `celebrating` |
| `elapsedActiveSeconds` | `Int` | Continuous active screen seconds accumulated in current cycle |
| `remainingBreakSeconds` | `Int` | Seconds left during active `breaking` countdown |
| `snoozedUntil` | `Date?` | Target timestamp when `phase == .snoozed` |
| `breaksCompletedToday` | `Int` | Daily counter reset at local midnight |
| `activePromptMessage` | `String?` | Resolved message string for current prompt |
| `activeCompletionMessage` | `String?` | Resolved message string for current celebration |

### State Transitions

```mermaid
stateDiagram-v2
    [*] --> working
    working --> idle : inactivity >= idleResetThreshold or sleep/lock
    idle --> working : user active (resets elapsedActiveSeconds = 0)
    working --> paused : user pauses module
    paused --> working : user resumes
    working --> prompting : elapsedActiveSeconds >= workIntervalSeconds
    working --> prompting : startBreakNow (menu bar / double-tap)
    prompting --> breaking : user clicks Play
    prompting --> snoozed : user clicks Snooze
    prompting --> working : user clicks Skip (resets elapsed = 0)
    snoozed --> prompting : snooze timer expires
    snoozed --> working : user cancels/resets
    breaking --> celebrating : remainingBreakSeconds == 0
    breaking --> working : user skips mid-break (resets elapsed = 0)
    celebrating --> working : celebration completes (~1.5s, resets elapsed = 0)
```

---

## 7. `HUDState` (Coordinated Overlay State)

| Variant | Priority | Duration | Description |
| :--- | :--- | :--- | :--- |
| `hidden` | 0 | Persistent | Top-bar panel collapsed/hidden |
| `meter(kind, value, supported)` | 3 | Auto-hide after `1.2s` | Brightness/volume bar or graceful unsupported-display icon |
| `actionToast(label, icon)` | 3 | Auto-hide after `1.2s` | Quick confirmation after double-tap Action X/Y |
| `eyeBreakPrompt(mascot, message)` | 2 | Persistent until Play/Snooze/Skip | Cute prompt below status bar |
| `eyeBreakCountdown(mascot, remaining, total)` | 4 | Active break duration | Expanding top-bar animation + countdown |
| `eyeBreakCelebrate(mascot, message)` | 4 | `1.5s` | Post-countdown sparkle/hop celebration |

**Arbitration rule**: While `eyeBreakCountdown` or `eyeBreakCelebrate` is active (priority `4`), transient `meter`/`actionToast` feedback updates the system control silently or displays a compact corner badge without interrupting the countdown. While `eyeBreakPrompt` is waiting (priority `2`), a quick `meter` or `actionToast` displays briefly (`1.2s`) and restores the prompt.
