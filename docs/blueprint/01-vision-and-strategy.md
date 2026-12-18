# 01 · Product vision and strategy

Deliverable 1.

## 1. Vision

**Fitcheq is the gym platform that makes sure every member knows what to eat and what to train today, every trainer knows who to chase, and every owner knows who is about to leave and who has not paid.**

Other gym software manages the gym's money and schedule. Fitcheq manages the member's result, and runs the gym's money and operations around it.

## 2. Where the product stands (evidence)

| Fact | Source |
|---|---|
| Version 2 is live for one gym (Prozone, Dindigul) with three roles and ~30 working requirements | BRD |
| Real usage is 1 trainer and 3 members added in trial; last activity 8 to 10 Dec 2026 | BRD p.2 |
| The trial go/no-go is undecided | BRD p.9 |
| The MVP is an Expo app on Supabase in a separate repository; it has no server | [04](04-workspace-audit-and-tech-stack.md) §3 |
| This workspace is five empty scaffolds (NestJS, Vue ×2, Flutter ×2) | [04](04-workspace-audit-and-tech-stack.md) §2 |
| A Figma Make prototype restyles the owner console in a dark theme with a gold accent | [11](11-ux-research-and-design-system.md) §1 |
| A price model is already published on the MVP sales page | [08](08-subscription-and-billing.md) §2 |

**Strategic reading.** The product idea is proven to work technically but not yet commercially: one trial gym, low engagement, no decision. The brief asks for a full SaaS platform. Building the platform before learning why Prozone's members stopped marking meals is the main product risk (R-01 in [14](14-risks-roadmap-testing.md)). The roadmap therefore gets the core loop onto native apps with push reminders early, because missing reminders and a web-only app are the most likely reasons for the drop-off, and that hypothesis is cheap to test.

## 3. Target customer

| Segment | Fit | Why |
|---|---|---|
| **Independent gyms in Tamil Nadu with personal training and diet coaching, 100 to 1,500 members, 1 to 3 branches** | Primary | Matches Prozone and the sales page ("gyms with personal training and diet coaching"); WhatsApp-run; price-sensitive but pays for retention |
| Personal-training studios, 20 to 150 clients | Secondary | The core loop is the whole product for them; needs a low entry price |
| Chains and franchises (5+ branches) | Later | Need royalty billing, HQ controls, SSO. Do not design them out, do not build for them |
| Yoga, CrossFit, class-led studios | Not now | Class booking is their core; it is Fitcheq's last module |

## 4. Positioning

> For gym owners who sell results, Fitcheq is the gym management platform that puts each member's daily diet and workout in their pocket and shows the owner which trainers follow up. Unlike billing-first gym software, Fitcheq measures whether members actually follow the plan.

Three claims the product must be able to prove with its own data:
1. Members on Fitcheq follow more of their plan (adherence %).
2. Trainers on Fitcheq follow up faster (reminder within 3 days of absence).
3. Owners on Fitcheq collect more on time (overdue fees month on month).

These are the BRD's own success measures. They become the product's north-star metrics and the content of the monthly owner report.

## 5. Product principles

1. **One clear job per person per day.** (BRD.) Every home screen answers "what do I do now?" before anything else.
2. **One tap to mark.** Ticking a meal or finishing a workout never needs a network, a form or a second screen.
3. **The server refuses, not the screen.** (BRD A3.) Every permission and plan limit is enforced in the API and the database.
4. **Configurable by Super Admin, not by deployment.** Plans, prices, limits, grace periods, app versions, templates and feature flags are data.
5. **WhatsApp-first, push-second, SMS-last.** Use the channel Indian gyms already live in; spend money on messages only when free channels fail.
6. **Honest money.** Public prices, no lock-in, free export, GST-correct invoices.
7. **One design language.** Tokens defined once and generated for web and Flutter.
8. **Health data is borrowed.** Consent before collection, export and deletion on request, retention with an end date.

## 6. Business model

Recurring SaaS subscription paid by the gym, priced by **active-member band**, with billing-cycle discounts, an extra-branch multiplier and optional add-ons (white-label app, WhatsApp API usage at cost). Members never pay Fitcheq. Member fees paid online go to the gym's own payment gateway account; Fitcheq does not hold gym money. Full specification in [08](08-subscription-and-billing.md).

## 7. Scope by horizon

| Horizon | Outcome | Contains |
|---|---|---|
| **H1: Parity on the new platform** | Prozone runs on the new stack with nothing lost | Foundation, auth, RBAC, gym console at MVP parity, member and trainer apps at MVP parity, push |
| **H2: Sellable SaaS** | A second gym can sign up, pay and be supported without an engineer | Super Admin, onboarding, SaaS billing, app version control, online member payments, receipts, QR check-in, freeze, notifications engine, website |
| **H3: Operational breadth** | Parity with Indian competitors on admin features | Multi-branch, granular staff roles, expenses, assessments and measurements, equipment maintenance, offers, reports and exports |
| **H4: Expansion** | New segments | Classes and PT sessions, white-label apps, biometric integrations, lead pipeline |

Explicitly out of scope for this blueprint: payroll, stock and retail POS, accounting ledgers (BRD excludes them and the brief does not ask), consumer marketplace, door hardware.

## 8. Success metrics

| Metric | Definition | Target | Source |
|---|---|---|---|
| Plans ready | Active clients with meals planned for the next 3 days | 90% | BRD (proposed) |
| Workout marking | Planned workouts marked done or skipped | 70% | BRD (proposed) |
| Follow-up speed | Clients away ≥3 days reminded within 3 days | 80% | BRD (proposed) |
| Collections | Fees overdue at month end | Lower than previous month | BRD (proposed) |
| Member weekly active rate | Members with ≥1 mark in the last 7 days ÷ active members | To be set after 60 days of app data | Proposed |
| Trial conversion | Gyms paying within 14 days of trial end | To be set | Proposed |
| Gym churn | Subscriptions cancelled or expired ÷ active, per month | To be set | Proposed |
| Time to first value | Sign-up to first member plan published | < 1 day | Proposed |

Targets marked "to be set" are deliberately not invented here; they need a baseline first.
