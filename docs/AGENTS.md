# Medaar

Clinic management platform for Egyptian private clinics. Arabic-first (RTL),
English secondary. Two surfaces: web dashboard (React + Vite + Tailwind) and
mobile app (Expo / React Native). Three roles: Manager/Owner, Doctor, Receptionist.

## Reference docs
- Features & scope — `@features.md`
  Read when: building or changing any feature, or deciding what's in/out of MVP.
- Design system (full visual) — `@docs/medaar-design-system.html`
  Read when: you need component layout, states, or the patient-card spec.
- Brand voice — `@docs/brand-voice.md`
  Read when: writing ANY user-facing copy, labels, errors, or WhatsApp messages.

## Project structure
clinic/                    # Expo Router mobile app — work happens here
  app/                     # File-based routing (Expo Router)
    (tabs)/                # Tab navigator group
    _layout.tsx            # Root layout
    modal.tsx              # Modal route
    +not-found.tsx         # 404 fallback
    +html.tsx              # Web export HTML shell
  components/               # Shared UI components
  constants/                 # Theme, colors, static values
  assets/                    # Images, fonts
docs/                       # Design system, brand voice (NOT inside clinic/)

## Stack
- Mobile: Expo (React Native)
- Fonts: DM Sans (Latin), Noto Sans Arabic (Arabic)

## Design tokens
Never hardcode these — import from `theme.js` (mobile) / Tailwind config (web).

Colors:
- navy `#0F2D5A` — sidebar, nav, patient card (authoritative surfaces)
- blue `#1565D8` — primary buttons, links, active/selected; hover `#1453B5`
- blueTint `#DBEAFE` — selected rows, badge fills, focus rings
- gold `#C9860A` — revenue figures + premium CTAs ONLY, used sparingly
- ink `#0F172A` (text) · slate700 `#334155` · slate500 `#64748B`
- border `#E2E8F0` · bg `#F8FAFC` · surface `#FFFFFF`
- success `#16A34A` · danger `#DC2626` · warning `#D97706`

Type scale (DM Sans / Noto Sans Arabic):
- Display 40/700 · H1 30/700 · H2 24/600 · H3 19/600
- Body 15/400 · Caption 13/500 · Micro 12/600 uppercase tracking .12em

Spacing (4pt base): 4 8 12 16 24 32 48 64
Radius: sm 6 · md 10 · lg 14 · pill 999
Elevation: flat + hairline border by default; only the patient card lifts off the page.

## Design rules
- Arabic-first: design every screen RTL first, then mirror to LTR. Layouts must
  survive the flip without breaking.
- Gold is for money only. Danger red is for allergies and destructive actions only.
  Never use either decoratively.
- One primary action per screen, in Medaar Blue. Everything else secondary/ghost.
- Money, counts, and times use tabular figures.
- Signature component: the navy Active Patient card with the red allergy strip —
  the single loudest element in the product. Everything else stays quiet.
- No emojis at all throughout the project
- User-facing copy follows brand-voice.md: no hype words ("seamless", "revolutionary"),
  no "oops"/emojis around data, no minimizing ("simply", "just"). Errors state cause
  + next step, never apologize, never blame the user.

## Commands
- Web:    npm run dev / npm run build / npm run preview
- Mobile: npx expo start

## Workflow
- Plan before multi-file changes; confirm scope against features.md.
- Verify UI against the design system before considering a change done.