# Fitcheq API contract for the Figma port (gym owner console)

Base URL: `/v1`. All calls except sign-in send `Authorization: Bearer <accessToken>`. Money is always **paise** (integer; show `paise / 100`). Dates are IST `YYYY-MM-DD`. Every change here is additive: older endpoints and fields still work, so the trainer and member mobile apps are unaffected.

Roles: `owner`, `admin`, `trainer` (staff), and members. A member token gets 403 on every console route below. "Owner" in the tables means owner or admin unless noted.

## 0. Static lists: `GET /meta` (any signed-in gym user)

Use it instead of hard-coding labels.

```json
{ "mealSlots": [{"slot":1,"label":"Breakfast","time":"08:00"}, ... 5 items: Mid-morning 11:00, Lunch 13:30, Evening snack 17:00, Dinner 20:30],
  "weekdays": [{"key":"mon","label":"Mon"}, ...],
  "dietTypes": [{"value":"veg","label":"Veg"},{"value":"non_veg","label":"Non-veg"}],
  "workoutFocuses": ["Strength","Fat loss","Muscle gain","Mobility"],
  "memberGoals": [...], "facilityCategories": ["Cardio","Strength","Machines","Functional","Amenities"],
  "facilityStates": [{"value":"in_service","label":"In service"},{"value":"new","label":"New"},{"value":"under_repair","label":"Under repair"}],
  "paymentMethods": [...], "membershipStatuses": [...], "coachingStatuses": [...],
  "rules": {...}, "scoreWeights": [...] }
```

## 1. Login and session

| Call | Notes |
|---|---|
| `POST /auth/sign-in` `{ "phone": "9000000001", "password": "..." }` | Owner and staff. Returns `accessToken` and the gym (`gym.name`). |
| `GET /auth/me` | Session: `name`, role, gym. Reflects profile edits. |
| Sign-out | Client side only (stateless token). No endpoint. |

Demo owner (local data from `scripts/seed-figma-demo.mjs`): phone `9000000001`, password `demo-flow-pass-1`. The older local owner `9708739514` also works with the same password.

## 2. Workspace profile (Figma "Workspace profile" dialog)

`GET /account/profile` and `PATCH /account/profile` (owner, admin, trainer for their own record).

```json
// PATCH body, every field optional
{ "displayName": "Prozone Owner", "jobTitle": "Owner", "contactEmail": "owner@prozone.example" }
// response (both calls)
{ "displayName": "Prozone Owner", "jobTitle": "Owner", "contactEmail": "owner@prozone.example", "mobile": "+919000000001", "role": "owner", "gymName": "Prozone" }
```

Rules: `displayName` 1-100 chars; `jobTitle` up to 80; `contactEmail` empty string (clears) or a valid email up to 254. `mobile` is read-only.

## 3. Business page

`GET /reports/business` (owner, admin). Window for "away" is 14 days.

```json
{ "asOf": "2026-12-19", "gym": {"name": "Prozone"},
  "kpis": {
    "feesCollected": {"month":"2026-12","label":"Dec","totalPaise":1850000,"previousMonthPaise":0,"changePaise":1850000,"changePercent":null},
    "overdue": {"totalPaise":300100,"members":3},
    "renewals": {"windowDays":7,"totalPaise":650000,"members":2},
    "activeMembers": {"total":9,"newThisMonth":2,"atRisk":8} },
  "collections": { "months": [ {"month":"2026-07","label":"Jul","year":2026,"totalPaise":0,"previousMonthPaise":null,"changePaise":null,"changePercent":null}, ... 6 entries, oldest first ],
                   "rangeOptions": [3, 6] },
  "trainers": [ {"id":"..","name":"Priya Raman","clients":3,"score":47,"workoutPercent":17,"awayClients":2,"awayClientsReminded":0} ],
  "atRisk": { "total": 8, "members": [ {"memberId":"..","name":"Divya Krishnan","trainerName":"Priya Raman","daysSinceWorkout":40,"lastWorkoutOn":null,"reminded":false,"suggestedMessage":"Hi Divya, a quick reminder to check your workout plan for the week."} ] },
  "paymentsToCollect": { "total": 3, "notSetMembers": 1,
     "items": [ {"memberId":"..","name":"Divya Krishnan","trainerName":"Priya Raman","planName":"Monthly","amountPaise":150000,"paidUntil":"2026-12-05","daysToDue":-14,"state":"overdue","label":"Overdue 14d","reminded":false,"suggestedMessage":"Hi Divya, a quick reminder to review your gym membership payment."} ] } }
```

UI notes: the 3-month toggle uses the last 3 entries of `collections.months`. `changePercent` is null when the previous month is zero (show "new"). `state` is `overdue | due_today | due_soon`. `amountPaise` is the custom fee, else the plan price, else the last payment. "Remind" sends `POST /members/:id/reminders` with `topic: "payment"` (payments) or `"workouts"` (at-risk); `reminded` then turns true.

## 4. Members directory

`GET /members/directory` (owner, admin, trainer; a trainer only sees their own clients).
Query: `q` (name, or phone digits), `trainerId`, `unassigned=true`, `membership=paid|overdue|due_soon|not_set`, `status`, `days=7|14|30` (default 14).

```json
{ "days":14, "counts":{"all":9,"paid":3,"overdue":3,"due_soon":2,"not_set":1}, "shown":9,
  "members":[ {"id":"..","memberNo":1,"name":"Arjun Mehta","phone":"+919000000101","status":"active","trainerId":"..","trainerName":"Priya Raman",
    "dietType":"non_veg","dietLabel":"Non-veg","goal":"Lose weight",
    "membership":{"status":"paid","label":"Paid till 16 Jan","paidUntil":"2027-01-16","daysToDue":28},
    "activity":{"days":14,"lastWorkoutOn":"2026-12-15","lastWorkoutDaysAgo":4,"workoutsDone":1,"workoutsPlanned":4,"mealPercent":75},
    "weights":{"currentKg":87.1,"idealKg":66.6,"targetKg":80} } ] }
```

Membership labels: `Paid till 16 Jan`, `Due in 1d`, `Due today`, `Overdue 15d`, `Not set`. `counts` ignore the search and filters so the filter chips keep stable numbers.

Older `GET /members` still works; its rows now also carry `membership`, and `?fee=not_set` is accepted.

## 5. Add or edit a member

`POST /members` (owner, admin)

```json
{ "name":"Arjun Mehta", "phone":"9000000101", "dietType":"non_veg", "goal":"Lose weight", "heightCm":176, "weightKg":92.4,
  "idealWeightKg":66.6, "targetWeightKg":80, "trainerId":"..", "feePlanId":"..", "customFeePaise":null,
  "paidUntil":"2027-01-16", "joinedOn":"2026-10-26" }
```

`weightKg` also becomes `startWeightKg`. `customFeePaise` is for "Custom" fees (member then shows `planName: "Custom"`). `paidUntil` lets an owner enter an existing membership. Response has `{ member, inviteToken }`.
`PATCH /members/:id` accepts the same fields plus `startWeightKg` and `customFeePaise`.
Phone is not editable (see "not added").

## 6. Member workspace

| Screen part | Call |
|---|---|
| Header, body, fees | `GET /members/:id` |
| Plan for a range | `GET /members/:id/plan?from=YYYY-MM-DD&to=YYYY-MM-DD` |
| Save a whole day (meals + workout) | `PUT /members/:id/plan/:date` (204) |
| Copy a day | `POST /members/:id/plan/copy` `{ fromDate, toDates[] }` |
| Apply a diet template | `POST /members/:id/plan/apply-template` |
| Body and goal dialog | `PUT /members/:id/goal` |
| Log a weight | `POST /members/:id/weights` `{ onDate, weightKg }` |
| Record payment | `POST /members/:id/payments` |
| Reminder | `POST /members/:id/reminders` |

`GET /members/:id` adds: `memberNo`, `heightCm`, `idealWeightKg`, `targetWeightKg`, `startWeightKg`, `customFeePaise`, `planName`, `membership` (as above), `currentWeightKg`, `bmi`, `healthyRangeKg: [min, max]`, `trainer`, `feePlan`, `payments[]` (each with `planName`, `periodStart`, `periodEnd`).

Save day:

```json
PUT /members/:id/plan/2026-12-19
{ "meals": [ {"slot":1,"description":"Idli x3, sambar","calories":330,"proteinG":11.5} ],
  "workout": { "title":"Full body A", "details":"Goblet squat | 4 × 10\nPlank | 3 × 40 s", "note":"Warm up first" } }   // workout may be null to clear
```

Plan response day: `{ date, meals:[{slot,description,calories,proteinG,status}], workout:{title,details,note,status}|null }`. `slot` is 1-5 and unique per day (duplicate gives 400). `proteinG` accepts decimals.

Apply template: `{ "templateId":"..", "startDate":"2026-12-21", "overwrite":true, "variant":"veg" }`. `variant` defaults to the member's diet. Weekly templates apply that weekday's meals. Response: `{ applied:[dates], skipped:[dates], empty:[dates] }`. If the chosen variant has no meals for that weekday the API returns 400 "This variant has no meals for the selected weekday."

Goal: `{ "goal":"Lose weight", "startWeightKg":92.4, "idealWeightKg":66.6, "targetWeightKg":80 }` (decimals accepted).

Payment: `{ "amountPaise":400000, "method":"upi", "months":3 | "feePlanId":"..", "paidOn":"2026-12-19", "paidThrough":"2027-03-19" }`. Give months, a plan, or `paidThrough`; `paidThrough` must be on or after `paidOn` (400 otherwise). With `feePlanId` the plan also becomes the member's plan. Response includes `paidUntil`.

Reminder: `{ "message":"...", "topic":"workouts|payment|general" }`.

## 7. Client performance

`GET /coaching/clients?days=14&trainerId=&unassigned=true` (owner, admin, trainer own clients).
Each row (existing fields kept) now also has `coachingLabel` (`On track | Needs attention | At risk | Getting started`), `goal`, `membership`, `workoutsDone`, `workoutsPlanned`, `lastWorkoutOn`, `lastWorkoutDaysAgo`, `currentWeightKg`, `weightChangeKg`, `target:{percent,remainingKg}`, `nextDays:{planned,of:3,label}`.
Top level adds `labelCounts` (`{"On track":n,...}`) and `adherence:{workoutsDone,mealsHad}`.

`GET /members/:id/progress?month=YYYY-MM` (the member progress sheet):

```json
{ "consistency":{"days":14,"workoutsDone":1,"workoutsPlanned":4,"mealPercent":75,"currentStreak":0,"lastWorkoutOn":"2026-12-15","lastWorkoutDaysAgo":4},
  "month":{"month":"2026-12","label":"December 2026","workoutsDone":1,"workoutsPlanned":4,"mealsHad":12,"mealsPlanned":16,"mealPercent":75,"bestStreak":1,"daysMissed":3,"skippedMeals":[{"slot":1,"label":"Breakfast","count":2}]},
  "body":{"heightCm":176,"currentKg":87.1,"startKg":92.4,"idealKg":66.6,"targetKg":80,"bmi":28.1,"healthyRangeKg":[57.3,70.9],"progress":{"percent":43,"remainingKg":7.1,"changeKg":-5.3,"direction":"lost"}},
  "weights":[{"onDate":"2026-10-26","weightKg":92.4}, ...] }   // oldest first
```

## 8. Trainer performance

`GET /coaching/trainers?days=14`. Per trainer: `score`, `components:{plansReady,awayReminded,workoutsDone,mealsHad}`, `clients`, `awayClients`, `awayClientsReminded`, `remindersSent` (payment reminders do not count), `plannedThrough`, `lastPlannedAt`, `lastPlannedDaysAgo`, `avgProgressPercent`, `onTrack`, `atRisk`. Top level adds `scoreWeights` (`plansReady 35`, `awayReminded 25`, `workoutsDone 25`, `mealsHad 15`).

## 9. Trainers and the trainer profile form

`GET /staff` (rows now carry `experienceYears`, `certification`, `floorHours`, `clients`). `POST /staff` and `PATCH /staff/:id`:

```json
{ "name":"Priya Raman", "phone":"9000000011", "role":"trainer", "speciality":"Fat loss and nutrition", "bio":"...",
  "experienceYears":8, "certification":"ACE CPT, Precision Nutrition L1", "floorHours":"6-10 am, 5-8 pm" }
```
`experienceYears` is an integer 0-60 or null; text fields can be cleared with null on PATCH. Create returns `{ staff, inviteToken }`.

## 10. Fee plans

`GET /fee-plans` (each plan has `members`, the count on that plan), `POST /fee-plans`, `PATCH /fee-plans/:id`, `DELETE /fee-plans/:id`. Body `{ name, months, pricePaise, active }`. Editing the name alone no longer changes `active`.

## 11. Gym profile

`GET /gym`, `PUT /gym` (owner, admin).

```json
{ "name":"Prozone", "phone":"+91 90000 00001", "address":"Dindigul, Tamil Nadu", "about":"...",
  "schedule":[ {"day":"Monday","key":"mon","closed":false,"opens":"06:00","closes":"10:00","eveningOpens":"17:00","eveningCloses":"21:00"}, ... 7 rows Mon..Sun ] }
```
`schedule` is always 7 rows. An empty `eveningOpens` or `eveningCloses` means a single session. Times must not overlap (400). Response also has `timezone: "Asia/Kolkata"`, `openNow`, `hoursSet`, and the older `hours` object. Changing `name` renames the gym everywhere.

## 12. Facilities

`GET /facilities`, `GET /facilities/summary`, `POST /facilities`, `PATCH /facilities/:id`, `DELETE /facilities/:id`.

```json
{ "name":"Air bikes", "category":"Cardio", "quantity":3, "state":"new", "notes":"Ask a trainer for an intro" }
// row: adds id, stateLabel:"New", and the older status "working"|"under_repair"
// summary: {"entries":9,"totalQuantity":43,"underRepair":1,"byCategory":{"Cardio":3,...}}
```
`category` is one of the five fixed values (default Amenities). `quantity` 1-999999. `state` is `in_service | new | under_repair`. The older `status` field is still accepted and mapped.

## 13. Diets (weekly templates)

`GET /library/diet-plans`, `POST /library/diet-plans`, `PATCH /library/diet-plans/:id`, delete with the older `DELETE /library/diet-templates/:id`. The older `GET /library` also lists them with `weeks`.

```json
{ "name":"Balanced vegetarian",
  "weeks": { "veg": { "mon":[{"slot":1,"description":"Ragi dosa x2, sambar","calories":340,"proteinG":12.5}], "tue":[], ..., "sun":[] },
             "non_veg": { "mon":[], ... } } }
```
Both `veg` and `non_veg` are required with all 7 weekdays. A duplicate slot in one day is 400. Older one-day templates are served as weeks (their meals on every weekday).

## 14. Workouts

`GET /library` (`workouts[]`), `POST /library/workouts`, `PATCH /library/workouts/:id`, `DELETE /library/workouts/:id`.

```json
{ "name":"Full body A", "goal":"Strength", "minutes":50,
  "exercises":[ {"name":"Goblet squat","prescription":"4 × 10"}, {"name":"Plank","prescription":"3 × 40 s"} ] }
```
`details` is the text form (`name | prescription` per line) and stays in sync both ways, so edits from the mobile apps keep working. Week templates: `GET|POST /library/workout-weeks`, `PATCH|DELETE /library/workout-weeks/:id` with `{ "name":"Fat loss week", "days":[uuid|null x7] }` (Mon..Sun, workout ids from the library; response adds `scheduledDays`). Deleting a workout clears it from the week templates.

## 15. Onboarding and starter content

New gyms are seeded with: 7 workouts (with focus, minutes, exercise sequences), 2 week templates (Fat loss week, Muscle gain split), 9 facilities (with category, quantity, state), 3 weekly diet plans (Balanced vegetarian 1800, Balanced non-veg 2000, Muscle gain), fee plans and legal templates. Existing gyms were backfilled by `scripts/backfill-figma.mjs`.

## 16. Reminders

`POST /members/:id/reminders` with `topic`. Topics: `workouts`, `payment`, `general`. Reminders appear in the member app. Payment reminders are shown in `paymentsToCollect[].reminded` and do not count in the trainer score.

## Not added, and why

| Figma shows | Decision |
|---|---|
| Edit a member or trainer phone | Phone is the login identity, so changing it would break sign-in and invites. Delete and re-add instead. |
| Fee up to 999,999,999 and months up to 1200 | We cap months at 36 and fees at 100,000,000 paise (Rs 10 lakh). Real fees are far below this and the cap blocks typos. |
| "Estimated target date" text | Reference-only text in the prototype; no data to compute it honestly. |
| Applying a week of workouts to a member | The prototype does not do it either; week templates are only stored. |
| Real WhatsApp sending | Reminders are stored and shown in the member app. WhatsApp needs a provider contract. |
| Password reset screen | Owners re-issue invites and use the login toggle that already exists. |
| Sign-out endpoint | Stateless token, handled client side. |
| Session-only behaviour and the demo flag | Prototype-only; the real app persists everything. |

## Notes for the porting agents

- Numbers: `weightKg`, `idealWeightKg`, `targetWeightKg`, `proteinG` can be decimals (JSON numbers).
- Trainer tokens get 403 on `/reports/business`, `/gym` writes, `/fee-plans` writes and `/facilities` writes; hide those screens for trainers.
- Validation errors come back as 400 with a message string or list; show the first.
- Seed a Figma-like demo gym with `API_URL=http://localhost:5010 node --env-file=.env scripts/seed-figma-demo.mjs`.
