# 06 · User roles and permissions (RBAC)

Deliverable 8.

## 1. What exists and what changes

The BRD defines three roles (Owner, Trainer, Member), one role per person, one gym per person. The brief adds a platform level and several staff roles. Receptionist and Accountant are not in the BRD; their responsibilities below are proposed from how competitor products split front-desk and finance access, and need confirmation (Q-08).

## 2. Model

```
Platform scope            Tenant scope (one gym business)             Branch scope
─────────────             ───────────────────────────────             ────────────
Super Admin               Gym Owner                                   Branch Manager*
Platform Staff            Gym Administrator (custom permissions)      Receptionist
  (support, finance)      Accountant                                  Trainer
                                                                      Member
```
\* Branch Manager is a preset of Gym Administrator limited to one branch, not a separate role type.

Rules:
1. **A person is one user**, identified by mobile number. A user can hold several **assignments**: `(tenant, role, branch scope)`. This lets one owner hold two gyms and lets a trainer at one gym be a member at another. It replaces the BRD rule "one login per number across all gyms" with "one **person** per number" (Q-05).
2. **A role is a named set of permissions.** System roles (below) are fixed presets. An owner can create **custom roles** by copying a preset and switching permissions on or off; this is what "Gym Administrator with granular permissions" means.
3. **A permission is `resource.action`** with a **scope**: `all` (whole tenant), `branch` (assigned branches), `assigned` (a trainer's own clients), `own` (the user's own record).
4. **Three gates apply to every request, in order:** tenant subscription state allows it ([08](08-subscription-and-billing.md) §5) → the tenant's plan includes the feature → the user's role grants the permission at the right scope.
5. **Members are not staff.** Member access is fixed (`own` scope) and not configurable by the gym.
6. **Super Admin never silently reads tenant data.** Support access to a gym is an explicit, time-limited, reason-logged "impersonate as read-only" action, visible in the gym's audit log.

## 3. Role definitions

| Role | Scope | Responsibility |
|---|---|---|
| **Super Admin** | Platform | Everything on the platform: gyms, plans, prices, billing, app versions, feature flags, notification providers and templates, platform admins, audit |
| **Platform Staff** | Platform | Subset of Super Admin by permission: e.g. Support (view gyms, impersonate read-only, extend trial) or Finance (invoices, refunds, payment reconciliation). Cannot manage platform admins |
| **Gym Owner** | Tenant, all branches | Full control of their business; the only role that can manage the SaaS subscription, delete the gym, or assign the Owner role |
| **Gym Administrator** | Tenant or selected branches | Runs the gym day to day. Permissions chosen by the owner. Default preset = everything except subscription, ownership transfer and gym deletion |
| **Accountant** | Tenant or selected branches | Money only: payments, invoices, refunds, expenses, financial reports and exports. No health data, no plans |
| **Receptionist** | Selected branches | Front desk: register members, check-in, sell and renew memberships, record payments, send reminders. No financial reports, no staff management, no health detail beyond what check-in shows |
| **Trainer** | Selected branches; own clients first | Plans, logs and follow-up for clients; workout library and templates. Sees all members' coaching data in their branch (BRD: "all members, own clients first"). No fees |
| **Member** | Own record | Own plan, marks, progress, membership, payments, gym information |

## 4. Permission matrix: gym level

Legend: **●** full (create, edit, delete) · **◐** limited (see note) · **○** view only · **–** none. Scope: A = all branches, B = assigned branches, C = assigned clients first then branch, O = own.
Rows marked **BRD** reproduce the BRD's access table exactly for Owner, Trainer and Member.

| Resource | Owner | Admin (default) | Accountant | Receptionist | Trainer | Member | Note |
|---|---|---|---|---|---|---|---|
| SaaS subscription, plan, billing details | ● | ○ | ○ | – | – | – | Owner only can change |
| Gym profile, branding, logo | ● | ● | – | – | – | ○ | |
| Branches | ● | ◐ B | – | – | – | ○ | Admin edits assigned branches; cannot create |
| Opening hours, facilities, events **(BRD)** | ● | ● B | – | ○ | – ("no screen") | ○ | |
| Staff accounts and roles | ● | ◐ | – | – | – | – | Admin cannot edit Owner or grant permissions they lack |
| Trainers: add, edit, remove **(BRD)** | ● | ● B | – | ○ | – | ○ (profile) | |
| Members: add, edit, remove **(BRD)** | ● | ● B | ○ (name, contact) | ◐ B | – | O edit own | Receptionist adds and edits; cannot remove |
| Assign trainer to member | ● | ● B | – | ● B | – | – | |
| Membership plans (fee plans) **(BRD)** | ● | ● | ○ | ○ | – | ○ | |
| Sell, renew membership | ● | ● B | – | ● B | – | O renew own (online) | |
| Freeze, cancel membership | ● | ● B | – | ◐ B | – | O request | Receptionist creates request; Admin approves |
| Discounts and offers | ● | ● | ○ | ○ apply | – | ○ | |
| Fee payments: record, view **(BRD)** | ● A | ● B | ● | ◐ B | – | ○ O | Receptionist records; cannot edit or void |
| Refund, void payment | ● | ◐ | ● | – | – | – | Admin up to a limit set by owner |
| Invoices and receipts | ● | ● B | ● | ○ B, send | – | ○ O | |
| Expenses | ● | ○ | ● | – | – | – | |
| Attendance / check-in | ● | ● B | – | ● B | ○ C | O (scan, history) | |
| Meals and workouts: plan **(BRD)** | ● any | ● B | – | – | ● any in branch | ○ O | |
| Meals and workouts: mark **(BRD)** | ● any | ● B | – | – | ● any in branch | ● O | |
| Workout library, diet templates | ● | ● | – | – | ● | – | |
| Weight, target, height **(BRD)** | ● any | ● B | – | – | ● any in branch | ● O | |
| Assessments, body measurements, photos | ○ | ○ B | – | – | ● C | ● O | Photos visible to assigned trainer only unless member shares |
| Client performance **(BRD)** | ○ A | ○ B | – | – | ○ B, own first | ○ O | |
| Trainer performance and scores **(BRD)** | ○ all trainers | ○ B | – | – | ○ own score | – | |
| Business overview **(BRD)** | ○ A | ○ B | ○ (finance cards) | – | – | – | |
| Reminders: payment **(BRD)** | ● | ● B | ● | ● B | – | – | |
| Reminders: missed visit **(BRD)** | ● | ● B | – | ● B | ● C | – | |
| Broadcast / promotional messages | ● | ● B | – | – | – | – | |
| Notification templates (gym-level wording) | ● | ● | – | – | – | – | |
| Classes and PT sessions | ● | ● B | – | ◐ book | ◐ own sessions | O book | Module M14 |
| Equipment and maintenance | ● | ● B | – | ◐ report fault | ◐ report fault | ○ status | |
| Reports and exports | ● A | ● B | ◐ finance | – | ◐ own clients | – | |
| Audit log (gym) | ○ | ○ | – | – | – | – | |
| Data export, account deletion requests | ● | ◐ action requests | – | – | – | O request | |
| Own profile, password, notification preferences | ● | ● | ● | ● | ● | ● | Everyone |

## 5. Permission matrix: platform level

| Resource | Super Admin | Support | Finance |
|---|---|---|---|
| Gyms: list, view | ● | ○ | ○ |
| Gym approval, suspension, reactivation | ● | ◐ recommend | – |
| Impersonate (read-only, logged, time-limited) | ● | ● | – |
| Extend trial or grace | ● | ◐ up to configured days | – |
| SaaS plans, prices, limits, cycles, discounts | ● | ○ | ○ |
| Subscriptions: change plan, cancel | ● | – | ◐ |
| SaaS invoices, payments, refunds, credit notes | ● | ○ | ● |
| Mobile app configuration, versions, maintenance | ● | ○ | – |
| Feature flags, remote config | ● | ○ | – |
| Notification providers and credentials | ● | – | – |
| Platform notification templates, broadcasts | ● | ◐ send approved | – |
| Platform admins and roles | ● | – | – |
| Platform settings (grace days, defaults, legal text versions) | ● | ○ | ○ |
| Platform analytics | ● | ○ | ◐ revenue |
| Audit log (platform) | ○ | ○ own actions | ○ own actions |

## 6. Permission catalogue (keys)

Used by the API guard, the admin panel's menu and button visibility, and the custom-role editor. Format `resource.action`.

```
tenant.view  tenant.update  tenant.branding  tenant.delete  tenant.export
subscription.view  subscription.manage
branch.view  branch.create  branch.update  branch.archive
staff.view  staff.invite  staff.update  staff.deactivate  role.manage
member.view  member.create  member.update  member.deactivate  member.delete  member.assign_trainer  member.health.view
plan.view  plan.manage                      (membership plans)
membership.sell  membership.renew  membership.freeze  membership.cancel  membership.approve_request
offer.view  offer.manage  offer.apply
payment.view  payment.record  payment.void  payment.refund
invoice.view  invoice.send  expense.view  expense.manage
attendance.view  attendance.checkin  attendance.edit
coaching.plan  coaching.mark  coaching.library  coaching.performance.view  coaching.score.view
progress.view  progress.record  assessment.manage
class.view  class.manage  class.book  session.manage
equipment.view  equipment.manage  equipment.report
message.remind_payment  message.remind_visit  message.broadcast  template.manage
report.operational  report.financial  report.export
audit.view  deletion_request.action
```
Platform keys are prefixed `platform.` (e.g. `platform.gym.suspend`, `platform.plan.manage`, `platform.app_config.manage`).

## 7. Rules and acceptance criteria

1. Every API route declares the permission it needs; a route without a declaration fails the build.
2. A user can never grant a permission they do not hold. A tenant must always have at least one active Owner.
3. Removing a trainer leaves their clients unassigned, not deleted (BRD O2).
4. Deactivating a login ends its sessions within 60 seconds; the app tells the user "Your login has been switched off. Please contact your gym." (MVP behaviour.)
5. A trainer requesting a member outside their branches gets 404, not 403 (do not reveal existence).
6. The test suite contains, for each row of §4 and §5, at least one allowed and one refused case per role. The MVP's 159 checks are the seed list.
7. Role and permission changes are written to the audit log with before and after values.
8. Menus and buttons hide what the user cannot do, but hiding is cosmetic; the API result is the authority.
