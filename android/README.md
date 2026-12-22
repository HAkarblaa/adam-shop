# آدم شوب (Adam Shop) Android app — `iq.hakarblaaa.alsibtain`

A Trusted Web Activity (Android Browser Helper) for the store at https://hakrb.cc/adam-shop/: the store runs in
Chrome, so web notifications (delegated to the app), camera and microphone work as on the site. Lives in the public repo HAkarblaa/adam-shop (`android/`) so the server can fetch it without a token. Copied from the
MEME app (HAkarblaa/MEME-Android, 1.0.10) with its own package, name, icon and signing key. No keys, passwords or
build outputs are ever committed.

Kept from MEME on purpose: `ManageDataLauncherActivity` and `android:manageSpaceActivity` in the manifest (without
them androidbrowserhelper 2.7.4 crashes on launch), the crash catcher (`App` + `LauncherActivity` show the saved
stack trace with a copy button), PNG notification icons, and the Robolectric tests (including the fake-Chrome launch).

## Before the first release
1. Signing key: `release/new-key.sh` creates it on the server in `~/release-secrets/adam-shop/`
   (`adam-shop-release.jks` + `signing.env`, random password, never printed). `../deploy/20-android.sh` runs the
   whole flow (code, key, build). The build image is `adam-shop-android-build` (same Dockerfile as MEME's).
2. The Play listing is the owner's existing app `iq.hakarblaaa.alsibtain`; uploads must use the upload key registered for it and gives the Play service account access.
   The first bundle may need a manual upload.
3. After Play App Signing, add the Play signing SHA-256 for `iq.hakarblaaa.alsibtain` to
   https://hakrb.cc/.well-known/assetlinks.json next to the existing entries (keep MEME's!).

## Release (on the Contabo server, with the owner's approval)
```sh
release/setup-secrets.sh                                   # once
nohup release/release.sh > release.log 2>&1 &              # build and sign only
PLAY_KEY=/home/claude/.ha-android/play-service-account.json nohup release/release.sh --upload > release.log 2>&1 &
```
`--upload` sends the bundle to closed testing (`alpha`) as a **draft**; `play_upload.py` refuses production and
versionCodes that are not higher than the ones on Play. Raise `versionCode` in `app/build.gradle` before each release.

## Tests
`./gradlew testDebugUnitTest` (8 Robolectric tests on API 34 and 35).

## History
- 1 (1.0.0): first build as `iq.adamshop.store`, launches `https://hakrb.cc/adam-shop/?launch=1` (not uploaded).
- 100 (1.1.0): same app under the owner's existing Play listing `iq.hakarblaaa.alsibtain` ("ادم شوب"); code namespace stays `iq.adamshop.store`.
