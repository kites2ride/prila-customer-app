# Prila (Customer)

Flutter app for riders. App ID: `com.prila.customer`. Languages: EN + TE. **Production config only** (no staging/dev flavors yet).

```bash
flutter pub get
flutter run --dart-define-from-file=env/prod.json
flutter analyze
```

Place shared Firebase `google-services.json` / `GoogleService-Info.plist` when ready (do not commit).

## Obfuscated release build

Android: always use the script (it refuses to run without `env/prod.json` / `android/key.properties`):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build_release.ps1        # Play Store app bundle
powershell -ExecutionPolicy Bypass -File scripts\build_release.ps1 -Apk   # APK for testing on a phone
```

iOS (on a Mac): `flutter build ipa --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols`

**Archive `build/symbols` for every release OUTSIDE Git, in a folder named after the version** (release storage /
artifact bucket): the next build overwrites it, `flutter clean` wipes it, and it is gitignored. Without the exact
`.symbols` files of that build, obfuscated stack traces cannot be decoded:
`flutter symbolize -i <stack_trace.txt> -d <archived folder>/app.android-arm64.symbols`.
Also upload them to Crashlytics: `firebase crashlytics:symbols:upload --app=<APP_ID> build/symbols`.

Release builds also run R8 (`android/app/proguard-rules.pro`); smoke-test a release APK on a device after changing plugins.
