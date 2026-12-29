#!/usr/bin/env bash
set -euo pipefail

# Packages a built macOS .app bundle into a compressed drag-and-drop .dmg
# and generates a matching SHA-256 checksum file.
#
# Usage:
#   bash scripts/build-dmg.sh --app path/to/BitTonic.app --version 0.1.0 [--name BitTonic] [--out dist]

APP_NAME="BitTonic"
APP_PATH=""
VERSION=""
OUT_DIR="dist"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --app)
      APP_PATH="$2"
      shift 2
      ;;
    --version)
      VERSION="$2"
      shift 2
      ;;
    --name)
      APP_NAME="$2"
      shift 2
      ;;
    --out)
      OUT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 --app <path/to/App.app> --version <semver> [--name <AppName>] [--out <output-dir>]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$APP_PATH" || -z "$VERSION" ]]; then
  echo "Error: --app and --version are required." >&2
  exit 1
fi

if [[ ! -d "$APP_PATH" ]]; then
  echo "Error: App bundle not found at: $APP_PATH" >&2
  exit 1
fi

CLEAN_VERSION="${VERSION#v}"
DMG_NAME="${APP_NAME}-${CLEAN_VERSION}-macOS.dmg"
DMG_PATH="${OUT_DIR}/${DMG_NAME}"
SHA_PATH="${DMG_PATH}.sha256"

mkdir -p "$OUT_DIR"
rm -f "$DMG_PATH" "$SHA_PATH"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -R "$APP_PATH" "${STAGE_DIR}/${APP_NAME}.app"
ln -s /Applications "${STAGE_DIR}/Applications"

if command -v create-dmg >/dev/null 2>&1; then
  echo "Creating styled DMG with create-dmg: ${DMG_PATH}"
  create-dmg \
    --volname "${APP_NAME} ${CLEAN_VERSION}" \
    --window-pos 200 120 \
    --window-size 600 380 \
    --icon-size 100 \
    --icon "${APP_NAME}.app" 160 185 \
    --hide-extension "${APP_NAME}.app" \
    --app-drop-link 440 185 \
    --no-internet-enable \
    "$DMG_PATH" \
    "$STAGE_DIR"
else
  echo "create-dmg not found; creating compressed DMG with hdiutil: ${DMG_PATH}"
  hdiutil create \
    -volname "${APP_NAME} ${CLEAN_VERSION}" \
    -srcfolder "$STAGE_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"
fi

(
  cd "$OUT_DIR"
  shasum -a 256 "$DMG_NAME" > "${DMG_NAME}.sha256"
)

echo "Built DMG:      ${DMG_PATH}"
echo "Built checksum: ${SHA_PATH}"
cat "$SHA_PATH"
