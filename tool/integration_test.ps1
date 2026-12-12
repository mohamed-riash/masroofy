# Runs the end-to-end tests in integration_test/ on a connected Android
# device or emulator against the Firebase Local Emulator Suite, so no real
# account or data is touched.
#
#   powershell -File tool/integration_test.ps1            # first device
#   powershell -File tool/integration_test.ps1 -Device emulator-5554
#
# Needs: firebase CLI, Java 21+ (for the emulators), adb on PATH.

param([string]$Device = '')

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

# Keep the emulator downloads (~150 MB of jars) next to the other dev tools
# instead of the default ~/.cache on the system drive.
if (-not $env:FIREBASE_EMULATORS_PATH -and (Test-Path 'D:\DevTools')) {
  $env:FIREBASE_EMULATORS_PATH = 'D:\DevTools\firebase-emulators'
}

$deviceArgs = @()
$adbArgs = @()
if ($Device) {
  $deviceArgs = @('-d', $Device)
  $adbArgs = @('-s', $Device)
}

# The device reaches the emulators on its own 127.0.0.1 through adb reverse,
# which works the same for phones and emulators.
& adb @adbArgs reverse tcp:9099 tcp:9099 | Out-Null
& adb @adbArgs reverse tcp:8080 tcp:8080 | Out-Null

$test = 'flutter test integration_test ' + ($deviceArgs -join ' ') +
  ' --dart-define=USE_FIREBASE_EMULATOR=true'

# emulators:exec starts Auth + Firestore, runs the command, then shuts them
# down and returns the command's exit code.
firebase emulators:exec --only 'auth,firestore' $test
exit $LASTEXITCODE
