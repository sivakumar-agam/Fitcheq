# 04 · Existing workspace audit and technology stack assessment

Deliverables 5 and 6. Audited 18 Dec 2026 by reading the files. Nothing was modified, installed or run.

## 1. Headline

**All five folders are untouched framework scaffolds. There is no Fitcheq code in this workspace.** The working product (the MVP) lives somewhere else: a separate public repository with a different technology stack. A rebuild in this workspace is therefore a **rewrite of a tested, live app**, and that is the largest single decision in the project (§5).

## 2. Folder-by-folder findings

| Folder | What it is | Fitcheq code | State |
|---|---|---|---|
| `Adminpanel/` | Vite 8 + Vue 3.5 + TypeScript 6 starter (`create-vite` template). `App.vue` renders `HelloWorld.vue` | None | Scaffold |
| `ladningpage/` | The same starter, byte-for-byte equivalent structure (19 files). Package name `ladningpage` | None | Scaffold |
| `backend/` | NestJS 12 starter: `AppController` returning "Hello World", `AppService`, one unit test, one e2e test. Adds `@nestjs/observe` telemetry wiring and official NestJS agent skills | None | Scaffold |
| `trainer_mobile/` | `flutter create` output: the counter demo in `lib/main.dart` (122 lines), all six platform folders | None | Scaffold |
| `member_mobile/` | Contains only a sub-folder `member_mobile/trainer_mobile/`, which is a second copy of the same Flutter counter project | None | Scaffold, misnamed |

### Details worth knowing before work starts

| # | Finding | Why it matters | Action (when implementation begins) |
|---|---|---|---|
| W-1 | `member_mobile/` holds a project **named `trainer_mobile`** with application id `com.example.trainer_mobile`. `lib/main.dart` is identical to the trainer one | Two apps with the same id cannot both be installed or published | Recreate as `member_mobile` with its own id |
| W-2 | Both Flutter apps use `com.example.*` ids | Stores reject `com.example`; the id is permanent after first release | Decide final ids early, e.g. `com.fitcheq.member`, `com.fitcheq.trainer` (Q-12) |
| W-3 | Folder is spelled `ladningpage` | Will leak into package names, CI paths, deploy config | Rename to `landingpage` or `website` before the first commit |
| W-4 | Root git repo has **no commits**; `backend/` has its own nested `.git` (also no commits) | A nested repo is ignored by the parent and silently drops out of history | Choose monorepo (remove nested `.git`) or separate repos. Recommended: one monorepo |
| W-5 | `backend/.env` exists with `DATABASE_URL` and two `OBSERVE_*` keys. Comment says: Postgres via the **shared transaction-mode pooler (IPv4 only)** | A database is already provisioned (pooler wording matches Supabase). Transaction-mode pooling forbids session state; tenant context must be set per transaction | Confirm which project this points to (Q-13). Keep `.env` out of git (it is in `.gitignore`) |
| W-6 | Backend has no database library, no config module, no validation, no auth | Everything below the HTTP layer is undecided | See §4 |
| W-7 | Flutter projects generate all six platforms (android, ios, web, linux, macos, windows) | Four are unneeded and add CI and review noise | Keep android and ios only |
| W-8 | Web apps have no router, state library, UI kit, linter or tests | Normal for a starter | See §4 |
| W-9 | No shared code, no CI, no root README, no licence | | Phase 1 |
| W-10 | Dependencies use pnpm (web, backend) and pub (Flutter). Node 26 is installed locally | | Pin versions with `packageManager` and `.nvmrc` equivalents |

Installed versions as found: Vue `^3.5.47`, Vite `^8.4.3`, TypeScript `~6.0.3`, vue-tsc `^3.4.1`; NestJS `^12.0.1`, Jest 30, oxlint, Prettier 3; Dart SDK `^3.14.3`, `material_ui ^1.1.0`, `flutter_lints ^6`.

`backend/AGENTS.md` is a useful project asset: it lists first-party NestJS packages to prefer (authentication, authorization, throttler, config, cache, terminus, mail, storage, i18n, idempotency, outbox, webhooks, BullMQ queues, schedule, locks, workflows, Drizzle/TypeORM). The architecture in [12](12-architecture-data-api-security.md) uses these rather than third-party equivalents, as that file instructs. Their exact APIs must be checked against the NestJS docs at build time.

## 3. The MVP that exists outside this workspace

Sources: the staging site linked in the brief (`thiruppathi3.github.io/fitcheq`, viewed in its no-login sample-data mode) and the public repository named in the BRD (`github.com/noormohammedj/fitcheq`; the staging site is built from a fork). Read-only.

| Aspect | Finding |
|---|---|
| Client | **React Native 0.88 + Expo 58 + expo-router**, TypeScript, TanStack Query. One codebase for web, Android, iOS. Web build on GitHub Pages; installable as a PWA |
| Backend | **None of its own.** The app talks straight to Supabase (Postgres + Auth) with the public anon key. All authorisation is Postgres row-level security |
| Server logic | One Supabase Edge Function, `fitcheq-admin-users`: create logins, reset passwords, switch logins on/off, edit, remove. Owner only |
| Database | 19 tables prefixed `fq_`, 5 migrations each with a rollback file, helper functions `fq_app_gym()`, `fq_is_admin()`, `fq_is_staff()`, two sync triggers |
| Tenancy | `gym_id` on every table; a profile belongs to exactly one gym with one role (`fq_role`) |
| Screens | Member: Today, Diet, Workouts, Progress, Gym. Staff: Business, Members (+ member detail with Plan, Progress, Membership tabs), Client performance, Trainer performance, Trainers, Fee plans, Gym profile, Facilities, Diets, Workouts, Events, Messages (last two switched off). Plus login, delete-account |
| Tests | 159 permission checks on in-memory Postgres; schema contract test; onboarding test; Edge Function test; Jest component tests; headless-Chrome smoke test per role; Maestro flows for native |
| Ops | Staging and prod environments; error reporting to GlitchTip with a PII scrubber; secrets in KeePassXC |
| Gym onboarding | Operator runs `npm run onboard:owner` with the service-role key |
| Hosting risk | Prod **shares a free-plan Supabase project with another product**. No backup configured (BRD Q5) |
| Money | Stored as integer paise (`fee_paise`, `amount_paise`). Good; keep |
| Design | Light theme, Inter, near-black on white, blue accent `#1f63c6`, semantic green/red/amber |
| Sales page | `demo/` has a marketing page with self-playing demos and a pricing calculator (see [08](08-subscription-and-billing.md) §2) |

### MVP data model (current)

`fq_gyms`, `fq_profiles`, `fq_members`, `fq_trainers`, `fq_fee_plans`, `fq_payments`, `fq_member_meals`, `fq_diet_logs`, `fq_diet_plans`, `fq_diet_items`, `fq_diet_templates`, `fq_workouts`, `fq_workout_assignments`, `fq_workout_templates`, `fq_weight_logs`, `fq_facilities`, `fq_events`, `fq_notices`, `fq_deletion_requests`.

What it lacks for a SaaS: no platform level (no plans, subscriptions, invoices), no branches, one role per person and one gym per person, no permissions table, no audit log, no notification records beyond `fq_notices`, no device tokens, no check-ins, no files. Membership state is a few columns on `fq_members` (plan name, fee, paid-until) rather than a membership record with history.

## 4. Technology stack assessment

Rule applied: keep what the workspace already chose unless there is a concrete reason not to.

| Layer | Found | Verdict | Reasoning |
|---|---|---|---|
| Backend framework | NestJS 12, TypeScript | **Keep** | The SaaS layer needs things a client-plus-RLS design cannot do safely: payment webhooks, scheduled dunning, WhatsApp/SMS API sends, plan-limit enforcement, cross-tenant Super Admin. NestJS has first-party modules for each |
| Database | Postgres (pooler URL in `.env`) | **Keep** | The MVP is already Postgres; data can be migrated table-for-table |
| DB access | None | **Add Drizzle** via `@nestjs/drizzle` | SQL-first, typed, plain SQL migrations (matches the MVP's migration + rollback habit), works under transaction-mode pooling, lets every request run in one transaction that sets the tenant. TypeORM is the fallback if the team knows it better |
| Tenant isolation | None | **Shared schema, `tenant_id` column, Postgres RLS as a second lock** | See [12](12-architecture-data-api-security.md) §2. Preserves the MVP's strongest property (BRD A3: "the database refuses a blocked action") |
| Auth | None | `@nestjs/authentication` + own user table; phone + password and phone OTP; short-lived JWT + rotating refresh token | The MVP uses Supabase Auth with phone-as-identifier and passwords. Moving auth into the API removes the split brain between Supabase Auth and API permissions. Password hashes can be migrated (Q-14) |
| Queues and jobs | None | `@nestjs/bullmq` on Redis; `@nestjs/schedule` with `@nestjs/locks` | Reminders, dunning, notification fan-out, report generation |
| Validation | None | Zod with `StandardSchemaValidationPipe` | Named in `AGENTS.md`; one schema can be shared with the Vue admin panel |
| API docs | None | `@nestjs/swagger` → OpenAPI → generated TypeScript and Dart clients | One contract for three client codebases |
| Observability | `@nestjs/observe` wired, not linked | **Keep**, plus Sentry-compatible crash reporting in clients | The MVP already has a PII scrubber worth porting |
| Admin panel | Vue 3 + Vite | **Keep.** Add Vue Router, Pinia, TanStack Query (Vue), a headless component base (Reka UI) styled with Tailwind 4 from the shared tokens, ECharts for charts, vee-validate + Zod, vue-i18n | A headless base keeps the product from looking like a stock template |
| Marketing site | Vue 3 + Vite SPA | **Change rendering, keep Vue: use Nuxt (static generation)** | A client-rendered SPA serves an empty HTML shell, which is poor for search ranking and link previews. Nuxt keeps Vue components and the shared tokens and pre-renders every page. Justified replacement |
| Mobile apps | Two Flutter scaffolds | **Keep Flutter, restructure**: one Dart workspace with shared packages (`fitcheq_api`, `fitcheq_ui`, `fitcheq_core`) and two app targets | Two unrelated projects would duplicate auth, API client, theme and offline queue. See §5 for the alternative |
| Mobile state / data | None | Riverpod, go_router, Dio + generated client, Drift (SQLite) for the offline queue, `flutter_secure_storage`, Firebase Messaging | Offline marking of meals and workouts is a hard requirement of the core loop |
| File storage | None | S3-compatible object storage via `@nestjs/storage`, pre-signed URLs | Logos, profile photos, progress photos, invoice PDFs |
| Payments | None | Razorpay (subscriptions for SaaS billing; per-gym connected account for member fees) | India-first; UPI. Details in [08](08-subscription-and-billing.md) |
| Hosting | None | Managed Postgres in Mumbai on a paid plan with PITR; API on a container host in the same region; static sites on a CDN | Must leave the shared free project before any paying gym |
| Repo | Root repo + nested `backend/.git` | **Single monorepo**, pnpm workspace for JS, Dart workspace for Flutter, one CI | Shared tokens, shared API contract, atomic changes |

## 5. The decision that must be made first: rewrite or reuse

The workspace implies: Flutter for mobile, Vue for web, NestJS for the API. The MVP is: one Expo app for everything, no API.

| Option | What it means | For | Against |
|---|---|---|---|
| **A. Full rebuild as scaffolded** | New NestJS API; new Vue admin panel; two new Flutter apps; MVP retired after parity | Clean multi-tenant foundation; team's chosen tools; separate, focused apps per audience | Re-implements ~30 live requirements and loses the MVP's test suite. Longest path to the first paying gym |
| **B. Keep the Expo app for mobile, build the rest** | New NestJS API and Vue admin panel; the Expo member and trainer screens are re-pointed from Supabase to the API | Reuses tested member and trainer screens; already builds for Android and iOS | Two front-end stacks to hire and maintain (React Native + Vue); the two Flutter scaffolds are dropped; the Expo app's data layer is still rewritten |
| **C. Extend the MVP in place** | Add platform tables and Edge Functions to Supabase; no NestJS | Fastest for a demo | Billing webhooks, schedulers, notification workers and Super Admin end up as scattered Edge Functions. Does not match the brief |

**Recommendation: Option A, with the MVP treated as the executable specification.** Reasons: the brief and the workspace both commit to it; the MVP's weakest area (no server, one gym per person, shared free database) is exactly where the SaaS needs to be strong; and the MVP's strongest assets transfer without its code: the 19-table schema, the business-rule formulas, the 159 permission checks (re-expressed as API tests) and the screen set.

Conditions attached to that recommendation:
1. The MVP keeps serving Prozone until the new stack reaches parity on every `LIVE` row in [02](02-brd-analysis-and-traceability.md) §6.1. No big-bang cut-over.
2. Each MVP permission check becomes an API authorisation test before the feature it covers is called done.
3. If the team has stronger React Native than Flutter skills, choose B instead. This is a staffing question only the team can answer (Q-02).

## 6. Target repository layout (proposed, not created)

```
fitcheq/
├── apps/
│   ├── api/              ← backend/      NestJS
│   ├── admin/            ← Adminpanel/   Vue 3: Super Admin + gym console (one app, two shells)
│   ├── website/          ← ladningpage/  Nuxt, static
│   ├── member_mobile/    Flutter
│   └── trainer_mobile/   Flutter
├── packages/
│   ├── tokens/           design tokens (JSON) → CSS variables, Tailwind theme, Dart constants
│   ├── api-contract/     OpenAPI document + generated TS client
│   └── flutter/          fitcheq_api, fitcheq_ui, fitcheq_core
├── docs/blueprint/       this package
└── .github/workflows/
```

Whether Super Admin and the gym console are one Vue app or two is covered in [12](12-architecture-data-api-security.md) §1; one app with two route trees on two hostnames is recommended.
