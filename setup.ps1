# Finishes the J146 project once the Flutter SDK is installed:
# generates the android/ and ios/ folders, adds camera permissions,
# raises the Android minimum version Firebase needs, and fetches packages.
# Safe to re-run.
#
# Usage (from this folder):  powershell -ExecutionPolicy Bypass -File .\setup.ps1

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Error 'Flutter is not on PATH. Install it first (see README.md), then open a new terminal.'
}

# Creates only missing files; existing lib/ and pubspec.yaml are kept.
flutter create --org com.joules --project-name joules --platforms android,ios .
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# flutter create adds a sample test for a counter app that doesn't exist here.
$sampleTest = 'test\widget_test.dart'
if ((Test-Path $sampleTest) -and (Select-String -Path $sampleTest -Pattern 'MyApp' -Quiet)) {
    Remove-Item $sampleTest
}

$utf8 = New-Object System.Text.UTF8Encoding($false)

# Android: camera permission.
$manifest = 'android\app\src\main\AndroidManifest.xml'
$xml = [IO.File]::ReadAllText((Resolve-Path $manifest))
if ($xml -notmatch 'android.permission.CAMERA') {
    $xml = $xml -replace '(\s*)<application', "`$1<uses-permission android:name=`"android.permission.CAMERA`" />`$1<application"
    [IO.File]::WriteAllText((Resolve-Path $manifest), $xml, $utf8)
    Write-Host 'Added CAMERA permission to AndroidManifest.xml'
}

# Android: Firebase and the scanner need Android 6.0 (API 23) or newer.
foreach ($gradle in 'android\app\build.gradle.kts', 'android\app\build.gradle') {
    if (-not (Test-Path $gradle)) { continue }
    $g = [IO.File]::ReadAllText((Resolve-Path $gradle))
    $new = if ($gradle.EndsWith('.kts')) {
        $g -replace 'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = maxOf(23, flutter.minSdkVersion)'
    } else {
        $g -replace 'minSdk(Version)?\s*=?\s*flutter\.minSdkVersion', 'minSdkVersion Math.max(23, flutter.minSdkVersion)'
    }
    if ($new -ne $g) {
        [IO.File]::WriteAllText((Resolve-Path $gradle), $new, $utf8)
        Write-Host "Set minimum Android version to API 23 in $gradle"
    }
}

# iOS: camera usage description (shown in the permission prompt).
$plist = 'ios\Runner\Info.plist'
$text = [IO.File]::ReadAllText((Resolve-Path $plist))
if ($text -notmatch 'NSCameraUsageDescription') {
    $entry = "`t<key>NSCameraUsageDescription</key>`n`t<string>J146 uses the camera to scan service QR codes for attendance.</string>`n</dict>`n</plist>"
    $text = $text -replace '</dict>\s*</plist>\s*$', $entry
    [IO.File]::WriteAllText((Resolve-Path $plist), $text, $utf8)
    Write-Host 'Added NSCameraUsageDescription to Info.plist'
}

flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host ''
if (Select-String -Path 'lib\firebase_options.dart' -Pattern 'not configured yet' -Quiet) {
    Write-Host 'Next: connect Firebase (README step 3), then run:  flutter run'
} else {
    Write-Host 'Done. Connect an Android phone (USB debugging on) or start an emulator, then run:  flutter run'
}
