# BitTonic

> **A tiny daily tonic for your screen time and workflow.**
>
> Open-source, local-first desk companion — **macOS first**, designed from day one to grow into a modular developer utility suite (and expand to Windows in the future).

---

## Table of Contents

- [Why BitTonic?](#why-bittonic)
- [Meet the Desk Buddies (Mascots)](#meet-the-desk-buddies-mascots)
- [Core Features (v1 Scope)](#core-features-v1-scope)
  - [1. 20-20-20 Eye-Break Companion](#1-20-20-20-eye-break-companion)
  - [2. Developer Trackpad Customizer](#2-developer-trackpad-customizer)
- [Top-Bar HUD Experience](#top-bar-hud-experience)
- [Detailed Technical Implementation Plan](#detailed-technical-implementation-plan)
  - [Architecture Overview](#architecture-overview)
  - [Proposed Repository Structure](#proposed-repository-structure)
  - [macOS Technology Stack](#macos-technology-stack)
  - [Module 1: 20-20-20 Engine & Top-Bar HUD](#module-1-20-20-20-engine--top-bar-hud)
  - [Module 2: Trackpad Gesture Customizer](#module-2-trackpad-gesture-customizer)
  - [Permissions & Privacy Model](#permissions--privacy-model)
  - [Cross-Platform Future Readiness](#cross-platform-future-readiness)
- [Phased Delivery Roadmap](#phased-delivery-roadmap)
- [Release System (.dmg Distribution)](#release-system-dmg-distribution)
- [Specification & Planning](#specification--planning)
- [Contributing](#contributing)
- [License](#license)

---

## Why BitTonic?

Developers spend hours staring at screens and switching hands across keyboards and trackpads. **BitTonic** combines two gentle quality-of-life boosts inside one lightweight, open-source companion:

1. **Healthy eyes without nagging** — follows the **20-20-20 rule** with a cute, sleek top-bar popup (just below the status bar, inspired by macOS's native brightness/volume HUD), animated countdowns, sounds, and a selectable mascot + tone.
2. **Faster tactile controls** — turns your trackpad into a developer power tool when holding a modifier chord (`Cmd + Option`), giving you edge-swipe brightness, edge-swipe volume, and customizable double-tap actions without interfering with normal trackpad use.

**Guiding Principles:**
- **Local-first & private**: Zero accounts, zero analytics, zero cloud telemetry. Everything runs on your device.
- **Calm & non-intrusive**: Never steals keyboard focus while you're typing or coding.
- **Modular ("Tonics")**: Each feature is an independent module you can toggle on/off — easy to maintain and easy for contributors to extend.
- **OS-agnostic branding**: macOS is first; naming, settings schema, and core logic are designed with future Windows/Linux ports in mind.

---

## Meet the Desk Buddies (Mascots)

On first launch, you choose your **Desk Buddy** and your **reminder tone** (Gentle, Playful, Coach, or Minimal). You can switch anytime in Preferences.

| Mascot | Vibe | Personality Idea |
| :--- | :--- | :--- |
| **Pip** | Tiny & cheerful | Energetic little sprite-bird / sprout that bounces during your 20s countdown |
| **Nori** | Cozy & calm | Soft, relaxing buddy for gentle, mindful breaks |
| **Kibo** | Playful & witty | Cheeky developer sidekick that celebrates every completed break |
| **Pebble** | Minimal & grounded | Smooth, zen rock buddy for distraction-free focus |
| **Sprite** | Sparkly & lively | Glowing pixel-inspired friend that pulses around the top bar |

**Reminder Tones:**
- **Gentle** — *"Hey friend, soft eyes — glance out at something far away for 20 seconds."*
- **Playful** — *"Plot twist: there's a world past your monitor! Ready for a 20s peek?"*
- **Coach** — *"20 minutes hit. Look 20 ft away, relax your shoulders, hit Play."*
- **Minimal** — *"Look afar · 20s"*

---

## Core Features (v1 Scope)

### 1. 20-20-20 Eye-Break Companion

Every **20 minutes** of continuous active screen time, look at something **20 feet (~6 meters)** away for **20 seconds**.

- **Continuous active time tracking**:
  - Pauses on display sleep, lid close, or screen lock.
  - Resets cleanly after a natural idle break (default: 5 minutes inactive).
- **Cute top-bar HUD popup**:
  - Drops softly below the top status bar (never steals keyboard focus).
  - Shows your chosen mascot, tone-matched prompt, **Play**, **Snooze**, and **Skip** controls.
- **20-second animated countdown**:
  - Pressing **Play** starts a 20-second break with a smooth animated progress ring/border/mascot animation around the top bar.
- **Completion feedback**:
  - Plays a pleasant chime (customizable / mutable) and a cute celebratory animation, then tucks away and starts the next 20-minute cycle.
- **Menu bar quick controls**:
  - Live countdown to next break, Start Break Now, Pause/Resume, Toggle Trackpad Gestures, Preferences, Quit.
- **Customization**:
  - Work interval (default: 20 min), break duration (default: 20 s), unit display (feet / meters), idle reset threshold, sound selection & mute, optional full-screen suppression, and launch at login.

### 2. Developer Trackpad Customizer

Hold **`Cmd + Option`** *(customizable)* to unlock quick tactile gestures on your trackpad:

| Gesture (while holding `Cmd + Option`) | Default Action | Feedback |
| :--- | :--- | :--- |
| **Leftmost edge — swipe up / down** | Increase / decrease **display brightness** | Compact top-bar brightness HUD |
| **Rightmost edge — swipe up / down** | Increase / decrease **system volume** | Compact top-bar volume HUD |
| **Double-tap (left / right / center zones)** | User-assigned **Action X / Action Y** (e.g., Mute/Unmute, Play/Pause Media, Start Eye Break Now, Pause Timer, Lock Screen, or None) | Subtle top-bar confirmation chip |

- **Zero interference when idle**: When `Cmd + Option` is *not* held (or the module is disabled), BitTonic does not alter normal cursor movement, scrolling, clicks, or macOS gestures.
- **Full customization**: Adjust edge-zone width (e.g., leftmost/rightmost 10–25% of trackpad), swipe sensitivity, direction inversion, modifier chord, and enable/disable each gesture independently.
- **Graceful hardware & permission handling**: Works seamlessly on desktops without a trackpad, external monitors without native brightness control, or when Accessibility/Input Monitoring permission hasn't been granted yet (eye breaks keep working unconditionally).

---

## Top-Bar HUD Experience

All transient overlays share a single coordinated **Top-Bar HUD Controller** so notifications never collide or stack awkwardly:

```
┌────────────────────────────────────────────────────────┐
│  macOS Menu Bar                                        │
└──────────────────┬──────────────────┬──────────────────┘
                   │  [Pip] Hey! Look │  <-- Drops gently below
                   │  afar for 20s    │      the status bar
                   │  [ ▶ Play ]  ⋯   │      (non-activating panel)
                   └──────────────────┘
```

During the 20-second break:
- The HUD expands slightly into a sleek pill / perimeter ribbon hugging the top bar (or physical notch on MacBooks).
- An animated progress bar / glow sweeps around its edge while your mascot animates happily.
- At `0s`, a gentle chime + sparkle/hop celebration plays before collapsing back up.

During trackpad swipes:
- The same HUD briefly morphs into a crisp **Brightness** or **Volume** bar (mirroring macOS's native aesthetic, elevated with BitTonic's design tokens).

---

## Detailed Technical Implementation Plan

### Architecture Overview

BitTonic separates **pure, platform-agnostic domain logic** (`BitTonicCore`) from **platform-specific integrations** (macOS first via SwiftUI/AppKit, with future Windows implementations following the same contracts):

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (macOS)"]
        MB["Menu Bar Extra & Onboarding"]
        HUD["Top-Bar HUD Overlay (NSPanel + SwiftUI)"]
        PREF["Preferences Window"]
    end

    subgraph CORE["BitTonicCore (Platform-Agnostic Logic)"]
        TB["EyeBreakEngine (20-20-20 State Machine)"]
        MASCOT["Mascot & Tone Registry"]
        PREFS["Preferences Store (Codable)"]
        HUDCOORD["HUD Coordinator (Priority Queue)"]
        ACTION["Action Dispatcher (Command Bus)"]
    end

    subgraph PLAT["macOS Platform Adapters"]
        IDLE["Idle & Sleep/Lock Monitor"]
        AUDIO["Sound Engine (AVAudioPlayer / NSSound)"]
        TP["Trackpad Gesture Recognizer"]
        SYS["System Controls (Brightness, Volume, Lock, Media)"]
    end

    IDLE --> TB
    TB --> HUDCOORD
    MASCOT --> HUDCOORD
    HUDCOORD --> HUD
    TB --> AUDIO
    TP --> ACTION
    ACTION --> SYS
    ACTION --> TB
    ACTION --> HUDCOORD
    PREFS --> TB
    PREFS --> TP
    PREFS --> MASCOT
    MB --> TB
    MB --> PREF
    PREF --> PREFS
```

### Proposed Repository Structure

```text
BitTonic/
├── README.md                          # Project overview, roadmap & implementation plan
├── LICENSE                            # Open-source license (MIT recommended — add before publishing)
├── .github/
│   └── workflows/
│       └── release.yml                # Automated macOS build, .dmg packaging & GitHub Release workflow
├── scripts/
│   └── build-dmg.sh                   # Reusable local & CI drag-and-drop .dmg + SHA-256 packager
├── specs/
│   └── 001-eye-breaks-trackpad/
│       ├── spec.md                    # Product specification (Spec Kit)
│       └── checklists/
│           └── requirements.md        # Specification validation checklist
├── .specify/                          # Spec Kit configuration & templates
├── macos/                             # macOS application (Swift Package / Xcode project)
│   ├── Package.swift                  # SwiftPM workspace (or BitTonic.xcodeproj)
│   ├── Sources/
│   │   ├── BitTonicCore/              # Pure Swift domain logic (unit-testable, no AppKit)
│   │   │   ├── Models/                # Mascot, Tone, BreakState, GestureRule, Preferences
│   │   │   ├── EyeBreak/              # 20-20-20 state machine & scheduler
│   │   │   ├── Gestures/              # Zone math, swipe accumulator, double-tap detector
│   │   │   └── HUD/                   # HUD state & priority coordinator
│   │   ├── BitTonicPlatformMac/       # macOS-specific adapters
│   │   │   ├── IdleMonitor.swift      # CGEventSource idle time + NSWorkspace sleep/lock
│   │   │   ├── TrackpadEngine.swift   # Modifier-gated multitouch / edge gesture capture
│   │   │   ├── DisplayBrightness.swift# CoreDisplay / DisplayServices + DDC fallback plan
│   │   │   ├── SystemAudio.swift      # CoreAudio volume & mute control
│   │   │   ├── SystemActions.swift    # Media play/pause, lock screen, custom hooks
│   │   │   ├── SoundPlayer.swift      # Bundled gentle chimes
│   │   │   └── PermissionsManager.swift # Accessibility / Input Monitoring checks & prompts
│   │   └── BitTonicApp/               # SwiftUI + AppKit app shell
│   │       ├── AppDelegate.swift      # Menu bar lifecycle & launch-at-login (SMAppService)
│   │       ├── Onboarding/            # First-launch mascot & tone picker
│   │       ├── HUD/                   # Borderless non-activating NSPanel + SwiftUI animations
│   │       ├── MenuBar/               # Status item popover & quick actions
│   │       ├── Preferences/           # General, Eye Breaks, Mascots, Trackpad, Permissions
│   │       └── Resources/             # Mascot assets (SVG/Lottie/Rive/Canvas) & chime audio
│   └── Tests/
│       └── BitTonicCoreTests/         # Unit tests for timer, idle reset, gesture zone math
└── windows/                           # (Future) Windows client following BitTonicCore specs
```

### macOS Technology Stack

| Concern | Planned Choice | Why |
| :--- | :--- | :--- |
| Language & UI | **Swift + SwiftUI** | Native performance, tiny memory footprint, first-class macOS animations |
| Top-Bar Floating HUD | **AppKit `NSPanel`** (non-activating, floating, transparent, joins all Spaces) hosting a SwiftUI view | Drops cleanly below the menu bar/notch *without* stealing keyboard focus from your editor or terminal |
| Mascot Animations | **SwiftUI vector/Canvas animations** (or Lottie/Rive later) | Zero heavy runtime, crisp on Retina displays, easy for open-source contributors to tweak |
| Audio Chimes | **`AVAudioEngine` / `NSSound`** | Instant playback of tiny bundled `.caf`/`.wav`/`.m4a` chimes |
| Idle / Sleep / Lock Detection | **`CGEventSource.secondsSinceLastEventType`** + **`NSWorkspace`** notifications + Distributed lock/unlock notifications | Accurate continuous screen-time tracking with near-zero CPU overhead |
| Trackpad Multi-Touch Input | Modifier-gated multi-touch event reader (evaluated behind a `TrackpadInputProvider` protocol) | Detects normalized `(x, y)` finger positions for true left/right edge strips *(note: isolate private `MultitouchSupport` bindings if used for direct App-Store-less distribution, and verify macOS compatibility cleanly)* |
| Modifier Key Gating | **`NSEvent` global/local monitors** or **`CGEventTap`** | Fast, reliable detection of `Cmd + Option` without consuming unrelated keystrokes |
| System Brightness | **`DisplayServicesSetBrightness` / CoreDisplay** (internal displays); optional DDC/CI helper for external displays in a later phase | Smooth native macOS brightness stepping with graceful fallback on unsupported monitors |
| System Volume & Mute | **CoreAudio** (`kAudioDevicePropertyVolumeScalar`, mute property) | Direct, responsive volume control without spawning shell subprocesses |
| Launch at Login | **`SMAppService.mainApp`** (macOS 13+) | Official modern macOS API |
| Persistence | **`UserDefaults`** / JSON config file in Application Support | Simple, local-only, human-readable for future backup/sync |
| Distribution (MVP) | Direct `.dmg` / GitHub Releases + Homebrew Cask (later) | Allows full trackpad edge-gesture capabilities outside Mac App Store sandbox limits |

> **Important engineering note on macOS Trackpad edge detection:** Standard public `NSEvent` APIs don't expose absolute finger `(x, y)` coordinates on a trackpad surface directly. Wrapping raw touch input behind a dedicated `TrackpadInputProvider` protocol inside `BitTonicPlatformMac` keeps the core gesture recognizer (`GestureZoneClassifier`, `EdgeSwipeAccumulator`, `DoubleTapDetector`) 100% pure, testable, and swappable. We should validate both `MultitouchSupport.framework` (widely used in open-source Mac utilities like BetterTouchTool alternatives, non-App-Store) and fallback approaches early in a spike before committing.

### Module 1: 20-20-20 Engine & Top-Bar HUD

1. **State Machine (`EyeBreakEngine`)**:
   - States: `working(elapsed)` → `prompting` → `breaking(remaining)` → `celebrating` → `working(0)`, plus `paused`, `snoozed(until)`, and `idle`.
   - Tick once per second on a lightweight timer (no busy polling, minimal battery impact).
   - Reset `elapsed` to `0` when the user is idle for ≥ `idleResetThreshold` (default 5 min), or when returning from sleep/lock longer than the threshold.
   - Support a `startBreakNow()` action (invocable from menu bar *or* trackpad double-tap) and `snooze(duration)` / `skip()`.
   - Prevent double-starts or overlapping countdowns via explicit state transition guards.

2. **HUD Coordinator (`HUDCoordinator`)**:
   - Assigns display priority so transient trackpad feedback (brightness/volume) updates immediately without killing an active eye-break countdown.
   - Computes target screen frame on the active or primary display, accounting for menu bar height and physical MacBook notch geometry (`NSScreen.safeAreaInsets.top` / `auxiliaryTopLeftArea`).

3. **Top-Bar Popup & Animations**:
   - **Prompt state**: Spring slide-down below status bar, mascot peeks in, tone message displays, `Play` + `Snooze` + `Skip` buttons.
   - **Active 20s state**: Smooth animated border/progress arc runs clockwise around the top bar capsule while the mascot performs a gentle breathing/bouncing/looking-left-and-right loop.
   - **Celebration state**: Completion chime fires (if sound enabled), confetti/sparkle burst + happy mascot jump for ~1.5s, then smooth spring collapse upward.

4. **Mascot & Tone System**:
   - Decoupled data schema: each Mascot defines its visual states (`idle`, `prompt`, `active`, `celebrate`) and metadata; each Tone defines arrays of prompt strings and completion strings so messages vary naturally.
   - Easy PR contribution path: adding a new mascot or tone requires adding one definition file + asset set.

### Module 2: Trackpad Gesture Customizer

1. **Modifier Gate**:
   - Monitors active modifier flags (`Cmd + Option` by default, user-configurable).
   - Only activates edge-zone classification and double-tap detection while the exact configured modifier chord is held (and no disallowed extra typing keys are pressed, avoiding accidental triggers during shortcuts like `Cmd + Option + I`).

2. **Pure Gesture Pipeline (`BitTonicCore/Gestures`)**:
   - **Zone Classifier**: Normalizes touch X coordinate `0.0...1.0`:
     - `0.0 ... edgeWidth` → **Left Edge** (default `edgeWidth = 0.18`)
     - `(1.0 - edgeWidth) ... 1.0` → **Right Edge**
     - Remainder → **Center**
   - **Edge Swipe Accumulator**:
     - Filters micro-jitter using a minimum movement deadzone.
     - Tracks delta `Δy` (respecting user's direction-inversion setting) and emits stepped increments to Brightness (left) or Volume (right).
     - Optionally suppresses accidental palm touches using touch contact size/minor-axis thresholds and multi-finger rejection when appropriate.
   - **Double-Tap Detector**:
     - Tracks tap down/up duration and inter-tap interval (e.g., max 280 ms between taps, minimal travel distance).
     - Dispatches the user-assigned action for the detected zone (`leftEdgeDoubleTap`, `rightEdgeDoubleTap`, `centerDoubleTap`).

3. **Action Dispatcher**:
   - Built-in v1 actions:
     - `adjustBrightness(delta)`
     - `adjustVolume(delta)`
     - `toggleMute`
     - `mediaPlayPause`
     - `startEyeBreakNow`
     - `toggleEyeBreakPause`
     - `lockScreen`
     - `none`
   - Extensible enum/registry so future developer actions (toggle dark mode, mute mic, launch app/URL, run user-approved Shortcut) plug right in.

4. **Preferences UI**:
   - Master toggle for Trackpad Customizer.
   - Modifier key picker (`Cmd + Option`, `Ctrl + Option`, `Cmd + Ctrl`, etc.).
   - Visual mini-trackpad diagram where users drag/slide edge-zone widths and click zones to bind double-tap actions.
   - Sensitivity slider + direction-inversion toggle.

### Permissions & Privacy Model

- **20-20-20 Eye Breaks**: Requires **no special permissions** (idle time, sleep/lock events, sounds, and HUD work out of the box).
- **Trackpad Customizer**:
  - May require **Input Monitoring** and/or **Accessibility** permission on macOS depending on the event tap/control mechanism used (e.g., sending media keys or intercepting modifier-held swipes).
  - BitTonic checks permissions passively on startup, shows a friendly guided setup card only when the user enables Trackpad Customizer, and includes a deep-link button to open the exact macOS System Settings pane.
- **No network calls**: No analytics SDKs, no crash uploaders, no accounts. All preferences stay locally on disk.

### Cross-Platform Future Readiness

- **Shared Spec & Config Schema**: Break intervals, mascot IDs, tone IDs, and gesture rule schemas are JSON/platform-neutral so a future Windows client (or Linux client) can share identical mascot assets, copy packs, and user experience.
- **UI Mapping**:
  - macOS: Top status bar / notch drop-down HUD.
  - Windows (future): Top-edge floating pill HUD / taskbar companion with Precision Touchpad / raw input adapter.
- **Core Rule**: Never import platform UI/OS frameworks inside `BitTonicCore` (or its future cross-platform equivalent).

---

## Phased Delivery Roadmap

### Phase 0 — Foundation & Technical Spike
- [x] Pick name (**BitTonic**) and desk-buddy cast (**Pip, Nori, Kibo, Pebble, Sprite**)
- [x] Write product specification ([specs/001-eye-breaks-trackpad/spec.md](specs/001-eye-breaks-trackpad/spec.md))
- [x] Add `LICENSE` (MIT), `.gitignore`, and `CONTRIBUTING.md`
- [x] Run `/speckit-plan` to formalize technical architecture and contracts
- [x] Prototype macOS foundation: non-activating `NSPanel` below status bar/notch & isolated `MultitouchSupport` bridge

### Phase 1 — MVP: 20-20-20 Eye Breaks & Mascots
- [x] Implement `BitTonicCore` (`EyeBreakEngine`, `MascotRegistry`, `ToneRegistry`, `PreferencesStore`, `HUDCoordinator`) + unit tests
- [x] Build menu bar status item with live countdown & quick controls
- [x] Build top-bar HUD popup (Prompt → Play → 20s animated countdown → sound + celebration)
- [x] Create initial mascot animations for **Pip, Nori, Kibo, Pebble, Sprite** and 4 reminder tones
- [x] Build first-launch onboarding flow (mascot + tone picker)
- [x] Build Preferences window (General, Eye Breaks, Mascots & Tones, Sound, Launch at Login)
- [x] Handle idle reset, sleep/lock, multi-monitor positioning, and full-screen suppression

### Phase 2 — Developer Trackpad Customizer
- [x] Implement pure gesture math in `BitTonicCore/Gestures` + unit tests (edge zones, deadzone, sensitivity, double-tap timing)
- [x] Implement `TrackpadEngine` behind `TrackpadInputProvider` with `Cmd + Option` modifier gating
- [x] Wire `DisplayBrightness` (left edge) and `SystemAudio` (right edge) with smooth top-bar HUD feedback
- [x] Wire double-tap Action X / Action Y bindings (`toggleMute`, `mediaPlayPause`, `startEyeBreakNow`, `toggleEyeBreakPause`, `lockScreen`)
- [x] Build visual Trackpad Preferences screen + friendly Accessibility/Input Monitoring permission guide
- [x] Add palm/shortcut-collision safeguards and graceful unsupported-display handling

### Phase 3 — Open-Source Polish & Release (v1.0)
- [x] Automated GitHub Actions `.dmg` release workflow (`.github/workflows/release.yml`) + packaging script (`scripts/build-dmg.sh`)
- [x] GitHub Actions CI for PR builds + `BitTonicCoreTests` (`.github/workflows/ci.yml`)
- [x] Issue templates (`.github/ISSUE_TEMPLATE/`) & `CONTRIBUTING.md`
- [ ] Run local `swift test --package-path macos` & macOS hardware validation (`quickstart.md`)
- [ ] Polished README GIFs/screenshots and release notes
- [ ] First tagged macOS `.dmg` release (`v0.1.0` → `v1.0.0`) on GitHub Releases (+ Homebrew Cask submission)

### Phase 4 — Future Ideas & Expansion
- [ ] DDC/CI brightness support for external monitors
- [ ] Additional developer "tonics" (e.g., posture/water nudges, quick mic mute, window/workspace shortcuts, custom Apple Shortcuts / CLI action triggers)
- [ ] Community mascot & tone pack format
- [ ] **Windows port** (top-edge HUD + Precision Touchpad gestures + shared mascot/tone packs)

---

## Release System (.dmg Distribution)

BitTonic ships versioned macOS installers directly through **GitHub Releases** as compressed drag-and-drop **`.dmg`** files with SHA-256 checksums.

### Release Artifacts
Every version tag (`vX.Y.Z`) automatically produces:
- `BitTonic-<version>-macOS.dmg` — drag-and-drop installer containing `BitTonic.app` and an `/Applications` shortcut
- `BitTonic-<version>-macOS.dmg.sha256` — SHA-256 integrity checksum
- Auto-generated release notes with install & verification instructions

### How to Cut a Release
1. Merge your changes to `main` and make sure tests pass.
2. Tag and push a semantic version:
   ```bash
   git tag v0.1.0
   git push origin v0.1.0
   ```
3. GitHub Actions ([`.github/workflows/release.yml`](.github/workflows/release.yml)) automatically builds the macOS app (Universal Binary when supported), runs [`scripts/build-dmg.sh`](scripts/build-dmg.sh), verifies code signing, generates the `.sha256` checksum, uploads a build artifact, and publishes the **GitHub Release** with the `.dmg` attached.
   - Tags with a hyphen (e.g. `v0.1.0-beta.1`) are automatically marked as **Pre-release**.
   - You can also trigger a dry run manually via **Actions → Release macOS DMG → Run workflow** with `skip_release: true` to test `.dmg` packaging before tagging.

### Local `.dmg` Build
To build a `.dmg` locally from a compiled `.app` bundle:
```bash
chmod +x scripts/build-dmg.sh
bash scripts/build-dmg.sh --app path/to/BitTonic.app --version 0.1.0 --out dist
```
If [`create-dmg`](https://github.com/create-dmg/create-dmg) is installed (`brew install create-dmg`), it generates a polished custom window layout; otherwise it falls back cleanly to macOS's built-in `hdiutil`.

### Distribution & First-Launch Note (Free / Ad-Hoc Signed)
BitTonic releases are **free and ad-hoc signed by default** — **no paid Apple Developer account or GitHub secrets are required** to build or publish `.dmg` releases.

Because default builds are not Apple-notarized, macOS Gatekeeper may warn the first time you open **BitTonic.app**. Allow it once via:
1. **System Settings → Privacy & Security → Open Anyway** *(or Right-click **BitTonic.app** → **Open** on older macOS)*, **or**
2. Run in Terminal:
   ```bash
   xattr -cr /Applications/BitTonic.app
   ```

### Optional: Code Signing & Apple Notarization
Code signing and notarization are **completely optional**. If you ever want to ship Apple-notarized builds later, add these **Repository Secrets** in GitHub (no workflow edits needed):

| Secret | Purpose |
| :--- | :--- |
| `APPLE_CERTIFICATE_P12` | Base64-encoded Developer ID Application `.p12` certificate |
| `APPLE_CERTIFICATE_PASSWORD` | Password for the `.p12` certificate |
| `APPLE_SIGNING_IDENTITY` | Exact identity name (e.g. `Developer ID Application: Your Name (TEAMID)`) |
| `APPLE_ID` | Apple ID email for `notarytool` *(optional)* |
| `APPLE_TEAM_ID` | Apple Developer Team ID *(optional)* |
| `APPLE_APP_PASSWORD` | App-specific password for notarization *(optional)* |

Once signed and notarized, the workflow automatically staples the ticket to the `.dmg` and regenerates the `.sha256` checksum before publishing.

---

## Specification & Planning

This repo uses [Spec Kit](https://github.com/github/spec-kit) for spec-driven development:

- Feature spec: [specs/001-eye-breaks-trackpad/spec.md](specs/001-eye-breaks-trackpad/spec.md)
- Quality checklist: [specs/001-eye-breaks-trackpad/checklists/requirements.md](specs/001-eye-breaks-trackpad/checklists/requirements.md)

Next workflow steps:
1. `/speckit-clarify` *(optional)* — refine any edge cases interactively
2. `/speckit-plan` — produce technical implementation plan & data contracts
3. `/speckit-tasks` — break the plan into ordered, actionable tasks
4. `/speckit-implement` — build BitTonic step by step

---

## Contributing

Contributions will be warmly welcomed once the initial macOS scaffold lands — especially:
- New **Desk Buddy mascots** and animations
- Additional **reminder tones** and translations
- Trackpad compatibility testing across MacBook models & macOS versions
- Ideas for new modular developer "tonics"
- Future **Windows / Linux** ports

*(Feel free to open an Issue or Discussion to propose a feature or mascot!)*

---

## License

Released under the [MIT License](LICENSE).
