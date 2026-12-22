#!/usr/bin/env bash
# Adam Shop Android app: on the server, as user claude (no sudo):
#   1. get the app code from this public repo into ~/adam-shop-src
#   2. create the app's own signing key (once) in ~/release-secrets/adam-shop
#   3. build and sign the bundle (.aab). Nothing is uploaded to Google Play here.
# Asks before each step. MEME's app, key and build image are not touched.
set -euo pipefail
ask() { local a; echo "$1"; read -r -p "Type yes to continue: " a; case "$a" in yes|y|YES|Yes) ;; *) echo "Stopped."; exit 0;; esac; }
SRC="$HOME/adam-shop-src"
echo "== 1) App code"
if [ -d "$SRC/.git" ]; then git -C "$SRC" pull -q --ff-only && echo "Updated $SRC"
else ask "Download the app code to $SRC."; git clone -q --depth 1 https://github.com/HAkarblaa/adam-shop "$SRC"; echo "Downloaded."; fi
cd "$SRC/android"
echo "== 2) Signing key"
if [ -f "$HOME/release-secrets/adam-shop/adam-shop-release.jks" ]; then echo "Key exists (kept)."
else ask "Create a NEW signing key for Adam Shop in ~/release-secrets/adam-shop (random passwords, never printed)."; release/new-key.sh; fi
echo "== 3) Build"
ask "Build and sign the app bundle (takes a few minutes the first time)."
release/release.sh
echo
echo "Bundle: $SRC/android/app/build/outputs/bundle/release/app-release.aab"
