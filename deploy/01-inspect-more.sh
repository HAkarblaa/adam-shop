#!/usr/bin/env bash
# Adam Shop: second READ-ONLY look at the MEME API (adam-live-api-1). Changes nothing.
# Finds where its compose file lives and how the MEME module is set up inside the image.
# Secret values are masked. Output is short on purpose so it fits on one or two screens.
set -u
mask() { sed -E -e 's/[$]2[aby][$][^ ]*/***masked***/g' -e 's/((PASS|SECRET|TOKEN|KEY|PRIVATE|JWT|SALT|DATABASE_URL)[A-Za-z0-9_]*["]?[[:space:]]*[:=][[:space:]]*).*/\1***/I'; }
C=adam-live-api-1
label() { docker inspect -f "{{index .Config.Labels \"$1\"}}" "$C" 2>/dev/null; }
WD=$(label com.docker.compose.project.working_dir); CF=$(label com.docker.compose.project.config_files)
echo "## /opt/adam-live: $(ls -A /opt/adam-live 2>&1 | tr '\n' ' ')"
echo "## /opt/adam-live/db: $(ls -A /opt/adam-live/db 2>&1 | tr '\n' ' ')"
echo "## compose dir: $WD | files: $CF"
[ -n "$WD" ] && echo "## in compose dir: $(ls -A "$WD" 2>&1 | tr '\n' ' ')"
echo "## image workdir/cmd: $(docker inspect -f '{{.Config.WorkingDir}} | {{.Config.Entrypoint}} {{.Config.Cmd}}' "$C")"
echo "## app files: $(docker exec "$C" sh -c 'ls -A' 2>&1 | grep -v node_modules | tr '\n' ' ')"
F=$(docker exec "$C" sh -c "grep -rl --include='*.js' --include='*.cjs' --include='*.mjs' -e createMeme . 2>/dev/null | grep -v node_modules | grep -v '/meme.cjs$' | head -1")
echo "## createMeme used in: $F"
[ -n "$F" ] && docker exec "$C" sh -c "grep -n -A6 'createMeme(' '$F' | head -14" | mask
echo "## meme.cjs subject/origin: $(docker exec "$C" sh -c "grep -rhoE \"subject:'[^']*'|origin='[^']*'\" --include=meme.cjs . 2>/dev/null | grep -v node_modules | sort -u | tr '\n' ' '")"
for f in $(echo "$CF" | tr ',' ' '); do echo "## ---- $f"; grep -vE '^\s*(#|$)' "$f" 2>&1 | mask; done
