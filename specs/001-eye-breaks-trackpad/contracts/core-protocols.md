# Core & Platform Interface Contracts

**Feature**: `001-eye-breaks-trackpad`  
**Date**: 2026-12-29

These contracts define the strict boundary between **`BitTonicCore`** (pure, platform-agnostic domain logic) and platform adapters (**`BitTonicPlatformMac`** today, future Windows adapter later).

---

## 1. `PreferencesStoreProtocol`

Responsible for local persistence and schema migration.

- `load() -> UserPreferences`  
  Returns persisted preferences if valid, migrates older `schemaVersion` records when supported, or falls back safely to defaults (never crashes on corrupt JSON).
- `save(_ preferences: UserPreferences) throws`  
  Atomically writes JSON to `~/Library/Application Support/BitTonic/preferences.json`.
- `resetToDefaults() throws -> UserPreferences`  
  Restores factory defaults without modifying OS permissions.

---

## 2. `EyeBreakEngineProtocol`

Drives the 20-20-20 state machine independently of UI and OS.

- **Observable state**: `session: BreakSession`
- `tick(now: Date, isUserActive: Bool, idleDuration: TimeInterval, isFullScreenSuppressed: Bool)`  
  Called once per second by the host scheduler. Updates `elapsedActiveSeconds`, handles idle resets, snooze expiration, countdown ticking, and celebration timeout.
- `startBreakNow()` — Transitions immediately to `prompting` (or `breaking` if triggered from prompt).
- `playBreak()` — Guarded transition from `prompting` → `breaking`; ignores duplicate clicks.
- `snoozeBreak()` — Transitions `prompting` → `snoozed` using `config.snoozeDurationSeconds`.
- `skipBreak()` — Transitions `prompting`/`breaking`/`snoozed` → `working(elapsed: 0)`.
- `setPaused(_ paused: Bool)` — Pauses or resumes active counting.
- `handleSleepOrLock(at: Date)` — Records sleep/lock start time.
- `handleWakeOrUnlock(at: Date)` — Resets elapsed time if away duration `>= idleResetSeconds`; otherwise resumes cleanly.
- `updateConfig(_ config: EyeBreakConfig)` — Applies live preference updates without crashing active sessions.

---

## 3. `HUDCoordinatorProtocol`

Arbitrates all top-bar overlay transitions so eye-break popups and trackpad HUD meters never collide.

- **Observable state**: `currentHUD: HUDState`
- `presentEyeBreakPrompt(mascot: MascotID, message: String)`
- `updateEyeBreakCountdown(mascot: MascotID, remaining: Int, total: Int)`
- `presentEyeBreakCelebration(mascot: MascotID, message: String)`
- `dismissEyeBreak()`
- `presentMeter(kind: MeterKind, level: Double, supported: Bool)` — `kind` is `.brightness` or `.volume`; `level` normalized `0.0...1.0`.
- `presentActionToast(title: String, symbolName: String)`

---

## 4. `TrackpadInputProviderProtocol` *(Platform Adapter)*

Isolates raw multitouch hardware input so `BitTonicCore` remains completely decoupled from OS frameworks.

- `var isHardwareAvailable: Bool { get }` — Returns `false` gracefully on mouse-only desktops.
- `var hasRequiredPermissions: Bool { get }` — Passive check (does **not** trigger OS prompt dialogs).
- `func start(onTouchFrame: @escaping (TouchFrame) -> Void, onModifierChange: @escaping (Set<ModifierKey>) -> Void) throws`
- `func stop()`

**Normalized `TouchFrame` payload**:
- `timestamp: TimeInterval`
- `contacts: [TouchContact]` where each contact exposes:
  - `id: Int`
  - `normalizedX: Double` (`0.0` = leftmost edge, `1.0` = rightmost edge)
  - `normalizedY: Double` (`0.0` = bottom edge, `1.0` = top edge)
  - `phase: TouchPhase` (`began`, `moved`, `ended`, `cancelled`)
  - `majorAxis: Double` (used for palm rejection heuristic)

---

## 5. `GestureRecognizerProtocol` *(Pure Core)*

Consumes normalized `TouchFrame` and active modifier state, emitting high-level semantic gesture events.

- `func process(frame: TouchFrame, activeModifiers: Set<ModifierKey>, config: TrackpadConfig) -> [RecognizedGesture]`
- `func reset()` — Called when modifiers are released, typing key collision occurs, or module is disabled.

**`RecognizedGesture` outputs**:
- `edgeSwipe(side: EdgeSide, normalizedDeltaY: Double)` (`left` or `right`)
- `doubleTap(zone: TrackpadZone)` (`left`, `right`, `center`)

---

## 6. `SystemControlProviderProtocol` *(Platform Adapter)*

Executes hardware and OS actions cleanly behind a uniform result type.

- `adjustBrightness(delta: Double) -> ControlResult<Double>`  
  Returns updated normalized level `0.0...1.0` or `.unsupported` (for external monitors without native control).
- `adjustVolume(delta: Double) -> ControlResult<Double>`  
  Returns updated normalized level `0.0...1.0` or `.unavailable`.
- `toggleMute() -> ControlResult<Bool>` — Returns new muted state.
- `mediaPlayPause() -> ControlResult<Void>`
- `lockScreen() -> ControlResult<Void>`

---

## 7. `IdleMonitorProviderProtocol` *(Platform Adapter)*

- `func idleSeconds() -> TimeInterval`
- `func isFrontmostFullScreen() -> Bool`
- `func startObservingSystemEvents(onSleepOrLock: @escaping () -> Void, onWakeOrUnlock: @escaping () -> Void)`
- `func stopObservingSystemEvents()`

---

## 8. `SoundPlayerProviderProtocol` *(Platform Adapter)*

- `func play(soundId: String, volume: Double)` — No-op safely if `soundId` is missing or volume is `0.0`.
- `var availableSounds: [SoundDescriptor] { get }`

---

## 9. `PermissionsProviderProtocol` *(Platform Adapter)*

- `func inputMonitoringStatus() -> PermissionStatus` (`granted`, `denied`, `notDetermined`)
- `func accessibilityStatus() -> PermissionStatus`
- `func openSystemSettings(for permission: RequiredPermission)` — Opens exact macOS Privacy pane without force-prompting.
