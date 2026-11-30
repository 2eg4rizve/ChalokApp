# চালক (Chalok) Flutter App

Offline-first fleet, driver, garage and vehicle movement client for the existing
`backend/Chalok_Server` Express API.

## Included

- Responsive mobile/tablet/desktop shell (bottom navigation + desktop sidebar)
- Shared Material 3 design system, reusable cards, status pills, loading states
- Better Auth email/password session with persistent cookies
- Cached dashboard, driver, vehicle, movement and notification data
- Offline mutation queue and automatic retry when connectivity returns
- Gate OUT and Gate IN operational forms
- Bengali-first UI, dark mode, animated page/auth transitions

## Bootstrap and run

Flutter was not installed on the machine where the source was created. After
installing the current Flutter stable SDK, generate the platform runners once:

```powershell
cd "E:\2 Project\Chalok\frontend"
flutter create . --platforms=android,ios,windows,macos,linux
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_URL=http://10.0.2.2:5000
```

Use `http://localhost:5000` for Windows/macOS/Linux/iOS simulator. Use your
computer's LAN IP for a physical phone. The Android emulator uses
`http://10.0.2.2:5000` by default.

The native client sends `CLIENT_ORIGIN=http://localhost:4000` by default so
Better Auth can validate login requests. If `APP_URL` changes on the backend,
pass the same value with `--dart-define=CLIENT_ORIGIN=https://your-app-origin`.

## Architecture

- `lib/core`: API, cookie session, local cache, connectivity and sync queue
- `lib/theme`: centralized tokens and Material theme
- `lib/widgets`: reusable brand and UI components
- `lib/presentation`: adaptive feature screens

The current server calls a `VehicleType` a vehicle in movement records. This
client intentionally follows that existing API contract. A future backend
`Vehicle` entity can replace it without changing the shared design system.

