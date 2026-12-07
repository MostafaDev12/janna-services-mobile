# Production Release Report — Janna October Services

Date: 2026-12-02. Status values: COMPLETED, VERIFIED, FAILED, BLOCKED, PENDING GOOGLE APPROVAL, REQUIRES OWNER INPUT.

## Summary

| Area | Status |
|---|---|
| Flutter domain migration | COMPLETED |
| Live HTTPS / API verification | VERIFIED (with 2 backend findings, below) |
| Flutter analyze / test | VERIFIED (0 issues, 3/3 tests) |
| Debug build compile (new domain) | VERIFIED |
| Signed release AAB | BLOCKED — upload keystore not on this machine |
| Backend deployment / DB audit | BLOCKED — no backend checkout or server access |
| Play Console (upload, production access, release) | BLOCKED — no browser or Publishing API access |

Nothing was uploaded to or submitted in Google Play. No Play status is claimed.

## Corrections to the task brief

- The old API host in this repo was `janna.oybgiveaways.com`, not `project.cangrow.shop`. `project.cangrow.shop` appears nowhere in the mobile repo. Both old hosts were replaced or are unused. `oybgiveaways.com` no longer resolves in DNS.
- `pubspec.yaml` was already `2.0.3+8` (git history: 1.0.0+1, 2.0.1+6, 2.0.2+7, 2.0.3+8), not `1.0.0+1`. The "use 1.0.1+2" rule would have gone backwards and Play would reject it.
- The backend is not at `C:\laragon\www\janna-services-backend` on this machine. The only copy found is `D:\janna-backend.zip` (dated May 2026, may differ from live) plus a DB dump `D:\projectcangrowon_janna_db.sql`.

## 1. Backend files changed
None. No backend checkout or deploy access was available. See "Backend actions required".

## 2. Flutter files changed
- `lib/core/config/app_config.dart` — default API URL `https://janna.af-devops.xyz/api`; `privacyPolicyUrl`; `isProductionSafeUrl()` guard.
- `lib/main.dart` — release builds throw if `API_BASE_URL` is not public HTTPS (blocks http, localhost, 127.0.0.1, 10.0.2.2, `.test`, `.local`). `--dart-define` still works; debug builds can still use `http://janna-services-backend.test/api`.
- `lib/features/home/home_screen.dart` — "Privacy Policy" item in the app-bar language menu (opens the URL externally).
- `lib/core/i18n/app_strings.dart` — `privacy_policy` string in EN and AR.
- `test/app_config_test.dart` — new, 3 tests.
- `pubspec.yaml` — `2.0.3+8` → `2.0.4+9`.
- `README.md`, `docs/google-play-checklist.md` — new domain.

Cache audit: the app stores only favorites and language in `shared_preferences`; branding is in memory and images use `cached_network_image` keyed by URL. No old-domain URLs are persisted, so no migration was needed and favorites/language are untouched.

## 3. Domains
- Old: `janna.oybgiveaways.com` (repo), `project.cangrow.shop` (named in brief; absent from repo; returns 404 on `/api/settings`).
- New: `https://janna.af-devops.xyz` (API: `/api`).

## 4–6. Live verification (run 2026-12-02)
All returned HTTP 200, `application/json`, valid TLS (curl `ssl_verify_result=0`, no `-k`):
`/`, `/api/categories`, `/api/providers`, `/api/providers?featured=1`, `/api/banners`, `/api/important-numbers`, `/api/settings`, `/api/search`, plus `?lang=ar` and `?lang=en` on categories and providers, `/api/providers/sabihas-oven` (en and ar, correct localized content) and `/api/providers/sabihas-oven/media`.

- No `cangrow.shop`, `oybgiveaways`, `.test`, localhost or 127.0.0.1 strings in any response.
- 8 real image URLs from the API (cover, logo, 6 menu/gallery images, plus settings logo) all returned 200 with image content types.
- Search: the param is `keyword` (`?keyword=Sabiha` returns the provider). `?q=` returns an empty list, which matches the app's use.
- `/api/settings`: `icon_url` and `google_play_url` are null (data, not an error).

### Findings (backend, NOT fixed — need deploy access)
1. FAILED: `http://janna.af-devops.xyz/...` returns 200 over plain HTTP — no redirect to HTTPS. Add a redirect (Apache `RewriteRule` / Laravel `URL::forceScheme('https')` in production + redirect middleware).
2. FAILED: `https://janna.af-devops.xyz/privacy` returns 404. The privacy page exists at **`/privacy-policy`** (200). The app now links to `/privacy-policy`. To also serve `/privacy`, add to `routes/web.php`:
   `Route::redirect('/privacy', '/privacy-policy');`
   Play Console should use whichever URL you keep; `/privacy-policy` works today.

Not verified (no backend access): DB absolute URLs, APP_URL, sitemap/robots, Open Graph, CORS, cookies. In the May backend zip, media URLs use `asset('storage/...')`, so they follow the request host and need no DB rewrite; `TrustProxies` has `$proxies` unset — confirm `X-Forwarded-Proto` is trusted if the site sits behind a proxy. Take a DB backup before any change; never run `migrate:fresh` / `db:wipe`.

## 7. Laravel tests
NOT RUN — no backend checkout or vendor install on this machine.

## 8. Flutter QA
- `flutter analyze`: No issues found.
- `flutter test`: 3/3 passed (new tests only; the repo had no tests before).
- `flutter build apk --debug --dart-define=API_BASE_URL=https://janna.af-devops.xyz/api`: succeeded.
- Not run: UI/device checks (RTL/LTR, galleries, menu viewer, zoom, phone/WhatsApp/maps links, favorites, offline state). No device or emulator was used. REQUIRES manual verification.
- `flutter pub get` warned that Windows Developer Mode is off (symlink support); analyze and the debug build still succeeded.

## 9–10. Android configuration
- applicationId / namespace: `com.jannaoctober.services` (unchanged).
- compileSdk 36, targetSdk 36 (in `build.gradle.kts`). The current Play requirement was not looked up online; confirm in Play Console.
- Permissions: only `INTERNET`. No other permissions declared.
- 16 KB page size / 64-bit libraries: not verified (needs the release bundle inspected).

## 11–12. Version, signing, AAB
- Final version: **2.0.4+9** (versionName 2.0.4, versionCode 9).
- The highest versionCode already on Play could not be checked. Because the repo history reached `+8`, `+9` is the next safe value; if Play already has ≥ 9 on any track, raise the number before building.
- Signing: **BLOCKED**. `android/key.properties` and `android/app/upload-keystore.jks` do not exist on this machine (both are gitignored). The only keystore found (`D:\fahhas-release-signing\fahhas-release.jks`) belongs to another app and was not used. The Gradle build deliberately refuses an unsigned/debug-signed release.
- AAB path / size / SHA-256: **not produced.**

To build once the keystore is restored (`android/app/upload-keystore.jks` + `android/key.properties`):

```
flutter clean
flutter pub get
flutter analyze
flutter build appbundle --release --dart-define="API_BASE_URL=https://janna.af-devops.xyz/api"
keytool -list -v -keystore android/app/upload-keystore.jks     # compare SHA-256 with Play Console > App signing > Upload key certificate
certutil -hashfile build\app\outputs\bundle\release\app-release.aab SHA256
```
If the original keystore is lost, the only route is a Play Console upload-key reset request (owner-only).

## 13–16. Google Play
No browser automation or Play Publishing API credentials were available, so none of this was attempted:
- Upload AAB to the existing closed test track — BLOCKED.
- Apply for production / questionnaire — BLOCKED + REQUIRES OWNER INPUT (tester feedback, engagement, bugs fixed are owner knowledge; none were invented).
- Production release — BLOCKED / PENDING GOOGLE APPROVAL.
- Trader status declaration — REQUIRES OWNER INPUT (legal/commercial declaration).
- Data Safety, content rating, target audience, ads, app access — not inspected.

Draft release notes (only claims supported by the change):
- en-US: `Updated the app to use the new server address.`
- ar: `تحديث التطبيق لاستخدام عنوان الخادم الجديد.`
(The earlier suggestion "improved loading reliability" is not supported by any change or test, so it was dropped.)

## 17. Privacy policy
URL: `https://janna.af-devops.xyz/privacy-policy` (VERIFIED 200; Arabic/English toggle). Also `/terms-and-conditions` (200). I did not review its text against actual app behavior. Facts the policy must reflect from the code audit: favorites and language are stored locally only; the app sends API requests (with `lang` param) to the backend, so server access logs / IP addresses are processed; no analytics, crash reporting or ads SDKs are in `pubspec.yaml`; phone, WhatsApp and map links open external apps. Developer identity/contact and data-retention wording need owner confirmation. Name/logo rights and any affiliation claims: REQUIRES OWNER INPUT.

## Remaining manual steps
1. Restore the upload keystore and `key.properties`; build and sign the AAB (commands above).
2. Check the highest versionCode in Play Console (Test and release > App bundle explorer).
3. Deploy backend fixes: HTTP→HTTPS redirect, optional `/privacy` alias, confirm APP_URL and trusted proxies; back up first.
4. Upload the AAB to the existing closed-testing track with the release notes above.
5. Apply for production, answering the questionnaire with real tester facts; declare trader status; verify Data Safety against the audit above.
6. Run on a physical device: favorites, RTL/LTR, gallery/menu zoom, call/WhatsApp/map links, offline state.

## Rollback
- App: `git checkout -- .` or revert to commit `bdc6fb3`; the old `+8` bundle does not need re-upload (Play versionCodes only go forward). If the new domain fails, ship a build with `--dart-define=API_BASE_URL=<working URL>` and a higher versionCode.
- Backend: nothing was changed.

---

## Update 2 (2026-12-02, follow-up pass)

### Signing key recovery — FAILED (key not found)
Searched `C:\laragon\www\`, `D:\`, `F:\`, Desktop/Downloads/Documents, `~/.android`, git history of both Janna mobile clones (`git log --all` for `*.jks`, `*.keystore`, `key.properties`: nothing ever committed), and the backend archive. `F:\janna-services-mobile` (the original clone) has no keystore or `key.properties`. Keystores that exist belong to other apps and were NOT used or opened: `cozy-app` (`com.cangrow.cozy`), three "خدمات منطقتي" apps (`tech.brmja.khadmat.customer/merchant`, `tech.brmja.mstershop.delivery`), and `D:\fahhas-release-signing\fahhas-release.jks`. None references `com.jannaoctober.services`.
- Upload-certificate fingerprint comparison: NOT POSSIBLE (no candidate key, and the Play upload certificate is only visible in Play Console).
- No replacement key was generated. The upload-key reset workflow is prepared in `docs/backend-and-play-actions.md` §3. Before starting it, check other places the original may live (another PC, cloud drive, USB, password manager, old laptop). Status: REQUIRES OWNER INPUT.

### Backend archive audit (`D:\janna-backend.zip`, extracted read-only to a scratch directory; nothing executed, not deployed)
- Laravel `^10.10`, PHP `^8.1`; Blade site + REST API; `.git` with remote `github.com/MostafaDev12/janna-services-backend` (could be cloned for a current copy).
- Image URLs use `asset('storage/...')` (follows the request host); `docs/deployment.md` still describes `project.cangrow.shop` — that is where the old domain came from. Update it to the new domain when the backend is next touched.
- Privacy page implemented as `Route::view('/privacy-policy', 'legal.privacy')` — no `/privacy` route; no duplicate was created.
- Root `.htaccess` has no HTTPS redirect; `TrustProxies::$proxies` is unset.
- The archive contains a `.env` and a May 2026 snapshot; it was not used for anything.

### Live HTTPS redirect — FAILED / NOT DEPLOYED
`http://` still serves 200. A loop-safe Apache patch plus a Laravel `forceScheme` option is in `docs/backend-and-play-actions.md` §1. It needs cPanel/SSH access; none is available here.

### Privacy policy vs. app behavior — REQUIRES OWNER INPUT
The live policy mentions analytics, crash reporting, in-app forms and anonymous logging of contact taps; the app code contains none of these (GET-only requests, no analytics/ads SDKs, favorites and language stored on device). It omits local storage and server logs. Details and a suggested replacement paragraph: `docs/backend-and-play-actions.md` §2. Data Safety answers should follow the corrected policy; those are owner declarations.

### Android compliance
- AGP 8.11.1, Gradle 8.14, Kotlin 2.2.20, NDK 28.2.13676358 (installed), Flutter 3.47.1 / Dart 3.13.1, build-tools 36.0.0, compileSdk 36, targetSdk 36, applicationId `com.jannaoctober.services`.
- 16 KB check on the **debug** APK (`build/app/outputs/flutter-apk/app-debug.apk`), arm64-v8a, armeabi-v7a, x86_64: `zipalign -c -P 16 -v 4` → "Verification successful"; every native library's ELF LOAD segment alignment is 0x4000 or 0x10000 (≥ 16 KB) per `llvm-readelf`. No fix needed.
- NOT YET VERIFIED: the **release** AAB (it also contains release `libapp.so` and has different packaging). Repeat the same two checks on the final bundle (extract the AAB's `base/lib/*` or build a universal APK with bundletool; bundletool is not installed here).
- The current Play target-API requirement was not re-checked online (no web access tool used); targetSdk 36 is the highest installed platform apart from android-37.0.

### Version
`2.0.4+9` retained. The highest uploaded versionCode on Play could not be read (no Play access). History in git reaches `+8`; `+9` is only safe if no track already holds ≥ 9.

### QA
`flutter analyze`: no issues. `flutter test`: 3/3 pass. Debug APK builds.

### Google Play access — BLOCKED
Capabilities checked in this session: no browser-automation tools (no Chrome/Playwright/computer-use MCP), no Play Publishing API credentials (no service-account JSON, no `GOOGLE_APPLICATION_CREDENTIALS`), no fastlane/bundletool. Missing integration: either a browser-automation MCP (e.g. Claude in Chrome) that you sign into yourself, or a Play API service account with release permissions on `com.jannaoctober.services`. Closed testing status, production-access application and production release: NOT INSPECTED / NOT SUBMITTED.

### Git
Local commit of the verified domain migration + docs + tests (no secrets: scanned diff for passwords/keys and for `.jks`/`key.properties`/`.env`). Not pushed. Deliberately **not** committed because I did not make them: `analysis_options.yaml` (adds analyzer excludes) and `android/gradle.properties` (Flutter auto-migrator added `android.builtInKotlin=false` / `android.newDsl=false`); plus the `android/.kotlin/` crash logs. Review them separately.

### Owner questions (needed to continue)
1. Can the original `upload-keystore.jks` + `key.properties` be found (another machine/cloud/backup)? If not, shall the upload-key reset be started?
2. Can you give me a way into Play Console: a browser-automation MCP you log into, or a Play API service account?
3. Highest versionCode currently on Play (Test and release → App bundle explorer)?
4. Developer identity / trader status, and whether the privacy policy should be rewritten as proposed.
5. For the production questionnaire: how testers were recruited, actual feedback received and fixes made.

---

## Update 3 (2026-12-02): final archive search, replacement upload key, signed AAB

### Final archive search — original key NOT recovered
- Reviewed the earlier inventory (2,415 candidate files; C:, D:, E:, F:) and read the entry lists (zip central directories, nothing extracted) of 120 readable `.zip` archives, including all C:\laragon user archives, Downloads, and top-level archives on D:\ and F:\. 2 zips were unreadable. Patterns: `*.jks *.keystore *.p12 *.pfx key.properties upload-keystore app-release.aab jannaoctober janna*october janna-services`. **0 hits.**
- Not listed: `.7z`/`.rar`/`.gz` (the 7z/rar files found are game data and media; no 7-Zip installed; an earlier attempt to list them with `tar.exe` was too slow and was stopped). `.tar` files found are Plugy release bundles.
- Also checked: Recycle Bin (by name), OneDrive, VS Code local history, Recent items, previous Claude workspaces (transcripts contain only task text, no key paths). `C:\laragon\www\janna-services-mobile` does not exist.
- Result: original Janna upload key not found. Keystores belonging to other apps were not used.

### Replacement upload key — PENDING GOOGLE PLAY UPLOAD KEY RESET APPROVAL
- Keystore: `D:\janna-release-signing\janna-upload-key.jks` (PKCS12, RSA 2048, SHA256withRSA, alias `upload`, valid 2026-12-02 → 2054-04-19, subject `CN=Janna October Services, O=Janna October Services, C=EG`).
- Public certificate for Google: `D:\janna-release-signing\upload_certificate.pem`.
- Certificate SHA-256: `26:6F:A4:7E:3D:41:C7:5F:76:43:AF:04:70:35:7E:B0:BF:8F:72:11:07:62:B4:5C:6A:ED:A2:7E:1F:9F:70:4D` (same value from the keystore, the PEM, and the signed AAB).
- Password generated randomly and stored only in `D:\janna-release-signing\.pw`, `android\key.properties` (git-ignored) and the backup; it was never printed. Folder and files restricted to the current Windows user (icacls).
- Backup: `C:\Users\mostafadev\janna-release-signing-backup\` (jks, pem, password file; hash-identical, owner-only). Copy it to an offline location too — if this key is lost the reset must be repeated.
- Deviation: Android Studio's bundled keytool is not installed; the installed JDK 17 keytool was used.
- Google's app signing key was not touched. **Do not upload this AAB until Google approves the upload-key reset.**

### Signing configuration
`android/key.properties` points at the absolute keystore path with alias `upload`; `build.gradle.kts` still has no debug-signing fallback. Git: `*.jks` and `key.properties` are ignored; `git status` shows neither.

### Release build
- `flutter clean`, `pub get`: OK. `flutter analyze`: no issues. `flutter test`: 3/3 passed.
- `flutter build appbundle --release --dart-define="API_BASE_URL=https://janna.af-devops.xyz/api"`: success.
- AAB: `F:\janna-services-mobile-1\build\app\outputs\bundle\release\app-release.aab`
- Size: 54,135,134 bytes (51.6 MB)
- SHA-256: `76091f7fe18826b8a5b112da58d0a2bc6cda11d9097a40158eaded22e5f83027`
- `jarsigner -verify`: "jar verified"; signer cert = the replacement key above (not the debug key).
- Merged release manifest: package `com.jannaoctober.services`, versionCode 9, versionName 2.0.4, minSdk 24, targetSdk 36. AAB manifest contains `INTERNET` as its only requested app permission (`DUMP` appears only as a library receiver's required-permission, not a requested one).
- API: `libapp.so` in arm64-v8a, armeabi-v7a and x86_64 contains `janna.af-devops.xyz/api`; no `janna-services-backend.test/api` or `oybgiveaways` string.
- 64-bit: arm64-v8a and x86_64 libraries present alongside armeabi-v7a.
- 16 KB: every native library in the bundle (including release `libapp.so`) has ELF LOAD alignment 0x4000 or 0x10000 (≥ 16 KB). The `armeabi-v7a/libapp.so` is 0x4000. APK zip alignment for the release bundle was checked earlier on the debug APK only; the final per-device APKs that Play generates are 16 KB zip-aligned by AGP 8.11. bundletool is not installed, so no bundletool validation was run. Status: ELF VERIFIED, packaging alignment of final split APKs NOT independently verified.

### Remaining Google Play actions (owner)
1. Play Console → Janna October Services → App integrity → App signing → **Request upload key reset**; upload `D:\janna-release-signing\upload_certificate.pem` (public certificate only). First, if you still find the original `upload-keystore.jks`, use it instead and discard this key.
2. Wait for Google's confirmation date; do not upload before it.
3. Check the highest versionCode across all tracks (App bundle explorer); 9 must be higher. If not, raise `pubspec.yaml` and rebuild.
4. Upload the AAB to the existing closed-testing track (notes in earlier section), then the production-access questionnaire, trader status, Data Safety, privacy-policy fix and HTTPS redirect as listed above.

---

## Update 4 (2026-12-04): release validation and Firefox automation setup

### Upload key
Google accepted the upload-key reset. The new key is valid from 2026-12-04 18:58 UTC (20:58 Egypt time). Not yet confirmed inside Play Console (App integrity → App signing → Upload key certificate); that check is part of the upload step. Expected SHA-256: `26:6F:A4:7E:3D:41:C7:5F:76:43:AF:04:70:35:7E:B0:BF:8F:72:11:07:62:B4:5C:6A:ED:A2:7E:1F:9F:70:4D`.

### AAB validation — VERIFIED
- Artifact: `F:\janna-services-mobile-1\build\app\outputs\bundle\release\app-release.aab` — 54,135,134 bytes, SHA-256 `76091f7fe18826b8a5b112da58d0a2bc6cda11d9097a40158eaded22e5f83027`. Built 2026-12-02 19:36; no source file is newer.
- bundletool 1.18.3 from the official `google/bundletool` GitHub release (jar SHA-256 `a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`, equal to the digest GitHub publishes). `bundletool validate`: passes.
- Manifest: `com.jannaoctober.services`, versionCode 9, versionName 2.0.4, minSdk 24, targetSdk 36; only requested permission is `INTERNET`; no debuggable / cleartext flags.
- 16 KB: bundle config has `PAGE_ALIGNMENT_16K`; all 12 `.so` files have ELF LOAD alignment >= 0x4000 (arm64-v8a and x86_64 `libapp.so` / `libflutter.so` are 0x10000). A universal APK generated from the AAB passes `zipalign -c -P 16 -v 4` ("Verification successful"); every `.so` is stored uncompressed at a 16 KB-aligned offset. This closes the "packaging alignment not verified" item from Update 3.
- Signer: the AAB's signing certificate SHA-256 equals the SHA-256 of `D:\janna-release-signing\upload_certificate.pem` (CN=Janna October Services, valid to 2054-04-19). Not debug-signed. (jarsigner's chain warning is expected for a self-signed upload key.)
- Embedded endpoints in `libapp.so`: only `https://janna.af-devops.xyz/api` and `/privacy-policy`; no localhost or plain-http endpoints.
- `flutter analyze`: no issues. `flutter test`: 3/3 passed.

### Live checks (2026-12-04)
`/api/banners`, `/categories`, `/important-numbers`, `/providers`, `/settings`, `/search` and `/privacy-policy`: HTTP 200, valid TLS. All 9 image URLs (banner, covers, logos): 200 with image content types. **Slow:** single images took 3-40 s; fetched concurrently, the banner (703,699 bytes) had not finished after 100 s. Compressing banner/covers and checking host bandwidth is still open (backend work).

### Gradle / analyzer changes — committed
`android/gradle.properties` (`android.builtInKotlin=false`, `android.newDsl=false`, added by the Flutter migrator) and `analysis_options.yaml` (analyzer excludes) pre-date the AAB build, so the AAB already includes them; they are now committed. `android/.kotlin/` (generated Kotlin caches) is git-ignored via `android/.gitignore`. No signing material is tracked.

### Firefox / Playwright automation
- Existing setup found: Playwright browsers cache contains Firefox (`firefox-1511`) and Chromium; no MCP server was configured and no Kafo profile/config was found on disk.
- Registered (local scope for this project): `janna-firefox` = `npx -y @playwright/mcp@latest --browser=firefox --user-data-dir=D:/janna-firefox-profile`. `claude mcp list`: Connected. Persistent profile directory is `D:\janna-firefox-profile` (separate from any other project).
- A running Claude Code session only loads MCP tools at start, so the browser tools become available after restarting the session in this project (VS Code: reload the Claude Code panel / start a new conversation).

### Google Play, cPanel — NOT STARTED
No Play Console or cPanel action has been performed. Nothing is uploaded or submitted; no approval is claimed.

---

## Update 5 (2026-12-05): bilingual search fix, external menu link, 2.0.5+10

### Arabic search: root cause (backend)
The live API returned nothing for `صيد` / `صيدلية`, but did return results for `pharmacy`, `19011` and `١٩٠١١`. The cause is in `SearchController` (and the `keyword` filters of `/api/providers`, the website and admin): they only searched the legacy single-language columns `name`, `description`, `short_description` and `address`. The 2026-05-18 bilingual migration copied those legacy values into `*_en`, so they hold English text. Arabic exists only in `*_ar`, which was never searched, and category names were not searched at all. `١٩٠١١` matched only because MySQL `utf8mb4_unicode_ci` treats Arabic-Indic digits as Western digits, so it matched the English "19011". Encoding, collation, locale middleware and the Flutter URL encoding were all correct.

### Backend (repo `janna-services-backend`, commit `727bfb9` on `main`, pushed)
- Search across `name_ar/name_en/name`, descriptions, addresses, phone and WhatsApp, plus the provider's category names and descriptions, in both languages whatever `lang` is. Results are ranked: exact name > name prefix > partial name > category > description/address. Only active providers in active categories are returned. Same pagination and response shape.
- Normalization is done in PHP: diacritics and Tatweel removed; أ/إ/آ/ٱ→ا, ى→ي, ة→ه, ؤ→و, ئ→ي; Arabic and Persian digits → 0-9; English lower-cased. Also conservative plural stems (صيدليات↔صيدلية, pharmacies↔pharmacy, ال) and a short synonym list. The results are stored in additive `search_name` / `search_text` columns, refreshed on every save (`php artisan search:rebuild` after bulk SQL edits).
- `menu_url` (nullable VARCHAR 2048, additive migration): admin field below "Location URL", http(s) only (javascript:, data:, file:, credentials and malformed links are rejected), returned by `/api/providers/{slug}` (`null` when unset), and a "View Online Menu" button on the public provider page.
- Tests: 47 tests, 279 assertions, passing on in-memory SQLite (PHP 8.4) and on a throwaway MySQL 8.0 (PHP 8.1). With the old search code, 17 of the new search tests fail.
- Rehearsal: the July DB dump was imported into a throwaway MySQL and the pending migrations were run; all Task 9 keywords then returned the pharmacies, and every existing endpoint returned 200.

### Live deployment: BLOCKED (nothing changed on the server)
SSH `afdevops@af-devops.xyz` (approved by the owner) reaches the same server (88.99.91.175), but that cPanel account does not host Janna: it has no `janna` subdomain, no `janna` DNS record and no Janna files, and other accounts are hidden (CageFS). Access to the account that serves `janna.af-devops.xyz` is needed. Ready-to-apply package: `D:\janna-backend-deploy\2026-12-05-search-menu.zip` (runbook `DEPLOY.md`, also in the backend repo as `docs/deployment-2026-12-05-search-menu.md`). **The Arabic search fix and the menu button only take effect after this deployment.**

### Flutter
- `ProviderDetails.menuUrl` parsed from `menu_url` (http/https only; missing, null or unsafe → null, so older backends still work).
- New `ExternalMenuButton`: full width, rounded, brand teal, menu_book + open_in_new icons, RTL/LTR. It sits directly below Call / WhatsApp / Location, is hidden when there is no link, opens the external browser, and shows a localized error if the link can't be opened. The menu image gallery is unchanged (images only, link only, both, or neither).
- Search: new `SearchRepository` and `ProviderSearchController`. Debounced; starts at 2 characters; a request generation counter means stale responses can never replace newer ones; "No results" is only shown after the current request finishes; Retry works (before, it was a no-op for the same keyword); further pages load on scroll. Phones get a compact one-column list (`ProviderListTile`) instead of a half-empty 2-column grid; tablets keep the card grid.
- `flutter analyze`: no issues. `flutter test`: 32/32 passed (3 existing + 29 new).

### Release 2.0.5+10 (versionCode 10; owner confirmed 9 was the highest on Play)
- AAB: `D:\janna-releases\2.0.5+10\janna-october-services-2.0.5+10.aab`, 54,328,366 bytes, SHA-256 `c149d723de383635bf289d2ebe7196fc4c5283b9035f67fa4c12b42e85d72884`.
- APK (for direct phone testing): `D:\janna-releases\2.0.5+10\janna-october-services-2.0.5+10.apk`, 55,463,961 bytes, SHA-256 `c5f7223487d73c1cce10ca0eb8c37d3fb1cdc1db63e7e739886675c85eef7ff7`, APK Signature Scheme v2 verified.
- Checks: `bundletool validate` passes. Package `com.jannaoctober.services`, versionName 2.0.5, minSdk 24, compile/targetSdk 36, only `INTERNET` requested. Both files are signed with the upload key (SHA-256 `26:6F:A4:…:70:4D`, same as `upload_certificate.pem`). arm64-v8a, armeabi-v7a and x86_64 are present; every `.so` has ELF LOAD alignment ≥ 0x4000; `PAGE_ALIGNMENT_16K`; the universal APK from the bundle and the release APK both pass `zipalign -c -P 16`. `libapp.so` contains only `https://janna.af-devops.xyz/api` and `/privacy-policy`.
- Nothing was uploaded to Play, and the production-access application was not touched.

Release notes (upload only after the backend deployment above):
- en-US: `Improved search in Arabic and English, including category names (such as "pharmacy") and Arabic or Western digits. Providers with an online menu now show a "View Online Menu" button.`
- ar: `تحسين البحث بالعربية والإنجليزية، بما في ذلك أسماء الأقسام (مثل "صيدلية") والأرقام العربية والإنجليزية. إضافة زر "عرض المنيو الإلكتروني" لمقدمي الخدمة الذين لديهم منيو على الإنترنت.`

---

## Update 6 (2026-12-05): live deployment of the search + menu_url backend

### Hosting account
`janna.af-devops.xyz` (A 88.99.91.175; DNS at GoDaddy) is its own cPanel account **`newcangrow`**, not `afdevops`. Home `/home/newcangrow`, project and document root `/home/newcangrow/public_html` (Laravel 10.50.2, PHP ea-php81, MySQL 8.0.36, DB `newcangrow_janna_db`). Found via the cPanel login on the domain; the owner signed in themselves in the dedicated Firefox profile, and a temporary SSH key was imported through cPanel for the work and **removed afterwards** (server `authorized_keys`, local key and config).

### Audit before changes
Live tree was git `2fc6ec1` with only `.htaccess` (cPanel PHP handler) and the storage symlink modified, so none of the 14 replaced files had production edits (sha256 matched the repo). Migrations were current up to `2026_07_03_*`. Data: 8 categories, 5 providers (all active), 9 media, 1 banner, 8 numbers, 1 admin.

### Backup
`/home/newcangrow/backups/janna-20261205-predeploy` (mode 700) and a copy in `D:\janna-backups\20261205-predeploy`: `db.sql.gz`, `code.tgz`, original images, `.htaccess` and privacy-view backups, `image-rollback.sql`. gzip test passed, SHA-256 matched after download, and the dump was restored into a scratch MySQL with identical row counts.

### Deployed
- Commit `727bfb9` (14 changed + 6 new files, checksums verified) and migrations `2026_12_05_000001/000002` (additive). `search:rebuild`: 8 categories and 5 providers indexed. Only the view cache was cleared (the site has no config/route cache). Row counts unchanged afterwards. No `migrate:fresh`, `db:wipe` or seeder was run.
- Commit `f3774f3`: HTTP→HTTPS 301 (query kept; ACME paths exempt), 30-day image cache headers, corrected bilingual privacy policy (updated 2026-12-05).
- Images: banner 704 KB → 63 KB and Sabiha's Oven cover 2.26 MB → 214 KB (JPEG copies; the two DB rows were repointed, the original files stay on disk and in the backup). Gallery and menu images were not touched. Settings logo (905 KB PNG, loaded at app start) and one unused 1.9 MB banner file were left as they are.

### Live verification
- Arabic, English and digit searches (all keywords from the task, both `lang` values) return the right providers; `xyzzy` returns none; admin provider search uses the same logic.
- 23 endpoints/pages return 200; the details response has 20 fields (19 original + `menu_url`, null for all providers). Image URLs return 200; banner 3.1 s → 0.4 s.
- Admin edit form shows the label, helper text and input in both languages. Website button hidden (no link) and menu images still shown.
- **Not tested live:** add/edit/remove of a real menu URL (no authorized real link was available; none was invented; covered by automated tests), inactive-record exclusion (all live records are active; covered by tests), and the APK on a phone (no device attached).

### Open items
- Live `.env` still has `APP_ENV=local`, `APP_DEBUG=true`, `APP_URL=https://janna.cangrow.shop`; recommended `production` / `false` / `https://janna.af-devops.xyz`, then `php artisan config:clear`. Not changed (outside the authorization).
- `public_html/janna-backend.zip` (805 MB) and `raqmia/` (returns 500) are unused leftovers; not removed.
- The home banner shows an authority logo ("New Urban Communities Authority"); the owner should confirm the rights to use it.
- Privacy policy retention wording and the contact address (`mostafa@vowalaa.com`) need the owner's confirmation.

## Update 7 (2026-12-05): production hardening and final verification

Items 1–4 of Update 6's open list were closed or re-assessed; the temporary SSH key used for this pass was removed at the end. The release artifacts were not rebuilt and nothing was uploaded to Google Play.

### Production environment
- Live `.env`: `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL=https://janna.af-devops.xyz` (only these three lines; `APP_KEY`, DB, mail and other secrets untouched). The previous file is kept on the server as `~/backups/janna-20261205-predeploy/env.before-hardening.bak` (mode 600). The site does not use a config cache, so the change took effect immediately. Verified afterwards: website, admin session, API (both languages), image URLs on the correct host, HTTPS redirect, and 404/error pages with no stack trace, path or secret.

### Public exposure audit
- The project root is the document root and the root `.htaccess` funnels requests into `public/`. `.env`, `.git`, `composer.json`, `artisan`, `vendor/`, `storage/logs`, `janna-backend.zip` (805 MB) and database files all return 404.
- **Finding:** the unused legacy app in `raqmia/` has its own `.htaccess` with `RewriteEngine On`, so it bypassed the root rewrite and 16 files inside it were downloadable: an OAuth key file, a 15 MB Laravel log, a payment log, session files and archives. None of their contents were read into this report. Fix (live and in repo `.htaccess`): a narrow `FilesMatch` deny for archive/dump/log/key/keystore extensions and `error_log`, plus `RedirectMatch 403` for `raqmia/project/storage/`. After the change all 16 URLs return 404 and the Janna site and API still return 200. `raqmia/` itself was not modified or deleted, and no backup was moved or deleted. Backup of the previous `.htaccess`: `root.htaccess.before-security.bak`.
- Because the exposed `raqmia/` key and logs were publicly downloadable for an unknown period, the owner should treat them as compromised: rotate the OAuth key pair and any payment/API credentials that app uses, or retire the app.
- `.env` file mode is 644 (owner-readable by default on this host). CageFS isolates accounts, and the web server denies the path, but `chmod 600 .env` is a free hardening step. Not changed (outside the authorization).

### Settings logo and unused banner
- Logo: 905,368 B (1254×1254 PNG, no alpha) → 20,512 B (512×512 PNG8, no alpha, PSNR 48.8 dB, visually identical). Published under a new file name (`…-opt.png`), so every cache refetches; only `app_settings.logo` was repointed, the original file stays on disk and in `~/backups/janna-20261205-predeploy/images-original/` and `D:\janna-backups\20261205-predeploy\`. Rollback: `logo-rollback.sql` in the same folders. Download 0.92 s → 0.35 s. The Flutter app only reads `logo_url` from `/api/settings` (splash and home fallback), so no app change is needed.
- The unused 1.88 MB banner (2064×762) got a 73 KB JPEG copy next to it. No banner record was changed or removed.

### Menu link
- The owner added a real link for Sabiha's Oven through the admin form (access log: `POST /admin/providers/11`, row `updated_at` matches). Field-level comparison with the pre-deploy dump shows `menu_url`, my earlier cover swap and `updated_at` as the only differences.
- Live: API returns `menu_url` for that provider only (the other four are null); the Blade page shows the "عرض المنيو الإلكتروني" button; all 9 menu images remain.
- Add/edit/remove and unsafe-URL rejection (`javascript:`, `data:`, `file:`, credentials, whitespace, over 2048 chars) are covered by `ProviderMenuUrlTest` (8 tests, 99 assertions) on an isolated database. No production record was edited and no fake link was inserted.

### Privacy and logs
- `/privacy-policy` renders in Arabic (RTL) and English (LTR). Actual log configuration: Laravel uses the single-file `stack`→`single` channel (no rotation, no `days` limit; last entry 2026-07-03), and cPanel archives web access logs monthly (oldest on disk: November 2026). No fixed retention period is configured anywhere. The policy previously said logs are "removed by the hosting provider's regular log rotation", which was not accurate; it now says no fixed period is set, access logs are archived monthly, and unneeded logs are deleted. Deployed live (backup `privacy.blade.php.before-retention-wording`).
- Contact address and developer identity in the policy were not changed (owner confirmation needed).
- The home banner shows the "6th of October City – JANNA – New Urban Communities Authority" emblem. This is government-authority branding; no affiliation is claimed anywhere in the policy or app text, but the owner must document permission to use the emblem or replace the banner.

### Final live smoke test
62 checks run against the live site: HTTP→HTTPS 301; searches `صيد`, `صيدلية`, `صيدليه`, `صيدليات`, `pharmacy`, `19011`, `١٩٠١١`, `مطعم`, `صابحة` in both `lang=ar` and `lang=en` (pharmacy keywords return 19011 Pharmacy and Seif Pharmacy, digit keywords return 19011 Pharmacy, `مطعم` returns Sabiha's Oven and Casper & Gambini's, `صابحة` returns Sabiha's Oven, nonsense returns none); categories, providers, featured, banners, numbers, settings, details for all 5 providers in both languages (20 keys, legacy keys intact, `menu` count 9 for Sabiha's); 19 unique image URLs all 200 with a 30-day cache header; website `/`, `/search`, provider page, `/privacy-policy`, `/login`; anonymous `/admin/providers` redirects to `/login`; error pages leak nothing; ten sensitive paths return 404. 61 passed; the single failure was a wrong key name in the test script itself (`cover_url` vs the real `cover_image_url`), not a server fault.
- Remaining weight: five of Sabiha's menu photos are 450–620 KB PNGs. They were not touched (owner content); converting them would cut roughly 2.5 MB per full menu view.

### Release artifact (unchanged)
`D:\janna-releases\2.0.5+10\janna-october-services-2.0.5+10.aab`, 54,328,366 bytes, SHA-256 `c149d723de383635bf289d2ebe7196fc4c5283b9035f67fa4c12b42e85d72884` (re-verified against `SHA256SUMS.txt`). The owner uploads it to Play manually.

### Owner decisions still open
1. Rotate or retire anything that lived in `raqmia/` (see above); decide whether to remove that app and `janna-backend.zip`.
2. Authorization to use the authority emblem in the banner.
3. Confirm the privacy contact address and a real log-retention period (then rotate the Laravel log, e.g. the `daily` channel with `days`, and set `LOG_LEVEL=error`; the live value is still `debug`).
4. Optional: `chmod 600 .env`; optimize Sabiha's menu photos.

## Update 8 (2026-12-05): final security and release-readiness pass

A fresh temporary SSH key was imported through the owner's existing cPanel session for this pass and removed at the end. No passwords were seen or typed. Nothing was deleted, raqmia was not modified, and no credentials were rotated. Backend commit `4396f1a`. No app rebuild and no Play upload.

### 1. Production hardening
- Read-only audit first. PHP runs as the account user (`newcangrow`), and the site has no config cache, so Laravel reads `.env` on each request as its owner.
- `.env` 644 → **600**. Afterwards the website, API, search, privacy page, login page and the owner's authenticated admin session all still work.
- `APP_ENV=production`, `APP_DEBUG=false` and `APP_URL=https://janna.af-devops.xyz` are unchanged.
- `LOG_LEVEL` debug → **warning**. The only 10 entries ever logged were errors, so nothing relied on debug output.
- `LOG_CHANNEL` stack/single → **daily**. Self-test: a debug line was correctly dropped and a warning was written to `laravel-2026-12-05.log`, with mode 640.
- Retention is `LOG_DAILY_DAYS`, which defaults to 0: nothing is deleted until the owner approves a period. Recommendation: 30 days (`LOG_DAILY_DAYS=30`).
- The policy wording is unchanged pending owner approval. It already says no fixed period is set.
- The old `laravel.log` was kept, and its mode is now 640.
- **Three log systems** exist on this account:
  - **Laravel application log** (above).
  - **Apache access logs.** cPanel → Raw Access has "archive monthly" and "remove the previous month's archive at month end" both ticked, so the active domain keeps roughly one to two months.
  - **PHP error log** (`~/logs/janna_af-devops_xyz.php.error.log`), which has no rotation.
- Backups: `env.before-final-hardening.bak` (600) and `logging.php.before-final`.

### 2. Sensitive file protection
- The live smoke test covers `.env`, `.git`, `composer.json`, `artisan`, `vendor/`, `storage/logs`, `database/` and `janna-backend.zip`. All return 404.
- All 33 inventoried sensitive raqmia paths return 403/404 on **every hostname that reaches this docroot**: `janna.af-devops.xyz`, `janna.cangrow.shop`, `new.cangrow.shop` and `janna.oybgiveaways.com`. That includes the OAuth keys, logs, sessions, `error_log` files, `.git.zip` and asset ZIPs.
- `/raqmia/.git/*` returns 404.
- **Scanner "200" hits on `/.env` in old logs are not leaks.** Janna's `.env` (1,229 bytes) was never served. During one burst the same client received 200 with exactly 904 bytes for all 277 requests, including `/`, `phpinfo.php` and a random canary path (`/storage/logs/zzcanary-…`). That is a canned response to scanners, not file content. Repeating the request today with the same User-Agent returns 404.

### 3. raqmia incident
**Status:**
- Legacy Laravel 7 app (Passport, PayPal and Instamojo SDKs), 1.1 GB.
- **Not operational.** Its `.env` has empty DB host, name, user and password, so every page returns 500. Its log shows bot traffic only: a few entries per day Jan–Mar 2026, then nothing until today's probes. Its `.env` also has `APP_ENV=local` and `APP_DEBUG=true`.

**Credential sharing:** none with Janna.
- A hash comparison of values for keys present in both `.env` files found matches only for driver defaults (`DB_CONNECTION`, `DB_PORT`, cache, session, Redis).
- `APP_KEY`, the DB and mail values all differ.

**Exposed material** (contents not printed; counts only):
- **OAuth keys:** Passport `oauth-private.key` and `oauth-public.key` (2021).
- **`laravel.log`, 15 MB:** 2021–2026. Counts found 0 email addresses, 0 phone numbers, 0 bearer tokens, 0 client secrets, 0 card terms, 806 occurrences of the word "password" (consistent with SQL "access denied" messages) and 5 of "access_token".
- **`paypal.log`, 2021:** 14 PayPal mentions, 0 tokens or secrets by pattern.
- **Sessions:** 6 stub files of 202 bytes each from March 2026, with no login marker. The app's session lifetime is 120 minutes, so no live sessions exist.
- **Error logs:** two `error_log` files.
- **Source archive:** `.git.zip`, 395 MB. The history has 11 commits and never contained `.env`, key, SQL or log files.

**Payment credentials:** in this code they are stored in the app's database (`Generalsetting`), not in files. That database isn't configured or reachable here.

**Evidence of downloads:**
- The retained access logs cover `janna.af-devops.xyz` from 2 Nov 2026 and the other hostnames from 31 May to Sep 2026.
- In that period, no third-party request for any sensitive raqmia path received content.
- The only 200s are 27 `HEAD` requests (no body) from my own audit on 5 Dec at 13:54, before the block.
- **This does not prove that no access happened.** The files date from March 2026 (the keys from 2021), and no logs exist before 31 May 2026.

**Evidence preserved:**
- Location: `~/backups/incident-raqmia-20261205` (mode 700).
- Contents: the inventory with sizes and SHA-256 hashes of all 55 sensitive-by-name files (not the files themselves), the matched access-log lines, copies of every raw access-log archive (20 files; cPanel would delete November's at month end) and `MANIFEST.sha256`.
- A copy without IP addresses is in `D:\janna-backups\20261205-predeploy\raqmia-incident\`.

**Containment and rotation plan** (each step needs owner approval):
1. **Retire raqmia from the docroot.** Move `public_html/raqmia` to `~/archive/raqmia-20261205` (mode 700). This keeps the evidence and removes the remaining attack surface: PHP files still execute there, and `web.config`, `readme.md` and `html/` are still public.
2. **If raqmia (or a copy) runs anywhere else, rotate there:**
   - Passport keys: `php artisan passport:keys --force`, then revoke all `oauth_access_tokens` and `oauth_refresh_tokens`.
   - `APP_KEY`: this invalidates sessions and encrypted cookies.
   - The PayPal REST client secret and the Instamojo API key and auth token.
   - The DB and mail passwords used by that deployment.
3. **No Janna credential rotation is required by the evidence.** Optional extra assurance: change Janna's DB password, because `janna-backend.zip` contains the July `.env` (see 4).

### 4. Old backup `janna-backend.zip`
- 805,080,339 bytes, dated 2026-07-03. `unzip -t`: no errors. 62,533 files, about 1.0 GB unpacked. SHA-256 recorded in `~/backups/zip-sha256.txt`.
- It holds a full July snapshot: Janna's code and **Janna's July `.env`**, `vendor/`, and the whole `raqmia/` tree including its keys and logs.
- **Never downloadable.** The root rewrite sends `/janna-backend.zip` to `public/`, which returns 404, and the file-type rule now denies it too. Only 6 requests appear in the logs, all mine today, all 404.
- **It is not a duplicate.** No other full snapshot exists (`code.tgz` holds only the changed files). Recommendation: move it to `~/backups/` with mode 600, outside the document root. Delete it only if the git repositories and the DB dumps are accepted as the backup.
- Not moved (owner approval needed).
- Disk note: the shared `/home` volume is 97% full (26 GB free).

### 5. Images
- **Settings logo:** done in Update 7 (905,368 → 20,512 bytes).
- **Five Sabiha menu photos:** re-encoded as **lossless** WebP with **0 differing pixels**, verified with ImageMagick `compare -metric AE` against each original.
  - A near-lossless candidate saved 78% but visibly softened prices and small grey text at 2× zoom, so it was rejected.
  - Sizes (bytes):

    | Image | Before | After |
    |---|---:|---:|
    | ZxlwbZ… | 563,220 | 331,874 |
    | 8pOUKV… | 617,817 | 376,268 |
    | 092hv7… | 447,416 | 256,072 |
    | MkG1JD… | 607,038 | 342,340 |
    | ktdyDK… | 584,689 | 331,340 |
    | **Total (5 images)** | **2,820,180** | **1,637,894 (−41.9%)** |

  - The full 9-image menu went from 3,579,589 to 2,397,303 bytes.
  - Versioned names (`…-v2.webp`). Only those five `provider_media.image` values were repointed.
  - Originals stay on disk and in `images-original/menu-*.png` (hashes verified). Rollback: `menu-rollback.sql`.
  - The `xtramenu.com` link and all menu content are unchanged. WebP is decoded natively by Flutter on Android and by every current browser.

### 6. Branding and privacy
- The live policy (EN/LTR, AR/RTL) matches the app and server:
  - The app needs only the `INTERNET` permission.
  - No analytics, crash-reporting or ad SDKs.
  - Language and favorites stay in on-device storage.
  - The website contact form exists and stores what is typed.
  - The website loads Google Fonts and jsDelivr assets, as stated.
  - HTTP redirects to HTTPS.
  - The policy states no fixed log-retention period, which is still true.
- Contact address and developer identity: unchanged, pending owner confirmation.
- The banner's "New Urban Communities Authority" emblem needs documented permission. It was not removed or replaced, and no government or compound-management affiliation is claimed.

### 7. Final smoke test
- The script's wrong key name (`cover_url`) was fixed to the real `cover_image_url`. No check was removed or relaxed.
- **62 of 62 passed:**
  - HTTPS redirect.
  - 18 searches, the no-match and one-character cases.
  - 8 endpoints, 10 detail responses (5 providers × 2 languages; `menu_url` set only for Sabiha's Oven, 9 menu items).
  - 19 images (none over 400 KB now), the 30-day cache header and 5 web pages.
  - Anonymous admin access redirects to `/login`.
  - Safe error pages and 10 blocked sensitive paths.
  - Legacy detail keys intact; optimized logo served.
- Also verified: the authenticated admin page, and that the menu images are served as `image/webp`.
- Running the script three times back to back produced HTTP 429. That is the API limit of 60 requests per minute per IP working as intended; a single run after the window reset passed.
- **Operational note:** many mobile users can share one carrier IP address. If 429 responses appear in the logs as usage grows, raise the limit in `RouteServiceProvider`.
- Backend tests: 49 tests, 295 assertions, OK.

### 8. Release artifact (unchanged)
`D:\janna-releases\2.0.5+10\janna-october-services-2.0.5+10.aab`, 54,328,366 bytes, SHA-256 `c149d723de383635bf289d2ebe7196fc4c5283b9035f67fa4c12b42e85d72884` (re-verified). No mobile issue was found, so there was no rebuild and no new key. The owner uploads it to Play manually.

### Owner decisions
1. raqmia: approve retiring it from the docroot, and run the rotation steps above wherever that app or its keys are still used.
2. Approve moving `janna-backend.zip` out of `public_html` (mode 600), or deleting it.
3. Approve a log-retention period (30 days recommended). Then set `LOG_DAILY_DAYS=30` and update the policy wording.
4. Confirm the privacy contact address.
5. Document permission for the authority emblem, or replace the banner.

**Release blockers: none.** The items above are hygiene and governance, not defects in the app or the release build.

## Update 9 (2026-12-07): pagination fix (backend only)

This update changes only the web pages: the public site and the admin dashboard. The Flutter app, the AAB and Google Play are unchanged.

### Root cause
Laravel 10 renders `links()` with its default **Tailwind** view. The site uses Bootstrap 5.3 and loads no Tailwind CSS, so:
- the arrow SVGs had no size and stretched to the page width (295–1538 px);
- the separate mobile and desktop copies both showed: 2 control sets and 4 previous/next buttons;
- the pagination block was 702–3188 px tall;
- the labels were English on the Arabic site, because the project had no `lang/*/pagination.php`.

### Fix (backend `272b487`, docs `d6a832f`, pushed)
- `Paginator::useBootstrapFive()` plus a custom default view, `resources/views/pagination/janna.blade.php`:
  - one control set;
  - fixed 16 px arrows that follow RTL/LTR;
  - `aria-current` on the current page and `aria-disabled` on disabled steps;
  - localized summary and labels (السابق / التالي / «عرض … إلى … من إجمالي … نتيجة», and Previous / Next / "Showing … to … of … results").
- Admin routes always render English/LTR, aligned under the table. Public pages are centered under the listing.
- Styles go through Bootstrap's `--bs-pagination-*` variables in `resources/views/pagination/styles.blade.php`:
  - dark-teal active page and white inactive buttons;
  - buttons 36–38 px high.
  - A container query on the available width collapses distant pages to "…" and hides the step labels visually (screen readers still get them).
- `withQueryString()` added where it was missing (admin banners, categories, messages, important numbers; public category page). Filters and the language now persist on every page link. The filter forms have no `page` field, so changing a filter returns to page 1.
- No queries, page sizes or data changed. Tests: 60 tests and 421 assertions pass, including 11 new pagination tests.
- The API `meta`/`links` payload is unchanged: 6 live responses are byte-identical before and after.

### Live verification (https://janna.af-devops.xyz)
- **Layout:** tested at 360, 390, 768, 1024, 1440 and 1920 px in Firefox Developer Edition on:
  - public `/providers` pages 1–3 (Arabic), page 2 (English);
  - Arabic search page 2;
  - admin `/admin/providers` pages 1–3.

  Every page and width showed 1 control set, 2 arrows, a single row, 16 px icons, 36 px (narrow) or 38 px buttons, and no horizontal overflow.
- **Behaviour:** 26 of 26 functional checks pass:
  - first, middle and last page;
  - single-page and empty results show no pagination;
  - inside/near, featured, category and keyword filters, Arabic and English, kept across pages.

  The admin `keyword` filter is also kept across pages. Every other admin listing returns 200 with no Tailwind markup.
- **Evidence:** screenshots and metrics are in `D:\janna-backups\pagination-20261207\` (`before\`, `preview\`, `after\`, `api-before\`, `api-after\`). Server backup of the replaced files: `~/backups/janna-20261207-pagination/files-before.tgz`.

### Provider count: 32, not 35
The database holds 32 providers: all active, all public, none soft-deleted (the table has no soft-delete column).

The other 3 were hard-deleted on 2026-12-07 between 16:59 and 17:00 with the admin Delete button, from `/admin/providers?page=3`:
- Casper & Gambini's (id 1);
- 19011 Pharmacy (id 3);
- Seif Pharmacy (id 4).

They can be restored from the 2026-12-05 database backup if the owner wants them back. Nothing was restored or changed.

### Open items
1. `resources/views/admin/messages/` and 158 other files are owned by root, so that one view kept its old wrapper. It already uses the new pagination. A host-side `chown -R newcangrow:newcangrow ~/public_html` fixes the ownership.
2. The public area filter's empty option reads "All categories"; it should read "All areas". This is a label bug and was not changed.
3. Owner decision: restore the 3 deleted providers or not.
