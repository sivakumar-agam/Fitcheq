# 05 · Complete product feature matrix and feature gap analysis

Deliverables 7 and 21.

**Columns.** *Super* = Super Admin console. *Gym* = gym console (owner and staff, web). *Member* / *Trainer* = mobile apps. *API* = backend responsibility.
**Marks.** ● primary surface · ○ secondary or read-only · – not present.
**Now.** `LIVE` = works in the MVP · `PART` = partly · `NONE` = does not exist. Nothing exists in this workspace.
**Pri.** P0 = needed for MVP parity · P1 = needed to sell to a second gym · P2 = breadth · P3 = expansion.
**Src.** BRD / BRIEF / RSCH as in [02](02-brd-analysis-and-traceability.md).

## 1. Feature matrix

### Platform (SaaS)

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Gym self-registration with trial | ○ | ● | – | – | ● | NONE (CLI script) | P1 | BRIEF |
| Gym approval, suspension, reactivation | ● | ○ | – | – | ● | NONE | P1 | BRIEF |
| SaaS plan catalogue: price, cycle, limits, features | ● | ○ | – | – | ● | NONE (sales-page calculator only) | P1 | BRIEF |
| Subscription lifecycle, dunning, grace | ● | ● | – | – | ● | NONE | P1 | BRIEF |
| Upgrade, downgrade, add branch | ○ | ● | – | – | ● | NONE | P1 | BRIEF |
| SaaS invoices (GST), payment history | ● | ● | – | – | ● | NONE | P1 | BRIEF |
| Plan-limit and feature enforcement | – | ○ | – | – | ● | NONE | P1 | BRIEF |
| App version control, force update, maintenance | ● | – | ○ | ○ | ● | NONE | P1 | BRIEF |
| Feature flags and remote config | ● | – | ○ | ○ | ● | NONE | P1 | BRIEF |
| Platform admins and roles | ● | – | – | – | ● | NONE | P1 | BRIEF |
| Platform notification templates and providers | ● | – | – | – | ● | NONE | P1 | BRIEF |
| Platform analytics (MRR, churn, usage) | ● | – | – | – | ● | NONE | P2 | BRIEF |
| Audit log | ● | ○ | – | – | ● | NONE | P1 | BRIEF |
| Support impersonation (read-only, logged) | ● | ○ | – | – | ● | NONE | P1 | RSCH |

### Identity and access

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Sign in: mobile + password | ● | ● | ● | ● | ● | LIVE | P0 | BRD A1 |
| Sign in / verify: mobile OTP | – | ● | ● | ● | ● | NONE | P1 | RSCH |
| Password change; reset without the gym | ● | ● | ● | ● | ● | PART (change only) | P0 | BRD A2 |
| Invite link for new staff and members | – | ● | ○ | ○ | ● | PART (copy message) | P0 | BRD O4 |
| Roles, custom roles, branch scope | ○ | ● | – | – | ● | PART (3 fixed roles) | P1 | BRIEF |
| Switch a login off / on | ○ | ● | – | – | ● | LIVE | P0 | BRD O3 |
| Consent capture and privacy notice | – | ○ | ● | ● | ● | NONE | P0 | BRD Q6 |
| Account deletion request | – | ● | ● | ● | ● | LIVE | P0 | MVP |
| Multi-gym switcher (one user, several gyms) | – | ● | ● | ● | ● | NONE | P2 | BRIEF |
| Two-factor for owners and platform admins | ● | ● | – | – | ● | NONE | P1 | RSCH |

### Gym set-up

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Gym profile and contact | ○ | ● | ○ | ○ | ● | LIVE | P0 | BRD O7 |
| Branding: logo, accent colour | ○ | ● | ○ | ○ | ● | NONE | P2 | BRIEF |
| Branches | ○ | ● | ○ | ○ | ● | NONE | P2 | BRIEF |
| Opening hours (two sessions, closed days) | – | ● | ○ | ○ | ● | LIVE | P0 | BRD O7 |
| Facilities register | – | ● | ○ | ○ | ● | LIVE | P0 | BRD O8 |
| Events | – | ● | ○ | ○ | ● | PART (switched off) | P1 | BRD O8 |
| Setup checklist for new gyms | – | ● | – | – | ● | NONE | P1 | RSCH |
| Member import (spreadsheet) | – | ● | – | – | ● | NONE | P1 | RSCH |

### People

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Member registration and profile | – | ● | ○ | ○ | ● | LIVE | P0 | BRD O3 |
| Assign trainer | – | ● | ○ | ○ | ● | LIVE | P0 | BRD O3 |
| Trainer profiles (speciality, experience, certificates, slots) | – | ● | ○ | ● | ● | LIVE | P0 | BRD O2 |
| Staff: admin, receptionist, accountant | – | ● | – | – | ● | NONE | P2 | BRIEF |
| Emergency contact, date of birth, photo | – | ● | ● | ○ | ● | NONE | P2 | RSCH |
| Guardian consent for under-18 members | – | ● | ● | – | ● | NONE | P1 | RSCH (DPDP) |

### Memberships and money

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Membership plans, 1 to 36 months | – | ● | ○ | – | ● | LIVE | P0 | BRD O5 |
| Membership record with history | – | ● | ○ | – | ● | PART (columns on member) | P0 | RSCH |
| Renewal; due-soon and overdue status | – | ● | ● | – | ● | LIVE | P0 | BRD O6 |
| Freeze / unfreeze | – | ● | ● request | – | ● | NONE | P1 | BRIEF |
| Cancellation with reason | – | ● | ● request | – | ● | PART (remove = delete) | P1 | BRIEF |
| Record payment manually (cash, UPI, card, bank) | – | ● | – | – | ● | LIVE | P0 | BRD O6 |
| Online payment (payment link, in-app) | – | ● | ● | – | ● | NONE | P1 | BRIEF |
| Receipts and GST invoices (PDF, share) | – | ● | ● | – | ● | NONE | P1 | BRIEF |
| Partial payment, balance due | – | ● | ○ | – | ● | NONE | P2 | RSCH |
| Refund / void with reason | – | ● | ○ | – | ● | NONE | P1 | RSCH |
| Discounts, coupons, offers | – | ● | ○ | – | ● | NONE | P2 | BRIEF |
| Expenses | – | ● | – | – | ● | NONE | P2 | BRIEF |
| Personal-training packages | – | ● | ○ | ○ | ● | NONE | P3 | BRIEF |

### Attendance

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Attendance inferred from workout done | – | ○ | – | ○ | ● | LIVE | P0 | BRD rule |
| QR check-in (member scans branch code) | – | ● | ● | ○ | ● | NONE | P1 | BRIEF |
| Front-desk manual check-in | – | ● | – | – | ● | NONE | P1 | BRIEF |
| Check-in blocked or flagged for expired / frozen / overdue | – | ● | ● | – | ● | NONE | P1 | RSCH |
| Attendance history and reports | – | ● | ● | ○ | ● | PART | P1 | BRIEF |

### Coaching (the core loop)

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Member Today: meals + workout | – | – | ● | – | ● | LIVE | P0 | BRD M1 |
| Mark meal had / skipped (7-day window) | – | ○ | ● | ● | ● | LIVE | P0 | BRD M2 |
| Mark workout done / skipped | – | ○ | ● | ● | ● | LIVE | P0 | BRD M3 |
| Plan ahead view | – | – | ● | ○ | ● | LIVE | P0 | BRD M4 |
| Plan meals per client per day (5 meals, kcal, protein) | – | ● | ○ | ● | ● | LIVE | P0 | BRD T2 |
| Plan workout per client per day | – | ● | ○ | ● | ● | LIVE | P0 | BRD T3 |
| Copy day to other days | – | ● | – | ● | ● | LIVE | P0 | BRD T4 |
| Diet templates (veg / non-veg, weekly) | – | ● | – | ● | ● | LIVE | P0 | BRD T5 |
| Workout library and week templates | – | ● | – | ● | ● | LIVE | P0 | BRD T9 |
| Trainer Today: came, away, missing plans, score | – | ○ | – | ● | ● | LIVE | P0 | BRD T1 |
| Client performance and status | – | ● | – | ● | ● | LIVE | P0 | BRD O10, T7 |
| Trainer performance and follow-up score | – | ● | – | ○ own | ● | LIVE | P0 | BRD O9 |
| Offline marking with sync | – | – | ● | ● | ● | NONE | P0 | RSCH |
| Daily reminder push ("your meals for today") | – | ○ | ● | – | ● | NONE | P0 | RSCH |
| Exercise demonstrations (image / video) | – | ○ | ● | ● | ● | NONE | P3 | RSCH |

### Progress

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Weight log, current / ideal / target, healthy range, chart | – | ○ | ● | ● | ● | LIVE | P0 | BRD M5, T8 |
| Goal, height, veg / non-veg | – | ○ | ● | ● | ● | LIVE | P0 | BRD M6 |
| Body measurements (chest, waist, hip, arms, thighs, body-fat %) | – | ○ | ● | ● | ● | NONE | P2 | BRIEF |
| Fitness assessments (configurable tests, periodic) | – | ○ | ○ | ● | ● | NONE | P2 | BRIEF |
| Progress photos (private) | – | – | ● | ○ | ● | NONE | P3 | RSCH |

### Scheduling

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Class timetable, booking, waitlist | – | ● | ● | ○ | ● | NONE | P3 | BRIEF |
| PT session booking and attendance | – | ● | ● | ● | ● | NONE | P3 | BRIEF |

### Equipment

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Equipment list with status (working / under repair) | – | ● | ○ | ○ | ● | LIVE (facilities) | P0 | BRD O8 |
| Fault reporting, maintenance log, service due dates | – | ● | – | ● report | ● | NONE | P2 | BRIEF |

### Communication

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| In-app notices / inbox | – | ● | ● | ● | ● | PART (switched off) | P0 | BRD O8 |
| WhatsApp click-to-chat reminder (staff presses send) | – | ● | – | ● | ○ | LIVE | P0 | BRD T6, O6 |
| Push notifications | ● | ● | ● | ● | ● | NONE | P0 | BRIEF |
| Automated reminders (expiry, overdue, away, plan missing) | ○ | ● | ● | ● | ● | NONE | P1 | BRIEF |
| WhatsApp API sending (templates) | ● | ● | ○ | – | ● | NONE | P2 | BRIEF |
| SMS (OTP; fallback) | ● | ○ | ○ | ○ | ● | NONE | P1 | BRIEF |
| Email (staff, invoices) | ● | ● | ○ | ○ | ● | NONE | P1 | BRIEF |
| Broadcast and promotional messages, segments, scheduling | ● | ● | ○ | – | ● | NONE | P2 | BRIEF |
| Notification preferences | – | ○ | ● | ● | ● | NONE | P1 | BRIEF |
| Delivery log | ● | ● | – | – | ● | NONE | P1 | BRIEF |

### Reports

| Feature | Super | Gym | Member | Trainer | API | Now | Pri | Src |
|---|---|---|---|---|---|---|---|---|
| Business overview | – | ● | – | – | ● | LIVE | P0 | BRD O1 |
| Collections, dues, renewals reports | – | ● | – | – | ● | PART | P1 | BRIEF |
| Membership, attendance, retention reports | – | ● | – | – | ● | NONE | P2 | BRIEF |
| Export CSV / PDF | ● | ● | – | – | ● | NONE | P1 | BRIEF |
| Monthly owner report (auto) | – | ● | – | – | ● | NONE | P2 | RSCH |
| Member weekly / monthly summary | – | – | ● | – | ● | LIVE | P0 | BRD M1 |

### Cross-cutting

| Feature | Now | Pri | Src |
|---|---|---|---|
| English and Tamil | English only | P1 | BRD Q7 |
| Light and dark theme | Light (MVP), dark (Figma) | P1 | BRIEF |
| Daily backup with tested restore | Not set up | P0 | BRD Q5 |
| Performance: main screens < 3 s on mobile data | Not measured | P1 | BRD Q4 |
| Preview / demo mode with sample data | LIVE | P1 | BRD A4 |

## 2. Feature gap analysis

### 2.1 Gaps against the BRD's own quality bar (fix regardless of the SaaS)

| Gap | Evidence | Severity |
|---|---|---|
| No backups; prod on a shared free database | BRD Q5; MVP README | **Critical** |
| No privacy notice or consent before storing weight and diet | BRD Q6 | **High** (DPDP duties enforceable from 13 May 2027) |
| No self-service password reset | Login screen: "Ask your gym to reset it" | High |
| No push or automatic reminders; engagement stopped ~8 Dec | BRD p.2 | High |
| Speed not measured | BRD Q4 | Medium |
| English only | BRD Q7 | Medium |
| Hard delete on member removal | BRD O3 | Medium (loses financial history) |

### 2.2 Gaps against the brief (the SaaS layer)

Everything in the **Platform** table is `NONE`. The largest by effort: subscription billing with dunning; RBAC with custom roles and branch scope; the notification engine; multi-branch; online member payments with per-gym gateway accounts; two native apps.

### 2.3 Gaps against competitors (baseline expected by buyers)

| Baseline | Gap | Plan |
|---|---|---|
| Online payments, GST invoices, UPI | Missing | P1 |
| Check-in | Missing | P1 (QR); biometric deferred |
| Freeze | Missing | P1 |
| Staff roles | Missing | P1 / P2 |
| Reports with export | Thin | P1 / P2 |
| Classes, PT sessions | Missing | P3 |
| Lead pipeline, POS, payroll | Missing | Out of scope; revisit after 10 paying gyms |
| Biometric attendance (India) | Missing | Out of scope; sales objection to prepare for |

### 2.4 Gaps in the Figma reference

The Figma Make file covers **12 owner-console screens** (login, Business, Members, Client performance, Trainer performance, Trainers, Fee plans, Gym profile, Facilities, Diets, Workouts, My profile). It is a dark re-skin of the MVP's owner console. Not designed anywhere:

| Missing design | Needed for |
|---|---|
| Super Admin console (all screens) | Phase 3 |
| Sign-up, onboarding wizard, plan selection, checkout, billing | Phase 4 |
| Roles and permissions editor, staff invite | Phase 5 |
| Branch switcher and branch management | Phase 5 |
| Member detail (Plan / Progress / Membership tabs exist in MVP, not seen in Figma) | Phase 5 |
| Payments list, receipt, refund, expenses | Phase 6 |
| Check-in desk, QR poster | Phase 6 |
| Freeze and cancel flows | Phase 6 |
| Notification centre, templates, broadcast composer | Phase 9 |
| Reports and export | Phase 11 |
| **All mobile screens** (member app, trainer app) in the new visual language | Phases 7, 8 |
| Marketing website | Phase 10 |
| Light theme of the new visual language | Phase 1 |
| Empty, loading, error and offline states | Phase 1 |

Design is therefore a critical-path dependency, not a finished input (R-06).
