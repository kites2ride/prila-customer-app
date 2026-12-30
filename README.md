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
# Versioned symbols dir, e.g. build/symbols/1.4.0+27 (from pubspec.yaml `version:`)
VER=$(grep '^version:' pubspec.yaml | awk '{print $2}')
flutter build apk --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols/$VER
flutter build appbundle --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols/$VER
flutter build ipa --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols/$VER
```

PowerShell: `$VER = (Select-String '^version:' pubspec.yaml).Line.Split(' ')[1]` then the same commands with `build/symbols/$VER`.

**Archive `build/symbols/<version>` for every release OUTSIDE Git** (release storage / artifact bucket; `build/` is
gitignored and gets wiped by `flutter clean`). Without the exact `.symbols` files of that build, obfuscated stack traces
cannot be decoded: `flutter symbolize -i <stack_trace.txt> -d build/symbols/<version>/app.android-arm64.symbols`.
Also upload them to Crashlytics: `firebase crashlytics:symbols:upload --app=<APP_ID> build/symbols/<version>`.

Release builds also run R8 (`android/app/proguard-rules.pro`); smoke-test a release APK on a device after changing plugins.
