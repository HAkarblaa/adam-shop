#!/usr/bin/env bash
# Put the current versionCode (already uploaded) on a testing track as a draft. Usage: release/assign.sh [track]
set -euo pipefail
cd "$(dirname "$0")/.."
TRACK="${1:-alpha}"
[ -f "${PLAY_KEY:-}" ] || { echo "Set PLAY_KEY to the service-account JSON file."; exit 1; }
VC=$(grep -oP 'versionCode \K[0-9]+' app/build.gradle); VN=$(grep -oP "versionName '\K[^']+" app/build.gradle)
docker run --rm -v "$PWD:/src:ro" -v "$PLAY_KEY:/play-key.json:ro" adam-shop-android-build \
  /opt/play/bin/python /src/release/play_assign.py /play-key.json "$(grep -oP "applicationId '\K[^']+" app/build.gradle)" "$TRACK" "$VC" "$VN"
