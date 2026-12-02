# Full-disk recovery report — Janna October Services

Date: 2026-12-02. All actions were read-only. Nothing was deleted, moved or overwritten, and no secrets were read or exposed.

## 1. Drives searched
C:\, D:\, E:\, F:\ (all local drives reported by Windows). No G: or other external or USB volume was mounted. `C:\Windows.old` does not exist. 7-Zip and Everything CLI are not installed, so .NET ZipFile and PowerShell enumeration were used.

## 2. Coverage and gaps
- Recursive scan, including hidden files, of all four drives for: `*.jks *.keystore *.p12 *.pfx key.properties *.aab *.apk *.zip *.rar *.7z *.tar *.gz *.bak`. This returned 2415 files, with their paths saved to `%TEMP%\janna_search\files.csv`.
- Excluded from that scan for speed: node_modules, .gradle, .pub-cache, AppData\Local\{Temp,Microsoft,Google,Packages}, Windows, Program Files, WinSxS, .git\objects, flutter\bin\cache, .dart_tool.
- Recycle Bin on C/D/E/F checked by name (jks, keystore, janna, key.properties, aab): no matches.
- OneDrive folders exist at `C:\Users\mostafadev\OneDrive` and `C:\Users\Default\OneDrive`. No signing files were found in them. No Google Drive folder was found.
- Not completed: the broad content grep for `jannaoctober` / `Janna` across all drives. It was too slow and I stopped it. It was only a supplementary check, since the filename-based search for signing files was complete.
- Archives were not all opened. Only `D:\janna-backend.zip` was inspected. Other archives on D/E/F (for example the khadmat_backend and richhome zips) were not opened.
- Permission-denied directories were skipped silently (`-ErrorAction SilentlyContinue`), so they are not individually listed.

## 3. Janna project copies
| Path | Modified | Type | Version | Signing files | Full source | Git |
|---|---|---|---|---|---|---|
| F:\janna-services-mobile-1 | 2026-12-02 | Mobile (Flutter), the current workspace | 2.0.4+9 | none | yes | yes (master) |
| F:\janna-services-mobile | 2026-12-02 | Mobile (Flutter) | 2.0.3+8 | none | yes | yes (master) |
| D:\janna-backend.zip | 2026-07-03 | Backend (Laravel), 805 MB, 62,533 entries | n/a | none | n/a | n/a |
| D:\projectcangrowon_janna_db.sql | n/a | DB dump | n/a | n/a | n/a | n/a |

- `C:\laragon\www\janna-services-mobile` does not exist. That was the original location of the keystore and `key.properties`.
- Git history of both mobile repos has no `*.jks`, `*.keystore` or `key.properties` entries in any commit. `git log --all --diff-filter=AD` was empty, and the only branch is master.

## 4. Archives
- `D:\janna-backend.zip`: backend only. It contains no keystore, `key.properties`, pubspec.yaml or AAB/APK.
- Other archives were not opened (see section 2).

## 5. Janna APK/AAB files
None found for `com.jannaoctober.services`. The only Android binaries found are:
- Debug APKs in `F:\janna-services-mobile-1\build\...\app-debug.apk` (debug-signed).
- Release builds in `C:\laragon\www\cozy-app\build\...`, which belong to the unrelated cozy-app.

There is no previous Janna AAB to compare certificates against.

## 6. Candidate keystores (none belong to Janna)
- `C:\laragon\www\cozy-app\release-keystore.jks`: cozy-app.
- `C:\laragon\www\خدمات منطقتي\_5admat_customer|_delevary|_merchant\upload-keystore.jks`: Khadmat apps (`tech.brmja.*`), alias `upload`.
- `C:\Users\mostafadev\.android\debug.keystore` and the Flutter engine `debug.keystore`: debug keys.
- `D:\fahhas-release-signing\fahhas-release.jks`: excluded by instruction.

The name `upload-keystore.jks` appears on the Khadmat keystores, but their applicationIds are not Janna's. Using them would not be correct, because the Play Console would reject a different upload certificate.

## 7–10. Verification and restoration
- The original Janna upload key was **not found**. `key.properties` was **not recovered**.
- No certificate comparison was possible. There is no Janna AAB and no Play upload-certificate fingerprint available locally.
- Signing configuration was not restored. The Gradle config (`android/app/build.gradle.kts`) already reads `android/key.properties`, refuses to build a release without it, and has no debug-signing fallback. `.gitignore` already excludes `*.jks`, `*.keystore` and `key.properties`.
- No replacement key was generated.

## 11–12. Build
- Signed AAB: **not built**, because there is no verified signing key.
- Non-signing checks, run in `F:\janna-services-mobile-1` (version 2.0.4+9): `flutter pub get` OK, `flutter analyze` found no issues, `flutter test` passed 3 of 3.
- Play Console access is not available, so the highest uploaded versionCode could not be checked. 9 is the current value in pubspec.

## 13. Remaining blockers and options
1. The original upload keystore is not on this machine. Possible locations are another computer (the project may have been created on a different machine), a phone or USB drive, cloud storage or an email attachment. Search those for `upload-keystore.jks` and `key.properties`.
2. If it is truly lost, the owner can request an **upload key reset** in Play Console (Setup → App signing), provided Play App Signing is enabled. Google then registers a new upload key, usually after a delay. You would create the new key yourself and keep it backed up. I did not generate one.
3. If Play App Signing is not enabled and the original key is lost, the app cannot be updated under the same package.
4. Before the next upload, check the highest uploaded versionCode in Play Console. It must be greater than that value, and 9 may already be used.
5. Once a key is available: put `android/key.properties` and the jks in place (both git-ignored), then run `flutter build appbundle --release --dart-define="API_BASE_URL=https://janna.af-devops.xyz/api"`, and verify the AAB with `keytool` / `jarsigner`.
