#!/usr/bin/env bash
# Run once on the server. Asks for the keystore password with hidden prompts, finds the key alias,
# checks that the password opens the key, and saves signing.env next to the keystore (mode 600).
# Nothing secret is printed and nothing leaves the server.
set -euo pipefail
DIR="${SHOP_SECRETS:-$HOME/release-secrets/adam-shop}"
KEY="$DIR/adam-shop-release.jks"
[ -f "$KEY" ] || { echo "Missing $KEY — copy the keystore there first."; exit 1; }
chmod 700 "$DIR"; chmod 600 "$KEY"
keytool_run() {  # Use the server's keytool if present, otherwise the same JDK in Docker.
  if command -v keytool >/dev/null; then keytool "$@"
  else docker run --rm -i -e STOREPW -e KEYPW -v "$DIR:$DIR:ro" eclipse-temurin:17-jdk keytool "$@"; fi
}
read -r -s -p "Keystore password (the one from Android Studio): " STOREPW; echo
export STOREPW
ALIASES=$(keytool_run -list -keystore "$KEY" -storepass:env STOREPW 2>/dev/null | grep -i 'PrivateKeyEntry' | cut -d, -f1 || true)
[ -n "$ALIASES" ] || { echo "That password did not open the keystore. Run this again."; exit 1; }
if [ "$(printf '%s\n' "$ALIASES" | wc -l)" = 1 ]; then ALIAS="$ALIASES"; echo "Key alias found: $ALIAS"
else echo "Aliases in the keystore:"; printf '  %s\n' "$ALIASES"; read -r -p "Which alias? " ALIAS; fi
read -r -s -p "Key password (press Enter if it is the same): " KEYPW; echo
KEYPW="${KEYPW:-$STOREPW}"; export KEYPW
# A real signing test with a throwaway file proves the key password too.
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
umask 077
printf 'SHOP_KEY_ALIAS=%s\nSHOP_KEYSTORE_PASSWORD=%s\nSHOP_KEY_PASSWORD=%s\n' "$ALIAS" "$STOREPW" "$KEYPW" > "$DIR/signing.env"
if command -v keytool >/dev/null; then CHECK=(keytool -certreq -keystore "$KEY" -alias "$ALIAS" -storepass:env STOREPW -keypass:env KEYPW)
else CHECK=(docker run --rm -e STOREPW -e KEYPW -v "$DIR:$DIR:ro" eclipse-temurin:17-jdk keytool -certreq -keystore "$KEY" -alias "$ALIAS" -storepass:env STOREPW -keypass:env KEYPW); fi
if "${CHECK[@]}" >/dev/null 2>&1; then echo "OK: the key works. Saved $DIR/signing.env (readable only by you)."
else rm -f "$DIR/signing.env"; echo "The key password did not work. Run this again."; exit 1; fi
