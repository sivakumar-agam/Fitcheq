# 13 · Module specifications

For every major module: purpose, users, screens, business rules, APIs, database, permissions, dependencies, acceptance criteria.
APIs name the endpoint groups in [12](12-architecture-data-api-security.md) §6. Tables are in [12](12-architecture-data-api-security.md) §3.2. Permission keys are in [06](06-roles-and-permissions.md) §6. Source tags (BRD / BRIEF / RSCH) show where each rule comes from.

| # | Module | Surface | Phase |
|---|---|---|---|
| M01 | Authentication and identity | All | 2 |
| M02 | Roles and permissions | API, console | 2 |
| M03 | Super Admin console | Super Admin | 3 |
| M04 | Gym onboarding and SaaS subscription | Website, console, Super Admin | 4 |
| M05 | Gym and branch management | Console, apps | 5 |
| M06 | Member management | Console, trainer app | 5 |
| M07 | Staff and trainer management | Console | 5 |
| M08 | Membership plans, renewals, freeze, cancellation, offers | Console, member app | 5 / 6 |
| M09 | Payments, receipts, invoices, expenses | Console, member app | 6 |
| M10 | Attendance and QR check-in | Console, member app | 6 |
| M11 | Meal and workout plans | Console, both apps | 6 |
| M12 | Coaching performance and follow-up | Console, trainer app | 6 |
| M13 | Progress, measurements, assessments | Both apps, console | 6 |
| M14 | Classes and personal-training sessions | All | 6 (late) |
| M15 | Facilities and equipment | Console, apps | 6 |
| M16 | Notifications and communication | All | 9 |
| M17 | Reports and analytics | Console, Super Admin | 11 |
| M18 | Member mobile app | Flutter | 7 |
| M19 | Trainer mobile app | Flutter | 8 |
| M20 | Marketing website | Nuxt | 10 |

---

## M01 · Authentication and identity
**Purpose.** Let each person prove who they are once and reach every gym and role they hold.
**Users.** Everyone.
**Screens.** Sign in · OTP entry · Accept invite / set password · Forgot password · Change password · Consent and privacy notice · Gym switcher · Active sessions · Delete account request.
**Business rules.**
1. Identifier is a 10-digit Indian mobile number stored in E.164 (BRD A1). One user per number (replaces BRD "one login per number across all gyms"; Q-05).
2. Password ≥ 8 characters (BRD A2). OTP as an alternative and for reset (RSCH).
3. New people join by invite link, never by a password sent in a message (changes BRD O4).
4. Consent to the privacy notice is recorded before any health entry (BRD Q6).
5. A switched-off login is signed out and told to contact the gym (MVP).
6. Owners and platform admins must enable a second factor.
7. Under-18 members need guardian consent (DPDP).
**APIs.** Auth, Me. **Database.** `users`, `sessions`, `refresh_tokens`, `otp_challenges`, `consents`, `devices`, `deletion_requests`, `legal_documents`.
**Permissions.** None to sign in; own profile for all.
**Dependencies.** SMS provider with DLT templates; M02; M16 for security alerts.
**Acceptance.** Each role lands on its home screen (BRD A1) · reset works without staff help · a reused refresh token revokes the session family · five wrong OTPs lock the challenge · deactivation takes effect within a minute · consent version is stored and re-requested when the notice changes.

## M02 · Roles and permissions
**Purpose.** Decide what each person may see and do, in the server.
**Users.** Owners (configure), everyone (subject to it).
**Screens.** Roles list · Role editor (permission groups with scope) · Staff assignment (role + branches).
**Business rules.** [06](06-roles-and-permissions.md) in full. Key: default deny; three gates (subscription, feature, permission); system roles immutable; no self-escalation; at least one Owner.
**APIs.** Gym: access. **Database.** `roles`, `role_permissions`, `user_assignments`, `audit_log`.
**Permissions.** `role.manage`, `staff.*`.
**Dependencies.** M01, M04 (entitlements).
**Acceptance.** BRD A3 holds at API and database · matrix tests pass for every role · a route without a declared permission fails CI · permission changes are audited.

## M03 · Super Admin console
**Purpose.** Run the platform without engineers.
**Users.** Super Admin, platform Support and Finance.
**Screens.**
- *Dashboard:* gyms by state, MRR, trials ending, failed payments, messages sent, app versions, incidents.
- *Gyms:* list (search, filter by state / plan / city) · gym detail (profile, owner, subscription timeline, usage vs limits, branches, counts, recent audit, actions).
- *Billing:* plans and versions · coupons · policy · subscriptions · invoices and payments · reconciliation · revenue.
- *Mobile apps:* [09](09-mobile-app-management.md) §6.
- *Notifications:* providers · templates · rules · broadcasts · delivery health.
- *Settings:* approval mode, trial defaults, grace days, retention, legal documents, tax settings, support contacts.
- *Admins:* platform users and roles.
- *Leads:* demo requests.
- *Audit log.*
**Business rules.** Approve, suspend, reinstate with a reason · impersonation read-only, time-boxed, logged and visible to the gym · every setting change audited and revertible · no deletion of a tenant with unpaid invoices or inside the export window without a second confirmation.
**APIs.** Platform. **Database.** Platform tables. **Permissions.** `platform.*` ([06](06-roles-and-permissions.md) §5).
**Dependencies.** M01, M02, M04, M16.
**Acceptance.** A Super Admin can onboard, bill, suspend and reinstate a gym, change app version policy and publish a plan without a deployment · Support cannot see provider credentials · all actions appear in the platform audit log.

## M04 · Gym onboarding and SaaS subscription
**Purpose.** Turn a visitor into a paying, set-up gym; keep the subscription state correct.
**Users.** Prospective owners, owners, Super Admin.
**Screens.** Sign-up · Pending approval · Setup checklist · Choose plan · Checkout · Billing (plan, usage, next invoice, payment method, invoices) · Change plan · Cancel · Suspended / expired screens.
**Business rules.** Onboarding: [07](07-workflows.md) §2. Subscription: [08](08-subscription-and-billing.md) in full.
**APIs.** Public (signup, plans), Gym: billing, Platform, Webhooks. **Database.** `tenants`, `subscriptions`, `subscription_events`, `saas_*`, `usage_snapshots`, `webhook_events`.
**Permissions.** `subscription.view`, `subscription.manage` (Owner).
**Dependencies.** Razorpay platform account and subscription product; M01; M16; tax settings (Q-10).
**Acceptance.** [07](07-workflows.md) §2 and [08](08-subscription-and-billing.md) §10.

## M05 · Gym and branch management
**Purpose.** Hold what the gym is: identity, locations, hours.
**Users.** Owner, Admin; members and trainers read.
**Screens.** Gym profile · Branding · Branches list and editor · Opening hours · Events · Branch switcher. Member app: Gym tab (open now, hours, plans, trainer, events, messages; BRD M7).
**Business rules.**
1. Hours: two sessions a day, closed days, closing before opening refused (BRD O7). Per branch.
2. "Open now" computed in the tenant's time zone.
3. Branch count limited by plan; archived branches keep history; a branch with active members cannot be archived until they are moved.
4. A member has a home branch; whether they may use other branches is a plan-level setting (MVP sales page: "members can train at any branch").
5. Branding limited to logo, name, one accent colour that passes contrast checks.
**APIs.** Gym: set-up. **Database.** `tenants`, `branches`, `events`, `notices`, `files`.
**Permissions.** `tenant.*`, `branch.*`.
**Dependencies.** M04 (limits), files.
**Acceptance.** BRD O7 and M7 pass unchanged · a second branch has independent hours and members · changing branding updates the member app after next launch.

## M06 · Member management
**Purpose.** The member record and its lifecycle.
**Users.** Owner, Admin, Receptionist; Trainer (read).
**Screens.** Members list (search by name or phone; filters: status, branch, trainer, plan, payment state; BRD-style cards on mobile) · Add member · Import · Member detail with tabs: Overview, Plan, Progress, Membership, Payments, Attendance, Messages, Activity.
**Business rules.**
1. Add, edit, assign trainer and plan, switch login off (BRD O3).
2. Removal archives; permanent erasure follows the retention policy or a deletion request (changes BRD O3 "removing deletes"; Q-06).
3. Member number unique per tenant.
4. Phone change goes through re-verification; it is the login.
5. Lifecycle states: [07](07-workflows.md) §3.
6. Active-member count is what SaaS bands measure; soft limit behaviour in [08](08-subscription-and-billing.md) §7.
**APIs.** Gym: members. **Database.** `members`, `user_assignments`, `import_jobs`, `audit_log`.
**Permissions.** `member.*`.
**Dependencies.** M01, M02, M08.
**Acceptance.** BRD O3 and O4 (as invite) pass · import of 500 rows reports each row's result · a trainer cannot open a member outside their branches.

## M07 · Staff and trainer management
**Purpose.** People who work at the gym and what they may do.
**Users.** Owner, Admin.
**Screens.** Staff list · Invite staff (role, branches) · Trainer profile (speciality, experience, certifications, bio, floor hours; shown to members) · Trainer's clients · Deactivate / remove.
**Business rules.** Add, edit, reset access, remove; a removed trainer's clients stay, unassigned (BRD O2) and appear in an "Unassigned" filter · staff and trainer counts limited by plan · payroll is out of scope (BRD).
**APIs.** Gym: access. **Database.** `staff_profiles`, `user_assignments`.
**Permissions.** `staff.*`.
**Dependencies.** M01, M02.
**Acceptance.** BRD O2 passes · inviting a number that is already a member at another gym creates a second assignment, not a second user.

## M08 · Membership plans, renewals, freeze, cancellation, offers
**Purpose.** What members buy and the state of what they bought.
**Users.** Owner, Admin, Receptionist; Member.
**Screens.** Plans catalogue (offered / not offered) · Plan editor · Sell / renew · Freeze · Cancel · Requests queue · Offers. Member app: My membership (plan, paid until, renew, freeze request, history).
**Business rules.**
1. Plans last 1 to 36 months; can be hidden or deleted; choosing a plan fills the fee (BRD O5). A plan in use is retired, not deleted.
2. A recorded payment extends paid-until (BRD O6).
3. Due soon = within 7 days; overdue = passed or unset (BRD). Lapse after gym-set days (new).
4. Each purchase or renewal is a `memberships` row; history is never overwritten (fixes the MVP's columns-on-member design).
5. Freeze: allowance in days per plan; minimum and maximum length; optional approval; extends paid-until by days frozen; reminders and at-risk status paused (BRIEF).
6. Cancellation: reason required; effective date; refund is a separate permissioned action.
7. Offers: percentage or amount, validity, plan scope, redemption limit; applied at sale; shown on the receipt. Early-renewal discount is an offer type.
8. Price changes never alter existing memberships.
**APIs.** Gym: memberships. Member: membership. **Database.** `membership_plans`, `memberships`, `membership_freezes`, `membership_requests`, `offers`.
**Permissions.** `plan.*`, `membership.*`, `offer.*`.
**Dependencies.** M06, M09, M16.
**Acceptance.** BRD O5 and O6 pass · freezing 10 days moves paid-until by 10 days and pauses reminders · a retired plan stays on existing memberships · state transitions follow [07](07-workflows.md) §3 under a simulated clock.

## M09 · Payments, receipts, invoices, expenses
**Purpose.** Record and collect member money; show the gym what came in and went out.
**Users.** Owner, Accountant, Admin, Receptionist; Member.
**Screens.** Payments list · Record payment · Payment link · Payment detail (void, refund) · Receipt / invoice PDF · Dues and renewals · Expenses · Gateway connection. Member app: Pay now, payment history, receipts.
**Business rules.**
1. Manual recording stays first-class: cash, UPI, card, bank transfer, with reference and note (BRD O6).
2. Online: each gym connects its own gateway account; money settles to the gym ([08](08-subscription-and-billing.md) §8).
3. Every captured payment creates a numbered receipt, sequential per tenant per financial year; GST invoice only if the gym has a GSTIN; tax rate is a gym setting.
4. Void and refund need a reason; they reverse the paid-until extension; nothing is ever deleted.
5. Partial payments leave a balance on the membership.
6. Member fees in the app use the external gateway, which store rules permit for real-world services ([09](09-mobile-app-management.md) §1).
7. Expenses: date, category, amount, payee, note, attachment. No ledger, no accounting export beyond CSV (BRD excludes accounting).
8. Amounts in paise.
**APIs.** Gym: money. Member: membership/pay. Webhooks. **Database.** `payments`, `receipts`, `member_invoices`, `refunds`, `expenses`, `gateway_connections`, `webhook_events`.
**Permissions.** `payment.*`, `invoice.*`, `expense.*`.
**Dependencies.** Razorpay Technology Partner approval (R-09); M08; M16; tax advice (Q-10).
**Acceptance.** BRD O6 passes · duplicate webhook or double tap creates one payment · receipt numbers have no gaps · a refund restores the previous paid-until · Business overview totals equal the payments list for the same period.

## M10 · Attendance and QR check-in
**Purpose.** Know who came, cheaply.
**Users.** Members (scan), Receptionist (desk), Trainer, Owner.
**Screens.** Front-desk check-in screen (live feed, manual search) · QR poster / rotating code · Attendance list and member history. Member app: Scan, visit history.
**Business rules.** Flow in [07](07-workflows.md) §6 · result depends on membership state, with gym-set tolerance days for overdue · one check-in per member per branch per configurable window · no check-out at launch · attendance = check-in **or** workout marked done until Q-07 is decided · biometric devices out of scope.
**APIs.** Gym: attendance. Member: check-in. **Database.** `check_ins`, `branches.check_in_secret`.
**Permissions.** `attendance.*`.
**Dependencies.** M08; camera permission; feature `qr_checkin`.
**Acceptance.** A screenshot of a rotating code fails after it expires · expired members are refused with a reason · the desk sees the result within two seconds · a check-in with no connection is queued and time-stamped.

## M11 · Meal and workout plans
**Purpose.** The daily plan each member follows. The centre of the product.
**Users.** Trainer, Owner (plan); Member (follow and mark).
**Screens.** Member plan editor: 14-day strip, five meal slots, workout for the day · Copy day · Apply template · Paste a plan · Workout library · Diet templates · Workout week templates. Member: Today, Diet, Workouts.
**Business rules (all BRD unless noted).**
1. Five meals with items, calories, protein, private to the member (T2).
2. Workout from the library or written by hand; editable, clearable (T3).
3. Copy a day to other days; next 3 pre-selected; existing marks kept (T4).
4. Fill from a veg or non-veg template: one day for editing, or 7 days saved without replacing planned days (T5).
5. Member marks each meal had or skipped for the last 7 days and can clear (M2); marks workout done or skipped and can change (M3).
6. Member sees workouts for today + 7 days and meals this week and next (M4).
7. Staff may mark on a member's behalf (BRD roles table).
8. Marks work offline and sync later; conflict rule in [12](12-architecture-data-api-security.md) §6 (RSCH).
9. Diet types: veg, non-veg; egg as a third type is on the MVP sales page but not in the BRD (Q-16).
**APIs.** Gym: coaching. Member: today, plan, sync. **Database.** `meal_plan_items`, `meal_logs`, `workouts`, `workout_assignments`, `diet_templates`, `workout_templates`.
**Permissions.** `coaching.plan`, `coaching.mark`, `coaching.library`.
**Dependencies.** M06; M16 for plan reminders.
**Acceptance.** BRD T2 to T5, T9, M1 to M4 pass as written · no member can read another's meals · a mark made offline appears after reconnect with the original time · copying never erases a mark.

## M12 · Coaching performance and follow-up
**Purpose.** Tell trainers who to chase and owners which trainers do.
**Users.** Trainer, Owner, Admin.
**Screens.** Trainer Today (who came, who is away, plans missing, own score; BRD T1) · Client performance (status counts, adherence, list sorted most urgent first, trainer filter, 7 / 14 / 30 days; BRD O10, T7) · Trainer performance (ranking by score, components; BRD O9) · Remind sheet.
**Business rules.** Status and score definitions exactly as [02](02-brd-analysis-and-traceability.md) §3 · thresholds become tenant settings with BRD defaults · scores are computed by a nightly job and on demand, stored with a formula version so history stays comparable · the score screen shows its four components · a reminder is logged and counts toward "reminded within 3 days" (BRD T6) · frozen members are excluded.
**APIs.** Gym: coaching (performance, trainer/today), comms (reminders). **Database.** `client_daily_stats`, `trainer_scores`, `reminders`.
**Permissions.** `coaching.performance.view`, `coaching.score.view`, `message.remind_visit`.
**Dependencies.** M11, M10, M16.
**Acceptance.** For a fixed data set, statuses and scores equal the MVP's output (the MVP's `logic.test.ts` and `perf.test.ts` are the reference) · a trainer sees only their own score · changing a threshold affects future computation only.

## M13 · Progress, measurements, assessments
**Purpose.** Show the member how far they have come.
**Users.** Member, Trainer; Owner (read).
**Screens.** Member Progress (current, ideal, target, healthy range, month results, weight chart; BRD M5) · Log weight · Edit details (BRD M6) · Measurements · Assessments · Photos. Staff: member Progress tab.
**Business rules.** Current weight = latest entry by date; ideal = trainer's figure, else BMI 21.5; healthy range BMI 18.5 to 22.9; unrealistic values refused (BRD) · BMI cut-offs are a tenant setting · measurements: chest, waist, hips, arms, thighs, body-fat %, with units (BRIEF) · assessments: tenant-defined templates of tests with periodic schedule (BRIEF; the tests themselves are undefined, Q-17) · photos private to member and assigned trainer · consent required before first entry (BRD Q6) · health values never appear in notification text.
**APIs.** Gym: progress. Member: progress, weights, details. **Database.** `weight_logs`, `measurements`, `assessments`, `assessment_templates`, `progress_photos`, `consents`.
**Permissions.** `progress.*`, `assessment.manage`, `member.health.view`.
**Dependencies.** M01 (consent), files.
**Acceptance.** BRD M5, M6, T8 pass · Accountant and Receptionist receive no health fields from any endpoint · export and erasure include all progress data.

## M14 · Classes and personal-training sessions
**Purpose.** Bookable time. Lowest priority; the BRD excludes class booking in v2.
**Users.** Admin (timetable), Trainer (own sessions), Member (book).
**Screens.** Timetable · Class editor (capacity, recurrence, trainer, branch) · Bookings and waitlist · PT packages · PT session log. Member: schedule, book, cancel.
**Business rules (proposed; to be confirmed when the module is scheduled, Q-18).** Capacity with waitlist auto-promotion · booking and cancellation windows · no-show marking · PT package = N sessions valid for M days, decremented on attendance · booking requires an active membership · paid live group classes sold inside the iOS app would need in-app purchase (R-11): sell at the gym or by payment link.
**APIs.** To be defined. **Database.** `classes`, `class_sessions`, `bookings`, `pt_packages`, `pt_sessions`.
**Permissions.** `class.*`, `session.manage`.
**Dependencies.** M08, M09, M16.
**Acceptance.** Defined at module kick-off.

## M15 · Facilities and equipment
**Purpose.** What is on the floor and whether it works.
**Users.** Owner, Admin; Trainer and Receptionist report faults; members see status.
**Screens.** Register (categories, quantity, status; BRD O8, matches the Figma Facilities screen) · Item detail · Report fault · Maintenance log · Service due list.
**Business rules.** Changes appear in the member app (BRD O8) · status: working, under repair, retired · fault report notifies Admin · service reminders by date (BRIEF) · no stock or purchasing (BRD excludes stock).
**APIs.** Gym: set-up (facilities). **Database.** `equipment`, `maintenance_logs`.
**Permissions.** `equipment.*`.
**Dependencies.** M16.
**Acceptance.** BRD O8 passes · a fault moves the item to "under repair" and shows in the member app.

## M16 · Notifications and communication
Specified in full in [10](10-notifications.md). **Screens.** Console: Messages sent, Broadcast composer, Automation rules, Template wording, Channel settings and balance. Apps: Inbox, Notification settings. **Permissions.** `message.*`, `template.manage`. **Dependencies.** FCM / APNs, WhatsApp provider, SMS DLT, email. **Acceptance.** [10](10-notifications.md) §12.

## M17 · Reports and analytics
**Purpose.** Answer the owner's and the platform's recurring questions.
**Users.** Owner, Admin, Accountant; Super Admin.
**Screens.** Business overview (BRD O1: fees by month, overdue, renewals in 7 days, active members, at risk, trainer scores, payments to collect, coming events) · Collections · Dues · Renewals · Membership (new, renewed, lapsed, frozen, cancelled) · Attendance · Retention and adherence · Trainer comparison · Expenses and net · Export centre · Monthly owner report. Platform: MRR, churn, trial conversion, usage, message volumes, app adoption.
**Business rules.** Every figure has a definition shown on hover and matches the underlying list when filtered the same way · branch and date filters everywhere · exports run as background jobs, expire after 7 days, and are audited · financial reports need `report.financial` · platform analytics never show member-level data.
**APIs.** Gym: reports. Platform: analytics. **Database.** Read models and `client_daily_stats`, `usage_snapshots`; read replica when needed.
**Permissions.** `report.*`.
**Dependencies.** Every operational module.
**Acceptance.** BRD O1 passes · totals reconcile with source lists · a 12-month report for a 1,500-member gym returns within the agreed time (Q4-style target to be set).

## M18 · Member mobile app
**Purpose.** The member's daily companion.
**Screens.** Onboarding (invite, OTP, consent, goal, reminder time, notification permission) · **Today** (adherence ring, meals with Done / Skip, workout, check-in button, fee notice, latest message) · **Diet** (week view, look back 7 days) · **Workouts** (today + 7 days, exercise list) · **Progress** · **Gym** · Membership and payments · Scan to check in · Inbox · Settings (profile, language, theme, notifications, password, privacy, export, delete account) · Update required · Maintenance · Offline banner.
**Business rules.** BRD M1 to M7 · offline-first for reading the current plan and for marking · tenant branding after sign-in · force update and maintenance per [09](09-mobile-app-management.md) · English and Tamil · both themes.
**Dependencies.** M01, M05, M08 to M13, M16; design files (R-06).
**Acceptance.** All `LIVE` member rows in [02](02-brd-analysis-and-traceability.md) §6.1 pass on Android and iOS · cold start to Today under 3 s on a mid-range Android on mobile data (BRD Q4) · marking works in flight mode and syncs · store review passes with account deletion and data-safety declarations.

## M19 · Trainer mobile app
**Purpose.** Plan and follow up from the gym floor.
**Screens.** **Today** (BRD T1) · **Clients** (list, filters, client detail: plan, progress, membership status read-only) · **Plan editor** (day, copy, template) · **Library** (workouts, templates) · Remind · Log weight / measurements / assessment · Own profile and score · Inbox · Settings. Optional later: receptionist mode (check-in, record payment).
**Business rules.** BRD T1 to T9 · no fee amounts shown (BRD roles table) · sees members in assigned branches, own clients first · offline marking and weight logging.
**Dependencies.** M11, M12, M13, M16.
**Acceptance.** All `LIVE` trainer rows pass · planning a week for one client from a template takes no more than a few taps (measure in usability testing) · a trainer cannot reach any owner-only route.

## M20 · Marketing website
Specified in [15](15-marketing-website.md).
