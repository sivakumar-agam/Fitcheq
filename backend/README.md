# Fitcheq backend

NestJS API for the Super Admin panel (`../Adminpanel`) and, later, the gym, trainer and member apps.
Design and decisions: `../docs/blueprint/`.

## First run

1. `.env` needs `DATABASE_URL`, `JWT_SECRET` (32+ characters), `SEED_ADMIN_EMAIL`, `SEED_ADMIN_PASSWORD`. Never commit it.
2. `pnpm install`
3. `pnpm exec drizzle-kit migrate`: creates the `fitcheq` schema and its tables. Nothing is created in `public`.
4. `pnpm build && node --env-file=.env dist/db/seed.js`: first super admin, three sample plans, app config rows. Safe to repeat.
5. `pnpm start:dev` (port 3000). Admin panel: `cd ../Adminpanel && pnpm dev` (port 5173).

Change the schema in `src/db/schema.ts`, then `pnpm exec drizzle-kit generate --name=<what>` and review the SQL.

## Billing run

`POST /v1/platform/billing/run-lifecycle` (also the "Run billing check now" button) ends trials, issues invoices
and moves unpaid gyms through past due, grace and suspended. It is safe to run repeatedly. It is not scheduled
yet: call it once a day (cron or `@nestjs/schedule` with `@nestjs/locks`) before going live.

## Gym API

Sign-in is `POST /v1/auth/sign-in` with mobile number and password (a person at several gyms is asked which one,
then signs in again with `tenantId`). The token's role is looked up on every request, so removing someone or
suspending a gym takes effect at once. Routes, by who may call them:

| Area | Routes | Roles |
|---|---|---|
| Members | `/v1/members` (list, add, edit, archive, login on/off, weights, payments) | owner, admin, receptionist (trainer: read own clients, weights) |
| Staff and trainers | `/v1/staff` | owner, admin (everyone at the gym can read the list; trainers see trainers only) |
| Fee plans | `/v1/fee-plans` | owner, admin manage; accountant, receptionist read |
| Plans and marks | `/v1/members/:id/plan…`, `/marks…`, `/reminders` | owner, admin, trainer (own clients) |
| Library | `/v1/library` (workouts, diet templates) | owner, admin, trainer |
| Follow-up | `/v1/coaching/clients`, `/trainers`, `/today`; `/v1/reports/overview` | owner, admin, trainer (own); accountant: overview |
| Member app | `/v1/me/today`, `/plan`, `/profile`, `/marks…`, `/weights` | member |

How isolation works: every gym request runs in one transaction that does `SET LOCAL ROLE fitcheq_app` and sets
`app.tenant_id`; row-level security on every gym table then hides other gyms' rows. That role cannot read the
`users` table (password hashes); it can only call `fitcheq.ensure_user(phone, name)`. A gym in grace is read-only,
a suspended or closed gym is refused. Business rules (statuses, follow-up score, fee state, BMI) are pure
functions in `src/gym/coaching.logic.ts` with tests.

Check it end to end (starts nothing itself; needs the API running):

```
node --env-file=.env scripts/e2e-gym.mjs      # 63 checks incl. tenant isolation
node --env-file=.env scripts/cleanup-e2e.mjs  # removes the "E2E …" gyms it created
```

## Not built yet

Online payment collection (payments are recorded by hand), sending invites and reminders by SMS/WhatsApp/email or
push (invite links are returned to staff to pass on; a reminder is only recorded), a gym-side audit log, branches
management, QR check-in and class booking, offline sync for marks, rate limits per gym, storing sessions in the
database (tokens are stateless, 12 h), and the gym-facing web and mobile apps that call this API.

## Rules I had to decide (not stated precisely in the BRD)

Status order is nothing-yet, at risk, away, on track, needs attention; "on track" needs every planned category at
70% and a mark in the last 2 days. "Plans ready" in the follow-up score means meals planned on each of today and
the next 2 days. A trainer with nobody away counts as fully reminded; a category with nothing planned counts as 0.
Marks are allowed for today and the 7 days before, and only against a planned meal or workout. Check these with
the owner (see Q-items in the blueprint).

## OTP sign-in (members and trainers)
- `POST /v1/auth/otp/request {phone}` texts a 6-digit code. It always answers the same, so numbers cannot be probed.
  Only active members and trainers get a code; owners and office staff keep password sign-in.
- `POST /v1/auth/otp/verify {phone, code, tenantId?}` returns the same token shape as `/auth/sign-in`.
  A person in several gyms gets `choices` back and sends the same code again with `tenantId`.
- Rules: code valid 5 minutes, single use, 5 tries, a new code only after 30 seconds, 5 codes per hour, only a keyed hash is stored.
  A correct code proves the phone, so a pending invite counts as accepted: no invite or password step for members and trainers.
- **No SMS provider is wired in yet.** `SmsSender` is a seam in `src/gym/otp.service.ts`. Without a provider nothing is sent
  (it logs an error). For local work set `OTP_DEV_ECHO=1` to print each code in the server log. Never set it in production.
