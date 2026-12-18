# 12 · System architecture, database, API requirements and security

Deliverables 17, 18, 19 and 20. Technology choices are justified in [04](04-workspace-audit-and-tech-stack.md) §4. Each decision below is recorded as **ADR-n** with its reasoning.

## 1. System architecture (deliverable 17)

```mermaid
flowchart TB
  subgraph Clients
    WEB[Marketing website<br/>Nuxt, static]
    ADM[Admin web app, Vue 3<br/>app.fitcheq… gym console<br/>admin.fitcheq… Super Admin]
    MEM[Member app<br/>Flutter]
    TRN[Trainer app<br/>Flutter]
  end
  CDN[CDN / edge<br/>TLS, WAF, rate limit]
  WEB --> CDN
  ADM --> CDN
  MEM --> CDN
  TRN --> CDN
  CDN --> API

  subgraph Backend[NestJS modular monolith]
    API[HTTP API /v1<br/>auth, tenancy, RBAC, validation]
    WRK[Workers<br/>queues, schedules, outbox relay]
  end
  API --> PG[(PostgreSQL<br/>shared schema + RLS)]
  WRK --> PG
  API --> RDS[(Redis<br/>cache, queues, locks, rate limits)]
  WRK --> RDS
  API --> OBJ[(Object storage<br/>private buckets)]

  WRK --> FCM[FCM / APNs]
  WRK --> WA[WhatsApp Cloud API]
  WRK --> SMS[SMS provider, DLT]
  WRK --> MAIL[Email provider]
  API <--> RZP[Razorpay<br/>platform account: SaaS billing<br/>gym accounts via OAuth: member fees]
  RZP -->|webhooks| API
  API --> OBS[Observability<br/>traces, logs, metrics, errors]
  WRK --> OBS
```

| ADR | Decision | Reasoning |
|---|---|---|
| ADR-1 | **Modular monolith**, one deployable API plus one worker process from the same codebase | Team and load are small; modules (§5) have clean boundaries and can be split later. Microservices would add operational cost with no benefit at this size |
| ADR-2 | **One Vue app, two shells** (gym console and Super Admin) on two hostnames, sharing components and API client | Avoids a third web codebase. Separate hostnames give separate cookies and stricter network rules for Super Admin |
| ADR-3 | **API is the only door to data.** Clients never talk to the database | The MVP's client-to-database model cannot enforce plan limits, run webhooks or serve Super Admin. RLS stays as a second lock, not the only one |
| ADR-4 | **Workers are separate processes** on a direct (non-pooled) database connection | Queue workers and schedulers need long-lived connections; transaction-mode poolers do not support that |
| ADR-5 | **India region** for database, storage and compute | DPDP does not mandate localisation generally, but latency and customer expectation favour it; region cannot be changed later on some hosts |

## 2. Multi-tenant architecture and isolation

**ADR-6: Shared database, shared schema, `tenant_id` on every tenant-owned row, enforced by PostgreSQL row-level security.**
Reasoning: Fitcheq will have many small tenants. Shared tables support the largest tenant count at the lowest operating cost (Microsoft and AWS guidance); schema-per-tenant multiplies migrations; database-per-tenant is unaffordable. The known weakness, isolation resting on application code, is covered by RLS as an independent check, which also preserves BRD A3 ("the database refuses a blocked action").

Mechanics:
1. Tenant = one gym business. Branch = a location of a tenant. Rows that belong to a branch carry both `tenant_id` and `branch_id`.
2. The API resolves the tenant from the authenticated user's active assignment (never from a client-supplied header alone) and opens **one database transaction per request**, starting with `select set_config('app.tenant_id', $1, true)` and the user id and role likewise. `true` makes it transaction-local, which is the only safe form behind a pooler.
3. Every tenant table has `ENABLE` and `FORCE ROW LEVEL SECURITY` with a policy `tenant_id = current_setting('app.tenant_id')::uuid`.
4. The application connects as a role that **does not own the tables** and has no `BYPASSRLS`. Migrations run as a separate owner role. Workers and Super Admin queries use a third role with a policy that requires an explicit platform flag set in the transaction; cross-tenant reads are therefore deliberate and logged.
5. **Branch isolation is authorisation, not RLS**: a user's branch scope comes from their assignment and is applied in the service layer and repeated in queries. RLS on branch would make owner-level cross-branch reports awkward for little gain.
6. `tenant_id` leads every composite index and every unique constraint (e.g. unique receipt number per tenant).
7. Object storage keys are prefixed `tenants/{tenant_id}/…`; access only by short-lived pre-signed URL issued after a permission check.
8. Cache keys, queue job payloads, log lines and metrics all carry `tenant_id`.
9. A CI test creates two tenants and asserts, table by table, that a session for A can read, update and delete nothing of B. A new table without a policy fails the build.

Connection note: the `DATABASE_URL` found in `backend/.env` is a transaction-mode pooler. That works for the API with the pattern above provided prepared statements are disabled, but the host's own guidance for a persistent server is a direct or session-mode connection. Use direct for workers and migrations.

## 3. Database (deliverable 18)

**ADR-7: PostgreSQL, Drizzle, plain SQL migrations with a rollback file each** (the MVP's habit, kept).
Conventions: UUID v7 primary keys; `created_at`, `updated_at`, `created_by`; soft delete (`deleted_at`) for people and catalogue rows, hard delete only by the retention job; **money as integer paise** (kept from MVP); dates that are calendar days (`paid_until`, plan dates) as `date`, instants as `timestamptz`; tenant time zone stored on tenant; enums as check-constrained text for easy change.

### 3.1 Entity-relationship diagram (core)

```mermaid
erDiagram
  USER ||--o{ USER_ASSIGNMENT : holds
  USER ||--o{ DEVICE : uses
  USER ||--o{ CONSENT : gives
  TENANT ||--o{ USER_ASSIGNMENT : grants
  TENANT ||--o{ BRANCH : has
  TENANT ||--|| SUBSCRIPTION : has
  ROLE ||--o{ USER_ASSIGNMENT : defines
  ROLE ||--o{ ROLE_PERMISSION : includes
  SAAS_PLAN ||--o{ SAAS_PLAN_VERSION : versions
  SAAS_PLAN_VERSION ||--o{ SUBSCRIPTION : prices
  SUBSCRIPTION ||--o{ SAAS_INVOICE : bills
  SAAS_INVOICE ||--o{ SAAS_PAYMENT : settled_by
  BRANCH ||--o{ MEMBER : home_of
  USER ||--o| MEMBER : is
  USER ||--o| STAFF_PROFILE : is
  STAFF_PROFILE ||--o{ MEMBER : trains
  TENANT ||--o{ MEMBERSHIP_PLAN : offers
  MEMBER ||--o{ MEMBERSHIP : holds
  MEMBERSHIP_PLAN ||--o{ MEMBERSHIP : of
  MEMBERSHIP ||--o{ MEMBERSHIP_FREEZE : paused_by
  MEMBER ||--o{ PAYMENT : pays
  MEMBERSHIP ||--o{ PAYMENT : for
  PAYMENT ||--o| RECEIPT : documented_by
  MEMBER ||--o{ CHECK_IN : makes
  BRANCH ||--o{ CHECK_IN : at
  MEMBER ||--o{ MEAL_PLAN_ITEM : planned
  MEMBER ||--o{ MEAL_LOG : marks
  MEMBER ||--o{ WORKOUT_ASSIGNMENT : assigned
  WORKOUT ||--o{ WORKOUT_ASSIGNMENT : from
  MEMBER ||--o{ WEIGHT_LOG : logs
  MEMBER ||--o{ MEASUREMENT : measured
  MEMBER ||--o{ REMINDER : receives
  TENANT ||--o{ NOTIFICATION : sends
  NOTIFICATION ||--o{ NOTIFICATION_DELIVERY : attempts
  NOTIFICATION_TEMPLATE ||--o{ NOTIFICATION : renders
  TENANT ||--o{ AUDIT_LOG : records
```

### 3.2 Table catalogue

**Platform (no tenant_id)**
| Table | Purpose | Key columns |
|---|---|---|
| `users` | One person | phone (unique), name, email, password_hash, status, locale, last_login_at |
| `platform_admins` | Platform staff | user_id, platform_role, 2FA secret, status |
| `sessions` / `refresh_tokens` | Sign-in sessions | user_id, device_id, token hash, family id, expires_at, revoked_at |
| `otp_challenges` | OTP sends | phone, purpose, code hash, attempts, expires_at |
| `saas_plans`, `saas_plan_versions`, `saas_plan_prices`, `saas_plan_bands` | Catalogue ([08](08-subscription-and-billing.md) §3) | limits (jsonb), features (text[]), cycle, amount_paise, band from/to |
| `coupons`, `billing_policies` | Discounts and dunning settings | |
| `tenants` | Gym business | name, slug, status, time zone, locale, legal name, GSTIN, address, branding (logo key, accent), settings (jsonb: thresholds, lapse days, retention) |
| `subscriptions` | One per tenant | plan_version_id, state, cycle, current_period_start/end, trial_end, grace_end, cancel_at, provider ids, overrides (jsonb) |
| `subscription_events` | State history | from, to, reason, actor |
| `saas_invoices`, `saas_invoice_lines`, `saas_payments`, `credit_notes` | Billing documents | number, amounts, tax split, status, pdf key, provider payment id |
| `usage_snapshots` | Daily counts per tenant | active members, branches, staff, messages by channel, storage |
| `apps`, `app_platforms`, `app_releases`, `app_maintenance`, `remote_config`, `feature_flags`, `feature_flag_rules` | Mobile management ([09](09-mobile-app-management.md) §3) | |
| `legal_documents` | Terms, privacy notice versions | type, version, locale, effective_at, requires_reconsent |
| `notification_templates`, `notification_rules`, `provider_accounts` | Platform defaults ([10](10-notifications.md)) | provider credentials encrypted |
| `webhook_events` | Inbound provider events | provider, event id (unique), payload, processed_at |
| `outbox` | Domain events awaiting relay | aggregate, type, payload, tenant_id, published_at |
| `platform_audit_log` | Platform actions | actor, action, target, before, after, reason, ip |
| `leads` | Demo requests from website | name, phone, gym, city, status |

**Tenant-scoped (all carry `tenant_id`, RLS on)**
| Table | Replaces (MVP) | Key columns |
|---|---|---|
| `branches` | – | name, address, phone, schedule (jsonb, kept from `fq_gyms.schedule`), status, check-in secret |
| `roles`, `role_permissions` | `fq_role` enum | name, is_system, permission key, scope |
| `user_assignments` | `fq_profiles` | user_id, role_id, branch_ids (or all), status, invited_at, accepted_at |
| `staff_profiles` | `fq_trainers` | user_id, title, speciality, experience_years, certifications, bio, slots |
| `members` | `fq_members` | user_id, home_branch_id, trainer_id, member_no, dob, gender, emergency contact, diet_type, goal, height_cm, start/current/target/ideal weight, status, joined_on, guardian fields |
| `membership_plans` | `fq_fee_plans` | name, months, fee_paise, tax settings, freeze allowance days, active, visible_in_app |
| `memberships` | plan/fee/paid-until columns on `fq_members` | member_id, plan_id, start_on, paid_until, state, price_paise, discount, cancelled_on, cancel_reason |
| `membership_freezes`, `membership_requests` | – | from, to, days, status, approved_by |
| `offers` | – | code, type, value, validity, limits |
| `payments` | `fq_payments` | member_id, membership_id, amount_paise, method, reference, paid_on, period_until, status (captured / voided / refunded), provider ids, recorded_by |
| `receipts`, `member_invoices` | – | number (unique per tenant + year), tax split, pdf key |
| `refunds`, `expenses`, `expense_categories` | – | |
| `gateway_connections` | – | provider, account id, encrypted tokens, status |
| `check_ins` | (inferred) | member_id, branch_id, at, method (qr / desk / auto), result, by |
| `meal_plan_items` | `fq_member_meals` | member_id, on_date, meal slot, items, kcal, protein_g, updated_by |
| `meal_logs` | `fq_diet_logs` | member_id, on_date, meal, status (had / skipped), client_updated_at |
| `diet_templates` | `fq_diet_templates`, `fq_diet_plans`, `fq_diet_items` | name, diet_type, meals (jsonb by weekday) |
| `workouts` | `fq_workouts` | name, focus, duration_min, exercises (jsonb) |
| `workout_templates` | `fq_workout_templates` | name, days (jsonb) |
| `workout_assignments` | `fq_workout_assignments` | member_id, on_date, workout_id, title, exercises, note, status, marked_by, marked_at |
| `weight_logs` | `fq_weight_logs` | member_id, on_date, weight, recorded_by |
| `measurements`, `assessments`, `assessment_templates`, `progress_photos` | – | typed values, taken_on, taken_by |
| `client_daily_stats`, `trainer_scores` | computed in client today | per member per day: planned, done, meals, last_seen, status; per trainer per window: four components + score + formula version |
| `facilities` / `equipment`, `maintenance_logs` | `fq_facilities` | name, category, quantity, status, next_service_on |
| `events`, `notices` | `fq_events`, `fq_notices` | |
| `classes`, `class_sessions`, `bookings`, `pt_packages`, `pt_sessions` | – | Phase 6 late |
| `reminders` | (implicit) | member_id, kind, sent_by, channel, at — feeds the follow-up score |
| `notifications`, `notification_deliveries`, `notification_preferences`, `devices` (push tokens) | – | [10](10-notifications.md) |
| `consents` | – | user_id, document, version, granted_at, withdrawn_at, source |
| `deletion_requests` | `fq_deletion_requests` | subject, requested_at, status, actioned_by, reason |
| `files` | – | key, kind, size, owner, checksum |
| `audit_log` | – | actor, action, entity, before, after, ip, user agent |
| `import_jobs`, `export_jobs` | – | status, file key, row results |

### 3.3 Migration from the MVP
Every `fq_` table maps to a table above (middle column). One script per tenant: create tenant + first branch from `fq_gyms`; users from `fq_profiles` (phone, name); assignments from role; memberships synthesised from plan name, fee and paid-until; logs copied with ids preserved. Passwords: migrate hashes if the algorithm is exportable, otherwise force a reset by OTP on first sign-in (Q-14). Run on staging with a row-count and checksum comparison; rehearse twice before Prozone is moved.

## 4. Authentication and authorisation

| Topic | Design |
|---|---|
| Identity | Mobile number (E.164). One user per number |
| Sign-in | Number + password (BRD A1), or number + OTP. Staff with Owner or platform roles must add a second factor (TOTP) |
| First access | Invite link → OTP → set password → consent |
| Reset | OTP to the number; all sessions revoked |
| Tokens | Access JWT 15 min (claims: user id, session id, active tenant, role id, branch scope, token version). Refresh token 30 days, rotated on every use; reuse of an old refresh token revokes the whole family |
| Storage | Mobile: OS secure storage. Web: refresh token in an httpOnly, Secure, SameSite cookie scoped to the app host; access token in memory |
| Tenant switch | Exchanging the refresh token for an access token for another assignment; never by changing a header |
| Passwords | Argon2id; minimum 8 characters (BRD A2); checked against a breached-password list; no composition rules |
| OTP | 6 digits, 5 min, 5 attempts, 60 s resend, per-number and per-IP limits; DLT-registered template |
| Deactivation | "Switch login off" bumps the token version; access ends within one token lifetime or immediately via a revocation cache |
| Authorisation | Guard order: authenticate → subscription state → plan feature → permission + scope ([06](06-roles-and-permissions.md)). Declared per route with decorators; default deny |
| Super Admin | Separate host; IP allow-list optional; mandatory 2FA; short sessions; impersonation is read-only, time-boxed, reasoned, and visible to the gym |

## 5. Backend modules

`platform` (tenants, plans, subscriptions, billing, app-config, flags, audit) · `identity` (users, auth, sessions, OTP, consent) · `access` (roles, permissions, assignments) · `gym` (profile, branches, hours, facilities, events) · `people` (members, staff) · `membership` (plans, memberships, freeze, offers) · `payments` (payments, receipts, refunds, gateway, expenses) · `attendance` · `coaching` (meal plans, logs, workouts, templates, stats, scores) · `progress` · `scheduling` · `equipment` · `notifications` · `reports` · `files` · `imports`.
Rule: a module exposes a service interface and domain events; no module reads another's tables directly.

## 6. API requirements (deliverable 19)

**ADR-8: REST + JSON over HTTPS, described by OpenAPI, versioned in the path (`/v1`).** Generated clients for TypeScript and Dart.

| Topic | Rule |
|---|---|
| Versioning | `/v1/...`. Additive changes do not bump. A breaking change ships as `/v2` for that resource; `/v1` stays until every app at or above `min_supported_version` no longer calls it ([09](09-mobile-app-management.md)). Deprecation announced with `Deprecation` and `Sunset` headers |
| Surfaces | `/v1/public/*` (website, app-config) · `/v1/auth/*` · `/v1/me/*` (current user, any role) · `/v1/gym/*` (staff, tenant-scoped) · `/v1/member/*` (member app) · `/v1/platform/*` (Super Admin host only) · `/v1/webhooks/*` |
| Errors | One envelope: `{ code, message, details[], request_id }`. `message` is safe to show (BRD Q3). Stable codes, e.g. `subscription_suspended`, `plan_limit_reached`, `feature_not_in_plan`, `permission_denied`, `validation_failed` |
| Lists | Cursor pagination (`limit`, `cursor`), `sort`, typed filters; max page 100 |
| Idempotency | `Idempotency-Key` required on every POST that creates money or messages (payments, memberships, invites, broadcasts) |
| Concurrency | `updated_at` or version in `If-Match` for edits to plans and profiles |
| Offline sync | `POST /v1/member/sync` accepts a batch of marks `{ client_id, type, date, slot, status, client_time }`; server applies last-write-wins per `(member, date, slot)` within the BRD's 7-day window and returns the authoritative state. Same for trainer marks |
| Dates and money | ISO 8601; calendar dates as `YYYY-MM-DD`; money as integer paise plus currency |
| Localisation | `Accept-Language`; server-side messages in en and ta |
| Rate limits | Per IP for public and auth; per user and per tenant elsewhere; `429` with `Retry-After` |
| Files | `POST /v1/files` returns a pre-signed upload URL; client uploads direct; server verifies type and size before linking |
| Realtime | Not at launch. Clients refetch on focus and on push. Add server-sent events for the front desk later if needed |
| Webhooks in | Signature verified on raw body; stored then processed asynchronously; idempotent |
| Health | `/health/live`, `/health/ready` |

### Endpoint groups (representative; full list is generated from OpenAPI)

| Group | Endpoints |
|---|---|
| Public | `GET app-config` · `GET plans` (pricing page) · `POST signup` · `POST leads` |
| Auth | `POST login` · `POST otp/send` · `POST otp/verify` · `POST refresh` · `POST logout` · `POST password/change` · `POST password/reset` · `POST invites/{token}/accept` |
| Me | `GET bootstrap` · `GET/PATCH profile` · `GET/PUT notification-preferences` · `POST devices` · `GET notifications` · `POST notifications/{id}/read` · `GET/POST consents` · `POST deletion-request` · `POST switch-tenant` |
| Gym: set-up | `GET/PATCH tenant` · `branches` CRUD · `GET/PUT branches/{id}/hours` · `facilities` CRUD · `events` CRUD · `notices` CRUD |
| Gym: access | `roles` CRUD · `staff` CRUD · `POST staff/{id}/invite` · `POST users/{id}/deactivate` |
| Gym: members | `members` CRUD + search · `POST members/import` · `POST members/{id}/assign-trainer` · `GET members/{id}/timeline` |
| Gym: memberships | `membership-plans` CRUD · `POST members/{id}/memberships` · `POST memberships/{id}/renew` / `freeze` / `unfreeze` / `cancel` · `membership-requests` list + decide · `offers` CRUD |
| Gym: money | `payments` list + `POST` · `POST payments/{id}/void` / `refund` · `POST payment-links` · `GET receipts/{id}` · `expenses` CRUD · `gateway` connect / status |
| Gym: attendance | `POST check-ins` · `GET check-ins` · `GET branches/{id}/checkin-code` |
| Gym: coaching | `GET/PUT members/{id}/meals?date=` · `POST members/{id}/meals/copy` · `POST members/{id}/meals/apply-template` · `GET/PUT members/{id}/workouts?date=` · `POST members/{id}/marks` · `workouts` CRUD · `diet-templates` CRUD · `workout-templates` CRUD · `GET performance/clients` · `GET performance/trainers` · `GET trainer/today` |
| Gym: progress | `members/{id}/weights` · `measurements` · `assessments` · `PATCH members/{id}/goal` |
| Gym: comms | `POST reminders` · `POST broadcasts` · `GET messages` · `templates` overrides · `notification-rules` |
| Gym: reports | `GET reports/overview` · `collections` · `dues` · `renewals` · `attendance` · `retention` · `POST exports` |
| Gym: billing | `GET subscription` · `POST subscription/change` / `cancel` / `resume` · `GET invoices` · `POST invoices/{id}/pay` |
| Member | `GET today` · `GET plan?from&to` · `POST sync` · `GET progress` · `POST weights` · `PATCH details` · `GET gym` · `GET membership` · `POST membership/pay` · `POST membership/freeze-request` · `POST check-in` |
| Platform | `tenants` list / detail / approve / suspend / reinstate · `plans` + versions · `coupons` · `policies` · `subscriptions` + manual actions · `invoices` · `reconciliation` · `apps/*` ([09](09-mobile-app-management.md)) · `flags` · `templates` · `providers` · `broadcasts` · `admins` · `analytics` · `audit` · `POST impersonate` |

## 7. Supporting infrastructure

| Concern | Design |
|---|---|
| Background jobs | BullMQ queues on Redis: `notifications.{channel}`, `billing`, `reports`, `imports`, `stats`. Retries with backoff, dead-letter queue, dashboard. Schedules via `@nestjs/schedule` guarded by a distributed lock so one instance runs each job |
| Scheduled jobs | Nightly: client stats and trainer scores; membership state roll (due soon, overdue, lapsed); freeze end; usage snapshot. Hourly: reminder rules by tenant time zone. Daily: subscription renewals and dunning steps; provider reconciliation; retention and deletion. Monthly: owner report |
| Outbox | Domain events written in the business transaction; a relay publishes them to queues. Guarantees notifications and stats follow committed changes only |
| Caching | Redis: entitlements and permissions per tenant/user (invalidate on change), app-config, public plans, dashboard aggregates (short TTL). HTTP caching for public endpoints |
| File storage | Private buckets; pre-signed URLs; image resize on upload; virus scan for documents; lifecycle rules for exports |
| Logging | Structured JSON with request id, tenant id, user id; **no phone numbers, names, health values or message bodies** (port the MVP's scrubber and its tests) |
| Monitoring | Traces, metrics and errors via the already-wired `@nestjs/observe`; client crash reporting in Flutter and Vue. Alerts: error rate, p95 latency, queue depth, webhook failures, payment failures, notification failure rate, failed backups |
| Environments | local → staging → production; separate databases, keys and provider sandboxes; production data never copied to lower environments unmasked |
| CI/CD | On every merge: lint, type-check, unit, API integration against real Postgres, tenant-isolation suite, OpenAPI diff, client generation, build. Migrations applied to staging first, then production as a separate approved step (MVP rule, kept) |
| Backup and recovery | Point-in-time recovery enabled; daily logical dump to a second location; object storage versioning. Targets (proposed): RPO ≤ 5 min, RTO ≤ 4 h. **A restore drill before the first paying gym** and quarterly after (BRD Q5). Restores are whole-database, so a per-tenant export/import tool is needed for single-gym recovery |
| Scalability | Stateless API behind a load balancer; scale horizontally. First bottleneck will be the database: read replica for reports, partition `meal_logs`, `check_ins`, `notification_deliveries` and `audit_log` by month when they grow. Estimated row growth: a 500-member gym marking 5 meals a day writes ~75,000 meal logs a month |

## 8. Security architecture (deliverable 20)

| Layer | Controls |
|---|---|
| Edge | TLS 1.2+; HSTS; WAF and bot rules; rate limiting; request size limits |
| Web | Strict Content-Security-Policy; no inline scripts; SameSite cookies + CSRF token for cookie-authenticated routes; clickjacking and MIME-sniff headers; CORS allow-list of own hosts |
| Mobile | Secure storage for tokens; no secrets in the binary; certificate pinning considered for auth endpoints; screenshot protection on payment screens; root/jailbreak signal logged, not blocked |
| API | Validation on every input (Zod); default-deny authorisation; object-level checks on every id; mass-assignment protection (explicit DTOs); idempotency on money; pagination caps |
| Data | Encryption at rest (provider) and in transit; column-level encryption for provider tokens and 2FA secrets with keys in a secret manager; hashed OTPs and refresh tokens; pre-signed URLs ≤ 5 min |
| Tenancy | §2: RLS forced, non-owner role, isolation test suite |
| Secrets | Secret manager per environment; rotation procedure; nothing in the repo (`backend/.env` stays git-ignored); least-privilege provider keys |
| Supply chain | Lockfiles; dependency and container scanning in CI; pinned GitHub Actions; signed mobile builds; upload keys stored offline in two places |
| Audit | Append-only audit logs for auth events, permission changes, money, subscription changes, impersonation, exports and deletions; retained ≥ 1 year |
| Abuse | OTP and invite rate limits; per-tenant message ceilings; trial restrictions; anomaly alerts on exports and mass deletes |
| People | 2FA on all provider consoles; named accounts; production access logged; offboarding checklist |
| Testing | Automated: SAST, dependency audit, authorisation matrix tests. Before launch: independent penetration test of API and apps (OWASP ASVS L2 and MASVS as checklists) |
| Incident response | Runbook; severity levels; breach notification duties (below) |

### Privacy and compliance (India DPDP Act 2023, Rules 2025)
Status from research: rules notified Nov 2025; substantive duties become enforceable on **13 May 2027**. Not legal advice; needs a lawyer's review (Q-15).

| Duty | Implementation |
|---|---|
| Roles | The gym decides why member data is collected (data fiduciary); Fitcheq processes it for the gym, and is itself the fiduciary for owner and staff accounts. Reflect this in a data-processing agreement accepted at sign-up |
| Notice and consent | Plain-language notice listing data items and purposes, shown before the first weight or diet entry (BRD Q6); consent stored with version and time; withdrawal in settings |
| Children (under 18) | Verifiable guardian consent; no tracking or promotional messages. Gyms must record date of birth for this to work |
| Purpose limitation | Health data used only for coaching and progress; never for advertising (also Apple 5.1.3) |
| Rights | Access and export, correction, erasure, grievance contact; responses within the statutory period. Deletion request flow with escalation |
| Retention | Per-gym setting with platform maximum; former-member data erased after the period; payment records kept anonymised for tax (BRD decision #6, Q-06) |
| Breach | Notify affected people and the Board without delay; detailed report within 72 hours. Runbook and contact list prepared in advance |
| Safeguards | Encryption, access control, logs kept ≥ 1 year, backups |
| Localisation | Not generally required; hosting in India chosen anyway |

Store compliance: in-app account deletion (Apple 5.1.1(v)); privacy nutrition labels and Play data-safety form listing health and fitness data; member fees through external payment are permitted as real-world services ([09](09-mobile-app-management.md) §1).
