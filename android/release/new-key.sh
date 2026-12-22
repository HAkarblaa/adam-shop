#!/usr/bin/env bash
# Run once on the server: create Adam Shop's own upload signing key, with random passwords that
# are written only to signing.env next to the key (mode 600). Nothing secret is printed.
# Keep a copy of this folder somewhere safe: Play accepts updates only signed with this key
# (Google can reset a lost upload key through Play Console support).
set -euo pipefail
DIR="${SHOP_SECRETS:-$HOME/release-secrets/adam-shop}"
KEY="$DIR/adam-shop-release.jks"
[ -f "$KEY" ] && { echo "Key already exists: $KEY (not changed)."; exit 0; }
# NOTE: the first Play upload was signed with the owner's Android Studio key. If that key is the upload key
# on Play, copy it here instead and run release/setup-secrets.sh; a new key here would be rejected by Play.
install -d -m 700 "$DIR"
umask 077
PW=$(openssl rand -hex 24)
printf 'SHOP_KEY_ALIAS=adamshop\nSHOP_KEYSTORE_PASSWORD=%s\nSHOP_KEY_PASSWORD=%s\n' "$PW" "$PW" > "$DIR/signing.env"
keytool_run() { if command -v keytool >/dev/null; then keytool "$@"
  else docker run --rm -e PW -v "$DIR:$DIR" --user "$(id -u):$(id -g)" eclipse-temurin:17-jdk keytool "$@"; fi; }
export PW
keytool_run -genkeypair -keystore "$KEY" -storetype PKCS12 -alias adamshop -keyalg RSA -keysize 4096 -validity 10000 \
  -storepass:env PW -keypass:env PW -dname "CN=Adam Shop, O=Adam Shop, C=IQ" >/dev/null 2>&1
chmod 600 "$KEY" "$DIR/signing.env"
echo "Created $KEY"
echo "Upload key SHA-256 (public, safe to share):"
keytool_run -list -v -keystore "$KEY" -storepass:env PW 2>/dev/null | grep -m1 'SHA256:' | sed 's/^\s*//'
