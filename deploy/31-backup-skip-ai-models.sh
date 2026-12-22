#!/usr/bin/env bash
# Leave the local AI demo's model volumes (about 3 GB, downloadable again) out of the daily backup,
# so each day's backup and the Contabo Object Storage copies stay small. Store images stay in.
#   sudo bash 31-backup-skip-ai-models.sh
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run it with sudo:  sudo bash $0"; exit 1; }
S=/opt/server-backup/backup-all.sh
OLD='$2!="/var/lib/postgresql/data" {print $1}'
NEW='$2!="/var/lib/postgresql/data" \&\& $1!~/^local-ai-demo_/ {print $1}'
grep -qF 'local-ai-demo_' "$S" && { echo "Already skipped. Nothing to change."; exit 0; }
[ "$(grep -cF "$OLD" "$S")" = 1 ] || { echo "Did not find the volume section once in $S. Nothing changed."; exit 1; }
BAK="$S.before-skip-ai-$(date +%Y%m%d-%H%M%S)"; cp -a "$S" "$BAK"
TMP=$(mktemp); sed "s#$(printf '%s' "$OLD" | sed 's/[][\.*^$#/]/\\&/g')#$NEW#" "$S" > "$TMP"
if bash -n "$TMP" && grep -qF 'local-ai-demo_' "$TMP"; then cat "$TMP" > "$S"; rm -f "$TMP"; echo "Done. AI model volumes are skipped. Backup: $BAK"
else rm -f "$TMP"; echo "Check failed. Nothing changed."; exit 1; fi
grep -n 'local-ai-demo_' "$S"
