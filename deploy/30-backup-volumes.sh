#!/usr/bin/env bash
# Add Docker volumes (product images, videos, push keys of every store) to the daily server backup.
#   sudo bash 30-backup-volumes.sh
# The daily backup (/opt/server-backup/backup-all.sh) already saves every Postgres database and /opt,
# but not named Docker volumes such as adam-shop_adam-media and adam-live_adam-media (MEME).
# This inserts one small section into backup-all.sh, right before its `chmod 600 "$OUT"/*` line, so
# the volume archives land in the same daily folder and go to Contabo Object Storage with it.
# A backup of backup-all.sh is kept; syntax is checked; on any problem the old file is restored.
# It changes no container, database or volume. Then it shows a dry run of what would be saved.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run it with sudo:  sudo bash $0"; exit 1; }
S=/opt/server-backup/backup-all.sh
MARK='# 2b) Docker volumes'
ANCHOR='chmod 600 "$OUT"/*'

volumes() {  # named volumes of running containers, except Postgres data (already dumped as SQL)
  docker ps -q | xargs -r docker inspect -f '{{range .Mounts}}{{if eq .Type "volume"}}{{.Name}} {{.Destination}}{{"\n"}}{{end}}{{end}}' \
    | awk 'NF==2 && $2!="/var/lib/postgresql/data" {print $1}' | sort -u
}

echo "== Volumes that would be added to the daily backup (name, size now):"
volumes | while read -r v; do
  mp=$(docker volume inspect -f '{{.Mountpoint}}' "$v"); printf '  %-40s %s\n' "$v" "$(du -sh "$mp" 2>/dev/null | cut -f1)"
done

if grep -qF "$MARK" "$S"; then echo "Already added to $S. Nothing to change."; exit 0; fi
N=$(grep -nFx "$ANCHOR" "$S" | head -1 | cut -d: -f1)
[ -n "$N" ] || { echo "Could not find the line '$ANCHOR' in $S. Nothing changed."; exit 1; }

echo
echo "Will add a section to $S before line $N, keep a backup copy, and check it."
read -r -p "Type yes to continue: " A
case "$A" in yes|y|YES|Yes) ;; *) echo "Stopped. Nothing changed."; exit 0;; esac

BAK="$S.before-volumes-$(date +%Y%m%d-%H%M%S)"
cp -a "$S" "$BAK"
TMP=$(mktemp)
{
  head -n $((N-1)) "$S"
  cat <<'EOF'
# 2b) Docker volumes (product images, videos, push keys); Postgres data is already dumped above
docker ps -q | xargs -r docker inspect -f '{{range .Mounts}}{{if eq .Type "volume"}}{{.Name}} {{.Destination}}{{"\n"}}{{end}}{{end}}' \
  | awk 'NF==2 && $2!="/var/lib/postgresql/data" {print $1}' | sort -u | while read -r v; do
  mp="$(docker volume inspect -f '{{.Mountpoint}}' "$v")"
  if tar -czf "$OUT/vol-$v.tar.gz" -C "$(dirname "$mp")" "$(basename "$mp")" 2>>"$LOG" || [ $? -eq 1 ]; then
    log "  vol $v: $(du -h "$OUT/vol-$v.tar.gz" | cut -f1)"
  else
    log "  vol $v: FAILED"; rm -f "$OUT/vol-$v.tar.gz"
  fi
done
EOF
  tail -n +"$N" "$S"
} > "$TMP"
if bash -n "$TMP"; then
  cat "$TMP" > "$S"; rm -f "$TMP"   # keeps the file's owner and mode
  echo "Added. Backup of the old script: $BAK"
  echo "The next daily run (04:17) will save the volumes too. Check tomorrow with:"
  echo "  sudo grep ' vol ' /opt/server-backup/backup.log | tail"
else
  rm -f "$TMP"; echo "Syntax check failed. $S was not changed."; exit 1
fi
