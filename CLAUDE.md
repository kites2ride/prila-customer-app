# Prila Customer App — Claude Code instructions

Flutter app for riders who book bike-taxi, auto and parcel rides.

Shared workspace rules (single source of truth):

@../.cursor/rules/00-prila-core.mdc
@../.cursor/rules/01-server-driven.mdc
@../.cursor/rules/10-flutter.mdc
@../.cursor/rules/40-ride-domain.mdc

Docs: `../docs/ARCHITECTURE.md`, `../docs/API_CONTRACT.md`, `../docs/CONFIG_KEYS.md`, `../docs/UI_REFERENCE.md`, `../docs/DECISIONS.md`

## Commands (after Phase 3 scaffold)

```bash
# Run / build — production only for now (no dev/staging flavors yet)
flutter run --dart-define-from-file=env/prod.json
flutter analyze
flutter test
# Release builds: always obfuscated, see "Obfuscated release build" below
flutter build apk --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols/<version>
flutter build ipa --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols/<version>

# Codegen
dart run build_runner build --delete-conflicting-outputs
```

App ID: `com.prila.customer` · Display name: **Prila** · Languages: EN + TE.

Never commit `.env`, keystores, `google-services.json`, `GoogleService-Info.plist`, or service-account files. Commit `env/*.example.json` instead.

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
