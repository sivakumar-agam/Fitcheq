# 02 · BRD analysis and requirement traceability

Deliverables 2 and 3. Source: *Fitcheq business requirements document (BRD)*, 9 pages, dated 17 Dec 2026, author Noor Mohammed J. Read in full.

## 1. What the BRD actually describes

The BRD does **not** describe a multi-tenant SaaS platform. It describes **version 2 of a single-gym coaching app that is already live** (since 24 Nov 2026) on trial with Prozone gym, Dindigul. Its product idea is narrow and clear:

> "Fitcheq has to give each person one clear job done well every day."

| Person | Job the app does for them |
|---|---|
| Owner | One business view: fees, renewals, members at risk, trainer follow-up |
| Trainer | A separate diet and workout per client, and a list of who to chase |
| Member | Today's meals and workout, with current, ideal and target weight |

The whole system depends on one loop (BRD p.3): the trainer plans each client's day → the member ticks meals and marks the workout → those marks drive attendance, client status, the trainer's follow-up score and the owner's view. The BRD states the dependency outright: *"If members stop marking meals and workouts, attendance, client status and trainer scores all lose their meaning."*

This loop is Fitcheq's differentiator. Every competitor reviewed in [03](03-competitor-research.md) is built around billing, booking and access control; none is built around daily plan adherence. The SaaS platform requested in the project brief must be built **around** this loop, not instead of it.

### Trial status (BRD p.2, 17 Dec 2026)
1 gym, 1 owner login, 3 trainers, 8 members. One trainer and 3 members were added during the trial; the rest are samples. Last meal ticked 10 Dec, last workout marked 8 Dec. **Real usage is thin and had stopped about a week before the BRD was written.** The go/no-go decision on the trial is still open (BRD "Decisions needed" #1).

## 2. Scope stated by the BRD

**Included and live:** sign-in by mobile number and password for three roles; trainers, members, fee plans, payments, facilities, opening hours, events, messages; per-member daily meals and workouts; attendance, WhatsApp reminders, trainer and client performance; weight, ideal weight, target, progress.

**Explicitly not included in v2:**

| BRD exclusion | Does the project brief ask for it? |
|---|---|
| Online fee collection (owner records payments by hand) | Yes: payment processing, invoices |
| Android and iPhone store apps, push notifications | Yes: two mobile apps, push |
| Door or biometric check-in | Partly: QR check-in |
| Automatic WhatsApp messages (staff press send) | Yes: automated reminders, WhatsApp integration |
| Opening a new gym from inside the app; a login covering several branches | Yes: gym onboarding, multi-branch |
| Class booking, payroll, stock, accounting | Partly: class scheduling, expenses, equipment |

Every exclusion in the BRD is requested by the brief. So the brief is effectively **version 3 scope**, and the BRD is the baseline it extends. Nothing in the BRD authorises that extension; see open question Q-01 in [16](16-open-questions.md).

## 3. Business rules (BRD pp.6-7), all "match the live code"

| Rule | Definition | Note for v3 |
|---|---|---|
| Attendance | A member "came" on a day a workout is marked done. No separate check-in | Conflicts with QR check-in in the brief. See Q-07 |
| On track | ≥70% of workouts and of meals, and seen in the last 2 days | Thresholds should become per-gym settings with these defaults |
| At risk | Away ≥5 days, or <40% of planned workouts done, or workouts planned but none done in the period | |
| Needs attention | Fits no other status. "Getting started" = nothing planned or done in the period | |
| Away | No workout marked done for ≥3 days | |
| Follow-up score (0-100) | Plans ready for next 3 days 35% + away clients reminded within 3 days 25% + client workouts done 25% + client meals had 15% | Trainer KPI. Keep the formula versioned |
| Ideal weight | Trainer's figure; else weight at BMI 21.5 for the member's height | |
| Healthy range | BMI 18.5 to 22.9 | This is the Asian-Indian cut-off, not the WHO 24.9. Must be a setting once Fitcheq sells outside India |
| Fee due soon | Paid-until date within 7 days | |
| Fee overdue | Paid-until date has passed, or no payment date set | |
| Current weight | Most recent weight entry by date | |
| One login per number | A mobile number belongs to only one person **across all gyms** | Blocks multi-gym owners and people who are a trainer at one gym and a member at another. See Q-05 |

## 4. Where the BRD is out of date or silent

Found by comparing the BRD with the live MVP and its public repository (audited in [04](04-workspace-audit-and-tech-stack.md)).

| # | BRD says | Evidence says | Consequence |
|---|---|---|---|
| D-1 | App is "plain HTML, CSS and JavaScript with no build step" (p.7) | Repo README: the plain-JS app was removed; the app is now **React Native (Expo)**, one codebase for web, Android and iOS | The BRD's "Data and systems" section is stale |
| D-2 | "Android and iPhone store apps" not included | Repo has EAS build config, an Android upload key procedure and Maestro flows for native builds; README: "Nothing has been run on a real Android or iOS device yet" | Native apps are started, unreleased |
| D-3 | 16 tables | Contract lists 19 `fq_` tables (adds diet templates, workout templates, deletion requests) | Two migrations landed around the BRD date |
| D-4 | "Tested with 67 checks" (Q1) | README: 159 permission checks | Stale figure |
| D-5 | Events and messages are live (O8) | `nav.ts`: Events and Messages are "switched off for now in every app" | O8 is only half live |
| D-6 | Removing a member deletes that member's data (O3) | MVP also has an account-deletion **request** flow that the owner can ignore or action | Not in the BRD; needed for store approval and DPDP |
| D-7 | Silent on pricing | The MVP sales page publishes a price model (see [08](08-subscription-and-billing.md) §2) | Existing commercial intent to honour or revise |
| D-8 | Silent on who onboards a gym | README: operator runs a CLI script with the service key | This is the manual process Super Admin replaces |
| D-9 | Silent on hosting risk | README: prod shares a **free-plan** Supabase project with another product (Plotskart) | No backups (BRD Q5 confirms), no isolation |

## 5. Decisions the BRD leaves open (p.9)

1. Does the Prozone trial end in a go or no-go, and who decides?
2. Are the proposed success targets right? (90% of active clients with meals planned for next 3 days; 70% of planned workouts marked; 80% of clients away ≥3 days reminded within 3 days; overdue fees lower than last month)
3. Is the next release a website only, or also store apps?
4. Should members pay fees online, and through which provider?
5. Is a front-desk or QR check-in needed for attendance?
6. How long is a former member's data kept?

The brief presumes answers to 3, 4 and 5 (apps: yes; online payment: yes; QR: yes) but none is recorded as decided. They are carried into [16](16-open-questions.md).

## 6. Requirement traceability matrix

**Source codes.** `BRD` = stated in the BRD. `BRIEF` = stated only in the project brief (the research prompt). `RSCH` = proposed from research; needs approval.
**Status codes.** `LIVE` = working in the MVP (Expo app, separate repo). `NEW` = nothing exists. `WS` = work in this workspace (all `NEW`, since the five folders are scaffolds).
**Module** refers to [13](13-module-specifications.md). **Phase** refers to [14](14-risks-roadmap-testing.md).

### 6.1 BRD functional requirements

| ID | Requirement | BRD "done when" | MVP | Module | Phase | v3 note |
|---|---|---|---|---|---|---|
| A1 | Sign in with 10-digit mobile and password | Lands on the role's screen | LIVE | M01 Auth | 2 | Add OTP and password reset (today: "ask your gym") |
| A2 | Change own password | Works; min 8 characters | LIVE | M01 | 2 | |
| A3 | Show only what the role allows | The database refuses, not only the screen | LIVE (RLS, 159 checks) | M02 RBAC | 2 | Keep enforcement server-side |
| A4 | Preview with sample data | Preview link per role; nothing saved | LIVE | M20 Website | 10 | Becomes the public demo |
| O1 | Business overview | Fees by month, overdue, renewals in 7 days, active members, at risk | LIVE | M17 Reports | 5 | Add branch filter |
| O2 | Manage trainers | Add, edit, reset password, remove; removed trainer's clients stay, unassigned | LIVE | M07 Staff | 5 | |
| O3 | Manage members | Add, edit, assign trainer and fee plan, switch login off, remove (deletes data) | LIVE | M06 Members | 5 | Replace hard delete with cancel + retention policy (Q-06) |
| O4 | Share a new login | Ready message to copy or send on WhatsApp | LIVE | M06 | 5 | Becomes an invite link with OTP |
| O5 | Fee plans | Add, edit, hide, delete; 1 to 36 months; plan fills member's fee | LIVE | M08 Memberships | 5 | |
| O6 | Payments and reminders | Payment extends paid-until; reminder by app and WhatsApp | LIVE (manual) | M09 Payments | 6 | Add online collection, receipts |
| O7 | Gym details and opening hours | Two sessions a day, closed days, refuse close-before-open | LIVE | M05 Gym & branch | 5 | Per branch |
| O8 | Facilities, events, messages | Changes appear in member app | Facilities LIVE; events/messages switched off | M15, M16 | 6, 9 | |
| O9 | Trainer performance | Ranked by follow-up score over 7/14/30 days | LIVE | M12 Coaching | 6 | |
| O10 | Client performance | Status per active member, most urgent first, filter by trainer | LIVE | M12 | 6 | |
| T1 | Trainer Today screen | Who came, who is away, missing plans, own score | LIVE | M12 | 8 | Trainer app home |
| T2 | Plan meals for one client, one day | Five meals with items, kcal, protein; private to member | LIVE | M11 Plans | 6 | |
| T3 | Plan a workout for one client, one day | From library or by hand; edit or clear | LIVE | M11 | 6 | |
| T4 | Copy a day to other days | Next 3 days pre-selected; existing marks kept | LIVE | M11 | 6 | |
| T5 | Fill from veg/non-veg template | Day fills for editing, or 7 days saved without replacing planned days | LIVE | M11 | 6 | |
| T6 | Remind a client who is away | WhatsApp opens with editable message; reminder saved in client's app | LIVE (click-to-chat) | M16 Notifications | 9 | Add push; optional API send |
| T7 | Client performance and progress | Workouts, meals, last visit, weight change, distance to target, 14-day chart | LIVE | M12 | 8 | |
| T8 | Weight and goal | Log weight, set ideal and target; unrealistic values refused | LIVE | M13 Progress | 6 | |
| T9 | Workout library and diet templates | Add, edit, delete, reuse; templates kept by week | LIVE | M11 | 6 | |
| M1 | Member Today screen | Week totals, today's meals, today's workout | LIVE | M11 | 7 | Member app home |
| M2 | Mark meals | Had or skipped for the last 7 days; can clear | LIVE | M11 | 7 | Must work offline |
| M3 | Mark workout | Done or skipped; can change | LIVE | M11 | 7 | Must work offline |
| M4 | See the plan ahead | Workouts today + 7 days; meals this week and next | LIVE | M11 | 7 | |
| M5 | Progress | Current, ideal, target weight, healthy range, month results, weight chart | LIVE | M13 | 7 | |
| M6 | Update own details | Today's weight, height, target, goal, veg/non-veg | LIVE | M13 | 7 | |
| M7 | Gym information | Open now, weekly hours, fee plans, own plan, trainer, events, messages | LIVE | M05 | 7 | |

### 6.2 BRD quality requirements

| ID | Requirement | BRD status | Module / phase | v3 acceptance |
|---|---|---|---|---|
| Q1 | Every table checks gym and role | Tested | M02 / 2 | Automated tenant-isolation suite runs in CI on every merge |
| Q2 | All screens work on a phone, no sideways scroll | Checked at 375 px | Design system / all | Admin panel usable at 375 px; apps tested at 360 px |
| Q3 | Clear messages when refused | Covered | All | Standard error envelope with user-readable text |
| Q4 | Main screens open within 3 s on mobile data (proposed) | Not measured | 12 | p75 measured in production on a mid-range Android |
| Q5 | Daily backup and a tried restore (proposed) | **Not set up** | 1 | PITR on; restore drill logged before first paying gym |
| Q6 | Privacy notice and consent before storing weight and diet | **Not built** | M01, M13 / 2 | Consent recorded with version and time before first health entry |
| Q7 | English and Tamil (proposed) | English only | All / 7 | All strings externalised from day one; Tamil shipped with member app |

### 6.3 Requirements that exist only in the project brief

Not traceable to the BRD. Each needs explicit sign-off (Q-01).

| ID | Requirement | Source | Module | Phase |
|---|---|---|---|---|
| S1 | Platform Super Admin console | BRIEF | M03 | 3 |
| S2 | Gym self-registration, approval, suspension, reactivation | BRIEF | M04 | 4 |
| S3 | Configurable SaaS plans, prices, limits, trials, billing cycles | BRIEF (prices: MVP sales page) | M04 | 4 |
| S4 | SaaS renewals, dunning, grace, upgrade/downgrade, invoices | BRIEF | M04 | 4 |
| S5 | Multi-gym owner and multi-branch management | BRIEF | M05 | 5 |
| S6 | Gym branding and logos | BRIEF | M05 | 5 |
| S7 | Gym Administrator with granular permissions; receptionist, accountant roles | BRIEF | M02, M07 | 2, 5 |
| S8 | Membership freeze and cancellation | BRIEF | M08 | 6 |
| S9 | QR check-in | BRIEF (BRD: open decision) | M10 | 6 |
| S10 | Fitness assessments and body measurements beyond weight | BRIEF | M13 | 6 |
| S11 | Class scheduling | BRIEF (BRD: excluded in v2) | M14 | 6 (late) |
| S12 | Personal training packages and sessions | BRIEF | M14 | 6 (late) |
| S13 | Equipment management (BRD has a facilities register only) | BRIEF | M15 | 6 |
| S14 | Online payment processing, invoices, receipts | BRIEF (BRD: open decision) | M09 | 6 |
| S15 | Expenses | BRIEF | M09 | 11 |
| S16 | Discounts and offers | BRIEF (MVP sales page mentions promotions) | M08 | 6 |
| S17 | Native member app and trainer app | BRIEF (BRD: open decision) | M18, M19 | 7, 8 |
| S18 | App version control, force update, maintenance mode, feature flags, remote config | BRIEF | M03 | 3, 7 |
| S19 | Push, email, SMS, in-app, WhatsApp API, scheduling, templates, preferences | BRIEF | M16 | 9 |
| S20 | Platform analytics and audit logs | BRIEF | M03, M17 | 3, 11 |
| S21 | Marketing website with pricing, registration, demo request | BRIEF (MVP has a demo/sales page) | M20 | 10 |
| S22 | Light and dark themes, one design system | BRIEF + Figma | Design system | 1 |
