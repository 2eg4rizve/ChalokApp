param(
  [ValidateSet("windows", "chrome", "android")]
  [string]$Device = "windows"
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter SDK is not installed or is missing from PATH: https://docs.flutter.dev/get-started/install/windows"
}

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$frontendPath = Join-Path $projectRoot "frontend"

Push-Location $frontendPath
try {
  if (-not (Test-Path "windows") -or -not (Test-Path "android")) {
    flutter create . --platforms=android,ios,windows,macos,linux,web
    if ($LASTEXITCODE -ne 0) { throw "Flutter platform generation failed." }
  }

  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw "Flutter dependency installation failed." }

  $apiUrl = if ($Device -eq "android") {
    "http://10.0.2.2:5000"
  } else {
    "http://localhost:5000"
  }

  flutter run -d $Device --dart-define="API_URL=$apiUrl"
}
finally {
  Pop-Location
}
