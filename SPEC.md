# fajarMov: App Specification

Companion to [PLAN.md](PLAN.md). This file covers the app's identity, versioning, builds, distribution and in-app updates.

## 1. Identity

| Item | Value |
|---|---|
| App name (launcher / store) | **fajarMov** |
| Brand shown inside the app | The Fajr Movement · Rise • Pray • Lead • Serve |
| Android application ID | `com.fajarmov.app` *(confirmed; permanent once published)* |
| iOS bundle ID | `com.fajarmov.app` |
| Platforms | Android 8.0+ (API 26), iOS 16+ (full alarms on iOS 26+) |
| Languages | English, Tamil |

## 2. Versioning: every build gets a new version

Format: **`MAJOR.MINOR.BUILD`**, for example `1.0.42`.

| Part | Who sets it | When it changes |
|---|---|---|
| `MAJOR.MINOR` | Us, in `pubspec.yaml` | New phase or feature set (0.1 → 0.2 → 1.0 at launch) |
| `BUILD` | CI, automatically (GitHub Actions run number) | **Every build** |

- Android `versionCode` = `BUILD`, so it always increases, as Android requires for updates.
- iOS `CFBundleVersion` = `BUILD`, and `CFBundleShortVersionString` = `MAJOR.MINOR.BUILD`.
- The version appears in **Settings → About**: `fajarMov 1.0.42 (build 42)`.
- Each signed-in member's version is saved to `users/{uid}.appVersion`, so admins can see who is on an old version.

## 3. Build pipeline (GitHub Actions)

Every push to `main` (or a tag `v*`) runs this:

1. `flutter test`
2. `flutter build apk --release --flavor github --build-name MAJOR.MINOR.BUILD --build-number BUILD`
3. Sign the APK with the release keystore. The keystore and passwords live in **GitHub Actions secrets** and are never committed.
4. Compute the APK's SHA-256.
5. Create a **GitHub Release** `v1.0.42` with these assets:
   - `fajarMov-1.0.42.apk`
   - `latest.json` (the update manifest, below)
6. iOS (Codemagic): build and upload to **TestFlight** with the same version.

### Update manifest: `latest.json`

```json
{
  "versionName": "1.0.42",
  "versionCode": 42,
  "minVersionCode": 30,
  "apkUrl": "https://github.com/adetivedesk/fajarMovment/releases/download/v1.0.42/fajarMov-1.0.42.apk",
  "sha256": "<apk sha-256>",
  "sizeBytes": 23456789,
  "releasedAt": "2026-12-10T08:00:00Z",
  "notes": { "en": "Faster alarm setup. Tamil fixes.", "ta": "வேகமான அலாரம் அமைப்பு. தமிழ் திருத்தங்கள்." }
}
```

The app always reads the newest release's manifest from this fixed address. It needs no API key and isn't rate-limited:
`https://github.com/adetivedesk/fajarMovment/releases/latest/download/latest.json`

## 4. Distribution stages

| Stage | Android | iOS | Updates handled by |
|---|---|---|---|
| **A. Testing now** | APK from GitHub Releases (sideload) | TestFlight | **The app itself** (Android); TestFlight (iOS) |
| **B. Closed test** | Google Play closed testing track | TestFlight | Google Play; TestFlight |
| **C. Public** | Google Play | App Store | Google Play (plus Play In-App Updates prompt); App Store |

The app is built in two **flavors**:

- **`github` flavor** (stage A): includes the self-updater and the `REQUEST_INSTALL_PACKAGES` permission.
- **`play` flavor** (stages B and C): **no self-updater and no install permission**. Google Play doesn't allow apps from Play to update themselves outside Play. It uses the **Play In-App Updates API** to prompt for updates.

iPhones can't install apps from a download link, so the GitHub updater is Android only. iOS testers get updates through TestFlight.

## 5. In-app update check (Android `github` flavor)

### When it checks
- On every app open (cold start), and when the app returns to the foreground if more than 12 hours have passed since the last check.
- From **Settings → About → Check for updates**.
- **Never while an alarm or class call is ringing.** The check waits until the ring screen closes.

### Flow
1. Download `latest.json` with a 10-second timeout. If there's no internet, skip silently and try next time.
2. Compare `versionCode` with the installed build.
   - **Same or older:** do nothing.
   - **Newer, and installed build ≥ `minVersionCode`:** show an **optional** dialog with the version, size and "What's new" in the member's language. Buttons: **Update now** / **Later**. "Later" hides it until the next version or 24 hours.
   - **Installed build < `minVersionCode`:** show a **required** update screen, with no Later button. Use this for breaking changes.
3. **Update now:**
   - Download the APK with a progress bar, keeping the download if the app goes to the background.
   - Check the file's SHA-256 against the manifest. If it doesn't match, delete it and show "Download failed, try again".
   - Open the Android installer. The first time, Android asks the member to allow **"Install unknown apps"** for fajarMov, and the app explains this step with a short screen beforehand.
4. After installing, Android restarts the app. A receiver for app updates **re-schedules all alarms**, and the profile loads from Firebase, so nothing has to be entered again.

### Rules that keep updates working
- **Always sign with the same keystore.** An APK signed with a different key can't update the installed app. Back up the keystore in two safe places.
- **Moving to Google Play (stage B):**
  - Enroll in Play App Signing using **our existing keystore** (upload the existing key), so sideloaded installs and Play builds share a signature.
  - Otherwise, testers must uninstall the GitHub version once before installing from Play. Their profile comes back from Firebase.
- From stage B onward, stop publishing GitHub APKs to members. Keep releases only for internal testing.

## 6. Security and privacy of releases

- The repo is **public**, so released APKs are downloadable by anyone. That's acceptable because new members without a referral still need admin approval.
- If the code should be private, move the repo to private and serve `latest.json` and the APK from **Firebase Hosting or Storage** instead. The app logic stays the same; only the manifest URL changes.
- Never commit: the keystore, `key.properties`, the Firebase service account, or the super admin email. These go in GitHub Actions secrets or Firebase environment config.
- Download APKs over HTTPS only, and always verify the SHA-256.

## 7. Acceptance checklist

- [ ] Two consecutive CI builds produce versions `x.y.N` and `x.y.N+1` with increasing `versionCode`.
- [ ] Settings → About shows the exact installed version.
- [ ] Opening the app with an older build shows the optional update dialog in English and in Tamil.
- [ ] Raising `minVersionCode` above the installed build shows the required update screen.
- [ ] A changed APK (wrong SHA-256) is rejected.
- [ ] After updating, alarms still ring at the right time and the profile is intact.
- [ ] No update check or dialog appears while an alarm is ringing.
- [ ] The `play` flavor contains no `REQUEST_INSTALL_PACKAGES` permission and no self-updater code.
