# Local plugin path overrides

Pinned copies of selected Flutter plugins used via `dependency_overrides` in
`pubspec.yaml`. Only Android Gradle / embedding wiring is patched. Dart APIs
and product behavior are not changed.

| Package | Upstream | Why overridden |
|---------|----------|----------------|
| `firebase_analytics` | pub.dev 12.4.5 | Remove explicit `kotlin-android` apply (KGP warning under Flutter 3.44 + `builtInKotlin=false`) |
| `firebase_messaging` | pub.dev 16.4.3 | Remove Android deprecation warnings: pin `firebase-messaging` Android artifact to **24.1.2** (FlutterFire BOM 34+ resolves 25.x, which deprecates `getToken` / `deleteToken` / `onNewToken` with no Dart-compatible replacement) via package `build.gradle` + root `resolutionStrategy.force`, and replace deprecated `FlutterShellArgs.fromIntent` with default FlutterEngine args |
| `geolocator_android` | pub.dev 5.0.3 | `compileOptions` Java 8 → 17 (obsolete source/target 8 warnings under AGP 9 / JDK 21) |
| `google_api_availability_android` | pub.dev 1.1.1 | Same Java 17 `compileOptions` fix |

## Notes

- Root `android/build.gradle.kts` must **not** mutate `JavaCompile`
  `sourceCompatibility` / `targetCompatibility` after AGP configures the
  task: that breaks the Android bootclasspath under AGP 9.
- Do not suppress deprecation diagnostics via Gradle/`-Xlint` flags.
- Drop an override when the matching pub.dev release ships the same fix.

