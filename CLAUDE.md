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
powershell -ExecutionPolicy Bypass -File scripts/build_release.ps1   # add -Apk for a test APK

# Codegen
dart run build_runner build --delete-conflicting-outputs
```

App ID: `com.prila.customer` · Display name: **Prila** · Languages: EN + TE.

Never commit `.env`, keystores, `google-services.json`, `GoogleService-Info.plist`, or service-account files. Commit `env/*.example.json` instead.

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
