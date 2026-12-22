#!/usr/bin/env bash
# Adam Shop: make one account the store admin, in the ADAM SHOP database only (adam-shop-db-1).
#   sudo bash 11-make-admin.sh
# Shows the newest accounts (name and login only, never passwords), asks which one, and asks
# again before writing. MEME's database (adam-live-db-1) is never touched.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run it with sudo:  sudo bash $0"; exit 1; }
DB=adam-shop-db-1
docker ps --format '{{.Names}}' | grep -q "^$DB\$" || { echo "$DB is not running."; exit 1; }
q() { docker exec -i "$DB" psql -U postgres -d adam -v ON_ERROR_STOP=1 -At -F ' | ' "$@"; }

# The admin table and the users table it points to, read from the database itself.
ADMINS=$(q -c "select format('%I.%I',table_schema,table_name) from information_schema.columns where table_name='store_admins' and column_name='user_id' limit 1")
[ -n "$ADMINS" ] || { echo "No store_admins table found."; exit 1; }
USERS=$(q -c "select confrelid::regclass from pg_constraint where conrelid='$ADMINS'::regclass and contype='f' limit 1")
[ -n "$USERS" ] || USERS=$(q -c "select format('%I.%I',table_schema,table_name) from information_schema.tables where table_name='users' order by table_schema='auth' desc limit 1")
echo "Admins table: $ADMINS   Users table: $USERS"
# Show only harmless columns that exist (login, name, time).
COLS=$(q -c "select string_agg(format('%I',column_name),',' order by ordinal_position) from information_schema.columns
  where format('%I.%I',table_schema,table_name)='$USERS'
  and column_name in ('email','phone','identifier','login','username','name','display_name','created_at')")
echo
echo "Newest accounts:"
q -c "select row_number() over (order by created_at desc nulls last) as n, ${COLS:-id} from $USERS order by created_at desc nulls last limit 8" 2>/dev/null \
  || q -c "select row_number() over () as n, ${COLS:-id} from $USERS limit 8"
echo
echo "Current admins: $(q -c "select count(*) from $ADMINS")"
read -r -p "Number of the account to make admin (or Enter to stop): " N
[[ "$N" =~ ^[1-8]$ ]] || { echo "Stopped. Nothing changed."; exit 0; }
ID=$(q -c "select id from $USERS order by created_at desc nulls last limit 1 offset $((N-1))" 2>/dev/null || q -c "select id from $USERS limit 1 offset $((N-1))")
[ -n "$ID" ] || { echo "No account with that number."; exit 1; }
read -r -p "Make account #$N the Adam Shop admin? Type yes: " A
case "$A" in yes|y|YES|Yes) ;; *) echo "Stopped. Nothing changed."; exit 0;; esac
q -c "insert into $ADMINS (user_id) values ('$ID') on conflict do nothing" >/dev/null
echo "Done. Admins now: $(q -c "select count(*) from $ADMINS"). Sign out and sign in again on the site."
