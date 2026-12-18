# Fitcheq product blueprint

> **Build status (18 Dec 2026).** After the research phase the owner asked for the Super Admin panel to be built.
> It now exists: `backend/` (NestJS + Drizzle on Postgres, schema `fitcheq`) and `Adminpanel/` (Vue). It covers
> platform sign-in with three admin roles, gym onboarding and approval, subscriptions and invoices, plans,
> platform settings, mobile-app version control, admin users and an audit log. The gym-level API now exists too (members, trainers,
> fees, diet and workout plans, daily marks, follow-up, member self-service; see `backend/README.md`). Everything else
> (member and trainer apps, payment collection, notifications, marketing site) is still a plan.
> See `backend/README.md` for how to run it.

Research and planning package for Fitcheq as a multi-tenant gym management SaaS.
Prepared 18 Dec 2026. **The research itself changed no code.** Application code was added afterwards, only for the Super Admin panel (see the build status above).

## Read this first: five findings that change the plan

1. **The BRD and the brief describe different products.** The BRD documents version 2 of a single-gym coaching app (owner, trainer, member) that is live on trial with one gym. It explicitly excludes online payments, store apps, push, automatic WhatsApp, in-app gym creation, multi-branch and class booking. The brief asks for all of those plus a Super Admin SaaS layer. This blueprint treats the BRD as the baseline and the brief as version 3 scope, and tags every requirement with its source. → [02](02-brd-analysis-and-traceability.md)
2. **A working MVP exists, but not in this workspace.** It is a React Native (Expo) app talking directly to Supabase, in a separate public repository, with about 30 live requirements and a serious test suite. The five folders here are untouched scaffolds (NestJS, Vue ×2, Flutter ×2). Building here is a rewrite. → [04](04-workspace-audit-and-tech-stack.md)
3. **The product idea is the differentiator; usage is the risk.** No competitor reviewed is built around daily diet-and-workout adherence with a trainer follow-up score. But the trial has 3 real members and activity stopped around 8 Dec. The roadmap gets native apps with push reminders to the trial gym before building breadth. → [01](01-vision-and-strategy.md), [03](03-competitor-research.md), [14](14-risks-roadmap-testing.md)
4. **Design covers a fraction of what is needed.** The Figma file is 12 owner-console screens in a dark, gold theme. There is no design for Super Admin, either mobile app, the website or a light theme. → [11](11-ux-research-and-design-system.md), [05](05-feature-matrix-and-gap-analysis.md) §2.4
5. **Several things have lead times outside engineering**: payment-partner approval, SMS registration, WhatsApp verification, store accounts, legal and tax review. Start them first. → [14](14-risks-roadmap-testing.md) Phase 0

There are **30 open questions**; six block the start. → [16](16-open-questions.md)

## Evidence base

| Source | How it was examined | Limits |
|---|---|---|
| BRD (PDF, 9 pages, 17 Dec 2026) | Read in full | – |
| Figma Make file | Walked through as a running prototype in a browser (12 screens) | The Figma connector was refused access, so layers and variables were not readable; colours sampled from screenshots |
| MVP staging site | Explored in its built-in sample-data preview mode for owner and member | No sign-in was performed |
| MVP repository (public, named in the BRD) | File tree, READMEs, schema contract, design tokens, navigation, sales page read | Read-only; not cloned into the workspace |
| Workspace (5 folders) | Every non-generated file listed; configs and sources read; `.env` keys viewed with values redacted | Nothing run or installed |
| Competitors | Vendor pricing and feature pages, help centres, for 6 global and 8 Indian products | Review sites blocked; ratings from search summaries; features not hands-on tested |
| Technical and regulatory | Official docs: Razorpay, RBI, Meta, TRAI, Firebase, Apple, Google, Supabase, NestJS, Drizzle; DPDP Rules | Some figures from secondary sources, marked where used; not legal or tax advice |

## The 24 deliverables

| # | Deliverable | Where |
|---|---|---|
| 1 | Product vision and strategy | [01-vision-and-strategy.md](01-vision-and-strategy.md) |
| 2 | Attached requirement document analysis | [02-brd-analysis-and-traceability.md](02-brd-analysis-and-traceability.md) §1–5 |
| 3 | Requirement traceability matrix | [02-brd-analysis-and-traceability.md](02-brd-analysis-and-traceability.md) §6 |
| 4 | Competitor research report | [03-competitor-research.md](03-competitor-research.md) |
| 5 | Existing workspace audit | [04-workspace-audit-and-tech-stack.md](04-workspace-audit-and-tech-stack.md) §1–3 |
| 6 | Technology stack assessment | [04-workspace-audit-and-tech-stack.md](04-workspace-audit-and-tech-stack.md) §4–6 |
| 7 | Complete product feature matrix | [05-feature-matrix-and-gap-analysis.md](05-feature-matrix-and-gap-analysis.md) §1 |
| 8 | User roles and permissions matrix | [06-roles-and-permissions.md](06-roles-and-permissions.md) |
| 9 | Business workflow diagrams | [07-workflows.md](07-workflows.md) |
| 10 | Gym onboarding workflow | [07-workflows.md](07-workflows.md) §2 |
| 11 | Subscription and billing specification | [08-subscription-and-billing.md](08-subscription-and-billing.md) |
| 12 | Mobile application management specification | [09-mobile-app-management.md](09-mobile-app-management.md) |
| 13 | Notification architecture | [10-notifications.md](10-notifications.md) |
| 14 | UI/UX research report | [11-ux-research-and-design-system.md](11-ux-research-and-design-system.md) §1–3 |
| 15 | Centralised design system | [11-ux-research-and-design-system.md](11-ux-research-and-design-system.md) §5–9 |
| 16 | Final colour palette | [11-ux-research-and-design-system.md](11-ux-research-and-design-system.md) §4 |
| 17 | System architecture diagram | [12-architecture-data-api-security.md](12-architecture-data-api-security.md) §1–2 |
| 18 | Database ER diagram | [12-architecture-data-api-security.md](12-architecture-data-api-security.md) §3 |
| 19 | API requirements | [12-architecture-data-api-security.md](12-architecture-data-api-security.md) §6 |
| 20 | Security architecture | [12-architecture-data-api-security.md](12-architecture-data-api-security.md) §4, §8 |
| 21 | Feature gap analysis | [05-feature-matrix-and-gap-analysis.md](05-feature-matrix-and-gap-analysis.md) §2 |
| 22 | Technical risk assessment | [14-risks-roadmap-testing.md](14-risks-roadmap-testing.md) §1 |
| 23 | Development roadmap | [14-risks-roadmap-testing.md](14-risks-roadmap-testing.md) §2 |
| 24 | Testing and production readiness strategy | [14-risks-roadmap-testing.md](14-risks-roadmap-testing.md) §3–4 |
| + | Per-module specifications (20 modules) | [13-module-specifications.md](13-module-specifications.md) |
| + | Marketing website strategy | [15-marketing-website.md](15-marketing-website.md) |
| + | Open questions | [16-open-questions.md](16-open-questions.md) |

## How the five project areas fit together

| Area | Folder today | Becomes | Talks to |
|---|---|---|---|
| Backend | `backend/` (NestJS starter) | The only door to data: API + workers | Postgres, Redis, storage, payment, messaging providers |
| Admin panel | `Adminpanel/` (Vue starter) | One web app with two shells: gym console and Super Admin | API |
| Marketing site | `ladningpage/` (Vue starter) | Pre-rendered site; pricing from the plan API; sign-up and leads | API (public endpoints) |
| Member app | `member_mobile/` (wrong project inside) | Flutter app: daily plan, marking, progress, membership, check-in | API, push |
| Trainer app | `trainer_mobile/` (Flutter starter) | Flutter app: plan, follow up, log | API, push |

Shared across all: one design-token package, one OpenAPI contract with generated clients, one permission catalogue, one glossary.

## Conventions used in these documents

**Source tags.** `BRD` stated in the BRD · `BRIEF` stated only in the project brief · `RSCH` proposed from research, needs approval.
**Status.** `LIVE` works in the MVP · `PART` partly · `NONE` does not exist · everything in this workspace is new.
**Priority.** P0 MVP parity · P1 needed to sell to a second gym · P2 breadth · P3 expansion.
**IDs.** `A/O/T/M/Q n` BRD requirements · `S n` brief-only requirements · `M nn` modules · `ADR-n` architecture decisions · `R-nn` risks · `Q-nn` open questions · `W-n` workspace findings · `D-n` BRD discrepancies.

## Glossary (use these words in every screen, API and document)

| Term | Meaning |
|---|---|
| Tenant / gym | One gym business; the unit that subscribes and is isolated |
| Branch | A location of a gym |
| Owner | The person who holds the gym's subscription |
| Member / client | A person who trains at the gym. "Client" is the same person from a trainer's point of view |
| Fee plan / membership plan | What a gym sells its members |
| SaaS plan | What Fitcheq sells a gym |
| Membership | One purchase of a fee plan by a member, with its dates and state |
| Paid until | The date a membership is paid up to |
| Due soon / overdue | Paid-until within 7 days / passed |
| Plan (daily) | A member's meals and workout for a date |
| Mark | A member's record that a meal was had or skipped, or a workout done or skipped |
| Away | No workout marked done for 3 or more days |
| On track / needs attention / at risk / getting started | Client statuses defined in the BRD |
| Follow-up score | Trainer score from 0 to 100 defined in the BRD |
| Active member | The count SaaS pricing is based on (definition open: Q-09) |
| Entitlement | A limit or feature a tenant's SaaS plan grants |

## What happens next

1. Review this package and answer the blocking questions in [16](16-open-questions.md) §A and §B.
2. Run Phase 0 in [14](14-risks-roadmap-testing.md): decisions, design system in the design tool, external applications.
3. Only then start Phase 1.
