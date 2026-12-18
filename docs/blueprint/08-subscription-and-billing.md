# 08 · SaaS subscription and billing specification

Deliverable 11. Covers how **gyms pay Fitcheq**. How members pay gyms is module M09 in [13](13-module-specifications.md); §8 here covers only where the two meet.

Principle: **every number in this document is a Super Admin setting.** Values shown are either evidence from the MVP sales page or marked *default (proposed)*. No price is decided here.

## 1. Research summary

| Finding | Source | Effect on design |
|---|---|---|
| Three levers in the market: features, active-member count, payment margin | [03](03-competitor-research.md) | Use active-member bands; avoid gating core features by tier |
| Indian competitors: ₹500 to ₹2,500 a month, unlimited members | [03](03-competitor-research.md) §3 | Entry band must be credible against these, or the coaching value must be obvious in the trial |
| Opaque pricing, lock-in and paid export are top complaints | [03](03-competitor-research.md) | Public calculator, no lock-in, free export |
| Razorpay Subscriptions: plan + subscription; trial via future start; upfront amount as add-on; states created → authenticated → active → pending → halted → cancelled / completed / expired / paused | Razorpay docs | Map provider states onto Fitcheq's own state machine; never expose provider states to users |
| Razorpay retries a failed charge on T+1, T+2, T+3, then halts; while halted, invoices keep generating but are not auto-charged | Razorpay docs | Fitcheq owns dunning beyond day 3 |
| RBI e-mandate framework (21 Apr 2026): no extra authentication up to ₹15,000 per recurring debit; pre-debit notice ≥24 h; customer can cancel the mandate | RBI | Monthly plans mostly fit under the cap; **annual prepay usually will not auto-debit** and needs a pay-link renewal flow |
| A UPI or e-mandate payer can only switch to card on recovery | Razorpay docs | Offer "pay this invoice by link" as the universal recovery path |
| Razorpay fees: 2% domestic; subscriptions on cards 0.9% + platform fee; UPI subscriptions priced on request; +18% GST on fees | Razorpay pricing | Budget ~2 to 3% of SaaS revenue; confirm the UPI Autopay rate in writing |
| SaaS to Indian businesses: GST 18% | Secondary source | Prices shown ex-GST with GST line on invoice; confirm SAC code with a CA (Q-10) |
| Stripe is invite-only in India | Stripe support | Not an option at launch |

## 2. Existing commercial model (evidence, MVP sales page)

- "One setup fee, then a monthly plan by number of active members. Pay for longer, pay less. Prices before 18% GST."
- Active-member slider: 20, 300, 500, 1,000, 1,500, 2,000.
- Cycle discounts: quarterly −5%, half-yearly −10%, annual −20%.
- "Pay each invoice 7 days early": another 3% off.
- Extra branches: 60% of the plan price each; members can train at any branch.
- White-label app: ₹1,49,999 one-time + ₹14,999 a month, up to 1,500 active members; app-store fees paid by the gym.
- WhatsApp messages billed at Meta's rate; in-app notifications free.
- Online payments go through the gym's own gateway account at the gateway's fees.
- No lock-in: cancel monthly plans with 30 days' notice; data exported to Excel.
- "Free for members."

The standard plan's per-band prices are computed in the page's script and were not extracted. They and the setup fee must be confirmed (Q-09). The specification below can represent this model exactly.

## 3. Configurable catalogue

```
Plan            name, description, public?, sort order, status (draft / live / retired)
 ├─ Price       per billing cycle: MONTHLY | QUARTERLY | HALF_YEARLY | ANNUAL | CUSTOM(n months)
 │              amount in paise, currency, cycle discount %, setup fee
 ├─ Pricing mode  FLAT | BANDED (by active members) | PER_UNIT
 │    └─ Bands  from–to active members → amount
 ├─ Limits      max active members, max branches, max staff, max trainers,
 │              storage MB, WhatsApp-API messages included, SMS included
 ├─ Features    set of feature keys switched on (see §7)
 ├─ Trial       days, card/mandate required?, member cap during trial
 └─ Add-ons     extra branch (% of plan or fixed), white-label app, message packs
Coupon          code, % or amount, applies to plans/cycles, redemption limit, validity
Policy (global, overridable per plan or per tenant)
                grace days, retry schedule, reminder schedule, suspension → cancellation days,
                data-retention days after cancellation, early-payment discount %, proration on/off
```

Rules:
1. **Plans are versioned.** Editing a live plan creates a new version; existing subscriptions keep their version until renewal or migration ("grandfathering"). A Super Admin can bulk-migrate with notice.
2. **Custom deals are data, not code:** a private plan visible to one tenant, or per-tenant overrides of limits and price.
3. **"Active member"** needs one definition used everywhere. Proposed: a member with a membership in `ACTIVE`, `DUE_SOON`, `OVERDUE` (within lapse days) or `FROZEN` state on the measuring day. Frozen counting is debatable (Q-09).
4. Banded plans are measured at each renewal: the band for the coming period is set by the peak active-member count in the period just ended. Crossing a band mid-period triggers a notice, not an immediate charge (default, proposed).

## 4. Subscription lifecycle

```mermaid
stateDiagram-v2
  [*] --> PENDING_APPROVAL: sign-up (manual approval mode)
  [*] --> TRIALING: sign-up (auto-approve)
  PENDING_APPROVAL --> TRIALING: approved
  PENDING_APPROVAL --> CLOSED: rejected
  TRIALING --> ACTIVE: first payment
  TRIALING --> TRIAL_EXPIRED: trial end, no payment
  TRIAL_EXPIRED --> ACTIVE: pays
  TRIAL_EXPIRED --> CLOSED: not reactivated within retention days
  ACTIVE --> PAST_DUE: renewal payment fails or invoice unpaid at due date
  PAST_DUE --> ACTIVE: paid
  PAST_DUE --> GRACE: automatic retries exhausted
  GRACE --> ACTIVE: paid
  GRACE --> SUSPENDED: grace period ends
  ACTIVE --> SUSPENDED: Super Admin suspends (policy breach)
  SUSPENDED --> ACTIVE: paid or reinstated
  SUSPENDED --> CANCELLED: suspended longer than limit
  ACTIVE --> CANCEL_SCHEDULED: owner cancels
  CANCEL_SCHEDULED --> ACTIVE: owner resumes
  CANCEL_SCHEDULED --> CANCELLED: period ends
  CANCELLED --> ACTIVE: reactivates within retention days
  CANCELLED --> CLOSED: retention days pass, data deleted
  CLOSED --> [*]
```

## 5. How each state affects access

Design choice: **a gym's unpaid bill should stop the gym's staff, not punish its members.** Members keep seeing the plan they already have; they stop getting new ones because trainers are read-only. This keeps pressure on the owner without destroying the members' habit, which is what the gym is paying to protect. It needs sign-off (Q-09).

| State | Owner | Other staff | Trainer app | Member app | Automated messages | Data |
|---|---|---|---|---|---|---|
| PENDING_APPROVAL | Setup only; cannot invite | – | – | – | Off | Kept |
| TRIALING | Full, within trial limits | Full | Full | Full | Push and in-app only; no WhatsApp API or bulk | Kept |
| ACTIVE | Full | Full | Full | Full | All | Kept |
| CANCEL_SCHEDULED | Full + "ends on" banner | Full | Full | Full | All | Kept |
| PAST_DUE | Full + banner | Full | Full | Full | All | Kept |
| GRACE | Full + blocking reminder at each sign-in | Full + banner | Full + banner | Full | All except promotional | Kept |
| TRIAL_EXPIRED | Read-only + billing + export | Read-only | Read-only | Existing plans visible; marking works; no payments | Off | Kept |
| SUSPENDED | Read-only + billing + export | Blocked with message | Read-only | Existing plans visible; marking works; banner "contact your gym" | Off | Kept |
| CANCELLED | Billing + export only | Blocked | Blocked | Blocked with message; own data export | Off | Kept for retention days |
| CLOSED | – | – | – | – | – | Deleted; invoices kept for tax |

## 6. Billing operations

### 6.1 Renewal and dunning timeline (defaults proposed; all configurable)

| Day | Event |
|---|---|
| −7 | Renewal reminder to owner (email, WhatsApp, in-app). Early-payment discount window opens if enabled |
| −3 | Second reminder for pay-link subscriptions |
| −1 | Pre-debit notice for mandate subscriptions (issuer sends its own, ≥24 h) |
| 0 | Invoice issued. Auto-debit attempted, or pay link sent. Failure → `PAST_DUE` |
| +1, +2, +3 | Provider retries (Razorpay schedule). Each failure: notify owner with a pay link |
| +3 | Retries exhausted → `GRACE` |
| +3 to +10 | Grace: daily in-app banner, reminders on +5, +8, +10 |
| +10 | → `SUSPENDED` |
| +10 to +40 | Weekly reminder; reactivation is one click after payment |
| +40 | → `CANCELLED`. Export reminder. Retention countdown starts |
| +40 +90 | → `CLOSED`, data deleted |

### 6.2 Payment methods
1. **Mandate (card, UPI Autopay, e-mandate)** for cycles whose charge is ≤ ₹15,000: hands-off renewals.
2. **Pay link** (UPI, card, net banking) for larger charges and as the universal recovery method.
3. **Offline** (bank transfer, cheque): Platform Finance records the payment against the invoice. Needed for larger gyms.

### 6.3 Changes mid-cycle
| Action | Rule (default, proposed) |
|---|---|
| Upgrade plan or add branch | Immediate. Charge the prorated difference for the remaining days now, or add it to the next invoice (setting) |
| Downgrade | Takes effect at next renewal. Blocked if current usage exceeds the new plan's limits; the screen lists what to reduce |
| Change cycle | At next renewal |
| Cancel | At period end; no refund for the unused part unless Super Admin issues one |
| Reactivate after cancel | New period starts on payment day; data restored if within retention |
| Pause (seasonal closure) | Not offered by default; Super Admin can extend the period manually |

### 6.4 Invoices
- Sequential number per financial year, unique, ≤16 characters; Fitcheq's GSTIN; customer name, address, GSTIN if supplied; SAC code; taxable value; CGST+SGST or IGST by place of supply; total; payment status.
- Immutable once issued. Corrections by credit note.
- PDF stored; emailed; downloadable by Owner and Accountant.
- E-invoicing (IRN) becomes mandatory only when Fitcheq's turnover crosses ₹5 crore; design the invoice table so an IRN and QR can be attached later.
- Tax rate, SAC and place-of-supply logic are settings and must be confirmed by a chartered accountant (Q-10).

### 6.5 Webhooks and reconciliation
- Verify the signature on the raw body. Store every event with its provider id; processing is idempotent and tolerant of out-of-order delivery.
- A daily reconciliation job compares provider records with local invoices and flags mismatches to Platform Finance.
- Provider outage must not change subscription state: state transitions caused by "no payment" wait for a successful status check.

## 7. Limits and feature entitlements

**Limits** (hard numbers): active members, branches, staff, trainers, storage, included messages.
**Features** (keys): `online_payments`, `qr_checkin`, `freeze`, `offers`, `expenses`, `assessments`, `broadcast`, `whatsapp_api`, `custom_roles`, `multi_branch`, `classes`, `pt_sessions`, `reports_advanced`, `export`, `branding`, `white_label`, `api_access`.

Enforcement rules:
1. Checked in the API on every write; the admin panel reads the same entitlements to show upgrade prompts instead of dead buttons.
2. **Soft limit at 100%, hard limit at a configurable overshoot** (default 110%, proposed) for members: a gym is never blocked from registering the member standing at the desk, but is told an upgrade applies at renewal.
3. Core coaching (plans, marking, progress, follow-up score) is in **every** plan. It is the product; gating it would undo the positioning.
4. Entitlements are cached per tenant and invalidated on any subscription change.

## 8. Where SaaS billing meets member payments

- Fitcheq is merchant of record for SaaS fees only.
- For member fees each gym connects **its own** gateway account (Razorpay partner OAuth). Money settles directly to the gym. Fitcheq never holds it.
- Razorpay Route (splitting payments via Fitcheq's account) is **not recommended at launch**: it needs domestic turnover above ₹40 lakh and makes Fitcheq part of the gyms' money flow.
- Becoming a Razorpay Technology Partner is a prerequisite with its own approval lead time (R-09).
- Gym services to members are reported at 5% GST without input credit since 22 Sep 2025 (secondary sources). The member-invoice tax rate must be a per-gym setting; many small gyms are below the registration threshold and issue receipts without GST.

## 9. Super Admin screens

Plans list and editor (with version history and "who is on this version") · Coupons · Billing policy · Subscriptions list (filter by state, plan, renewal date) · Subscription detail (timeline, invoices, payments, usage against limits, manual actions: extend trial, extend grace, change plan, apply credit, suspend, reinstate, cancel) · Invoices and payments · Reconciliation exceptions · Revenue dashboard (MRR, new, expansion, contraction, churned, trial conversion, dunning recovery rate).

## 10. Acceptance criteria

1. A Super Admin can create a plan with bands, limits, features, a trial and three cycles, publish it, and see it on the website pricing page without a deployment.
2. A tenant can pass through every transition in §4 in a test environment with a simulated clock.
3. Replaying any webhook twice changes nothing the second time.
4. In `SUSPENDED`, a staff write returns a specific error code and the member app still shows today's plan.
5. A downgrade that would exceed limits is refused with the exact overage listed.
6. Every state change, manual override and price change is in the audit log with actor and reason.
7. Invoices are sequential with no gaps under concurrent issuance.
8. Changing a plan's price does not change any existing subscription's next invoice until migration.
