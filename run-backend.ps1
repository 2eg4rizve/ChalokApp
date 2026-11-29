$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$backendPath = Join-Path $projectRoot "backend\Chalok_Server"
$env:COREPACK_HOME = Join-Path $projectRoot ".tools\corepack"
$env:NPM_CONFIG_OFFLINE = "false"

Push-Location $backendPath
try {
  if (-not (Test-Path ".env")) {
    throw "Missing backend .env. Copy .env.example to .env and provide the required values."
  }

  $requiredKeys = @(
    "PORT",
    "DATABASE_URL",
    "DIRECT_URL",
    "BETTER_AUTH_SECRET",
    "BETTER_AUTH_URL",
    "APP_URL"
  )
  $configuredKeys = Get-Content -Encoding UTF8 ".env" |
    Where-Object { $_ -match "^[A-Z][A-Z0-9_]*=" } |
    ForEach-Object { ($_ -split "=", 2)[0] }
  $missingKeys = $requiredKeys | Where-Object { $_ -notin $configuredKeys }
  if ($missingKeys.Count -gt 0) {
    throw "Missing required .env keys: $($missingKeys -join ', ')"
  }

  if (-not (Test-Path "node_modules\.bin\tsx.cmd") -or
      -not (Test-Path "node_modules\.bin\prisma.cmd") -or
      -not (Test-Path "node_modules\.bin\tsc.cmd")) {
    Write-Host "Installing backend dependencies..." -ForegroundColor Cyan
    corepack pnpm install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) { throw "Dependency installation failed." }
  }

  Write-Host "Generating Prisma client..." -ForegroundColor Cyan
  corepack pnpm exec prisma generate
  if ($LASTEXITCODE -ne 0) { throw "Prisma client generation failed." }

  Write-Host "Checking backend TypeScript..." -ForegroundColor Cyan
  corepack pnpm run typecheck
  if ($LASTEXITCODE -ne 0) { throw "Backend TypeScript validation failed." }

  Write-Host "Starting Chalok API at http://localhost:5000" -ForegroundColor Green
  corepack pnpm run dev
}
finally {
  Pop-Location
}

