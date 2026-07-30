# iOS TestFlight release setup (ENSMenu Owner)

Repository-side iOS prep is in place. Complete these **manual** steps before the first TestFlight build. Do not commit secrets.

## 1. Apple Developer — App ID and capabilities

1. Create or open App ID **`com.ensmenu.ensOwnerApp`**.
2. Enable capabilities:
   - **Push Notifications**
   - **Sign In with Apple** (required before enabling the Apple button in production)
3. Confirm the App ID matches the Xcode bundle identifier (`PRODUCT_BUNDLE_IDENTIFIER`).

## 2. Apple Team selection in Xcode

1. Open `ios/Runner.xcworkspace` on a Mac.
2. Select the **Runner** target → **Signing & Capabilities**.
3. Choose your **Team** (Automatic signing is already set in the project).
4. Do not invent or commit a `DEVELOPMENT_TEAM` value; set it in Xcode / CI secrets only.
5. Confirm the Push capability appears from `Runner/Runner.entitlements` (`aps-environment` via `APS_ENVIRONMENT`).

## 3. Firebase iOS app registration

1. In Firebase project **`ensmenu-owner`**, add an iOS app with bundle ID `com.ensmenu.ensOwnerApp`.
2. Download **`GoogleService-Info.plist`**.

## 4. GoogleService-Info.plist placement

1. Copy `GoogleService-Info.plist` to `ios/Runner/GoogleService-Info.plist`.
2. In Xcode, ensure it is a member of the **Runner** target (Resources).
3. Do not commit the file if your policy treats it as sensitive; supply it in CI/local Mac builds.
4. Rebuild so `Firebase.initializeApp()` can succeed. Release builds report init failures; debug logs a safe diagnostic.

## 5. APNs key upload to Firebase

1. In Apple Developer → Keys, create an **APNs Auth Key** (`.p8`) if you do not already have one.
2. Upload it to Firebase → Project settings → Cloud Messaging → Apple app configuration.
3. Use the production APNs environment for TestFlight / App Store builds (`APS_ENVIRONMENT=production` for Release/Profile).

## 6. Google OAuth iOS client

1. In Google Cloud / Firebase, create an **iOS OAuth client** for bundle ID `com.ensmenu.ensOwnerApp`.
2. From the iOS client / `GoogleService-Info.plist`, collect:
   - `CLIENT_ID` → iOS client ID
   - `REVERSED_CLIENT_ID` → URL scheme
   - Web client ID used by the backend (server client ID)
3. Set xcconfig values (Debug/Release under `ios/Flutter/` or CI overrides), **without committing real IDs**:

```text
GOOGLE_IOS_CLIENT_ID=<ios-client-id>.apps.googleusercontent.com
GOOGLE_IOS_REVERSED_CLIENT_ID=com.googleusercontent.apps.<ios-client-prefix>
GOOGLE_SERVER_CLIENT_ID=<web-client-id>.apps.googleusercontent.com
GOOGLE_MAPS_IOS_API_KEY=<maps-sdk-ios-key>
```

4. Pass matching dart-defines for Flutter:

```text
--dart-define=GOOGLE_IOS_CLIENT_ID=<ios-client-id>.apps.googleusercontent.com
--dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>.apps.googleusercontent.com
--dart-define=GOOGLE_MAPS_IOS_API_KEY=<maps-sdk-ios-key>
```

`Info.plist` already references the xcconfig variables for `GIDClientID`, `GIDServerClientID`, and `CFBundleURLTypes`.

## 7. Required dart-defines and xcconfig summary

| Purpose | xcconfig / dart-define |
|--------|-------------------------|
| Maps tiles | `GOOGLE_MAPS_IOS_API_KEY` |
| Google iOS client | `GOOGLE_IOS_CLIENT_ID` |
| Google URL scheme | `GOOGLE_IOS_REVERSED_CLIENT_ID` (xcconfig → Info.plist only) |
| Google server / web client | `GOOGLE_SERVER_CLIENT_ID` (xcconfig) + `GOOGLE_WEB_CLIENT_ID` (dart-define) |
| API / assets / socket | existing `API_BASE_URL`, `ASSET_PUBLIC_BASE_URL`, `SOCKET_BASE_URL` as needed |
| Apple Sign-In button | `APPLE_SIGN_IN_ENABLED=true` **only after** backend exists |

## 8. Sign in with Apple — capability and backend

Client code is prepared (`sign_in_with_apple`, `AppleAuthService`, `POST /owner/auth/apple` repository method). The button stays **hidden** until `APPLE_SIGN_IN_ENABLED=true`.

### App ID / Xcode

1. Enable **Sign In with Apple** on the App ID.
2. In Xcode Signing & Capabilities, add **Sign In with Apple** (creates the entitlement).
3. Do not ship `APPLE_SIGN_IN_ENABLED=true` until the gateway/Express endpoint works.

### Required gateway / Express contract (not implemented yet)

`POST /owner/auth/apple` (gateway path aligned with other owner auth routes, e.g. `/owner/auth/apple` → Express `/api/auth/apple`):

**Request body (JSON):**

```json
{
  "token": "<Apple identityToken JWT>",
  "locale": "en",
  "authorizationCode": "<optional Apple authorizationCode>",
  "fullName": "<optional, first sign-in only>",
  "email": "<optional, first sign-in only>"
}
```

**Success response:** same shape as Google/email login (`user`, `accessToken`, `refreshToken`).

**Server responsibilities:** verify Apple identity token (audience = iOS bundle / Services ID), find-or-create user (password `NULL` + SocialAccounts provider `apple`), issue owner tokens.

## 9. Google-only account deletion — backend contract change required

Client UI no longer forces a password for Google sessions. On confirm it re-authenticates with Google and sends:

```json
DELETE /owner/user/account
{
  "provider": "google",
  "token": "<Google ID token>"
}
```

Password accounts still send `{ "password": "..." }`.

**Current blockers (do not change from this app repo):**

- Gateway `DeleteAccountDto` requires `password` (`ensmenu-mobile-gateway`).
- Express `deleteAccount` always `bcrypt.compare`s `Users.password` (`ens-new-menu-back-main`). Google-created users store `password = NULL`.

**Required backend/gateway change:**

1. Gateway: allow either `password` **or** (`provider: "google"` + `token`).
2. Express: if `provider === "google"`, verify Google ID token, confirm it matches the authenticated user's linked SocialAccounts row (or email), then delete; skip password check when `Users.password` is NULL / social-only.

Until that ships, Google deletion from the app will fail at the API (session tokens are **not** cleared on failure).

## 10. TestFlight archive and upload

On a Mac with Flutter + Xcode:

```bash
cd Mobile-app
flutter pub get
flutter build ipa --release \
  --dart-define=API_BASE_URL=https://mobapi.ensbot.net \
  --dart-define=ASSET_PUBLIC_BASE_URL=https://ensapi.ensbot.net \
  --dart-define=SOCKET_BASE_URL=https://ensapi.ensbot.net \
  --dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>.apps.googleusercontent.com \
  --dart-define=GOOGLE_IOS_CLIENT_ID=<ios-client-id>.apps.googleusercontent.com \
  --dart-define=GOOGLE_MAPS_IOS_API_KEY=<maps-sdk-ios-key>
```

Or archive from Xcode (Product → Archive) after `flutter build ios --release` with the same defines, then upload via Organizer / Transporter to App Store Connect → TestFlight.

Checklist before archive:

- [ ] Team selected
- [ ] `GoogleService-Info.plist` present
- [ ] APNs key in Firebase
- [ ] Google iOS OAuth + xcconfig / dart-defines filled
- [ ] Maps iOS key set
- [ ] Push capability active
- [ ] Version/build numbers as intended (`pubspec.yaml`; do not bump casually)
