param(
  [string]$Device = "windows",
  [string]$ApiUrl = "",
  [switch]$SkipChecks
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter SDK is not installed or is missing from PATH: https://docs.flutter.dev/get-started/install/windows"
}

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$frontendPath = Join-Path $projectRoot "frontend"

Push-Location $frontendPath
try {
  flutter config --enable-windows-desktop | Out-Null

  if (-not (Test-Path "windows\runner") -or
      -not (Test-Path "android\app\src\main\AndroidManifest.xml")) {
    flutter create . --platforms=android,windows
    if ($LASTEXITCODE -ne 0) { throw "Flutter platform generation failed." }
  }

  $androidDebugManifest = Join-Path $frontendPath "tool\android_debug_manifest.xml"
  $androidDebugTarget = Join-Path $frontendPath "android\app\src\debug\AndroidManifest.xml"
  if (Test-Path $androidDebugManifest) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $androidDebugTarget) -Force | Out-Null
    Copy-Item -LiteralPath $androidDebugManifest -Destination $androidDebugTarget -Force
  }

  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw "Flutter dependency installation failed." }

  if (-not $SkipChecks) {
    flutter analyze
    if ($LASTEXITCODE -ne 0) { throw "Flutter analysis failed." }
    flutter test
    if ($LASTEXITCODE -ne 0) { throw "Flutter tests failed." }
  }

  $availableDevices = @(flutter devices --machine | ConvertFrom-Json)
  $selectedDevice = if ($Device -eq "android") {
    $availableDevices | Where-Object { $_.targetPlatform -like "android*" } | Select-Object -First 1
  } else {
    $availableDevices | Where-Object { $_.id -eq $Device -or $_.name -eq $Device } | Select-Object -First 1
  }
  if (-not $selectedDevice) {
    throw "Device '$Device' was not found. Start an emulator or run 'flutter devices'."
  }

  if ([string]::IsNullOrWhiteSpace($ApiUrl)) {
    if ($selectedDevice.targetPlatform -like "android*" -and $selectedDevice.emulator) {
      $ApiUrl = "http://10.0.2.2:5000"
    }
    elseif ($selectedDevice.targetPlatform -like "android*") {
      throw "A physical Android device needs -ApiUrl http://YOUR_PC_LAN_IP:5000"
    }
    else {
      $ApiUrl = "http://localhost:5000"
    }
  }

  try {
    Invoke-RestMethod -Uri "http://localhost:5000/health" -TimeoutSec 5 | Out-Null
  }
  catch {
    throw "Backend is not reachable at http://localhost:5000. Start run-backend.ps1 first."
  }

  Write-Host "Starting Flutter on $($selectedDevice.name) with API $ApiUrl" -ForegroundColor Green
  flutter run -d $selectedDevice.id --dart-define="API_URL=$ApiUrl"
}
finally {
  Pop-Location
}
