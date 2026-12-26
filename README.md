# Dream Manch

India's multi-category cultural competition platform — poetry, shayari, singing, dance and drawing — with a five-level journey (School → International), transparent judging and verifiable certificates.

**Stack:** Next.js 16 (App Router) · React 19 · TypeScript · Tailwind CSS 4 · Framer Motion · three.js · Zustand

---

## Quick start

```bash
npm install
npm run dev          # http://localhost:3000
```

| Script | What it does |
| --- | --- |
| `npm run dev` / `build` / `start` | Develop / production build / serve build |
| `npm run typecheck` | Generates route types, then `tsc --noEmit` |
| `npm run lint` | ESLint |
| `npm test` | Unit tests for the scoring, pricing and eligibility engines |
| `npm run check` | typecheck + lint + tests |

### Demo accounts

| Role | Email | Password |
| --- | --- | --- |
| Admin | admin@dreammanch.com | admin123 |
| Judge | judge@dreammanch.com | judge123 |
| Participant | participant@dreammanch.com | user123 |

The sign-in drawer also has one-tap demo buttons (hidden when `NEXT_PUBLIC_DEMO_MODE=false`).

**See the admin → participant link live:** sign in as Admin in one browser tab and Participant in another (each tab keeps its own session). Create a competition, post an announcement or edit site content as admin — the participant tab updates instantly and shows a toast.

---

## What the admin can create (all visible to participants immediately)

| Module | Capabilities |
| --- | --- |
| Competitions | 6-step wizard: basics, schedule & eligibility, rounds & rules, judging criteria (weights must total 100%), prizes & FAQs, publish. Lifecycle controls, duplicate, delete, judging panel. |
| Categories | Name, description, colour, icon, active flag — appear on the home page, filters and sign-up. |
| Judges | Create accounts, expertise, workload, deactivate. Assign to panels. |
| Participants | Search, set level, suspend. |
| Registrations | Itemised fee / discount / platform fee / GST totals, refunds. |
| Coupons | Percent or flat, usage caps, expiry, per-competition scope — applied at checkout. |
| Submissions | Review, flag, disqualify (reason recorded), reinstate. |
| Results | **Tabulation engine** — animated, step-by-step calculation, then publish. |
| Certificates | Auto-issued on publish; issue manually; revoke (shows on public verify page). |
| Announcements | Everyone / one category / one competition; pin. |
| Site content | Hero copy, FAQs, sponsors, hall of fame, contact. |
| Settings & audit | Platform fee %, GST %, signatory, pause registrations, JSON export/import, audit log. |

## How results are calculated (`src/lib/domain/scoring.ts`, unit-tested)

1. Per judge: `Σ (score ÷ criterion max × criterion weight)` → a 0–100 total.
2. Drafts, **recused** (conflict-of-interest) sheets and disqualified entries are excluded.
3. Entries need at least `minJudges` valid sheets, otherwise they stay "pending".
4. Panel total = average (or trimmed average when ≥5 judges).
5. Rank by total ↓ → score on the heaviest criterion ↓ → earlier submission ↑.
6. Rank 1/2/3 → Winner / Runner-ups; others ≥ threshold → Merit; top *N* above the minimum score advance a level.

> The previous version assigned awards by submission order, not by score. That is fixed and covered by a regression test.

---

## Project structure

```
src/
├── app/                      Routes (App Router)
│   ├── page.tsx              Landing
│   ├── competitions/         List + [id] detail & checkout
│   ├── dashboard/            Participant workspace (9 pages)
│   ├── judge/                Judge panel + [competitionId] scoring desk
│   ├── admin/                Admin console (14 modules)
│   ├── verify/               Public certificate verification
│   └── error.tsx, not-found.tsx, manifest.ts, template.tsx
├── components/
│   ├── ui/                   Design-system primitives (Button, Field, Overlay, DataTable, Cuboid, Tilt3D …)
│   ├── layout/               SiteShell, AppShell (sidebar + mobile tab bar), RoleGate, Toaster
│   ├── three/                HeroStage (lazy-loaded WebGL with image fallback)
│   ├── features/             Domain UI (CompetitionCard, Checkout, ScoringDesk, Certificate …)
│   │   └── admin/            CompetitionForm, TabulationEngine
│   └── brand/Logo.tsx
├── lib/
│   ├── domain/               Pure business rules + tests (scoring, pricing, eligibility, validation)
│   ├── store/                Zustand stores: db (shared), session (per tab), toast, boot, hooks
│   ├── three/stage.ts        The 3D scene
│   ├── seed.ts               Demo data (dates are relative to "today")
│   └── …                     format, ids, hash, theme, nav, icons, image, confetti
└── types/index.ts            Domain model
public/brand, public/icons    Optimised logo, stage image, PWA icons, OG image
supabase/schema.legacy.sql    Earlier schema — predates this data model (see below)
```

## Design & device optimisation

- **Grounded 3D, nothing floats:** a tiered stage with a turntable trophy and plinth-mounted props (three.js); CSS-3D extruded blocks for the level staircase and results podium; pressable 3D buttons; pointer-tilt cards (mouse only — never hijacks touch scrolling).
- **Animations:** scroll reveals, staggered lists, count-up numbers, sliding nav pills, layout-animated leaderboard, confetti. All respect `prefers-reduced-motion`.
- **"Calculating" effects:** live checkout price breakdown, scoring simulator, judge live weighted score, weight-total meter, and the tabulation engine.
- **Phones first:** bottom tab bar + "More" sheet, tables become cards, dialogs become bottom sheets, 44px touch targets, 16px inputs (no iOS zoom), safe-area insets, `dvh` units.
- **Performance:** three.js is code-split and loaded only when WebGL is available (falls back to a photo on Save-Data / no WebGL / lost context); DPR cap + adaptive quality; render loop pauses off-screen and in hidden tabs; self-hosted variable fonts; images 11 MB → ~2 MB.
- **Accessibility:** skip link, focus trapping dialogs, ARIA roles, visible focus, semantic landmarks, light/dark/system theme with no flash.

---

## Important: what is and isn't "real" in this build

This build is **local-first**. All data lives in the browser (`localStorage`), shared between tabs of the same browser. That makes the admin → participant behaviour real and demonstrable on one device, **but**:

- **Different devices do not see each other's data.** A participant on a phone will not see what an admin created on a laptop.
- **Authentication is demo-grade.** Passwords are hashed client-side and route guards are client-side — anyone can edit browser storage. Do not use for real users.
- **Payments are simulated** (checkout says so). No money moves.
- **Uploads:** images are compressed into storage; audio/video are submitted as links. Large files need object storage.
- **Certificate verification** only finds certificates in the same browser's store.

### Going to production

All persistence is behind one module: `src/lib/store/db.ts`. To go multi-device:

1. Replace the persisted Zustand store with API/Supabase calls (the `DBActions` interface is the contract; `lib/domain/*` is already pure and reusable server-side).
2. Move authentication to real server-side auth (e.g. Supabase Auth) and enforce roles with row-level security and server checks.
3. Add a payment gateway (e.g. Razorpay) at `components/features/Checkout.tsx`.
4. Store uploads in object storage. Update `supabase/schema.legacy.sql` to the model in `src/types/index.ts` (categories, coupons, site content, etc. are new).

## Environment variables

See `.env.example`. None are required to run.
