#!/usr/bin/env bash
# Build the signed app bundle on the server, and with --upload send it to Google Play as a DRAFT on a
# testing track. Publishing stays a manual step for the owner in Play Console.
# Usage: release/release.sh [--upload] [--track alpha]   (alpha = closed testing, where the app is published)
# Secrets (never in git): $SHOP_SECRETS (default ~/release-secrets/adam-shop) holds adam-shop-release.jks and
# signing.env; PLAY_KEY points to the Play service-account JSON file on the server.
set -euo pipefail
cd "$(dirname "$0")/.."
UPLOAD=0; TRACK=alpha
while [ $# -gt 0 ]; do case "$1" in --upload) UPLOAD=1;; --track) TRACK="$2"; shift;; *) echo "Unknown option $1"; exit 1;; esac; shift; done
DIR="${SHOP_SECRETS:-$HOME/release-secrets/adam-shop}"
[ -f "$DIR/adam-shop-release.jks" ] && [ -f "$DIR/signing.env" ] || { echo "Run release/setup-secrets.sh first."; exit 1; }
docker build -q -t adam-shop-android-build release >/dev/null
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e GRADLE_USER_HOME=/src/.gradle-home \
  -v "$PWD:/src" -v "$DIR:/secrets:ro" --env-file "$DIR/signing.env" -e SHOP_KEYSTORE=/secrets/adam-shop-release.jks \
  adam-shop-android-build bash -c 'echo "sdk.dir=/opt/android-sdk" > local.properties && ./gradlew --no-daemon -q bundleRelease'
AAB=app/build/outputs/bundle/release/app-release.aab
# Read the whole verification first: grep -q in a pipe stops early and, with pipefail, looks like a failure.
VERIFY=$(docker run --rm -v "$PWD:/src:ro" adam-shop-android-build jarsigner -verify "/src/$AAB" 2>&1 || true)
grep -q "jar verified" <<<"$VERIFY" || { echo "The bundle is not signed. Nothing uploaded."; echo "$VERIFY" | tail -5; exit 1; }
APP=$(grep -oP "applicationId '\K[^']+" app/build.gradle)
VC=$(grep -oP 'versionCode \K[0-9]+' app/build.gradle); VN=$(grep -oP "versionName '\K[^']+" app/build.gradle)
echo "Built and signed: $AAB (versionCode $VC, $VN)"
[ "$UPLOAD" = 1 ] || { echo "Not uploaded (add --upload)."; exit 0; }
[ -f "${PLAY_KEY:-}" ] || { echo "Set PLAY_KEY to the service-account JSON file."; exit 1; }
docker run --rm -v "$PWD:/src:ro" -v "$PLAY_KEY:/play-key.json:ro" adam-shop-android-build \
  /opt/play/bin/python /src/release/play_upload.py /play-key.json "$APP" "/src/$AAB" "$TRACK" "$VC" "$VN"
