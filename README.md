# Chalok (চালক)

Offline-first fleet, garage, driver and vehicle movement management platform.

## Repository structure

- `backend/Chalok_Server` — Express, TypeScript, Better Auth, Prisma and PostgreSQL API
- `frontend` — responsive Flutter application for Android, iOS and desktop
- `sync-backend-schema.ps1` — validates and synchronizes the Prisma schema
- `run-backend.ps1` — installs dependencies, generates Prisma and starts the API
- `run-frontend.ps1` — generates Flutter platform runners and starts the app

## First run

Create `backend/Chalok_Server/.env` from `.env.example`, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\sync-backend-schema.ps1
powershell -ExecutionPolicy Bypass -File .\run-backend.ps1
```

The API runs at `http://localhost:5000`:

- `GET /health`
- `GET /health/ready`

After installing Flutter stable:

```powershell
powershell -ExecutionPolicy Bypass -File .\run-frontend.ps1 -Device windows
```

Use `-Device android` for an Android emulator. The frontend automatically uses
`10.0.2.2:5000` for the Android emulator and `localhost:5000` on desktop.

Backend endpoint documentation is available at
[`backend/Chalok_Server/docs/API_ENDPOINTS.md`](backend/Chalok_Server/docs/API_ENDPOINTS.md).

## Security

Never commit `.env`, database credentials, OAuth secrets or generated uploads.
Rotate any credential that has been shared outside the deployment environment.
