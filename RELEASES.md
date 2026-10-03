# Release versioning (Google Play)

Source of truth: `pubspec.yaml` → `version: NAME+BUILD`

| Field | Maps to Android | Example (current) |
|-------|-----------------|-------------------|
| `NAME` (before `+`) | `versionName` | `1.0.0` |
| `BUILD` (after `+`) | `versionCode` | `1` |

**Current release target:** `1.0.7+7` (versionName 1.0.7, versionCode / iOS build 7)

## Before every Play upload

1. Check Play Console → latest published **Version code**.
2. Set `pubspec.yaml` so the build number is **strictly greater** than that value.
3. Run:
   ```bash
   flutter clean
   flutter pub get
   flutter build appbundle --release \
     --dart-define=API_BASE_URL=https://api.ensmenu.com \
     --dart-define=ASSET_PUBLIC_BASE_URL=https://api.ensmenu.com \
     --dart-define=SOCKET_BASE_URL=https://api.ensmenu.com \
     --dart-define=PUBLIC_MENU_HOST_SUFFIX=.ensmenu.com \
     --dart-define=GOOGLE_WEB_CLIENT_ID=904800548270-a6hp1o11rfv9idnm6lb6eo7l68c4eqct.apps.googleusercontent.com \
     --dart-define=RECAPTCHA_ENABLED=true
   ```
   See `android/GOOGLE_OAUTH_SETUP.md` for Google Cloud SHA-1 registration.
4. Confirm `android/local.properties` after build shows the new `flutter.versionCode` / `flutter.versionName`.
5. Upload `build/app/outputs/bundle/release/app-release.aab`.

## Example sequence

| Upload | pubspec | versionCode | versionName |
|--------|---------|-------------|-------------|
| 1st | `1.0.0+1` | 1 | 1.0.0 |
| 2nd | `1.0.1+2` | 2 | 1.0.1 |
| 3rd | `1.0.2+3` | 3 | 1.0.2 |

Never reuse a build number already accepted by Google Play.
