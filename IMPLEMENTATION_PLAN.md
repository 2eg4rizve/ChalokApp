# Chalok Professional App — Serial Implementation Plan

Last updated: 2026-12-01

## Working rules

- Modules are implemented strictly in the order below.
- A module is marked `[x]` only after its code, validation, and relevant tests pass.
- The backend spelling `GARAGE_WONER` remains unchanged for compatibility.
- No secret, credential, or local `.env` file may be committed.
- No code is pushed without the user's explicit permission.
- New media must be stored by the server and represented by the `Attachment` model; external asset URLs are not accepted.
- Role scope is enforced in both the API and Flutter UI.

## Status legend

- `[ ]` Not started
- `[~]` In progress
- `[x]` Completed and verified

## Module order

### 0. Baseline audit and delivery plan

- [x] Review current roles, schemas, routes, Flutter navigation, upload flow, and CI.
- [x] Define the serial implementation order and acceptance checklist.
- [x] Confirm existing backend/frontend copies are synchronized before new work.

### 1. Direct media upload and camera foundation

- [x] Remove external image URL inputs from Garage, Vehicle, Driver, Nominee, Profile, and Movement flows.
- [x] Add a reusable Flutter camera/gallery/file picker.
- [x] Support mobile camera capture and device file selection with responsive fallback on desktop.
- [~] Camera code is ready; Android/iOS platform scaffolding and iOS permission keys must be generated/verified with Flutter SDK.
- [x] Upload all media directly to server multipart endpoints.
- [x] Store new media metadata in `Attachment` with entity type, entity id, kind, MIME, size, and audit user.
- [x] Add server validation for allowed MIME type, extension, size, ownership, and garage scope.
- [x] Add reusable attachment preview/list/delete support.
- [~] Backend typecheck passes; Flutter analyze/test and platform build await CI/Flutter SDK validation before this module is closed.

### 2. Mandatory Driver and Nominee workflow

- [ ] Make all required Driver fields mandatory in backend and frontend.
- [ ] Require Driver Bangla/English name, phone, NID, address, licence data, photo, NID front/back, and licence front/back.
- [ ] Require exactly one Nominee per Driver.
- [ ] Require Nominee Bangla/English name, relationship, phone, NID, address, photo, and NID front/back.
- [ ] Create Driver, Nominee, and their attachment records atomically or roll back incomplete submissions.
- [ ] Add full create/edit forms with field-level validation and clear Bangla/English errors.
- [ ] Add Driver availability, verification, active status, rating, search, and filters.
- [ ] Verify duplicate NID handling and garage ownership rules.

### 3. Garage request, approval, and control workflow

- [ ] Complete USER-only garage request experience.
- [ ] Add direct garage logo/photo upload through `Attachment`.
- [ ] Require Admin/Super Admin approval or rejection remarks.
- [ ] On approval, atomically assign `GARAGE_WONER` and garage id.
- [ ] On rejection, keep USER role and allow corrected resubmission.
- [ ] Enforce disabled garage restrictions across operational APIs.
- [ ] Allow Admin/Super Admin to open, update, enable, disable, and audit any garage.
- [ ] Add garage request filters, search, status history, and activity feedback.

### 4. Vehicle management and Driver assignment

- [ ] Replace image URL entry with direct vehicle photo upload.
- [ ] Add complete vehicle fields and validation required by operations and reports.
- [ ] Add vehicle photo and registration/fitness/insurance/tax-token attachments.
- [ ] Add Driver assignment/change workflow with garage-scope validation.
- [ ] Add searchable/filterable vehicle list and responsive cards/table.
- [ ] Add vehicle status, document-expiry indicators, and activity history.
- [ ] Ensure only authorized Garage Owner/Manager/Admin roles can modify data.

### 5. Vehicle Gate OUT / Gate IN operations

- [ ] Replace raw ID inputs with searchable garage-scoped vehicle and Driver selectors.
- [ ] Restrict Gate IN/OUT mutation to the managing Garage Owner as required.
- [ ] Require live camera or uploaded photo during Gate OUT.
- [ ] Require live camera or uploaded photo during Gate IN.
- [ ] Save OUT/IN photos through `Attachment` and link them to the movement.
- [ ] Add odometer, fuel, condition, purpose, destination, and remarks validation.
- [ ] Prevent double OUT, invalid IN, unavailable Driver, and cross-garage operations.
- [ ] Add offline-safe submission behavior with retry/idempotency.

### 6. Dedicated detail pages

- [ ] Garage Details page with owner, status, assets, counts, activities, and controls.
- [ ] Vehicle Details page with Driver, documents, current status, movements, and attachments.
- [ ] Driver Details page with full Driver and mandatory Nominee information.
- [ ] Nominee Details section/page with protected personal documents.
- [ ] User Details page for Admin/Super Admin with role, garage, status, and activity.
- [ ] Add role-aware edit actions, media preview, loading, error, and empty states.

### 7. Garage Owner dashboard

- [ ] Create a dedicated Garage Owner dashboard.
- [ ] Show total vehicles, vehicles IN, vehicles OUT, total Drivers, and availability.
- [ ] Show recent Gate IN/OUT history and recent activities.
- [ ] Show document expiry, pending verification, and operational alerts.
- [ ] Add responsive charts/cards and quick actions.
- [ ] Keep Admin global dashboard separate from garage-scoped dashboard.

### 8. Role-based reporting system

- [ ] Garage report page with status, counts, activity, and date filters.
- [ ] Vehicle report page with movements, distance, Driver, status, and documents.
- [ ] Driver report page with trips, availability, rating, and verification.
- [ ] IN/OUT report by garage and vehicle with search/date/status filters.
- [ ] Add summary cards, pagination, sorting, and export-ready structure.
- [ ] Enforce USER, DRIVER, MANAGER, GARAGE_WONER, ADMIN, and SUPER_ADMIN report scope.

### 9. Bangla/English localization

- [ ] Add persistent Bangla/English language switcher.
- [ ] Centralize every UI string; remove hard-coded mixed-language labels.
- [ ] Localize menus, buttons, forms, validation, reports, notifications, and empty/error states.
- [ ] Display `nameBn/nameEn` and `labelBn/label` according to selected language.
- [ ] Add safe fallback when one translation is missing.
- [ ] Verify language switching without restarting the app.

### 10. Professional UI/UX and responsive design pass

- [ ] Finalize shared design tokens, spacing, typography, colors, radii, and shadows.
- [ ] Add consistent reusable form, card, table, dialog, media, status, and filter components.
- [ ] Add smooth route/page/list/form transitions without unstable widget-tree animations.
- [ ] Optimize mobile, tablet, desktop, Android, and iOS layouts.
- [ ] Improve accessibility, tap targets, contrast, keyboard navigation, and loading feedback.
- [ ] Add polished empty, offline, syncing, success, and failure states.

### 11. Security, performance, and data-quality hardening

- [ ] Audit every API route for role and garage-scope authorization.
- [ ] Prevent external URL injection and unsafe file access.
- [ ] Add pagination/query limits and database indexes where required.
- [ ] Validate sensitive NID/contact fields and avoid leaking them to unauthorized roles.
- [ ] Verify disabled users/garages cannot perform operational actions.
- [ ] Review offline queue conflict behavior and idempotent mutations.
- [ ] Confirm secrets and uploaded files are excluded from Git.

### 12. Final end-to-end verification and delivery

- [ ] Backend Prisma validation/generation and TypeScript typecheck pass.
- [ ] Flutter dependency resolution, formatting, analyze, and tests pass.
- [ ] Test registration → request → rejection/resubmit → approval → `GARAGE_WONER`.
- [ ] Test Driver + mandatory Nominee + camera/file attachments.
- [ ] Test vehicle + Driver assignment + Gate OUT/IN photos.
- [ ] Test details, dashboards, reports, filters, and both languages.
- [ ] Test all supplied roles without storing credentials in source or logs.
- [ ] Test offline save and reconnect sync.
- [ ] Review changed files and obtain explicit permission before Git push.

## Current focus

Module 1 — Direct media upload and camera foundation.

