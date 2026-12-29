# Starts the Firebase Emulator Suite (Auth + Firestore + UI) for local
# development. See docs/dev/firebase-emulator.md.
#
# Always uses the demo project: a "demo-" project does not exist in the
# cloud, so nothing here can reach the real project (the default one in
# .firebaserc). Do not start the emulators without this script.
#
#   -Persist   keep the data between runs, in .emulator-data (git-ignored)
param([switch]$Persist)

$ErrorActionPreference = 'Stop'
$repo = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$arguments = @(
  'emulators:start',
  '--project', 'demo-citylens',
  '--only', 'auth,firestore'
)
if ($Persist) {
  if (Test-Path (Join-Path $repo '.emulator-data')) {
    $arguments += @('--import', '.emulator-data')
  }
  $arguments += @('--export-on-exit', '.emulator-data')
}

Push-Location $repo
try {
  # firebase.cmd: works also when PowerShell scripts from npm are blocked.
  & firebase.cmd @arguments
  $code = $LASTEXITCODE
} finally {
  Pop-Location
}
exit $code
