# Backend integration notes

The Flutter client follows the routes currently mounted by `src/app.ts`.
Before production rollout, the following server contracts should be tightened:

1. The backend now exposes a user's `garageId` after the new schema migration.
   Deploy the migration and regenerate Prisma before using role-scoped screens.
2. `VehicleMovement.vehicleId` currently points to `VehicleType`. A separate
   physical vehicle model (registration number, chassis, model, status) is needed
   for real fleet tracking.
3. Driver, vehicle, movement and report APIs now enforce the authenticated
   garage scope for managers and garage owners.
4. Better Auth requires verified email for protected APIs. Registration UX already
   explains this, but a mobile deep-link verification callback should be added to
   the server before store release.
5. The server CORS/trusted-origin configuration currently accepts one `APP_URL`.
   Add the deployed desktop/web origins and the chosen mobile deep-link scheme.

Offline writes are queued as JSON. Image/file uploads are intentionally not queued
yet; reliable offline uploads need a server idempotency key plus a resumable upload
contract so retries cannot create duplicate records.

