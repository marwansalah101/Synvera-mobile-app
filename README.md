# Synvera mobile

The Synvera clinic app for staff: clinic owners, doctors and receptionists.
It works on the same live data as Synvera on the web (`https://app.synvera.app`).
Patients do not use this app.

Arabic first, right to left, with an English switch. Built with Flutter.

## What it covers

- **Daily work:** dashboard per role, live queue, check-in, walk-ins, schedule, booking, rescheduling, online booking requests, notifications.
- **Clinical:** patient list and file with attachments, the doctor's consult (check-up, diagnosis, procedures, supplies, medicines, finish), prescriptions sent on WhatsApp as a PDF, treatment plans, follow-ups.
- **Money and stock:** invoices, collecting payments, refunds and refund requests, expenses, inventory with restock, use and history.
- **Management:** analytics, team and invitations, access per member, days off, procedures and prices, clinic details, stock alerts, the WhatsApp inbox, Synvera AI and the audit log.

Left to the web: sign-up, plan purchase, the public booking page, spreadsheet patient import, and settings the API has no read route for (working hours, fees, booking rules, WhatsApp setup).

## Requirements

- Flutter 3.50.3 (Dart 3.14)
- Android SDK for Android builds. Opening Android Studio once installs it.
- A Mac with Xcode for iOS builds.

## Run

```sh
flutter pub get
flutter run
```

The app signs in through the Synvera API and keeps the session cookies in the device's encrypted storage. It holds no keys. The only setting is the API address:

```sh
flutter run --dart-define=API_BASE_URL=https://app.synvera.app   # the default
```

Android release builds use the signing credentials in the ignored `android/key.properties` file
(`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Set these to the existing release or upload
keystore before building a signed APK or app bundle. Without that file, release builds are unsigned.
The iOS runner uses Keychain Sharing for the
encrypted session storage.

### In a browser

The API sends no cross-origin headers, so the web build is served from the same address as the API through a small local proxy:

```sh
flutter build web --dart-define=API_BASE_URL=same-origin
dart run tool/web_proxy.dart 8080          # then open http://localhost:8080
```

`API_UPSTREAM` points the proxy at another API, for example a local copy of the web app.

## Test

```sh
flutter analyze
flutter test
```

The tests do not call the live API. `test/support/fixtures.dart` holds responses in the live API's shape. Screen tests open every screen in Arabic and English at 360 and 430 pixels wide. They fail on any overflow, error state, or request the fixtures do not answer.

## Layout

```
lib/
  app/          router and redirects by session state
  core/         API client and session, permissions, theme, strings, formatting
  widgets/      shared parts: cards, buttons, fields, pages, charts, patient card
  features/     one folder per area: schedule, patients, consult, billing, ...
test/
  core/         session, API errors, permissions, formatting
  screens/      every screen, both languages, two widths
  support/      fake API, fixtures, test harness
tool/
  web_proxy.dart
```
