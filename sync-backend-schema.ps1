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

  if (-not (Test-Path "node_modules\.bin\prisma.cmd")) {
    corepack pnpm install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) { throw "Dependency installation failed." }
  }

  corepack pnpm exec prisma format
  if ($LASTEXITCODE -ne 0) { throw "Prisma format failed." }
  corepack pnpm exec prisma validate
  if ($LASTEXITCODE -ne 0) { throw "Prisma validation failed." }
  corepack pnpm exec prisma db push
  if ($LASTEXITCODE -ne 0) { throw "Database schema synchronization failed." }
  corepack pnpm exec prisma generate
  if ($LASTEXITCODE -ne 0) { throw "Prisma client generation failed." }
  corepack pnpm run typecheck
  if ($LASTEXITCODE -ne 0) { throw "Backend TypeScript validation failed." }

  Write-Host "Database schema and Prisma client are up to date." -ForegroundColor Green
}
finally {
  Pop-Location
}
