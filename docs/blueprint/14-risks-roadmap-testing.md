# 14 · Technical risk assessment, development roadmap, testing and production readiness

Deliverables 22, 23 and 24.

## 1. Risk assessment

Likelihood / impact: H, M, L.

| ID | Risk | L | I | Mitigation | Owner |
|---|---|---|---|---|---|
| R-01 | **Building a platform before the product is proven.** One trial gym, activity stopped around 8 Dec, go/no-go undecided | H | H | Decide the trial (Q-03). Sequence the roadmap so native apps with push reach Prozone early; measure the BRD's four success measures before investing in breadth | Product |
| R-02 | **Rewrite loses working behaviour.** ~30 live requirements and 159 permission checks are re-implemented in a new stack | H | H | MVP is the executable spec; port its rule tests and permission checks first; parity checklist per `LIVE` row; MVP keeps serving until parity | Engineering |
| R-03 | **Scope.** The brief is several products: SaaS billing, operations suite, two apps, notification platform, website | H | H | Horizons in [01](01-vision-and-strategy.md) §7; P0 / P1 only before the second gym; classes, white-label, expenses deferred | Product |
| R-04 | **Tenant data leak** in a shared schema | L | H | RLS forced + non-owner role + isolation suite in CI + object-level authorisation tests + penetration test | Engineering |
| R-05 | **Production data on a shared free database with no backup** (current MVP) | M | H | Move to a paid, dedicated database with PITR before any new gym; restore drill | Engineering |
| R-06 | **Design is not ready.** Figma covers 12 owner screens in one theme; no mobile, Super Admin, website or light theme | H | M | Design phase 0; token file and component library first; screens designed one phase ahead of build | Design |
| R-07 | **Flutter offline sync** is harder than it looks (conflicts, clock skew, retries) | M | M | Narrow scope: only marks, weight and check-in are queued; last-write-wins per slot; server is authority; test with a flight-mode suite | Mobile |
| R-08 | **WhatsApp cost and policy.** Charges on utility templates since Oct 2026; shared-number limits and quality rating pooled across all gyms; templates can be paused | M | M | Click-to-chat and push first; API metered per tenant; platform number for utility only; gym promotions on gym-owned numbers; SMS fallback | Product |
| R-09 | **Payment partner approval.** Razorpay Technology Partner status and UPI Autopay pricing need commercial approval with unknown lead time | M | H | Apply in phase 0; manual recording and plain payment links work without it; keep provider behind an interface | Business |
| R-10 | **Recurring-payment limits.** Auto-debit without extra authentication is capped at ₹15,000; annual prepay will exceed it | H | L | Pay-link renewal flow is first-class; mandates for monthly only | Engineering |
| R-11 | **App-store rejection**: digital goods through external payment; missing account deletion; near-identical white-label apps | M | H | Member fees are real-world services (allowed); do not sell digital-only plans or paid live group classes in-app; deletion flow kept; white-label under the gym's own account | Mobile |
| R-12 | **DPDP compliance** enforceable from 13 May 2027; health-type data; minors | M | H | Consent, notice, retention, deletion and breach runbook built in phases 1 to 2; legal review (Q-15) | Legal |
| R-13 | **Tax errors** on SaaS invoices and member receipts (rates changed in Sep 2025; sources are secondary) | M | M | Tax rate and codes as settings; chartered accountant review before first invoice (Q-10) | Finance |
| R-14 | **SMS DLT registration** delays OTP | M | M | Start registration in phase 0; password login works without OTP; WhatsApp authentication template as alternative | Business |
| R-15 | **Very new framework versions** (NestJS 12, Vite 8, TypeScript 6, first-party Nest packages listed in `AGENTS.md`) with thin community knowledge | M | M | Follow the official docs referenced in `AGENTS.md`; spike auth, queues and Drizzle + RLS in phase 1; pin versions | Engineering |
| R-16 | **Price ceiling.** Indian competitors at ₹500 to ₹2,500 a month with unlimited members | H | M | Position on retention and trainer productivity; prove with data; keep an entry band for small studios | Business |
| R-17 | **Biometric attendance expected** by Indian gyms; Fitcheq offers QR | M | M | QR + desk check-in; document the objection; consider one device integration after launch | Product |
| R-18 | **Two front-end stacks and a small team** (Vue + Flutter; MVP knowledge is React Native) | M | M | Confirm skills (Q-02); shared tokens and generated API clients reduce duplicated work | Engineering |
| R-19 | **Workspace hygiene**: wrong Flutter project in `member_mobile`, `com.example` ids, nested git repo, typo folder | H | L | Fix in phase 1 before the first commit | Engineering |
| R-20 | **Scoring trust.** Trainers judged by a score they do not understand or can game (e.g. tapping Remind without sending) | M | M | Show components; log reminder channel and delivery; review formula with gym owners after two months | Product |
| R-21 | **Ownership and IP.** MVP lives in a personal GitHub account and a fork; brand is "by Inraa Solution" | M | M | Confirm ownership, licences and who may reuse MVP code and data (Q-24) | Business |

## 2. Development roadmap

### 2.1 How the 12 requested phases were adjusted

The brief's phase list is kept, with four changes driven by dependencies and by R-01:

1. **Phase 0 added**: decisions, design and external approvals. Several have lead times no engineering can shorten.
2. **Phase 6 split** into 6A (coaching parity: what the MVP already does) and 6B (new operations: online payments, QR, freeze). Phase 6C (classes, PT) moves after launch.
3. **Push and in-app notifications pulled forward** out of phase 9 into phase 7, because the member app's daily reminder is the main lever on engagement. Phase 9 keeps automation, WhatsApp API, SMS, email and broadcasts.
4. **Two tracks run in parallel after phase 2.** *Product track* (5 → 6A → 7 → 8) gets Prozone onto the new stack. *Platform track* (3 → 4 → 6B → 9) makes it sellable. The website (10) can start once public plan data exists (after 4). Security and testing are continuous; phase 12 is hardening and launch.

```mermaid
flowchart LR
  P0[0 Decisions, design,<br/>approvals] --> P1[1 Foundation]
  P1 --> P2[2 Auth and RBAC]
  P2 --> P5[5 Owner and admin console]
  P5 --> P6A[6A Coaching parity]
  P6A --> P7[7 Member app + push]
  P6A --> P8[8 Trainer app]
  P2 --> P3[3 Super Admin core]
  P3 --> P4[4 Onboarding and subscriptions]
  P4 --> P6B[6B Payments, QR, freeze]
  P5 --> P6B
  P7 --> M1{{Milestone A:<br/>Prozone on new stack}}
  P8 --> M1
  P6B --> P9[9 Notification automation<br/>and integrations]
  P4 --> P10[10 Marketing website]
  P9 --> P11[11 Analytics and reporting]
  M1 --> P12[12 Security, testing,<br/>production release]
  P11 --> P12
  P10 --> P12
  P12 --> M2{{Milestone B:<br/>second gym self-onboards and pays}}
  M2 --> P6C[6C Classes, PT, white-label<br/>post-launch]
```

Calendar durations are not given: team size and skills are unknown (Q-02). Complexity is relative: S, M, L, XL.

### 2.2 Phases

**Phase 0 · Decisions, design and approvals** · Priority: critical · Complexity: M
- Depends on: nothing.
- Deliverables: answers to the blocking questions in [16](16-open-questions.md); design tokens for both themes and the component library in the design tool; screen designs for phases 2 to 5; applications started for Razorpay partner status, SMS DLT, WhatsApp Business verification, Apple and Google developer accounts; legal drafts (terms, privacy notice, data-processing terms); tax advice.
- Risks: R-01, R-06, R-09, R-14.
- Acceptance: blocking questions answered in writing; design system approved; all external applications submitted.

**Phase 1 · Foundation and architecture** · Critical · L
- Depends on: 0.
- Deliverables: monorepo and CI; workspace fixes (R-19); environments; dedicated database with PITR and a logged restore drill; NestJS skeleton with config, validation, error envelope, OpenAPI, health checks, logging with PII scrubber, observability linked; Drizzle with migration + rollback convention; tenant context and RLS with the isolation test suite; Redis, queues, outbox; file storage; token package generating CSS, Tailwind and Dart; Vue app shell with both layouts and themes; Flutter workspace with shared packages and both app shells; generated API clients; i18n scaffolding (en, ta).
- Risks: R-04, R-15, R-19.
- Acceptance: a "hello tenant" vertical slice runs end to end on web and both apps; isolation suite green; restore drill documented; a new table without an RLS policy fails CI.

**Phase 2 · Authentication and RBAC** · Critical · L
- Depends on: 1; SMS DLT (for OTP).
- Deliverables: M01 and M02 complete; consent capture; invite flow; sessions; 2FA for owners and platform admins; role editor; audit log.
- Risks: R-12, R-14.
- Acceptance: M01 and M02 criteria; BRD A1 to A3; the MVP's permission checks re-expressed and passing.

**Phase 3 · Super Admin core** · High · M
- Depends on: 2.
- Deliverables: Super Admin shell; gyms list and detail; create gym on behalf; approve, suspend, reinstate; platform admins; platform settings; app configuration, version policy, maintenance, feature flags and remote config ([09](09-mobile-app-management.md)); `GET /public/app-config`; platform audit log; impersonation.
- Risks: over-building dashboards before there is data.
- Acceptance: M03 criteria excluding billing; [09](09-mobile-app-management.md) §8.

**Phase 4 · Gym onboarding and subscriptions** · High · XL
- Depends on: 3; Razorpay platform account; tax settings.
- Deliverables: plan catalogue with versions, bands, limits, features, trials, coupons; self sign-up and setup checklist; checkout; subscription state machine; dunning; invoices; entitlements enforcement; billing screens for owners and Super Admin; reconciliation; member import.
- Risks: R-09, R-10, R-13.
- Acceptance: [07](07-workflows.md) §2 and [08](08-subscription-and-billing.md) §10.

**Phase 5 · Gym owner and administrator console** · Critical · L
- Depends on: 2. (Does not wait for 4: until billing exists, tenants are created by Super Admin on an unlimited internal plan.)
- Deliverables: M05, M06, M07, M08 (plans, sell, renew; freeze and offers follow in 6B); manual payment recording from M09; Business overview from M17; branches.
- Risks: R-02, R-06.
- Acceptance: BRD O1 to O7 pass on the new stack.

**Phase 6A · Coaching parity** · Critical · L
- Depends on: 5.
- Deliverables: M11, M12, M13 (weight and goals), M15 (register), events and notices; nightly stats and scores; data migration tooling from the MVP rehearsed on staging.
- Risks: R-02, R-20.
- Acceptance: BRD O8 to O10, T1 to T9 pass on web; scores equal the MVP's for the reference data set.

**Phase 7 · Member mobile app (with push and in-app notifications)** · Critical · XL
- Depends on: 6A; 3 (app-config); Apple and Google accounts; FCM and APNs.
- Deliverables: M18; offline queue and sync; notification orchestrator core, in-app inbox, push channel, preferences, `plan.today`, `plan.nudge`, `visit.missed`, membership due and overdue pushes; store listings; internal and closed testing tracks.
- Risks: R-07, R-11.
- Acceptance: M18 criteria; BRD M1 to M7 on devices; Q2, Q4.

**Phase 8 · Trainer mobile app** · High · L
- Depends on: 6A; shares packages with 7 (can overlap with 7).
- Deliverables: M19.
- Acceptance: M19 criteria; BRD T1 to T9 on devices.

**Milestone A · Prozone runs on the new stack.** Data migrated; MVP switched to read-only then retired; four BRD success measures tracked from here.

**Phase 6B · New operational modules** · High · L
- Depends on: 4 (entitlements), 5; Razorpay partner approval.
- Deliverables: online member payments via gym-connected gateway, payment links, receipts and GST invoices, void and refund; QR and desk check-in (M10); freeze, cancellation and requests; offers; equipment faults and maintenance; measurements and assessments; expenses.
- Risks: R-09, R-13, R-17.
- Acceptance: M08, M09, M10 criteria.

**Phase 9 · Notification automation and integrations** · High · L
- Depends on: 7 (orchestrator), 6B.
- Deliverables: rules engine and scheduling; WhatsApp API channel with template registry; SMS fallback; email; broadcasts with segments and cost preview; delivery log screens; metering and balances; SaaS billing notifications; owner digests.
- Risks: R-08.
- Acceptance: [10](10-notifications.md) §12.

**Phase 10 · Marketing website** · Medium · M
- Depends on: 4 (public plans, sign-up, leads); brand and design.
- Deliverables: [15](15-marketing-website.md).
- Acceptance: [15](15-marketing-website.md) §8.

**Phase 11 · Analytics and reporting** · Medium · M
- Depends on: operational data from 5, 6A, 6B, 9.
- Deliverables: M17 reports, export centre, monthly owner report, platform analytics.
- Acceptance: M17 criteria.

**Phase 12 · Security, testing and production release** · Critical · L
- Depends on: everything in scope.
- Deliverables: penetration test and fixes; load test; restore drill repeated; DPDP checklist; store submissions; runbooks, on-call and status page; support process; pricing live; onboarding of the second gym.
- Acceptance: §4 checklist complete. **Milestone B: a second gym signs up, sets up and pays without an engineer.**

**Phase 6C · Post-launch** · Low · L
- Classes and PT sessions (M14), white-label apps, biometric integration, lead pipeline. Scheduled from evidence after Milestone B.

## 3. Testing strategy

| Layer | What | Tools (indicative) | Gate |
|---|---|---|---|
| Static | Types, lint, format, dependency audit | tsc, oxlint, dart analyze | Every commit |
| Unit | Business rules: statuses, score, BMI, due dates, proration, state machines, entitlement resolution, flag resolution | Jest, flutter_test | Every commit; rules at 100% branch coverage |
| API integration | Each endpoint against real Postgres and Redis; validation; error codes | Jest + Supertest, containers | Every merge |
| **Tenant isolation** | Two tenants; every table and endpoint; no cross-read or cross-write | Generated suite | Every merge; blocking |
| **Authorisation matrix** | Each role × each permission row in [06](06-roles-and-permissions.md): one allowed, one refused | Table-driven; seeded from the MVP's 159 checks | Every merge; blocking |
| Contract | OpenAPI diff; generated clients compile; no breaking change on `/v1` | openapi-diff | Every merge |
| Migration | Up, down, up on a copy of staging data; MVP → new schema row counts and checksums | Scripts | Before each release |
| Component | Vue components and Flutter widgets, both themes, en and ta, text scale 200% | Vitest, widget and golden tests | Every merge |
| End to end: web | Journeys per role: onboarding, add member, sell plan, record payment, plan a week, reminders, reports, billing | Playwright | Nightly and pre-release |
| End to end: mobile | Member and trainer journeys on Android and iOS; flight-mode marking and sync; force update; maintenance | Patrol or Maestro | Nightly and pre-release |
| Payments | Provider sandbox: success, failure, retry, duplicate and out-of-order webhooks, refund, mandate cancel | Scripted | Pre-release |
| Time travel | Subscription and membership lifecycles under a simulated clock | Unit + integration | Every merge |
| Notifications | Fake providers: policy, caps, quiet hours, TTL, retry, fallback, idempotency | Integration | Every merge |
| Performance | API p95 under target at expected load; nightly jobs for 100 tenants; BRD Q4 on a mid-range Android | k6, device profiling | Pre-release |
| Security | SAST, secrets scan, dependency scan; independent penetration test | CI + external | CI; before launch |
| Accessibility | Contrast, focus order, labels, target sizes | axe, manual | Pre-release |
| Usability | Five gym owners, five trainers, five members on the key journeys | Moderated sessions | Before phases 7, 8 and 12 |
| Parity | Every `LIVE` row in [02](02-brd-analysis-and-traceability.md) §6.1 demonstrated on the new stack | Checklist | Milestone A |

Test data: a seeded sample gym equivalent to the MVP's Prozone sample set with a fixed clock (the MVP tests use Sunday 6 Dec 2026, 10:00; reuse it so results are comparable). Production data is never used in lower environments.

## 4. Production readiness checklist

**Product**
- [ ] Blocking questions in [16](16-open-questions.md) closed
- [ ] Parity checklist signed for Prozone
- [ ] Prices, plans and policies entered by Super Admin, not hard-coded
- [ ] Help content and in-app support contact

**Reliability**
- [ ] PITR on; restore drill passed in the last 30 days; RPO and RTO recorded
- [ ] Health checks, autoscaling or headroom, zero-downtime deploy, rollback tested
- [ ] Migrations reversible; applied to staging first
- [ ] Queue dead-letter monitoring; idempotent jobs verified
- [ ] Alerts wired to a person; on-call rota; runbooks for database, queue, provider and payment incidents
- [ ] Status page

**Security and privacy**
- [ ] Penetration test complete; high and critical findings fixed
- [ ] Isolation and authorisation suites green
- [ ] Secrets in a manager; rotation tested; no secrets in repo or apps
- [ ] 2FA enforced for platform admins and provider consoles
- [ ] Privacy notice, terms and data-processing terms published and versioned; consent flow live
- [ ] Export, deletion and retention jobs tested; breach runbook
- [ ] Logs verified free of phone numbers, names and health values

**Payments and tax**
- [ ] Live keys; webhook signatures verified; reconciliation job running
- [ ] Invoice format reviewed by a chartered accountant
- [ ] Refund and dispute procedure

**Mobile**
- [ ] Final application ids; signing keys backed up in two offline places
- [ ] Store listings, screenshots, privacy labels, data-safety form
- [ ] Account deletion reachable in-app
- [ ] Version policy set; force-update and maintenance tested on production builds
- [ ] Crash reporting live; crash-free rate target set

**Messaging**
- [ ] DLT entity, header and templates approved
- [ ] WhatsApp business verified; templates approved; opt-in wording live
- [ ] Per-tenant ceilings and balances enforced

**Operations**
- [ ] Support inbox and response targets
- [ ] Onboarding guide for gyms; import template
- [ ] Analytics for the north-star metrics live
