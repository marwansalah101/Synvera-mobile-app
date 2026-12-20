# Synvera mobile: React Native to Flutter

Staff only (owner, doctor, receptionist). Live Synvera API. No changes to the `clinic ERP` repo.

## 0. Setup
- [x] Scaffold Flutter at repo root (`synvera_mobile`, `app.synvera.mobile`)
- [x] Bundle DM Sans, Noto Sans Arabic and brand icons
- [x] Theme tokens, strings (ar/en), formatting, shared widgets

## 1. Foundation
- [x] Cookie session API client, encrypted storage, error mapping
- [x] Sign in, forgot password, session restore, sign out, subscription-inactive screen
- [x] Permission map and role navigation

## 2. Daily work
- [x] Dashboard per role, live queue, check-in, walk-in
- [x] Schedule: book, reschedule, cancel, confirm online bookings
- [x] Notifications

## 3. Clinical
- [x] Patients: list, add, edit, full file, attachments
- [x] Doctor's consult
- [x] Prescriptions with WhatsApp send
- [x] Treatment plans and follow-ups

## 4. Money and stock
- [x] Invoices, collect payment, expenses, refunds (owner)
- [x] Inventory: restock, use, logs

## 5. Management
- [x] Analytics, team, invitations and roles, time off
- [x] Procedures and prices, clinic settings
- [x] WhatsApp inbox, Synvera AI, audit log

## 6. Switch over
- [x] Remove React Native (only after 1 to 5 pass)
- [x] Rewrite .gitignore, README, docs

## Verification
- [x] `flutter analyze` clean
- [x] Unit tests and widget tests (ar/en, 360 and 430 px, no overflow)
- [ ] Live check with a test clinic login (needs credentials in `.env`)
- [x] Build a debug APK with the standard Flutter command
- [x] Open the debug APK on an Android emulator
- [ ] Test authenticated clinical workflows on a device

## Review (2026-12-18)

### Checks run
- `flutter analyze --no-pub`: no issues.
- `flutter test --no-pub --concurrency=4`: 264 tests pass in about 30 s.
  - Unit: session (restore, expiry, 401/402, setup incomplete, offline), error mapping (401, 402, 403, 409, 429, field issues, offline, both languages), permissions per role and plan, routing redirects, money, numbers, clock and Cairo daylight-saving dates, text direction.
  - Widget: every screen in Arabic and English at 360 and 430 px against a fake backend. A test fails on overflow, on an error state, or on any request the fake backend does not know.
- `flutter build web --dart-define=API_BASE_URL=same-origin`: builds. Served behind `tool/web_proxy.dart`, the app reached the live API (`/api/auth/me` returned 401 as expected) and showed the Arabic sign-in screen in Chrome.
- Rendered screens reviewed by eye for each role in both languages. Fixed from that review: a crash in the shared page width, a duplicate dashboard figure, a cut-off date, a "0K" chart label, and English text breaking the punctuation in Arabic screens.

### Not checked yet
- Signing in to the live API and the full walk-through (book, check in, consult, prescribe, invoice, collect, restock). Needs `SYNVERA_TEST_EMAIL` and `SYNVERA_TEST_PASSWORD` in `.env`.
- Authenticated phone workflows (secure storage, file picker, camera, dialer, WhatsApp links) and the iOS build still need a test device and test clinic.

### Backend coordination
- Backend fixes and a database self-test are prepared in the separate `clinic ERP` repository. Verify the updated API against a test clinic after applying its migration and deploying the corresponding server route changes.
- The API has no read route for working hours, fees, booking rules or WhatsApp settings. The app opens those on the web instead.
- On a manual invoice, the visit fee is known only after saving.

### Follow-up verification (2026-12-19)
- Flutter analysis and all unit and widget tests passed.
- Standard Android debug and browser builds passed. The debug APK opened the Arabic sign-in screen on an Android 35 emulator.
- The isolated database self-test and the backend's Node test suite passed. Live clinic verification is pending.

### Left as they were
- `docs/medaar-design-system.html` still uses the Medaar name. `docs/AGENTS.md` refers to it only as an older visual reference.
- `.claude/settings.json` still allows `npm install`, which this repo no longer uses.
