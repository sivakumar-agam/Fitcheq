# 10 · Notification architecture

Deliverable 13.

## 1. Research summary

| Finding | Source | Effect on design |
|---|---|---|
| The MVP sends nothing automatically. Staff press "Remind"; WhatsApp opens with an editable message; a notice is saved in the member's app | BRD; MVP | Keep click-to-chat as the free, always-available path |
| WhatsApp Cloud API is priced per delivered message by category. India: about ₹0.86 marketing, about ₹0.115 utility / authentication (secondary sources; verify on Meta's rate card) | Meta docs; vendor pages | Meter per tenant; pass through at cost as the sales page already promises |
| Since 1 Oct 2026, utility templates inside the 24-hour window are charged again; free service messages are capped at 1,000 per number per month | Meta docs | There is no meaningfully "free" API tier. Budget every send |
| Templates need approval (up to 24 h); low quality gets them paused. Opt-in is required | Meta docs | Template registry with approval status; opt-in recorded per member |
| Messaging limit starts at 250 unique recipients per 24 h and is shared across the whole business portfolio; quality rating is portfolio-level | Meta docs | **One shared Fitcheq number pools every gym's risk.** Start with platform-owned utility templates only; marketing sends only from a gym's own number |
| SMS in India requires DLT registration of entity, header and every template; unregistered messages are not delivered | TRAI | SMS is for OTP and critical fallback only; templates are fixed, not gym-editable |
| FCM HTTP v1; iOS needs an APNs key; no per-message receipts; topics are for public broadcast, tokens for personal messages | Firebase docs | Token-based sends; own delivery log; in-app inbox is the source of truth |
| DPDP: notice, consent, withdrawal; no tracking or targeted advertising of under-18s | DPDP Rules 2025 | Promotional messages need opt-in and are off for minors |
| WhatsApp is on the cheapest tier of Indian competitors and a paid add-on globally | [03](03-competitor-research.md) | Reminders by WhatsApp are expected, not a differentiator |

## 2. Channels and their roles

| Channel | Cost | Reach | Use for | Never for |
|---|---|---|---|---|
| **In-app inbox** | Free | Only when app is opened | Everything; the permanent record | – |
| **Push** | Free | Installed app, permission granted | Daily plan, reminders, payment status, updates | Sole channel for anything critical |
| **WhatsApp click-to-chat** | Free | Anyone; needs a staff tap | Personal trainer follow-up, fee reminder | Automation |
| **WhatsApp API** | Per message | Opted-in numbers | Fee due and overdue, receipt, invite, expiry; gym promotions from the gym's own number | Unapproved or free-form text outside the service window |
| **SMS** | Per message + DLT | Any phone | OTP; last-resort fallback for payment and expiry | Promotions |
| **Email** | Near free | Staff mostly | Owner and staff: invoices, reports, billing, security alerts | Members by default (most log in by phone) |

Default policy order for members: in-app always → push → WhatsApp API (if the gym has it and the member opted in) → SMS (critical categories only).

## 3. Architecture

```mermaid
flowchart LR
  subgraph Producers
    EV[Domain events<br/>via outbox]
    SCH[Scheduler<br/>cron rules]
    MAN[Manual<br/>remind, broadcast]
  end
  EV & SCH & MAN --> ORCH[Notification orchestrator]
  ORCH --> AUD[Audience resolver<br/>segments]
  ORCH --> TPL[Template renderer<br/>locale, variables]
  ORCH --> POL[Policy: consent, preferences,<br/>quiet hours, caps, entitlement]
  POL --> Q[(Queue per channel)]
  Q --> W1[In-app writer]
  Q --> W2[Push worker → FCM / APNs]
  Q --> W3[WhatsApp worker → Cloud API / BSP]
  Q --> W4[SMS worker → DLT provider]
  Q --> W5[Email worker → SMTP / API]
  W2 & W3 & W4 & W5 --> LOG[(Delivery log)]
  PROV[Provider webhooks:<br/>delivered, read, failed] --> LOG
  LOG --> FB[Fallback decision] --> Q
```

Properties:
- Events are written to a transactional outbox in the same database transaction as the business change, so a notification is never sent for something that rolled back and never lost for something that committed.
- One notification = one row with a stable id; each channel attempt = one delivery row. Idempotency key = `(notification id, channel, recipient)`.
- Providers sit behind one interface per channel so a provider can be swapped or a second added without touching producers.
- Workers run with the platform role, and write tenant ids explicitly; all reads for a send go through the same tenant filter as the API.

## 4. Notification catalogue

Category decides consent and channels: **T** transactional (cannot be switched off, only channel-limited), **R** reminder (member can mute per type), **P** promotional (opt-in), **S** system.

### To members
| Key | Trigger | Cat | Default channels | Source |
|---|---|---|---|---|
| `member.invite` | Staff adds member | T | WhatsApp API / SMS | BRD O4 |
| `auth.otp` | Sign-in, verify, reset | T | SMS (WhatsApp authentication template optional) | RSCH |
| `plan.today` | Daily at member's set time, if a plan exists | R | Push | RSCH |
| `plan.nudge` | Evening, nothing marked today | R | Push | RSCH |
| `plan.updated` | Trainer changes today's or tomorrow's plan | R | Push, in-app | RSCH |
| `visit.missed` | Trainer or staff taps Remind (away ≥3 days) | R | Push, in-app, click-to-chat | BRD T6 |
| `visit.missed.auto` | Away ≥N days and no manual reminder | R | Push | BRIEF |
| `membership.due_soon` | Paid-until in 7, 3, 1 days | R | Push, in-app, WhatsApp API | BRD rule + BRIEF |
| `membership.overdue` | Day 1, 3, 7 after paid-until | R | Push, in-app, WhatsApp API, SMS fallback | BRD O6 |
| `payment.received` | Payment recorded or captured | T | In-app, push, WhatsApp API (receipt) | BRIEF |
| `payment.failed` | Online payment failed | T | In-app, push | BRIEF |
| `membership.frozen` / `.unfrozen` / `.cancelled` | State change | T | In-app, push | BRIEF |
| `weighin.reminder` | No weight logged in N days | R | Push | RSCH |
| `gym.event` | Event published | R | In-app, push | BRD O8 |
| `gym.message` | Gym notice | R | In-app, push | BRD O8 |
| `gym.promo` | Broadcast | P | In-app, push; WhatsApp from gym's own number | BRIEF |
| `app.update` | Optional update available | S | In-app sheet | BRIEF |
| `legal.updated` | New terms or privacy version | S | In-app, blocking if re-consent needed | RSCH |

### To trainers and staff
| Key | Trigger | Cat | Channels |
|---|---|---|---|
| `trainer.daily_brief` | Morning: away clients, plans missing for next 3 days | R | Push |
| `trainer.client_assigned` | Member assigned | T | Push, in-app |
| `trainer.score_weekly` | Weekly follow-up score | R | Push, in-app |
| `staff.freeze_request` / `.cancel_request` / `.deletion_request` | Member request | T | In-app, push |
| `staff.payment_online` | Online payment captured | T | In-app |
| `staff.equipment_fault` | Fault reported | T | In-app |

### To owners
| Key | Trigger | Cat | Channels |
|---|---|---|---|
| `owner.daily_digest` | Morning: collections, dues, at-risk, renewals | R | Push, email |
| `owner.monthly_report` | 1st of month | R | Email (PDF), in-app |
| `saas.trial_ending` | 3 and 1 days before trial end | T | Email, WhatsApp, in-app |
| `saas.renewal_due` / `.payment_failed` / `.grace` / `.suspended` / `.reactivated` | Subscription events ([08](08-subscription-and-billing.md) §6.1) | T | Email, WhatsApp, in-app, SMS on suspension |
| `saas.invoice` | Invoice issued | T | Email |
| `saas.limit_reached` | 80%, 100% of a plan limit | T | In-app, email |
| `security.new_login` / `.password_changed` | Security event | T | Email, push |

### Platform
| Key | Trigger | Audience |
|---|---|---|
| `platform.announcement` | Super Admin broadcast | Owners / staff / all, by segment |
| `platform.maintenance` | Scheduled maintenance | Affected apps and tenants |

## 5. Templates

- A template = key, category, channel, locale, title, body, variables with types, action (deep link), status.
- **Two layers.** Platform templates (Super Admin) are the default. A gym may override wording for push and in-app on Reminder and Promotional categories. A gym cannot edit WhatsApp API or SMS templates, because those are provider-approved text; it can only choose among approved variants.
- WhatsApp templates carry the provider's template name, category, language and approval status; a send is refused if the status is not approved.
- SMS templates carry DLT template id, header and entity id.
- Variables are validated at save time; a preview renders with sample data. Missing variable at send time = failure logged, not a message with `{{name}}` in it.
- Locales: English and Tamil from the start; fallback to English.
- Every template change is versioned and audited.

## 6. Segmentation

Segments are saved filters evaluated at send time, never stored lists.

| Dimension | Values |
|---|---|
| Scope | Tenant, branch |
| Role | Member, trainer, staff role |
| Membership | State (active, due soon, overdue, frozen, lapsed), plan, expiry window |
| Coaching | Status (on track, needs attention, at risk, getting started), assigned trainer, away ≥N days |
| Attributes | Goal, diet type, join date, language |
| App | Platform, app version, push permission granted |
| Platform (Super Admin) | Subscription state, plan, city, gym size band |

A broadcast shows the recipient count and the estimated cost per paid channel before it can be confirmed.

## 7. Scheduling and automation

- **Rules** are data: `trigger (event or schedule) + segment + template + channel policy + limits`. Platform ships a default rule set; each gym can switch rules on or off and adjust timing within bounds (e.g. due-soon days 7/3/1).
- Scheduled sends are evaluated in the gym's time zone (store zone per tenant; default Asia/Kolkata).
- Scheduled jobs run on one instance at a time (distributed lock) and are idempotent per `(rule, recipient, period)`, so a restart never double-sends.
- Broadcasts can be sent now or scheduled, and cancelled until dispatch begins.

## 8. Delivery tracking

| Status | Meaning | Source |
|---|---|---|
| `queued` | Accepted by orchestrator | Internal |
| `suppressed` | Blocked by policy; reason recorded (opted out, quiet hours, cap, no token, entitlement) | Internal |
| `sent` | Accepted by provider | Provider response |
| `delivered` | Reached device | WhatsApp, SMS webhooks. Push: not available per message |
| `read` | Opened | In-app (exact); WhatsApp read receipt; push "opened" when the app is launched from it |
| `failed` | Permanent failure; reason code | Provider |

Screens: gym console "Messages sent" (per member timeline and per campaign summary: sent, delivered, read, failed, cost). Super Admin: volumes and failure rates per channel, provider and tenant; cost per tenant for billing.

## 9. Retry and fallback

| Failure | Action |
|---|---|
| Provider timeout / 5xx / rate limit | Retry with exponential backoff and jitter: 1 min, 5 min, 30 min, 2 h; then fail |
| Invalid push token | Mark token dead; no retry; fall back if policy allows |
| WhatsApp: template paused, recipient not on WhatsApp, not opted in | No retry; fall back to SMS for Transactional and for `membership.overdue` |
| SMS: DLT rejection | No retry; alert platform (configuration error) |
| Provider outage (circuit open) | Hold queue for that channel up to a TTL per category; expired reminders are dropped, not sent late |
| TTL | `plan.today` expires the same day; payment messages 48 h; OTP 5 min |

A daily plan reminder delivered the next morning is worse than none; every notification has a time-to-live.

## 10. User preferences and consent

- **Members and staff** can, per notification type: mute it, and choose channels among those the gym has enabled. Transactional types cannot be muted, only limited to in-app + one other channel.
- **Quiet hours** default 21:00 to 07:00 local for Reminder and Promotional; member-adjustable. Transactional ignores quiet hours.
- **Frequency caps** (defaults, configurable): at most 3 reminder pushes and 1 paid message per member per day; promotional at most 2 per week.
- **Promotional consent** is opt-in, recorded with time and source, withdrawable in one tap and by replying STOP where the channel supports it. Off for members under 18.
- **WhatsApp opt-in** is captured at invite acceptance with clear wording, stored separately from promotional consent.
- Daily plan reminder time is chosen by the member during onboarding.

## 11. Cost control and multi-tenant safety

1. Paid channels are an entitlement plus a balance: included messages per plan, then metered; a tenant with no balance falls back to free channels and the owner is told.
2. Per-tenant daily send ceilings protect the shared WhatsApp quality rating and the SMS budget from one gym's mistake.
3. Trial tenants cannot use WhatsApp API or broadcast.
4. Gym promotions on WhatsApp go only through a number the gym owns and has verified with Meta; Fitcheq's shared number sends utility and authentication templates only.
5. Provider credentials are stored encrypted, never returned by the API, and editable only by Super Admin.

## 12. Acceptance criteria

1. Recording a payment produces exactly one in-app receipt and at most one message per configured channel, even if the request is retried.
2. A member who mutes `plan.nudge` receives no nudge by any channel; `payment.received` still arrives in-app.
3. With FCM down, pushes queue and expire by TTL; nothing is sent the next day.
4. A broadcast to "overdue members of branch A" reaches only those members and shows cost before sending.
5. A WhatsApp send with an unapproved template is refused at save time, not at send time.
6. The delivery log answers "did this member get told their fee was due, when, and by which channel?" in one screen.
7. No notification text contains weight, diet or other health values on the lock screen (use neutral wording; detail inside the app).
