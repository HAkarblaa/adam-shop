#!/usr/bin/env bash
# Adam Shop: READ-ONLY inspection of the MEME API stack (/opt/adam-live) on the Contabo server.
# It changes nothing: no restarts, no writes outside the report file, no database queries.
# Secret values are never printed: .env files show variable NAMES only, and compose lines that
# look like secrets are masked. Output: ~/adam-shop-inspect.txt
set -u
OUT="$HOME/adam-shop-inspect.txt"
LIVE=/opt/adam-live
mask() { sed -E -e 's/[$]2[aby][$][^ ]*/***masked***/g' -e's/((PASS|SECRET|TOKEN|KEY|PRIVATE|JWT|SALT|DATABASE_URL|_URL)[A-Za-z0-9_]*["]?[[:space:]]*[:=][[:space:]]*).*/\1***masked***/I'; }
section() { printf '\n===== %s =====\n' "$1"; }
{
section "host"; hostname; date -u; df -h / | tail -1; free -m | sed -n 2p
section "files in $LIVE (depth 3, no data/node_modules)"
find "$LIVE" -maxdepth 3 \( -name node_modules -o -name data -o -name pgdata -o -name '.git' -o -name media -o -name videos \) -prune -o -printf '%M %u %8s %p\n' 2>&1 | head -200
section "compose files (secrets masked)"
for f in "$LIVE"/docker-compose*.y*ml "$LIVE"/compose*.y*ml; do [ -f "$f" ] && { echo "--- $f"; mask < "$f"; }; done
section ".env variable names only"
for f in $(find "$LIVE" -maxdepth 2 -name '.env*' -type f 2>/dev/null); do echo "--- $f"; sed -nE 's/^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=.*/\2/p' "$f"; done
section "Dockerfiles"
for f in $(find "$LIVE" -maxdepth 3 -name 'Dockerfile*' -not -path '*/node_modules/*' 2>/dev/null); do echo "--- $f"; mask < "$f"; done
section "where the MEME module is mounted"
grep -rln --include='*.js' --include='*.cjs' --include='*.mjs' -e createMeme -e createChat "$LIVE" 2>/dev/null | grep -v node_modules | head
section "API entry files and package.json"
for f in $(find "$LIVE" -maxdepth 3 -name package.json -not -path '*/node_modules/*' 2>/dev/null); do echo "--- $f"; cat "$f"; done
section "containers (adam-*)"
docker ps -a --filter name=adam --format '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' 2>&1
for c in $(docker ps --filter name=adam --format '{{.Names}}' 2>/dev/null); do
  echo "--- $c mounts"; docker inspect -f '{{range .Mounts}}{{.Type}} {{.Source}} -> {{.Destination}}{{"\n"}}{{end}}' "$c"
  echo "--- $c env names"; docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$c" | sed -E 's/=.*//'
done
section "docker networks"; docker network ls --format '{{.Name}}' 2>&1
section "listening ports"; ss -ltn 2>/dev/null | awk 'NR>1{print $4}' | sort -u
section "Caddy site for adam.hakrb.cc"
for f in /etc/caddy/Caddyfile /etc/caddy/*.caddy /etc/caddy/sites/*; do [ -f "$f" ] && grep -n -A25 'adam\.hakrb\.cc' "$f" 2>/dev/null | mask; done
section "is shop.hakrb.cc already used?"
grep -rn 'shop\.hakrb\.cc' /etc/caddy 2>/dev/null || echo "not in Caddy"
getent hosts shop.hakrb.cc || echo "no DNS record yet"
section "backup script: lines about adam"
grep -n -i 'adam' /opt/server-backup/backup-all.sh 2>&1 | mask | head -40
} > "$OUT" 2>&1
echo "Done. Report saved to $OUT (no secrets inside). Lines: $(wc -l < "$OUT")"
