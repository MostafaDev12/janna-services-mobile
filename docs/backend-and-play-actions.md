# Backend and Play Console actions (prepared, NOT deployed)

Nothing in this file has been applied to the live server or Play Console. Each item needs the owner (server/cPanel access or Play Console login).

## 1. HTTP → HTTPS redirect (live finding: `http://janna.af-devops.xyz/...` returns 200)

The live server is Apache (`Server: Apache`). The archived backend's root `.htaccess` (document root = project root, rewrites into `public/`) has no HTTPS rule. Back up the live `.htaccess` first (`cp .htaccess .htaccess.bak-$(date +%F)`).

Add this **above** the existing `RewriteEngine On` rules in the live root `.htaccess` (inside `<IfModule mod_rewrite.c>`):

```apache
# Force HTTPS (also correct behind a proxy/load balancer that sets X-Forwarded-Proto)
RewriteCond %{HTTPS} !=on
RewriteCond %{HTTP:X-Forwarded-Proto} !=https [NC]
RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]
```

The `X-Forwarded-Proto` condition prevents a redirect loop if TLS terminates in front of Apache. If the document root is already `public/`, put the same block in `public/.htaccess` instead.

Laravel side (optional, defence in depth) — in `app/Providers/AppServiceProvider.php`, `boot()`:

```php
if ($this->app->environment('production')) {
    \Illuminate\Support\Facades\URL::forceScheme('https');
}
```

And in the live `.env`: `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL=https://janna.af-devops.xyz`, then `php artisan config:clear && php artisan config:cache`.

Verify after deploying (all must pass):

```
curl -sI http://janna.af-devops.xyz/api/settings   # expect 301, Location: https://janna.af-devops.xyz/api/settings
curl -sI https://janna.af-devops.xyz/api/settings  # expect 200, no redirect loop
curl -s  https://janna.af-devops.xyz/api/categories | head -c 200
```

Mobile impact: the app already uses `https://`, so this redirect does not affect it.

## 2. Privacy policy content does not match the app (live `/privacy-policy`, dated May 21, 2026)

Verified from the Flutter code (`lib/`, `pubspec.yaml`): the app only issues GET requests; it has no forms, accounts, analytics, crash-reporting or ads SDKs; it stores the language choice and favorites locally (`shared_preferences`); phone, WhatsApp and map links open external apps.

Statements in the live policy that the app's code does not support (owner should confirm whether the **backend/website** does any of this, otherwise remove):
- "any in-app form" / messages you "provide voluntarily" via the app.
- "App usage data — screens viewed, search terms, interaction events" and "contact action data … logged anonymously".
- "We may use standard analytics and crash-reporting tools" (none in the app).

Missing from the policy:
- Language preference and favorites are stored on the device only and never sent to the server.
- Each request to `janna.af-devops.xyz` (including the `lang` parameter and any search keyword) reaches the server, where standard web-server logs may record IP address, time and URL. Retention period of those logs: owner to state.
- Images are loaded from the same server.

Also: the policy is titled "Janna Services" and signed "© 2026 Janna Services"; the Play listing name is "Janna October Services". Developer/legal identity and privacy contact (`mostafa@vowalaa.com`) must be confirmed by the owner. No affiliation with compound management or any authority is claimed anywhere in the app code; the policy should not add one.

Suggested replacement for section 1 (needs owner approval before publishing):

> The app does not require an account and does not collect your name, phone number, email or precise location. The app stores your language choice and your favorite providers on your device only. When the app loads content it sends ordinary requests to our server; the server may log your IP address, the time and the requested URL for security and troubleshooting. The app contains no advertising or analytics SDKs. When you tap a phone, WhatsApp or map link, the action is handled by the corresponding app on your device; we do not receive its content.

Play Console Data Safety should then be answered consistently: no data collected by the app itself that is transmitted off-device other than standard request metadata (IP address in server logs). Confirm with the owner whether to declare "IP address" under "Device or other IDs / App activity" — that is a legal declaration the owner must approve.

## 3. Google Play upload-key reset (only if the original Janna upload key is not found)

No Janna keystore was found on this machine (see report). The Play Console steps are owner-only:

1. Play Console → Janna October Services → **Test and release → App integrity → App signing** (or Setup → App signing).
2. Note the current **Upload key certificate** SHA-256 fingerprint. If you locate any candidate `.jks`, compare it: `keytool -list -v -keystore <file>` (SHA-256 must match).
3. If the key is truly lost: **Request upload key reset**, give the reason, and upload the **public certificate** (`.pem`) of a new upload key.
4. Generate the new key only at that point, outside the repo, and keep it backed up:
   ```
   keytool -genkeypair -v -keystore upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
   keytool -export -rfc -keystore upload-keystore.jks -alias upload -file upload_certificate.pem
   ```
   Only `upload_certificate.pem` goes to Google.
5. Google confirms by email (typically a few days, new key valid after the date they state). Do not upload a bundle signed with the new key before that date.
6. Place `upload-keystore.jks` in `android/app/` and create `android/key.properties` from `android/key.properties.example`; both are git-ignored.

Playing it safe: back up the key to at least two private locations (not Git).
