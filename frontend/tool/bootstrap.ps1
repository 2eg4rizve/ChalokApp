param(
  [string]$ApiUrl = "http://localhost:5000"
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter SDK was not found in PATH. Install Flutter stable and run this script again."
}

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
  flutter create . --platforms=android,ios,windows,macos,linux
  if ($LASTEXITCODE -ne 0) { throw "flutter create failed" }
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }
  flutter analyze
  if ($LASTEXITCODE -ne 0) { throw "flutter analyze failed" }
  flutter test
  if ($LASTEXITCODE -ne 0) { throw "flutter test failed" }
  Write-Host "Ready. Run: flutter run --dart-define=API_URL=$ApiUrl"
}
finally {
  Pop-Location
}
