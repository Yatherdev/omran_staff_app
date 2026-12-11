# Omran Staff App

Staff-side Flutter app for **Omran**, an Egyptian furniture and woodwork company. It runs the commercial and workshop side of the business on one dataset: incoming orders, quotes, contracts, payments, production stages, deliveries, customers and the materials catalogue.

The interface is Arabic and right-to-left throughout, laid out for tablets on the workshop floor and in the office. It shares a Supabase backend with the customer app, and the staff boundary is enforced in the database rather than in the UI.

| | |
|---|---|
| **Platforms** | Android, iOS, web |
| **Language** | Dart 3.9+ (SDK constraint `^3.9.2`) |
| **Framework** | Flutter, Material |
| **State** | Riverpod 2 |
| **Navigation** | go_router |
| **Backend** | Supabase: Auth, Postgres, row-level security, Realtime |
| **UI** | Arabic RTL, IBM Plex Sans Arabic |

## Contents

- [Who uses it](#who-uses-it)
- [What each area does](#what-each-area-does)
- [Architecture](#architecture)
- [Tech stack](#tech-stack)
- [State management and data flow](#state-management-and-data-flow)
- [Security model](#security-model)
- [Getting started](#getting-started)
- [Building](#building)
- [Testing](#testing)
- [Project status](#project-status)
- [Shared code with the customer app](#shared-code-with-the-customer-app)
- [Backend contract](#backend-contract)

## Who uses it

Four staff areas. After sign-in the app resolves the member's roles and lands them in one area:

| Area | `staff_roles.role` | Works on |
|---|---|---|
| Manager | `owner`, `management` | the whole order pipeline, money, team, settings, reports |
| Employee | `expert`, `customer_service` | quotes, order reviews, customer conversations |
| Production | `carpenter`, `workshop_worker` | manufacturing stages, deliveries |
| Resources | `resources` | materials, colours, manufacturers |

A member holding several roles gets the highest area in the order manager, resources, production, employee.

## What each area does

### Manager

- **Orders:** the full pipeline with guarded status transitions: `submitted`, `in_review`, `awaiting_customer`, `quoted`, `negotiating`, `verification_requested`, `awaiting_contract`, `contracted`, `in_production`, `ready_for_delivery`, `delivered`, `closed`, plus the cancellation and rejection paths.
- **Quotes and contracts:** quote versions with line items, availability and feasibility checks, contract issue and review.
- **Money:** payments, payment-proof review, refunds, margin per order, and deliveries still carrying an outstanding balance.
- **Follow-up:** production overview, bookings and the workshop calendar, customer conversations, complaints, deliveries, warranties, refunds, margins.
- **Administration:** customers, team management (create, update and deactivate staff accounts through `admin_create_staff` and `admin_update_staff`), the permission matrix, company settings, reports and the audit log.

### Employee

- **Orders:** one shared order list for every expert, with status chips and pull-to-refresh.
- **Order hub:** request details including the journey v2 fields (level, place readiness, budget band, needs and priorities), room-grouped measurements tagged as measured, estimated or unknown, photos and the status timeline.
- **Quote editor:** line items by kind (material, accessory, finish, transport, installation, other), quantities, unit prices, validity, payment and warranty terms, then save and send to the customer.
- **Reviews and changes:** order reviews, change requests, stage view, the money tab (collected and outstanding per order), notifications, customer conversations, complaints and the account screen.

### Production

- **Orders and tasks:** the production queue and the task list.
- **Stage logger:** stage definitions are read from `production_stage_defs`, so display names live in the database, not in the app. Photos attach per stage and the next stage is highlighted.
- **Delivery:** record the delivery with warranty months, request the unpaid-balance review, then decide it.
- **Offline queue:** writes that fail without connectivity are stored locally and replayed in FIFO order.

### Resources

- **Materials catalogue:** materials, colours and costs.
- **Manufacturers.**
- **Customer-view preview:** the catalogue as a customer sees it.

## Architecture

Three layers, one direction: screens call repositories, repositories call Supabase.

```
lib/
├── main.dart                        entry point: Supabase.initialize, ProviderScope, MaterialApp.router
├── core/
│   ├── env.dart                     compile-time config (--dart-define): SUPABASE_URL, SUPABASE_ANON_KEY, FLAVOR
│   ├── enums.dart                   domain enums mirrored from the SQL contract (statuses, work types)
│   ├── formatters.dart              Arabic-Indic number, currency and date formatting
│   └── boot_log.dart                boot diagnostics for device debugging
├── data/
│   ├── auth_repository.dart         Supabase Auth: phone OTP, email and password, OAuth, profile, session providers
│   └── realtime.dart                postgres_changes subscription helper
└── presentation/
    ├── theme/                       colours, spacing, typography, staff text styles
    ├── widgets/                     shared components: inputs, buttons, cards, overlays, photo slots, status chips
    └── staff/
        ├── staff_router.dart        GoRouter, session gate, the four role areas
        ├── staff_realtime.dart      one realtime tick that invalidates data providers
        ├── staff_offline_queue.dart persisted queue for failed writes
        ├── staff_gallery.dart       component gallery (dev tool, covered by the widget test)
        ├── staff_*.dart             shared staff components: scaffold, shell, controls, tables, metrics, toasts
        ├── auth/                    login, account, maintenance and force-update screens
        ├── employee/                employee screens plus employee_repository.dart
        ├── manager/                 manager screens plus manager_repository.dart and the follow-up repositories
        ├── production/              production screens plus production_repository.dart
        └── resources/               catalogue and manufacturer screens plus resources_repository.dart
```

## Tech stack

| Concern | Package | Notes |
|---|---|---|
| Framework | Flutter | Dart SDK `^3.9.2`, no Flutter SDK pin |
| State | `flutter_riverpod` `^2.6.1` | `Provider`, `FutureProvider`, `StreamProvider`, no code generation |
| Navigation | `go_router` `^14.8.1` | redirect-based auth gate, `refreshListenable` on auth state |
| Backend | `supabase_flutter` `^2.8.0` | Auth, Postgres, Realtime |
| Localisation | `flutter_localizations`, `intl` `^0.20.2` | Arabic and English delegates, app pinned to RTL |
| Images | `cached_network_image` `^3.4.1`, `image_picker` `^1.2.2` | order and stage photos |
| Local storage | `shared_preferences` `^2.5.5` | offline queue and small flags |
| Linking | `url_launcher` `^6.3.2` | phone and maps links |
| Icons | `cupertino_icons` `^1.0.8` | |
| Lints | `flutter_lints` `^5.0.0` | |

## State management and data flow

- **Providers are the only state.** Each area exposes a repository plus `FutureProvider`s (`employeeOrdersProvider`, `employeeOrderDetailProvider`, `productionOrderProvider` and so on). Screens read with `ref.watch`; no second copy of server data lives in widget state.
- **Repositories own data access.** One repository per area wraps the Supabase queries and RPC calls. Screens do not build queries.
- **Writes go through RPCs.** Saving and sending a quote, creating a stage, recording a delivery, deciding an unpaid balance, reviewing a payment proof and provisioning staff are Postgres functions that re-check `is_staff()` and the caller's permission inside SQL. The app calls the function; the database decides.
- **Realtime is one tick, not per-screen subscriptions.** `staffDbTickProvider` subscribes to the 25 tables the staff app reads and emits a counter on any change. List and detail providers watch that tick, so a change anywhere refetches what is on screen. One channel, and no per-widget listeners to leak.
- **Every network call has a timeout.** Supabase calls carry explicit 15 to 20 second timeouts, so a dead connection shows an error state with a retry instead of a spinner that never resolves.
- **Offline writes are queued.** When a write fails offline, the production area stores `{rpc, params, label}` in `SharedPreferences` and replays the queue in order, keeping only the jobs that still fail.

## Security model

The app does not trust its own UI to decide who is staff:

1. `my_app_kind()` must return `staff`.
2. The user must have a `staff_members` row with `is_active = true`.
3. Roles come from `staff_roles`, and the area is derived from them.
4. Every protected route re-checks the session, not only the home route.
5. Row-level security and `SECURITY DEFINER` RPCs enforce the same rules again in Postgres.

A signed-in customer who opens the staff app stays on the login screen.

## Getting started

### Prerequisites

- Flutter SDK with Dart 3.9.2 or newer (`flutter --version`)
- Android SDK for Android, Xcode 15 or newer for iOS
- A Supabase project with the Omran schema applied. The migrations live with the customer app in `supabase/migrations`; this repository has no `supabase/` directory. The `create-staff` Edge Function has to be deployed for staff provisioning.

### Configure Supabase

`lib/core/env.dart` reads configuration at compile time:

| Define | Purpose |
|---|---|
| `SUPABASE_URL` | project URL |
| `SUPABASE_ANON_KEY` | publishable key |
| `FLAVOR` | `dev` or `prod`, gates development-only behaviour |

Keep the values in an untracked `env.json`:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<publishable-key>",
  "FLAVOR": "dev"
}
```

```bash
flutter pub get
flutter run --dart-define-from-file=env.json
```

Or pass them per run:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<publishable-key> \
  --dart-define=FLAVOR=dev
```

Add `env.json` to `.gitignore`. The publishable key is meant to ship in a client; the service-role key is not, and never belongs in this app.

Staff sign in with a phone OTP. Email, password and OAuth flows are present for whichever providers the backend enables through `get_auth_flags`.

## Building

```bash
flutter analyze
flutter test

flutter build apk --release --dart-define-from-file=env.json
flutter build appbundle --release --dart-define-from-file=env.json
flutter build ipa --release --dart-define-from-file=env.json   # needs a signing team
flutter build web --release --dart-define-from-file=env.json
```

- **Android:** `applicationId` and namespace are still the Flutter defaults, and release builds are signed with the debug key. Set a real application ID and a release keystore before distributing.
- **iOS:** the photo picker needs `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` in `ios/Runner/Info.plist` before an App Store build.
- **Web:** `web/` is the standard Flutter shell and builds, but the layout is tuned for tablet widths, so treat the web target as a demo rather than a shipping surface.

## Testing

```bash
flutter test
flutter analyze
```

`test/staff_gallery_test.dart` renders the component gallery at 360, 390 and 1024 logical pixels wide and asserts it builds without exceptions, which catches layout overflows across phone and tablet widths. `flutter analyze` runs the `flutter_lints` ruleset.

Next steps worth adding: provider tests against a fake Supabase client, and golden tests for the order hub and the quote editor.

## Project status

Working end to end against the shared backend: the four role areas, the session gate, quote editing and sending, production stages with photos and offline replay, deliveries with the unpaid-balance decision, payments and payment-proof review, bookings, complaints, the materials catalogue and staff management.

Not finished: the Android application ID and release signing, the iOS photo permissions above, push notifications (the schema carries `devices.fcm_token`; no FCM sender is deployed yet), and a test suite per area beyond the gallery test.

## Shared code with the customer app

`lib/core/`, `lib/presentation/theme/`, `lib/presentation/widgets/` and `lib/data/realtime.dart` are copies of the customer app's files, synced by hand. `SHARED_CODE.md` lists every copy with its source and sync date, and records the staff-only additions inside those files. The backend is shared and lives in the customer repository.

## Backend contract

`docs/BACKEND_CONTRACT.md` is the written contract both apps code against: actors and identity, the order status machine with its allowed transitions, the staff RPCs and the permission each requires, the data ownership map, chat rules, the realtime publication and the staff-app migrations. Where the document and the migrations disagree, the migrations win.
