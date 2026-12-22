#!/usr/bin/env bash
# Adam Shop: third READ-ONLY look, run with sudo because /opt/adam-live is readable only by root.
# Shows MEME's compose file, the names of its database setup files, its Caddy site and backup lines.
# Changes nothing. Secret values are masked.
set -u
[ "$(id -u)" = 0 ] || { echo "Run it with sudo."; exit 1; }
mask() { sed -E -e 's/[$]2[aby][$][^ ]*/***masked***/g' -e 's/((PASS|SECRET|TOKEN|KEY|PRIVATE|JWT|SALT|DATABASE_URL)[A-Za-z0-9_]*["]?[[:space:]]*[:=][[:space:]]*)[^$[:space:]].*/\1***/I'; }
echo "## /opt/adam-live: $(ls -A /opt/adam-live | tr '\n' ' ')"
echo "## db files: $(cd /opt/adam-live/db && for f in *; do printf '%s(%s lines, %s inserts) ' "$f" "$(wc -l <"$f")" "$(grep -ci 'insert into' "$f")"; done)"
echo "## ---- compose.yaml"
grep -vE '^\s*(#|$)' /opt/adam-live/compose.yaml | mask
echo "## ---- Caddy"
grep -rn -B1 -A8 'adam\.hakrb\.cc' /etc/caddy 2>/dev/null | grep -vE '^\S*-\s*$' | mask | head -14
echo "## ---- backup lines"
grep -n -i 'adam' /opt/server-backup/backup-all.sh | mask | head -8
