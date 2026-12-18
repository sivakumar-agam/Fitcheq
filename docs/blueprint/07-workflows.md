# 07 · Business workflow diagrams and gym onboarding workflow

Deliverables 9 and 10. Diagrams are Mermaid; they render on GitHub and in most Markdown viewers.

## 1. The core daily loop (from the BRD, unchanged)

```mermaid
flowchart LR
  subgraph Owner
    O1[Sets up the gym:<br/>trainers, members,<br/>plans, hours]
    O2[Reviews the business:<br/>fees, trainer scores,<br/>members at risk]
  end
  subgraph Trainer
    T1[Plans each client:<br/>meals and workout by day]
    T2[Follows up:<br/>who is away,<br/>how each client is doing]
  end
  subgraph Member
    M1[Follows the plan:<br/>ticks meals, marks workout,<br/>logs weight]
  end
  O1 --> T1 -->|daily plan| M1 -->|ticks and marks| T2 --> O2
  T2 -->|reminder| M1
```

What v3 adds to the loop without changing it: a morning push with today's plan, an evening nudge if nothing is marked, offline marking, and QR check-in as a second attendance signal.

## 2. Gym onboarding (deliverable 10)

Today a platform operator creates each gym from the command line. Target: self-service with a safety check.

```mermaid
flowchart TD
  A[Visitor on website] --> B{Start trial<br/>or book demo?}
  B -->|Demo| B1[Demo request form] --> B2[Lead in Super Admin<br/>sales follows up] --> C
  B -->|Start trial| C[Sign-up: owner name, mobile,<br/>gym name, city]
  C --> D[Verify mobile by OTP]
  D --> E[Accept terms and<br/>data-processing terms]
  E --> F[Tenant created: status TRIALING<br/>trial plan + trial end date]
  F --> G{Approval mode<br/>Super Admin setting}
  G -->|Auto-approve| I
  G -->|Manual| H[Pending review:<br/>owner can set up,<br/>cannot invite members] --> H1{Approve?}
  H1 -->|Reject with reason| H2[Tenant closed, owner notified]
  H1 -->|Approve| I[Setup checklist]
  I --> I1[1 Gym profile, logo, hours]
  I1 --> I2[2 First branch]
  I2 --> I3[3 Membership plans]
  I3 --> I4[4 Invite trainers and staff]
  I4 --> I5[5 Add or import members]
  I5 --> I6[6 Connect payment gateway - optional]
  I6 --> I7[7 Print QR check-in poster - optional]
  I7 --> J[First member plan published<br/>= activation event]
  J --> K{Trial ending}
  K -->|Chooses plan and pays| L[ACTIVE]
  K -->|No payment| M[Trial expired: read-only,<br/>see subscription lifecycle]
```

**Business rules**
1. One mobile number = one user. If the number already exists, the person signs in and adds a gym instead of creating a second account.
2. Approval mode (`auto` / `manual`) is a Super Admin setting. Recommended default: `auto` with post-hoc review, because a manual gate adds days to a trial that lasts days. Fraud control comes from OTP verification, a cap on members during trial and a block on WhatsApp API or bulk messaging until the first payment.
3. Trial length, trial member cap and which plan a trial mirrors are Super Admin settings (default values are open: Q-09).
4. The setup checklist is advisory, not blocking, except step 1 (gym name and hours) and step 3 (at least one plan) before a member can be added.
5. Member import accepts a spreadsheet with name, mobile, plan, paid-until date and trainer. Rows are validated and previewed; nothing is saved until confirmed; a failed row never blocks the rest.
6. Invited people get an SMS or WhatsApp link; opening it verifies the number by OTP and lets them set a password. No passwords are sent in messages (replaces the MVP's "share a login message").
7. Operator-assisted onboarding stays available: Super Admin can create a tenant on a gym's behalf and hand it over.

**Acceptance criteria**
- A new owner can go from the website to a published member plan without contacting Fitcheq.
- Median time from sign-up to first plan published is measurable in platform analytics.
- A rejected or abandoned tenant leaves no orphan logins.
- Every onboarding step failure is reversible (the MVP's onboarding script already undoes partial steps; keep that property).

## 3. Member lifecycle

```mermaid
stateDiagram-v2
  [*] --> Invited: staff adds member
  Invited --> Active: accepts invite, consent given, membership started
  Active --> DueSoon: paid-until within 7 days
  DueSoon --> Active: renews
  DueSoon --> Overdue: paid-until passed
  Overdue --> Active: pays
  Active --> Frozen: freeze approved
  Frozen --> Active: unfreeze / freeze end date (paid-until extended by frozen days)
  Overdue --> Lapsed: overdue > gym's lapse days
  Active --> Cancelled: cancellation effective
  Lapsed --> Active: rejoins
  Cancelled --> Active: rejoins
  Lapsed --> Archived: retention period ends
  Cancelled --> Archived: retention period ends
  Archived --> [*]: personal data erased, financial records kept anonymised
```
"Due soon" (7 days) and "Overdue" are BRD rules. Freeze, lapse and archive are new. Lapse days and retention period are gym settings with platform defaults (Q-06).

## 4. Membership sale and renewal

```mermaid
sequenceDiagram
  actor Staff as Receptionist / Owner
  actor Member
  participant Console as Gym console
  participant API
  participant PG as Gym's payment gateway
  Staff->>Console: Select member, plan, start date, offer
  Console->>API: Create membership (pending payment)
  alt Paid at the desk (cash / UPI / card)
    Staff->>Console: Record payment: amount, method, reference
    Console->>API: Record payment
  else Pay online
    API->>PG: Create payment link / order
    API-->>Member: Link by WhatsApp / push
    Member->>PG: Pays
    PG-->>API: Webhook: payment captured
  end
  API->>API: Membership ACTIVE, paid-until extended,<br/>receipt numbered and generated
  API-->>Member: Receipt (in app, WhatsApp / email)
  API-->>Console: Business overview updated
```
Rule kept from the BRD: a recorded payment extends the paid-until date (O6). New: every payment produces a numbered receipt; voiding needs a reason and permission and reverses the date extension.

## 5. Freeze and cancellation

```mermaid
flowchart TD
  A[Member requests freeze in app<br/>or staff starts it] --> B{Plan allows freeze?<br/>days left in allowance?}
  B -->|No| X[Refused with reason]
  B -->|Yes| C{Needs approval?<br/>gym setting}
  C -->|Yes| D[Request queue] --> E{Approve?}
  E -->|No| X
  C -->|No| F
  E -->|Yes| F[FROZEN from start date]
  F --> G[Reminders and at-risk status paused;<br/>check-in shows Frozen]
  G --> H[Unfreeze on end date or on request]
  H --> I[Paid-until extended by days frozen]
```
Cancellation follows the same request → approve pattern with a reason, an effective date and an optional refund handled as a separate, permissioned action.

## 6. QR check-in

```mermaid
sequenceDiagram
  actor Member
  participant App as Member app
  participant API
  participant Desk as Front-desk screen
  Note over Desk: Branch shows a QR code that<br/>rotates every 30 s (or a printed static code<br/>plus location check: gym setting)
  Member->>App: Scan
  App->>API: check-in (branch token, device time)
  API->>API: Validate token, membership state,<br/>branch access, duplicate within window
  alt Active
    API-->>App: Welcome + today's workout
    API-->>Desk: Green: name, photo, plan
  else Due soon / overdue within gym's tolerance
    API-->>App: Checked in + "fee due" notice
    API-->>Desk: Amber: collect fee
  else Expired / frozen / cancelled
    API-->>App: Not checked in + reason
    API-->>Desk: Red: see front desk
  end
```
Attendance rule after this change: a member "came" on a day with a check-in **or** a workout marked done. Whether check-in replaces or supplements the BRD rule is Q-07.

## 7. Trainer follow-up

```mermaid
flowchart LR
  A[Nightly job computes per client:<br/>last seen, % workouts, % meals, status] --> B[Trainer Today:<br/>away list, missing plans, score]
  B --> C{Client away ≥ 3 days?}
  C -->|Yes| D[Trainer taps Remind]
  D --> E[Push sent + in-app notice saved;<br/>WhatsApp opens with editable text]
  E --> F[Reminder logged → counts towards<br/>'reminded within 3 days' 25%]
  B --> G{Plans missing for next 3 days?}
  G -->|Yes| H[Plan / copy day / apply template] --> I[Counts towards 'plans ready' 35%]
```

## 8. Gym subscription (SaaS) and dunning

State diagram and rules are in [08](08-subscription-and-billing.md) §4. Summary flow:

```mermaid
flowchart LR
  T[Trial] -->|pays| A[Active]
  T -->|trial ends unpaid| E[Expired: read-only]
  A -->|renewal charge fails| P[Past due: retries + reminders]
  P -->|paid| A
  P -->|retries exhausted| G[Grace: full access, banner]
  G -->|paid| A
  G -->|grace ends| S[Suspended: staff read-only,<br/>members keep plans]
  S -->|paid| A
  S -->|suspended > N days| C[Cancelled → data export window → deletion]
```

## 9. Notification dispatch

```mermaid
flowchart TD
  A[Event or schedule:<br/>fee due, away 3 days, plan published,<br/>app update, broadcast] --> B[Resolve audience and template]
  B --> C[Per recipient: check consent,<br/>preferences, quiet hours, frequency cap]
  C --> D[Choose channels by policy<br/>in-app always → push → WhatsApp → SMS]
  D --> E[Queue one job per channel]
  E --> F[Provider send]
  F -->|accepted| G[Log: sent → delivered → read]
  F -->|temporary failure| H[Retry with backoff] --> F
  F -->|permanent failure or retries exhausted| I[Fallback channel if policy allows] --> E
```
Detail in [10](10-notifications.md).

## 10. Data deletion request

Kept from the MVP (member or staff asks; owner sees the request and can action or ignore it) and tightened: a request that is neither actioned nor refused with a reason within the platform's deadline escalates to Super Admin. Deletion removes personal and health data and anonymises payment records, which must be kept for tax.
