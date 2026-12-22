#!/usr/bin/env bash
# Adam Shop: create the store's one empty "workspace" row (catalog, settings) in the ADAM SHOP
# database, which the admin page needs before its first save. MEME's database is never touched.
#   sudo bash 12-init-workspace.sh
# Shows the table first, asks, then inserts one row only if the table is empty.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run it with sudo:  sudo bash $0"; exit 1; }
DB=adam-shop-db-1
q() { docker exec -i "$DB" psql -U postgres -d adam -v ON_ERROR_STOP=1 -At -F ' | ' "$@"; }

echo "== lamsa_workspace columns (name | type | not null | default)"
q -c "select a.attname, format_type(a.atttypid,a.atttypmod), a.attnotnull, pg_get_expr(d.adbin,d.adrelid)
      from pg_attribute a left join pg_attrdef d on d.adrelid=a.attrelid and d.adnum=a.attnum
      where a.attrelid='public.lamsa_workspace'::regclass and a.attnum>0 and not a.attisdropped order by a.attnum"
ROWS=$(q -c "select count(*) from public.lamsa_workspace")
echo "Rows now: $ROWS"
[ "$ROWS" = 0 ] || { echo "The row already exists. Nothing to do."; exit 0; }

# Values for the columns that must be filled; every other column keeps its default.
cols=$(q -c "select a.attname from pg_attribute a left join pg_attrdef d on d.adrelid=a.attrelid and d.adnum=a.attnum
      where a.attrelid='public.lamsa_workspace'::regclass and a.attnum>0 and not a.attisdropped")
NAMES="id"; VALUES="true"
for c in $cols; do
  case "$c" in
    revision) NAMES="$NAMES,revision"; VALUES="$VALUES,0";;
    catalog)  NAMES="$NAMES,catalog";  VALUES="$VALUES,'{\"categories\":[],\"products\":[],\"banners\":[]}'";;
    settings) NAMES="$NAMES,settings"; VALUES="$VALUES,'{\"name\":\"آدم شوب\",\"contact\":\"\",\"delivery\":4000}'";;
  esac
done
echo
echo "Will run: insert into lamsa_workspace ($NAMES) values (...empty store...)"
read -r -p "Create the empty store row in the ADAM SHOP database? Type yes: " A
case "$A" in yes|y|YES|Yes) ;; *) echo "Stopped. Nothing changed."; exit 0;; esac
q -c "insert into public.lamsa_workspace ($NAMES) values ($VALUES)" >/dev/null
echo "Done. Rows now: $(q -c "select count(*) from public.lamsa_workspace"). Reload the site (Ctrl+Shift+R)."
