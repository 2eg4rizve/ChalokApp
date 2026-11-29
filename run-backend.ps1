$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$backendPath = Join-Path $projectRoot "backend\Chalok_Server"
$env:COREPACK_HOME = Join-Path $projectRoot ".tools\corepack"
$env:NPM_CONFIG_OFFLINE = "false"

Push-Location $backendPath
try {
  if (-not (Test-Path "node_modules\.bin\tsx.cmd")) {
    Write-Host "Installing backend dependencies..." -ForegroundColor Cyan
    corepack pnpm install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) { throw "Dependency installation failed." }
  }

  Write-Host "Generating Prisma client..." -ForegroundColor Cyan
  corepack pnpm exec prisma generate
  if ($LASTEXITCODE -ne 0) { throw "Prisma client generation failed." }

  Write-Host "Starting Chalok API at http://localhost:5000" -ForegroundColor Green
  corepack pnpm run dev
}
finally {
  Pop-Location
}

