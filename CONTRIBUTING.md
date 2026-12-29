# Contributing to BitTonic

Thanks for wanting to make BitTonic a nicer daily desk companion!

## Guiding Principles

- **Local-first & private**: Zero accounts, zero analytics, zero outbound network requests.
- **Modular core**: Keep pure domain logic inside `macos/Sources/BitTonicCore` with **zero** `AppKit`, `SwiftUI`, `CoreAudio`, `CoreGraphics`, or private framework imports.
- **Permission-safe**: Never block 20-20-20 eye breaks behind OS permissions.

## Running Tests & Building Locally

Requirements: macOS 13+, Swift 5.10+ (Xcode 15+ or Command Line Tools).

```bash
# Run headless core unit tests
swift test --package-path macos

# Build release binary
swift build --package-path macos -c release
```

## How to Add a New Desk Buddy (Mascot)

1. Add a new case to `MascotID` in `macos/Sources/BitTonicCore/Models/CoreTypes.swift`.
2. Add its `MascotProfile` metadata in `macos/Sources/BitTonicCore/EyeBreak/MascotRegistry.swift`.
3. Add a vector drawing routine for `idle`, `prompt`, `active`, and `celebrate` states in `macos/Sources/BitTonicApp/HUD/MascotView.swift`.
4. Update `specs/001-eye-breaks-trackpad/contracts/preferences-schema.json` and `RegistryTests.swift`.

## How to Add a New Reminder Tone

1. Add a new case to `ToneID` in `macos/Sources/BitTonicCore/Models/CoreTypes.swift`.
2. Add a `ReminderTone` with `promptTemplates` (`{distance}`, `{duration}`) and `completionTemplates` in `macos/Sources/BitTonicCore/EyeBreak/ToneRegistry.swift`.
3. Update `RegistryTests.swift` and `preferences-schema.json`.

## How to Add a New Developer "Tonic" Module

1. Design the pure state machine & config struct inside `macos/Sources/BitTonicCore/`.
2. Define any needed OS protocol in `macos/Sources/BitTonicCore/Contracts/Protocols.swift`.
3. Implement macOS adapters in `macos/Sources/BitTonicPlatformMac/`.
4. Wire preferences UI and `HUDCoordinator` presentation inside `macos/Sources/BitTonicApp/`.
5. Add unit tests under `macos/Tests/BitTonicCoreTests/`.

## Pull Request Checklist

- [ ] `swift test --package-path macos` passes.
- [ ] No new network calls or telemetry added.
- [ ] Any new `TrackpadAction` handles missing permissions or unsupported hardware gracefully.
