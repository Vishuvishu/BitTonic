# Release Pipeline Contract (macOS `.dmg`)

**Feature**: `001-eye-breaks-trackpad`  
**Implementation**: `.github/workflows/release.yml` + `scripts/build-dmg.sh`

---

## Triggers

1. **Tag push**: Any semantic version tag matching `v*.*.*` (e.g., `v0.1.0`, `v1.0.0`, `v0.2.0-beta.1`).
   - Tags containing `-` are flagged automatically as GitHub **Pre-release**.
2. **Manual dispatch (`workflow_dispatch`)**:
   - `version` *(required string)*: e.g., `v0.1.0`
   - `prerelease` *(optional bool, default `false`)*
   - `skip_release` *(optional bool, default `false`)* — builds and uploads CI artifact without publishing a GitHub Release.

## Build Mode Auto-Detection

1. If `macos/BitTonic.xcodeproj` exists → `xcodebuild archive` (`Release`, `MARKETING_VERSION=<clean version>`).
2. Else if `macos/Package.swift` exists → `swift build -c release --arch arm64 --arch x86_64` assembled into `BitTonic.app`.
3. Else → fail immediately with descriptive error pointing to Phase 1 macOS scaffold.

## Output Artifacts

| Artifact | Naming Convention | Notes |
| :--- | :--- | :--- |
| Disk image | `BitTonic-<version>-macOS.dmg` | Compressed UDZO drag-and-drop installer with `BitTonic.app` + `/Applications` symlink |
| Integrity checksum | `BitTonic-<version>-macOS.dmg.sha256` | SHA-256 hash generated *after* notarization/stapling (if enabled) |

## Optional Signing & Notarization Secrets

| Secret Name | Required For | Behavior If Absent |
| :--- | :--- | :--- |
| `APPLE_CERTIFICATE_P12` | Developer ID signing | Ad-hoc signed open-source `.dmg` |
| `APPLE_CERTIFICATE_PASSWORD` | Developer ID signing | Ad-hoc signed open-source `.dmg` |
| `APPLE_SIGNING_IDENTITY` | Developer ID signing | Ad-hoc signed open-source `.dmg` |
| `APPLE_ID` | Apple notarization (`notarytool`) | Skips notarization & stapling |
| `APPLE_TEAM_ID` | Apple notarization (`notarytool`) | Skips notarization & stapling |
| `APPLE_APP_PASSWORD` | Apple notarization (`notarytool`) | Skips notarization & stapling |

## Local Packager CLI (`scripts/build-dmg.sh`)

```text
bash scripts/build-dmg.sh --app <path/to/BitTonic.app> --version <semver> [--name <AppName>] [--out <output-dir>]
```

- Exits non-zero if `--app` or `--version` is missing or `.app` directory does not exist.
- Prefers `create-dmg` for styled layout when installed; falls back cleanly to macOS `hdiutil`.
- Always regenerates `<output-dir>/<AppName>-<clean-version>-macOS.dmg.sha256`.
