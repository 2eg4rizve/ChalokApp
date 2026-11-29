# Chalok Server API

Base URL: `http://localhost:5000`

All protected routes use the Better Auth session cookie. Responses follow:

```json
{ "success": true, "statusCode": 200, "message": "...", "data": {} }
```

Mutation routes accept `Idempotency-Key` (8–128 characters). Offline clients
must reuse the same key while retrying a queued operation; completed responses
are replayed without creating duplicate records.

## System

- `GET /health` — liveness
- `GET /health/ready` — database readiness
- `/api/auth/*` — Better Auth registration/session/login/logout/OAuth endpoints

## User and application bootstrap

- `POST /user/api/v1/register`
- `GET /user/api/v1/me`
- `PATCH /user/api/v1/me`
- `GET /user/api/v1/bootstrap` — profile, effective navigation and unread count
- `POST /user/api/v1/profile-pic`
- `GET /user/api/v1/users` — admin user list
- `PATCH /user/api/v1/users/:id/access` — super-admin role/status/garage assignment

Legacy garage request routes under `/user/api/v1` remain available for compatibility.

## Garages

- `POST /garage/api/v1/`
- `GET /garage/api/v1/mine`
- `GET /garage/api/v1/` — admin
- `GET /garage/api/v1/:id`
- `PATCH /garage/api/v1/:id`
- `DELETE /garage/api/v1/:id`
- `PATCH /garage/api/v1/:id/review` — admin approval/rejection

## Drivers

- `POST /driver/api/v1/add-driver`
- `GET /driver/api/v1/all-drivers`
- `GET /driver/api/v1/garage-drivers/:id`
- `GET /driver/api/v1/:id`
- `PATCH /driver/api/v1/update-driver/:id`
- `DELETE /driver/api/v1/delete-driver/:id`

## Vehicles

- `POST /vehicle/api/v1/add-vehicle-type`
- `GET /vehicle/api/v1/all-vehicle-types`
- `GET /vehicle/api/v1/garage/:garageId`
- `GET /vehicle/api/v1/:id`
- `PATCH /vehicle/api/v1/update-vehicle-type/:id`
- `DELETE /vehicle/api/v1/delete-vehicle-type/:id`

## Gate movement

- `POST /in-out/api/v1/gate-out`
- `PATCH /in-out/api/v1/gate-in/:id`
- `PATCH /in-out/api/v1/cancel/:id`
- `GET /in-out/api/v1/all-movements`
- `GET /in-out/api/v1/garage/:garageId`
- `GET /in-out/api/v1/:id`

## Attachments

- `POST /attachment/api/v1/upload` — image/PDF multipart upload
- `GET /attachment/api/v1/entity/:entityType/:entityId`
- `PATCH /attachment/api/v1/:id/status` — admin review
- `DELETE /attachment/api/v1/:id`

Supported entity types: `USER`, `GARAGE`, `DRIVER`, `VEHICLE`, `MOVEMENT`.

## Notifications

- `POST /notification/api/v1/send`
- `POST /notification/api/v1/broadcast`
- `GET /notification/api/v1/my-notifications`
- `GET /notification/api/v1/unread-count`
- `PATCH /notification/api/v1/mark-read/:id`
- `PATCH /notification/api/v1/mark-all-read`
- `DELETE /notification/api/v1/clear-read`
- `DELETE /notification/api/v1/:id`

## Dashboard and reports

- `GET /dashboard/api/v1/admin-dashboard`
- `GET /dashboard/api/v1/garage-dashboard/:garageId`
- `GET /dashboard/api/v1/reports/movements`
- `GET /dashboard/api/v1/reports/vehicle-utilization`
- `GET /dashboard/api/v1/reports/driver-performance`
- `GET /dashboard/api/v1/reports/garage-comparison`

## Menu and permissions

`/menu-permission/api/v1` provides effective navigation, menu CRUD, permission
CRUD, role matrices and user-specific access overrides. See the router for the
administrative endpoints.
