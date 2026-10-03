# Google Sign-In — OAuth setup (project `904800548270`)

Production web client ID (must match backend `GOOGLE_CLIENT_ID` and app `GOOGLE_WEB_CLIENT_ID`):

```
904800548270-a6hp1o11rfv9idnm6lb6eo7l68c4eqct.apps.googleusercontent.com
```

Android package name:

```
com.ensmenu.ens_owner_app
```

## Register in Google Cloud Console

Open [Credentials](https://console.cloud.google.com/apis/credentials?project=904800548270) for project **904800548270**.

### 1. Web client (serverClientId)

Confirm a **Web application** OAuth client exists with the ID above. The mobile app uses it as `serverClientId` for ID tokens sent to `https://mobapi.ensbot.net/owner/auth/google` (no `/api` prefix).

### 2. Android OAuth clients (one per signing certificate)

Create **OAuth client ID → Android** for each SHA-1 below (same package name each time):

| Certificate | SHA-1 | Used by |
|-------------|-------|---------|
| Debug | `4C:58:22:C4:F7:24:3F:9E:92:E6:80:2E:72:F7:50:9C:A6:E2:04:F3` | `flutter run`, debug APK |
| Release (upload keystore) | `1A:08:27:EB:C9:5F:25:66:BA:F1:3E:E9:5E:B3:AD:08:8C:A3:CB:52` | `flutter build apk/appbundle --release` |
| Play App Signing | *(from Play Console → App integrity)* | Production installs from Google Play |

After adding SHA-1 entries, wait 5–15 minutes, then rebuild and reinstall the app.

### 3. Re-download `google-services.json` (optional)

Firebase project `ensmenu-owner` is separate from OAuth project `904800548270`. The repo `google-services.json` embeds the production **web** client (`client_type: 3`). If you add SHA-1 in Firebase for this Android app, re-download `google-services.json` and ensure the web client ID remains `904800548270-a6hp1o11rfv9idnm6lb6eo7l68c4eqct.apps.googleusercontent.com`.

## Verify local fingerprints

```powershell
# Debug
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android

# Release (uses android/key.properties)
keytool -list -v -keystore android/upload-keystore.jks -alias upload
```

## Production release build

```powershell
flutter clean
flutter pub get
flutter build apk --release `
  --dart-define=API_BASE_URL=https://api.ensmenu.com `
  --dart-define=ASSET_PUBLIC_BASE_URL=https://api.ensmenu.com `
  --dart-define=SOCKET_BASE_URL=https://api.ensmenu.com `
  --dart-define=PUBLIC_MENU_HOST_SUFFIX=.ensmenu.com `
  --dart-define=GOOGLE_WEB_CLIENT_ID=904800548270-a6hp1o11rfv9idnm6lb6eo7l68c4eqct.apps.googleusercontent.com `
  --dart-define=RECAPTCHA_ENABLED=true
```

`GOOGLE_WEB_CLIENT_ID` is also the default in `lib/config/env.dart`; the `--dart-define` is optional if unchanged.
