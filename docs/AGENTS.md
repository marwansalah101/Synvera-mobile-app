# Synvera mobile

The Synvera clinic app for staff, built with Flutter. Arabic first (right to
left), English second. Three roles: owner (manager), doctor, receptionist.
Patients never use this app.

It talks only to the live Synvera web API (Next.js + Supabase), which lives in
the separate `clinic ERP` repo. This app does not change the backend: build on
the routes that exist, and read that repo to learn a route's shape and checks.

## Reference docs
- Features and scope: `@features.md`
  Read when: building or changing a feature, or deciding what is in scope.
- Brand voice: `@brand-voice.md`
  Read when: writing any user-facing copy, labels, errors or WhatsApp text.
- Older visual reference: `@medaar-design-system.html`
  Use for layout, states and the patient card. Its colours are out of date:
  the tokens in `lib/core/theme.dart` win.

## Project structure
```
lib/app/router.dart      routes; redirects by session state
lib/core/                api client, session, permissions, theme, i18n, format, data topics
lib/widgets/             shared UI (basics, fields, page, states, charts, patient card, picker)
lib/features/<area>/     <area>_data.dart (API + providers) and screens
test/support/            fake API, fixtures in the live shape, harness
tool/web_proxy.dart      serves the web build with /api passed to the live API
```

## Stack and conventions
- Flutter 3.50.3. Material lives in its own package: import
  `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- Riverpod 3. Data providers are `autoDispose`. Automatic retry is off; failed
  loads show a retry button.
- After a write, call `ref.changed([Topic...])`; providers that read that data
  declare `ref.dependsOn([Topic...])`. Forms use the `Submitting` mixin;
  one-tap actions use `runAction`.
- Creates send a client-made id (`newId()`), so a retry cannot double-book.
- No realtime: queue and dashboard refresh every 20 seconds while open, on
  resume and on pull-down (`AutoRefresh`).
- Session: cookie session from `POST /api/auth/sign-in`, kept in encrypted
  device storage. No keys in the app. Every clinic route gets `?clinicId=`
  from `ApiClient`.
- Errors: show `errorText(l, error)`. Add a code there when a route returns a
  new one.
- Copy: write both languages at the call site, `context.l('Save', 'حفظ')`.
- Text people type (notes, diagnoses, reasons, medicines) goes through
  `TypedText`, or `typed: true` on `DetailRow`, `LinkRow` and `Notice`, so an
  English note in the Arabic app reads correctly.
- Icons: Phosphor fonts bundled in `assets/fonts`, named in `lib/core/icons.dart`.
- Charts are drawn in `lib/widgets/charts.dart`: one hue, a numbers view
  beside every chart, no pie charts and no dual axes.

## Design tokens (`lib/core/theme.dart`)
- navy `#0F2D5A`: primary actions, active tab, patient card
- accent `#1565D8`: links and selection
- ink `#212529`, title `#17324D`, muted `#5F6B7A`
- border `#E3E8ED`, background `#F6F8FA`, surface `#FFFFFF`
- success `#2F855A`, warning `#B45309`, info `#2563EB`
- danger `#94443F`: allergies, errors and destructive actions only
- Spacing 4 8 12 16 24 32. Radius 6 10 14 20 and pill. Touch targets 44 or more.
- Fonts: DM Sans (Latin), Noto Sans Arabic (Arabic). Money, counts and times
  use tabular figures.

## Design rules
- Design every screen right to left first; it must survive the flip to English.
- One primary action per screen. Everything else is secondary or ghost.
- The navy patient card with the red allergy strip is the loudest element.
  Everything else stays quiet.
- Features outside the clinic's plan stay visible, marked "Not in plan".
- No emojis anywhere.
- Copy follows brand-voice.md: no hype words, no "oops", no "simply" or
  "just". Errors state the cause and the next step.

## Commands
- `flutter analyze` and `flutter test`. Both must pass before a change is done.
- `flutter run` on a phone or emulator.
- Browser: `flutter build web --dart-define=API_BASE_URL=same-origin`, then
  `dart run tool/web_proxy.dart 8080`.

## Workflow
- Plan before multi-file changes; check scope against features.md.
- A new screen gets a route in `lib/app/router.dart`, fixtures for its reads
  in `test/support/fixtures.dart`, and a `screenTests` entry.
- Live writes only in a test clinic. Booking, cancelling, rescheduling,
  prescriptions and invitations can message real patients or staff.
