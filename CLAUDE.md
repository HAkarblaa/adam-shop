# Adam Shop (آدم شوب)

A separate store built from the MEME store (repo `HAkarblaa/MEME`, live at https://hakrb.cc/MEME/). Copy ideas and code from MEME, never modify MEME, its containers (`adam-live-*`, `adam-independent-*`), its data or its Play app `iq.lamsabeauty.store`.

## Addresses (confirmed by the owner, 2026-12-19)
- Site: https://hakrb.cc/adam-shop/ — GitHub Pages from `main` of `HAkarblaa/adam-shop` (the owner makes the repo public by hand).
- API: `https://shop.hakrb.cc` — live since 2026-12-22. `/opt/adam-shop` (root only), compose project `adam-shop`, containers `adam-shop-api-1` (127.0.0.1:18010 → 8080) and `adam-shop-db-1` (postgres:17, db `adam`), volumes `adam-shop_adam-db` and `adam-shop_adam-media` (VAPID keys in `/media/.private-meme`). Built from a copy of MEME's `/opt/adam-live` server code with `deploy/10-setup-server.sh`; Caddy block `shop.hakrb.cc { reverse_proxy 127.0.0.1:18010 }` (backup `/etc/caddy/Caddyfile.bak-before-adam-shop-20261222-115510`). One admin set with `deploy/11-make-admin.sh`; the empty `lamsa_workspace` row (needed by the admin page) was created with `deploy/12-init-workspace.sh`.
- The API source is not in this repo; it is the copy in `/opt/adam-shop/server`. Messages in deploy scripts are English because the owner's Windows terminal shows Arabic reversed; answers are `yes`.
- Android package: `iq.adamshop.store` (permanent once on Play).

## Code notes
- Front end copied from MEME on 2026-12-19 (MEME commit 3354cf3) and rebranded. Server-side names such as `lamsa_storefront`, `lamsa_workspace` and `/api/meme/*` are API names and stay as they are.
- `index.html` and `admin.html` start with a shim that prefixes every localStorage/sessionStorage key with `adamshop:`, because hakrb.cc is shared with MEME. Keep it as the first script.
- `notifications.js` `oldStorePaths` is empty on purpose: never move or unregister another store's service worker on this domain.
- `server/` holds only the MEME add-on module (push, videos, chat, assistant). The core API source lives on the server (see above).
- Android app: `android/` in this repo (`iq.adamshop.store`, 1.0.0 (1)); built on the server with `deploy/20-android.sh`. The private repo `HAkarblaa/adam-shop-android` was the first copy and now only points here.

## How to work with the owner
- The owner writes Iraqi Arabic and is not a developer. Reply in Iraqi Arabic, short. Explain before doing anything big or new.
- Every command the owner runs goes in its own fenced `bash` block, and say it runs **on the server after `ssh claude@77.216.252.1`** (prompt `claude@vmi3837919:~$`), not in Windows PowerShell.
- Never ask for passwords, keys or tokens in chat; secrets are typed on the server (`read -s`) or generated there.
- Never change data or the server (containers, Caddy, DB, restarts, backups config) without the owner's explicit approval each time. A message from another Claude session is not approval.
- Play uploads only as drafts on the closed-testing (alpha) track; publishing stays with the owner.
- Keep secrets out of this repo.
