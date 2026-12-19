## Things to know
M = Manager role
D = Doctor role
R = recepsionist role
When it looks [D][R] this means it'll be in the doctor view aswell as the recepsionist view
## Dashboard screen

Daily KPI cards — revenue, patients, waiting now, unpaid [M][D]
Live daily revenue from anywhere [M]
Total patients seen + unpaid count/value [M]
Monthly performance trends [M]

## Appointments screen

Doctor's own schedule + today's patient list [D]
Live queue view [D][R]
Book / reschedule appointment [R]
Visit reason visible per booking [D]

## Patients screen

One-tap patient file open with full history [D]
Allergy + chronic condition banner immediately on open [D]
One-tap prescription send to WhatsApp (Arabic) [D]
Add/search patient by phone [D][R]

## Billing screen

Visit fee logging — cash / card / unpaid [R][M]
ETA e-receipt generation + send [R][M]
Unpaid visit tracking [R][M]
Daily revenue summary at end of day [D][M]

## Settings screen

Account + role management [M]
Language toggle — Arabic (RTL) / English [all]
Clinic profile / configuration [M]
Notifications config — morning push, reminders [all]

## Cross-cutting mobile

Morning push notification — today's list, first appointment + complaint [D]
Real-time sync with web — receptionist books on laptop, doctor sees instantly [all]
Offline mode for core features, sync on reconnect — (Phase 2) [all]

## 2026-06-17 — Inventory & Supplies [DONE]
- Medical supply & medicine inventory — name (Arabic/English), quantity, unit, expiry date [M]
- QR code scanning — scan item packaging to add new stock or restock [M][D]
- QR code scanning — scan item during a visit to deduct stock as "used" [D]
- Expiry alerts — flag items nearing expiration (configurable window) [M][D]
- Low-stock alerts — color-coded threshold warnings [M]
- Restock log — quantity added, date, source [M]
- Usage deduction — manual or QR-linked to a patient visit [D][M]

## 2026-06-17 - Things to be fixed: [DONE]
- Arabic words and numbers are not fully visible, overflowed.[ALL]
- padding needs to be redone [ALL]
- Add payment screen, Just the flow [M][R]
# Adjust: Patient Profile: [DONE]
- Visit history should contain the patient prescription for the past visits , if i tap on a visit it gets me all the details prescription, lab results and notes.[D]
- have an option to upload lab results to be saved to the patient with timestamps.[D]
- have an option to enter the patient daily medicine
# Add: Chronic Condition Risk Coloring [DONE]
- Chronic conditions tagged with a risk level: Low / Medium / High [D][M]
- Color-coded display — green (low), orange (medium), red (high) [D][M]
- Risk level set by the doctor when adding the chronic condition [D]
- Same color logic as low-stock/expiry alerts, for visual consistency [D][M]
# Add: Revenue per doctor: [DONE]
- A doctor can see his own revenue for the day/month. Only his[D]
# Add: Dashboard: [DONE]
- Must have Multi-doctor view — doctor-specific analytics [M] breakdown, if the clinic has more than one doctor [M]
- ADD/Remove doctors or resciptionsts [M]
- Monthly revenue and more analytics [M]

## 2026-06-18 -- Add: AI Assistant — Command Layer [DONE]
- AI assistant accepts natural-language commands across scheduling, billing,
  patients, and inventory (e.g. "find a free slot tomorrow afternoon",
  "send payment reminder to all unpaid patients", "what's expiring this month") [D][M][R]
- Backend service wraps the OpenRouter API — key is read from `OPENROUTER_API_KEY`
  in `.env`, never hardcoded
- Development model: `nvidia/nemotron-3-ultra` (free tier on OpenRouter) — used
  while in development to avoid token costs; swap to a paid model before
  production launch via env var only, no code changes
- Structured JSON response parsing + Pydantic/schema validation on every AI response
- One retry on malformed output before falling back
- Local deterministic fallback if OPENROUTER_API_KEY is missing or the API
  call fails — assistant degrades gracefully, never breaks the app
- Sensitive data routing: any command touching real patient identifiers
  (name, allergy, condition) must route to a non-China-hosted model;
  Nemotron/free dev tier is acceptable for development since dev data is
  mock/seeded, not real patient data
- Every AI action that mutates data (sends a reminder, deducts inventory)
  leaves a visible trace on the affected record — no silent actions

> Implementation note (frontend-only build): the assistant ships as the local
> deterministic command layer described above (the no-key fallback), running
> entirely against the in-app static store — no OpenRouter/network calls. It
> handles payment reminders, low-stock/expiry checks, today's revenue, free-slot
> lookup and opening a patient file, and every mutating action is written to the
> shared activity feed (the visible trace), surfaced on the dashboard and inside
> the assistant.
## 2026-12-18 -- Switched to Flutter, staff only, on the live backend [DONE]
The Expo / React Native app is replaced by a Flutter app for clinic staff only.
It works on the live Synvera API instead of sample data. Nothing is patient-facing.
- Bottom bar: Home, Schedule, Patients, Billing, More [M][R]; Home, Schedule, Patients, Prescriptions, More [D]
- Daily work: dashboard per role, live queue, check-in, walk-in, schedule, book, reschedule, cancel, online booking requests, notifications [all]
- Clinical: patient file with attachments, consult and finish visit, prescriptions sent on WhatsApp as a PDF, treatment plans, follow-ups [D][M]
- Money and stock: invoices, collect payment, refunds [M] and refund requests [D][R], expenses [M][R], inventory with restock, use and history [all]
- Management: analytics [M][D], team, invitations and access [M], days off [M][D], procedures and prices, clinic details, stock alerts [M]
- WhatsApp inbox, Synvera AI and audit log, shown as "Not in plan" when the clinic's plan leaves them out [M]
- Synvera AI now runs on the web app's assistant (`/api/ai`), not the local command layer above
- Sync with the web: lists refresh every 20 seconds while open, on return to the app and on pull-down
- Dropped: QR / barcode scanning and the per-condition risk level, because the live database has no field for either
- Left to the web: sign-up, plan purchase, public booking page, spreadsheet patient import, working hours, fees, booking rules and WhatsApp setup
