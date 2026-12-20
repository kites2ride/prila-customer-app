# Prila (Customer)

Flutter app for riders. App ID: `com.prila.customer`. Languages: EN + TE. **Production config only** (no staging/dev flavors yet).

```bash
flutter pub get
flutter run --dart-define-from-file=env/prod.json
flutter analyze
```

Place shared Firebase `google-services.json` / `GoogleService-Info.plist` when ready (do not commit).

## Obfuscated release build

```bash
flutter build apk --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols
```

Keep `build/symbols` for every released version (it is gitignored): it is needed to de-obfuscate crash stack traces.
Upload it to Crashlytics: `firebase crashlytics:symbols:upload --app=<ANDROID_APP_ID> build/symbols`.
Release builds also run R8 (`android/app/proguard-rules.pro`); smoke-test a release APK on a device after changing plugins.
