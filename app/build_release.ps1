# RentBook release build + install script (F44)
#
# Injects git short hash and pubspec version into the app so the
# "Me - About - Version" page shows e.g. "RentBook 1.0.0+1 · a940f83",
# making it obvious which build is installed (avoids testing stale APKs).
#
# Usage (from app dir): powershell -ExecutionPolicy Bypass -File build_release.ps1
# Optional: -Device <adb id> (default 3aae1473); -SkipInstall to build only.
param(
    [string]$Device = '3aae1473',
    [switch]$SkipInstall
)

$ErrorActionPreference = 'Stop'

# 1. git short hash (append -dirty if working tree has uncommitted changes)
# NOTE: check exit code, not stdout - `if (git diff --quiet)` in PowerShell
# evaluates empty stdout as false and would ALWAYS mark the build dirty.
$hash = (git rev-parse --short HEAD).Trim()
$status = (git status --porcelain 2>$null | Out-String).Trim()
if ([string]::IsNullOrEmpty($status)) {
    $dirty = ''
} else {
    $dirty = '-dirty'
}
$commitHash = "$hash$dirty"
Write-Host "COMMIT_HASH = $commitHash"

# 2. parse version from pubspec (version: 1.0.0+1)
$versionLine = Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*(.+)$' | Select-Object -First 1
if (-not $versionLine) { throw 'version field not found in pubspec.yaml' }
$appVersion = $versionLine.Matches[0].Groups[1].Value.Trim()
Write-Host "APP_VERSION = $appVersion"

# 3. dual mirrors (local constraint: tsinghua pub + tencent flutter engine)
$env:PUB_HOSTED_URL = 'https://mirrors.tuna.tsinghua.edu.cn/dart-pub'
$env:FLUTTER_STORAGE_BASE_URL = 'https://mirrors.cloud.tencent.com/flutter'

# 4. kill leftover Kotlin daemon (else "Daemon compilation failed: null")
Get-CimInstance Win32_Process -Filter "Name='java.exe'" |
    Where-Object { $_.CommandLine -like '*kotlin-compiler-embeddable*' } |
    ForEach-Object {
        Write-Host "KILL kotlin daemon PID=$($_.ProcessId)"
        Stop-Process -Id $_.ProcessId -Force
    }

# 5. build (quote dart-define values in case hash contains chars)
Write-Host '>>> flutter build apk --release'
flutter --no-version-check build apk --release --no-pub `
    "--dart-define=COMMIT_HASH=$commitHash" `
    "--dart-define=APP_VERSION=$appVersion"
if ($LASTEXITCODE -ne 0) { throw "build failed, exit code $LASTEXITCODE" }

$apk = 'build\app\outputs\flutter-apk\app-release.apk'
Write-Host ">>> APK generated: $apk"

if ($SkipInstall) { Write-Host '>>> skip install (-SkipInstall)'; exit 0 }

# 6. install + cold-start smoke test
Write-Host ">>> adb install -r to $Device"
adb -s $Device install -r $apk
Write-Host '>>> cold-start smoke'
adb -s $Device shell monkey -p com.staryjie.rentbook -c android.intent.category.LAUNCHER 1
Write-Host '>>> DONE. Check Me-About-Version shows version + hash.'
