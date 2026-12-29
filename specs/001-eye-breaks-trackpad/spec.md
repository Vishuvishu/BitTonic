# Feature Specification: BitTonic Eye Breaks & Trackpad Gestures

**Feature Branch**: `001-eye-breaks-trackpad`

**Created**: 2026-12-29

**Status**: Draft

**Input**: User description: "BitTonic is an open-source macOS companion app (built with future Windows expansion in mind) featuring two core modules: (1) a 20-20-20 eye-break reminder with a cute top-bar popup below the status bar, a 20-second Play-triggered animated countdown around the top bar, sound and celebration animation, and first-launch selection of reminder tone and desk-buddy mascot (Pip, Nori, Kibo, Pebble, Sprite); and (2) a developer-focused trackpad customizer activated by holding Cmd + Option to adjust display brightness via the left edge, adjust volume via the right edge, and trigger configurable custom actions via double-tap."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - First-Launch Onboarding with Mascot & Tone Selection (Priority: P1)

As a first-time BitTonic user, I want to pick my desk-buddy mascot (**Pip**, **Nori**, **Kibo**, **Pebble**, or **Sprite**) and my preferred reminder tone so the app immediately feels friendly, personal, and matches my working style.

**Why this priority**: Personality and tone selection define BitTonic's core identity and ensure every subsequent break reminder, animation, and message aligns with the user's preference from the very first session.

**Independent Test**: Can be fully tested by launching BitTonic with no prior saved preferences, selecting a mascot and tone, completing onboarding, relaunching the app, and verifying the chosen mascot and tone remain active and can be changed later in settings.

**Acceptance Scenarios**:

1. **Given** a fresh installation with no saved user preferences, **When** the user opens BitTonic for the first time, **Then** an onboarding flow presents all five mascots (**Pip**, **Nori**, **Kibo**, **Pebble**, **Sprite**) with visual previews and lets the user select one.
2. **Given** the user is in onboarding, **When** the user browses reminder tones (e.g., Gentle, Playful, Coach, Minimal), **Then** the user can preview sample reminder phrasing for each tone and choose one.
3. **Given** the user finishes onboarding, **When** BitTonic closes the onboarding window, **Then** the app continues running quietly in the background, remembers the selected mascot and tone across restarts, and lets the user update both at any time from preferences.

---

### User Story 2 - 20-20-20 Eye-Break Top-Bar Popup & Animated Countdown (Priority: P1)

As a developer or desk worker spending long stretches looking at a screen, I want BitTonic to track my continuous active screen time and show a small, cute popup below the top status bar every 20 minutes reminding me to look at something 20 feet (~6 meters) away, so I can press Play, enjoy a 20-second animated countdown around the top bar, hear a completion sound, and return to work refreshed.

**Why this priority**: This is BitTonic's primary v1 value proposition and a complete, standalone MVP that directly delivers the 20-20-20 eye-care experience.

**Independent Test**: Can be fully tested (using a shortened interval override or waiting for the active interval) by letting the continuous screen-time counter reach its limit, confirming the top-bar popup appears with the chosen mascot and tone message, pressing Play, observing the 20-second animation around the top bar, confirming the completion chime and celebration animation play, and verifying the next 20-minute cycle starts automatically.

**Acceptance Scenarios**:

1. **Given** BitTonic is running in the background with eye breaks enabled, **When** the user accumulates 20 minutes of continuous active screen time, **Then** a compact, styled popup drops smoothly below the top status bar (resembling a lightweight system HUD) displaying the selected mascot, a tone-matched message asking the user to look at something far away (~20 ft / 6 m), and a Play button.
2. **Given** the eye-break popup is visible, **When** the user presses Play, **Then** a 20-second break begins immediately with a playful animated progress visual around the top bar and an easy-to-glance remaining time indicator.
3. **Given** a 20-second eye break is in progress, **When** the countdown reaches zero, **Then** BitTonic plays an optional pleasant completion sound, performs a brief celebratory mascot animation, dismisses the popup smoothly, and restarts a fresh 20-minute active screen-time cycle.
4. **Given** the eye-break popup is visible and the user is in the middle of a task, **When** the user chooses to Snooze or Skip, **Then** the popup dismisses immediately without interrupting keyboard focus in the active app, and reschedules the reminder (Snooze) or starts a fresh 20-minute cycle (Skip).
5. **Given** the user leaves the computer idle, puts the display to sleep, or locks the screen, **When** the user returns after an extended pause, **Then** the continuous screen-time counter resets or pauses accurately instead of immediately firing an overdue break reminder.

---

### User Story 3 - Modifier-Activated Trackpad Edge Gestures (Brightness & Volume) (Priority: P2)

As a developer working primarily on a laptop trackpad, I want to hold `Cmd + Option` and swipe vertically on the left edge of the trackpad to change display brightness, or on the right edge to change system volume, so I can adjust comfort controls quickly without moving my hands off the trackpad.

**Why this priority**: This expands BitTonic beyond eye breaks into an everyday developer utility while reusing the same sleek top-bar feedback aesthetic.

**Independent Test**: Can be fully tested (with trackpad permissions granted) by holding `Cmd + Option`, swiping up/down along the left trackpad strip and confirming display brightness changes with a top-bar HUD indicator, then repeating on the right strip and confirming volume changes with a top-bar HUD indicator, and verifying normal trackpad gestures remain unaffected when the modifier keys are not held.

**Acceptance Scenarios**:

1. **Given** the trackpad customizer is enabled and required system permissions are granted, **When** the user holds `Cmd + Option` and swipes up or down along the leftmost edge zone of the trackpad, **Then** display brightness increases or decreases smoothly in proportion to the swipe and displays a compact top-bar feedback bar.
2. **Given** the trackpad customizer is enabled and required system permissions are granted, **When** the user holds `Cmd + Option` and swipes up or down along the rightmost edge zone of the trackpad, **Then** system volume increases or decreases smoothly in proportion to the swipe and displays a compact top-bar feedback bar.
3. **Given** the user is NOT holding the configured modifier keys, **When** the user uses the left or right edge of the trackpad normally, **Then** BitTonic performs zero interception and normal pointer/scrolling behavior is completely preserved.
4. **Given** the user prefers a different trigger setup, **When** the user opens trackpad preferences, **Then** the user can enable or disable individual gestures, adjust edge-zone width and sensitivity, invert swipe direction, or change the modifier key combination.

---

### User Story 4 - Configurable Double-Tap Trackpad Actions (Priority: P2)

As a power user, I want to hold `Cmd + Option` and double-tap the trackpad (including distinct left/right zone or center mappings) to trigger custom quick actions (such as Action X and Action Y), so I can execute frequent tasks effortlessly with one gesture.

**Why this priority**: Complements the brightness and volume edge swipes and makes the trackpad module genuinely customizable for individual developer workflows.

**Independent Test**: Can be fully tested by assigning two distinct built-in actions (e.g., Mute/Unmute Audio and Start Eye Break Now) to double-tap slots, performing `Cmd + Option` + double-tap for each slot, and confirming the mapped actions execute reliably without misfiring during single taps or normal typing.

**Acceptance Scenarios**:

1. **Given** the user opens trackpad action settings, **When** the user configures a double-tap slot (e.g., left-edge double-tap, right-edge double-tap, or center double-tap), **Then** the user can bind it to a built-in action (such as Mute/Unmute, Play/Pause Media, Start Eye Break Now, Lock Screen, Toggle Break Timer Pause, or Do Nothing).
2. **Given** a double-tap action is bound, **When** the user holds `Cmd + Option` and performs a double-tap in the matching zone, **Then** the assigned action triggers once and shows subtle top-bar confirmation feedback.
3. **Given** a double-tap slot is set to "Do Nothing" or the trackpad module is toggled off, **When** the user double-taps in that zone, **Then** no action executes.

---

### User Story 5 - Permission Guidance, Privacy Controls & Background Management (Priority: P3)

As a privacy-conscious open-source user, I want clear guidance when system permissions are needed for trackpad customization, effortless controls to pause or quit the app from the menu bar, and confidence that all activity tracking stays strictly on my device.

**Why this priority**: Trackpad gesture monitoring requires sensitive OS permissions; clear, transparent onboarding prevents user frustration and upholds open-source trust.

**Independent Test**: Can be fully tested by toggling the trackpad customizer without granting permissions (confirming a clear step-by-step prompt appears while 20-20-20 eye breaks continue working normally), and by using the menu bar controls to pause breaks, trigger a test break, open preferences, and quit cleanly.

**Acceptance Scenarios**:

1. **Given** the user has not granted trackpad input permissions, **When** the user enables the trackpad customizer, **Then** BitTonic explains *why* the permission is needed, provides clear steps to enable it, and keeps the 20-20-20 eye-break module fully functional in the meantime.
2. **Given** BitTonic is running in the background, **When** the user opens the menu bar icon menu, **Then** the user can view remaining time until the next break, start a break immediately, pause/resume reminders, toggle trackpad gestures, open preferences, or quit the app.
3. **Given** BitTonic tracks active screen time and trackpad gestures, **When** the user inspects app behavior, **Then** all processing occurs locally on the user's device with no accounts, analytics, or external data transmission.

---

### Edge Cases

- **Full-screen apps, presentations, and meetings**: When the user is in a full-screen video/presentation or enables "Pause during full-screen/focus" (or manually pauses), break popups should either suppress politely or appear without stealing keyboard focus or disrupting active typing.
- **Multi-monitor setups & displays with/without a notch**: The top-bar popup and animated countdown should anchor cleanly below the top status bar on the active/primary display regardless of whether the screen has a physical notch, external monitor geometry, or varying resolutions.
- **Display sleep, lid close, and screen lock**: Active screen-time accumulation must pause during sleep/lock and reset cleanly after a natural break long enough to satisfy eye rest (default: idle longer than 5 minutes resets the 20-minute counter).
- **External displays that don't support native brightness control**: When the user performs the left-edge brightness gesture on a display whose brightness cannot be changed directly, the HUD should fail gracefully (no crash, clear subtle feedback indicator) instead of silently breaking.
- **Clashing or accidental trackpad gestures**: If the user holds `Cmd + Option` for a keyboard shortcut (e.g., `Cmd + Option + I`) while resting a palm on the trackpad, edge swipe or double-tap actions should not misfire from light/accidental single-point palm contact or brief modifier taps.
- **Trackpad disconnected or mouse-only setup**: Desktop users without a trackpad must be able to use BitTonic's full 20-20-20 eye-break experience with zero errors when trackpad hardware is absent.
- **Audio muted or sound disabled**: When sound effects are turned off in preferences or system audio is muted, the 20-second completion celebration animation still runs normally without playing sound.
- **Rapid repeated Play/Skip/Snooze clicks**: UI controls on the top-bar popup must prevent duplicate timers, overlapping countdowns, or stuck overlays.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST present a first-launch onboarding flow allowing users to select one of five desk-buddy mascots (**Pip**, **Nori**, **Kibo**, **Pebble**, **Sprite**) and a reminder tone (at minimum: Gentle, Playful, Coach, and Minimal).
- **FR-002**: System MUST persist user selections (mascot, tone, break intervals, sound preference, pause rules, and trackpad gesture mappings) locally across application restarts.
- **FR-003**: System MUST run continuously in the background with minimal intrusiveness and expose quick controls via a top menu bar presence (remaining time, Start Break Now, Pause/Resume, Trackpad Toggle, Preferences, Quit).
- **FR-004**: System MUST track continuous active screen time using a configurable work interval (default: 20 minutes), configurable break duration (default: 20 seconds), and configurable recommended viewing distance hint (default: 20 ft / 6 m, user-selectable units).
- **FR-005**: System MUST pause screen-time counting during sleep, lock, or prolonged user inactivity and reset the work cycle once the user has rested past an idle threshold (default: 5 minutes).
- **FR-006**: When the active screen-time interval is reached, System MUST display a compact, non-focus-stealing top-bar popup positioned just below the status bar showing the chosen mascot, a tone-appropriate message prompting the user to look afar, a Play control, and Snooze/Skip controls.
- **FR-007**: When the user clicks Play on the break popup, System MUST run a 20-second (or configured duration) countdown accompanied by an animated visual effect around the top bar featuring the selected mascot and a visible countdown cue.
- **FR-008**: When the break countdown completes, System MUST play a user-configurable completion sound (if enabled), trigger a brief celebratory animation with the chosen mascot, smoothly dismiss the popup, and restart the work timer.
- **FR-009**: Users MUST be able to enable or disable the 20-20-20 eye-break module and the trackpad customizer module independently.
- **FR-010**: When the trackpad customizer is enabled with valid system permissions, System MUST detect vertical swipes along the leftmost trackpad edge while holding the configured modifier keys (default: `Cmd + Option`) and adjust display brightness proportionally with compact top-bar HUD feedback.
- **FR-011**: When the trackpad customizer is enabled with valid system permissions, System MUST detect vertical swipes along the rightmost trackpad edge while holding the configured modifier keys (default: `Cmd + Option`) and adjust system volume proportionally with compact top-bar HUD feedback.
- **FR-012**: When the trackpad customizer is enabled with valid system permissions, System MUST support configurable double-tap gesture slots while holding the configured modifier keys (default: `Cmd + Option`), allowing users to assign each slot to a built-in action (e.g., Mute/Unmute, Play/Pause Media, Start Eye Break Now, Pause/Resume Eye Breaks, Lock Screen, or None).
- **FR-013**: System MUST leave normal trackpad cursor movement, scrolling, clicks, and system gestures completely unaffected when the configured modifier keys are not held or when the trackpad module is disabled.
- **FR-014**: Users MUST be able to customize trackpad gesture settings, including modifier key combination, edge-zone width, swipe sensitivity, scroll/swipe direction inversion, and per-gesture enable/disable toggles.
- **FR-015**: System MUST clearly detect missing trackpad input permissions, guide the user through granting them with plain-language explanations, and continue operating the eye-break module without interruption if permissions are declined or unavailable.
- **FR-016**: System MUST support optional suppression or gentle handling when full-screen apps are active, and allow users to switch mascots, tones, and sounds anytime without repeating full onboarding.
- **FR-017**: System MUST keep all timer metrics, preferences, and gesture events strictly local on the user's device, with zero account requirements and zero outbound telemetry.
- **FR-018**: System MUST structure its product capabilities as independent modules so future developer-focused utilities and future operating system ports (such as Windows) can be added without redesigning existing user flows.
- **FR-019**: Project releases MUST distribute versioned macOS installer disk images (`.dmg`) alongside integrity checksums and generated release notes for every tagged release, supporting both unsigned open-source builds and signed/notarized releases without changing the release workflow.

### Key Entities

- **User Preferences**: Stores all locally persisted settings including selected mascot, selected reminder tone, unit preference (feet/meters), sound enabled/volume, launch-at-login toggle, and full-screen behavior.
- **Desk Buddy (Mascot)**: Represents one of the five companion characters (**Pip**, **Nori**, **Kibo**, **Pebble**, **Sprite**), including its display name, short personality tagline, visual states (idle, prompt, break-active, celebrate), and default paired sound style.
- **Reminder Tone**: Represents a messaging personality profile (Gentle, Playful, Coach, Minimal) containing sets of varied prompt messages and completion messages so reminders feel fresh rather than repetitive.
- **Break Session / Timer State**: Represents the current continuous screen-time status (working, break-prompted, break-running, celebrating, paused, snoozed, idle), elapsed active time, remaining break countdown, and completed breaks count for the current day.
- **Trackpad Gesture Mapping**: Represents a single user-configured gesture rule, including enabled state, trigger type (left-edge vertical swipe, right-edge vertical swipe, edge/center double-tap), required modifier keys, zone width, sensitivity/direction, and bound action (brightness, volume, or custom quick action).
- **HUD Feedback State**: Represents the transient top-bar visual overlay currently shown (eye-break prompt, countdown animation, celebration, brightness meter, volume meter, or quick-action confirmation) and ensures overlays coordinate cleanly without overlapping.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: First-time users can complete onboarding (choosing a mascot, tone, and starting background protection) in under 60 seconds.
- **SC-002**: Break prompts appear reliably within 2 seconds of reaching the configured continuous screen-time threshold (default: 20 minutes).
- **SC-003**: Users can start a 20-second eye break from the popup with a single click, and the countdown completes with its celebration feedback within 0.5 seconds of reaching zero.
- **SC-004**: Trackpad brightness and volume edge gestures feel immediate, updating the system level and on-screen feedback within 100 milliseconds of recognized swipe movement.
- **SC-005**: While the trackpad modifier keys are not held, 0% of normal trackpad interactions are blocked, delayed, or altered by BitTonic.
- **SC-006**: When users decline or revoke trackpad permissions, 100% of 20-20-20 eye-break features continue functioning without crashes or repeated modal interruptions.
- **SC-007**: All user preferences and activity data remain 100% local on the device with zero outbound network requests during normal operation.
- **SC-008**: At least 90% of test users can successfully locate and customize both their mascot/tone and at least one trackpad gesture without needing external documentation.
- **SC-009**: Every versioned release produces a downloadable `.dmg` installer and matching checksum file automatically, enabling users to install BitTonic cleanly into their Applications folder in under 2 minutes.

## Assumptions

- **Initial target platform**: Version 1 targets macOS desktop/laptop users first, while keeping domain concepts (timers, mascots, tones, HUD states, modular actions) platform-agnostic so Windows and Linux support can be added in future milestones.
- **Continuous screen-time definition**: Active screen time is inferred from user interaction (keyboard/pointer activity) while the display is awake and unlocked; a continuous idle pause of 5 minutes or more resets the 20-minute counter.
- **Viewing distance units**: Both "20 feet" and "20 meters" were mentioned during ideation; the standard medical 20-20-20 rule uses 20 feet (~6 meters), so the default prompt will use 20 ft (~6 m) with an option in preferences to display feet or meters.
- **Default trackpad modifier**: `Cmd + Option` is the default modifier chord for trackpad edge swipes and double-taps on macOS, with customization available if it conflicts with a user's IDE or app shortcuts.
- **Double-tap slots**: "Double tap for X or Y action" is modeled as configurable double-tap slots (e.g., left-zone double-tap, right-zone double-tap, and center double-tap) mapped to a curated set of built-in actions in v1; user-defined shell commands or custom shortcuts can be added in a later enhancement.
- **Built-in sound & mascot assets**: Initial releases ship with lightweight, original, open-source-friendly mascot visuals and gentle sound chimes (no external downloads required at runtime).
- **Distribution & privacy**: BitTonic is an open-source, local-first utility with no cloud backend, no user accounts, and no telemetry collection.
