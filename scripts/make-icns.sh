#!/usr/bin/env bash
set -euo pipefail

# Converts a square 1024x1024 PNG into a multi-resolution macOS .icns icon.
#
# Usage:
#   bash scripts/make-icns.sh <input.png> <output.icns>

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <input.png> <output.icns>" >&2
  exit 1
fi

INPUT_PNG="$1"
OUTPUT_ICNS="$2"

if [[ ! -f "$INPUT_PNG" ]]; then
  echo "Error: Input PNG not found at: $INPUT_PNG" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
ICONSET_DIR="${TMP_DIR}/AppIcon.iconset"
mkdir -p "$ICONSET_DIR"

resize() {
  local size="$1"
  local name="$2"
  sips -z "$size" "$size" "$INPUT_PNG" --out "${ICONSET_DIR}/${name}" >/dev/null
}

resize 16   "icon_16x16.png"
resize 32   "icon_16x16@2x.png"
resize 32   "icon_32x32.png"
resize 64   "icon_32x32@2x.png"
resize 128  "icon_128x128.png"
resize 256  "icon_128x128@2x.png"
resize 256  "icon_256x256.png"
resize 512  "icon_256x256@2x.png"
resize 512  "icon_512x512.png"
resize 1024 "icon_512x512@2x.png"

mkdir -p "$(dirname "$OUTPUT_ICNS")"
iconutil -c icns "$ICONSET_DIR" -o "$OUTPUT_ICNS"
echo "Generated icon: ${OUTPUT_ICNS}"
