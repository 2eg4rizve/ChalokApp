# Chalok Server

## Setup

From the workspace root:

```powershell
powershell -ExecutionPolicy Bypass -File .\sync-backend-schema.ps1
powershell -ExecutionPolicy Bypass -File .\run-backend.ps1
```

The API runs at `http://localhost:5000`. Check `GET /health` and
`GET /health/ready` after startup. Complete endpoint documentation is in
[`docs/API_ENDPOINTS.md`](docs/API_ENDPOINTS.md).
