# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Ocean Rent (package name `ocean_rent`) — Flutter app for boat rentals ("Alquiler de barcos"), backed by Firebase (Auth, Firestore, Storage, Cloud Messaging). Also includes a Firebase Cloud Functions project (`functions/`) and a Firestore security-rules test suite (`test/`, Node/mocha).

## Commands

### Flutter app
- `flutter pub get` — install dependencies
- `flutter run` — run the app on a connected device/emulator
- `flutter analyze` — lint (uses `flutter_lints` via `analysis_options.yaml`; excludes `build/`, `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`)
- `flutter test` — run Dart tests (note: no `*_test.dart` suite exists yet under `test/` for the Flutter app)
- `flutter build apk` / `flutter build ios` — release builds

### Firebase
- `firebase emulators:start` — local Firestore emulator (port 8080) + emulator UI (port 4000), config in `firebase.json`
- `firebase deploy --only firestore:rules` — deploy `firestore.rules`
- `firebase deploy --only functions` — deploy Cloud Functions

### Firestore rules tests (`test/`)
Node/pnpm workspace, not Dart. From `test/`:
- `pnpm install`
- `npm test` — runs `mocha firestore.spec.js` against `@firebase/rules-unit-testing`

### Cloud Functions (`functions/`)
- `npm install` (deps: `firebase-admin`, `firebase-functions`)
- No test script is configured (`npm test` is a placeholder that exits with an error)

There is no CI configuration in this repo (no `.github/workflows`) — the commands above are the only verification available.

## Architecture

### Stack
Flutter frontend talking directly to Firebase — no custom REST backend. Firebase is initialized natively (no `firebase_options.dart`; config comes from `google-services.json` / `GoogleService-Info.plist`).

### State management
`provider` (`ChangeNotifier` + `MultiProvider`), wired in `lib/main.dart`: `AuthProvider`, `BoatProvider`, `CategoryProvider`, `ReviewProvider`, `NotificationProvider`. Widgets consume via `context.watch<T>()` / `context.read<T>()`. Several providers fetch data eagerly in their constructor.

### `lib/` layout
- `core/config/` — `license_hierarchy.dart` (business rule: ranks nautical license types, accent-insensitive, used to gate which boats a user can book) and `theme/app_theme.dart` (colors + Material 3 `ThemeData`).
- `core/error/`, `core/network/` — scaffolded but empty; no custom error-handling or network layer exists.
- `models/` — plain data classes mapped to/from Firestore (`fromFirestore`/`toMap`, working directly with `Timestamp`/`GeoPoint`/`DocumentReference`): `Boat`, `Booking`, `CategoryModel`, `NotificationModel`, `ReviewModel`, `UserModel`.
- `providers/` — query Firestore collections directly; there is no data-access indirection in practice.
- `repository/` — **empty stub classes** (`BoatRepository`, `UserRepository` have no members). Don't assume a working repository layer exists; all real data access lives ad hoc in `providers/` and `services/`.
- `services/` — `firebase_auth_service.dart` (email/password + Google Sign-In, creates the `users/{uid}` doc on signup with a nested `nautical_license` map) and `notification_service.dart` (singleton; FCM + local notifications).
- `pages/` — screens split by role: `admin/`, `auth/`, `users/` (customer-facing), `example/` (scratch/demo).
- `widgets/` — small reusable components.

### Navigation
Named routes via `MaterialApp(routes: {...})`, no router package. A global `navigatorKey` lets services (e.g. `NotificationService`) push routes from outside the widget tree. The root screen is decided by `AuthWrapper` (not a route), not `initialRoute`: unauthenticated or customer → `InventoryPage`, admin → `AdminPanelPage`.

### Auth and roles
`AuthProvider` resolves the user's role by checking the `admins` collection first, then falling back to `users` — role (`admin`/`customer`) comes from which Firestore doc exists, not from Firebase Auth custom claims.

### Notifications
`NotificationService` handles both push (FCM) and local notifications:
- Requests notification permission with a custom rationale dialog before the OS prompt.
- Syncs the FCM token to `users/{uid}.fcm_token` on refresh.
- Uses an Android channel `reservations_channel`; shows a local notification in foreground only for `type == 'booking_confirmed' | 'booking_rejected'`.
- Handles notification taps (`onMessageOpenedApp`/`getInitialMessage`) by navigating to `/notifications` with a `bookingId`, via the callback wired in `main.dart`.
- `sendPushV1(...)` sends pushes directly from the client, using a bundled service-account JSON (`assets/oceanrent-*.json`) + `googleapis_auth` to call the FCM v1 HTTP API. This is normally a server-side responsibility — be aware the credential is bundled in the app.
- `NotificationProvider` is a separate system for in-app notification state (Firestore-backed list/badge), initialized per-user in `AuthWrapper`.

### Localization
Strings are hardcoded in Spanish (`es_ES`, via `intl`'s `initializeDateFormatting`); there is no `.arb`/gen-l10n setup.

### Local persistence
`shared_preferences` is used for lightweight local state (e.g. `BoatProvider` persists hidden boat IDs under `hidden_boats_keys`).
