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
flutter build apk --dart-define-from-file=env/prod.json
flutter build ipa --dart-define-from-file=env/prod.json

# Codegen
dart run build_runner build --delete-conflicting-outputs
```

App ID: `com.prila.customer` · Display name: **Prila** · Languages: EN + TE.

Never commit `.env`, keystores, `google-services.json`, `GoogleService-Info.plist`, or service-account files. Commit `env/*.example.json` instead.

## Obfuscated release build

```bash
flutter build apk --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols
```

Keep `build/symbols` for every released version (it is gitignored): it is needed to de-obfuscate crash stack traces.
Upload it to Crashlytics: `firebase crashlytics:symbols:upload --app=<ANDROID_APP_ID> build/symbols`.
Release builds also run R8 (`android/app/proguard-rules.pro`); smoke-test a release APK on a device after changing plugins.
