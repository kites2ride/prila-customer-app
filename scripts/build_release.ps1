# Release build, always obfuscated, with the symbols needed to read crash reports.
#
#   powershell -ExecutionPolicy Bypass -File scripts\build_release.ps1         Play Store bundle (.aab)
#   powershell -ExecutionPolicy Bypass -File scripts\build_release.ps1 -Apk    APK for testing on a phone
#
# Works from any folder. Archive build\symbols after every release: the next build overwrites it.
param(
    [switch]$Apk,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest
)

$ErrorActionPreference = 'Stop'

function Stop-Build([string]$Message, [int]$Code = 1) {
    Write-Host "build_release: $Message" -ForegroundColor Red
    exit $Code
}

foreach ($arg in $Rest) {
    if ($arg -eq '--apk') { $Apk = $true } else { Stop-Build "unknown option '$arg'. Use -Apk (or --apk), or nothing for the app bundle." }
}

$root = Split-Path -Parent $PSScriptRoot
foreach ($file in 'env/prod.json', 'android/key.properties') {
    if (-not (Test-Path -LiteralPath (Join-Path $root $file) -PathType Leaf)) {
        Stop-Build "$file is missing in $root. A release build needs it (it is not in Git: get it from the release owner)."
    }
}
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { Stop-Build 'flutter is not on PATH.' }

$target = if ($Apk) { 'apk' } else { 'appbundle' }
$exitCode = 1
Push-Location -LiteralPath $root
try {
    # Generated Dart output only (both are rebuilt). Without this an unchanged app, e.g. the APK right after
    # the bundle, is not recompiled and no symbols are written.
    foreach ($compiled in '.dart_tool/flutter_build', 'build/app/intermediates/flutter') {
        if (Test-Path -LiteralPath $compiled) { Remove-Item -LiteralPath $compiled -Recurse -Force -Confirm:$false }
    }

    $started = Get-Date
    $ErrorActionPreference = 'Continue' # flutter writes warnings to stderr; its exit code decides
    & flutter build $target --release --dart-define-from-file=env/prod.json --obfuscate --split-debug-info=build/symbols
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'

    if ($exitCode -eq 0) {
        $symbols = @(Get-ChildItem -Path 'build/symbols' -Filter '*.symbols' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -ge $started })
        if ($symbols.Count -eq 0) {
            Stop-Build 'the build wrote no new files to build/symbols. Do not ship it: run "flutter clean" and build again.'
        }
        Write-Host "build_release: $target done, $($symbols.Count) symbol file(s) in build/symbols. Archive them with this release."
    }
} finally {
    Pop-Location
}
if ($exitCode -ne 0) { Stop-Build "flutter build $target failed (exit code $exitCode)." $exitCode }
exit 0
