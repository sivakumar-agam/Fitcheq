# Trainer app: UI/UX audit and direction

Scope: every screen, sheet and dialog in `trainer_mobile/` (Flutter), compared with the member app
(`member_mobile/trainer_mobile/`). Written before the redesign; the "Fix" lines are what was then implemented.

## 1. Shared mobile design system (member + trainer)

### Colour roles (dark first)

| Role | Dark | Light | Used for |
| --- | --- | --- | --- |
| Canvas | `#0d0d0f` | `#f7f7fa` | Page background, under the gold and blue glow |
| Panel (glass) | `#202023` at 64% | `#ffffff` at 72% | Cards, sheets, bottom bar. Solid when the OS asks for high contrast |
| Edge | `#323237` / white 15% | ink 16% | Card and input borders, dividers |
| Ink | `#f7f7f8` | `#171717` | Body text and headings |
| Muted | `#a6a8b2` | theme hint | Secondary text, captions, inactive icons |
| Gold | `#e9c447` | `#7a5a06` for text and icons | Primary action, selection, card heading icons |
| On gold | `#171717` | same | Text on gold buttons |
| Good | `#2e9e50` | same | On track, done, had, working |
| Warn | `#d08a12` | same | Needs attention |
| Bad | `#c7382f` | same | At risk, away, skipped, destructive |
| Info | `#6b7bb5` | same | New / getting started |

Rule: a status colour never stands alone. It always comes with a text label (chip, caption or button label).

### Type scale (Inter)

| Token | Size / weight | Used for |
| --- | --- | --- |
| Display | 40 / 800 | One hero number per screen (score) |
| Title | 26 / 800 | Screen title, greeting |
| Name | 22 / 800 | Person or gym name in a hero card |
| Heading | 16 / 700 | Card heading (always with a 22 px icon in front) |
| Body | 14-15 / 400-600 | Rows, values (600 for values) |
| Caption | 12-13 / 400-700 | Hints, chips, eyebrows |

### Spacing and shape

- Spacing steps: 4, 8, 12, 16, 24. Page gutter 16. Gap between cards 12 to 14. Card padding 16 to 18.
- Radii: cards and sheets 18, buttons and inputs 12, row highlights and mark buttons 10, chips and pills 99.
- Content width: at most 560 px, centred, so tablets do not get stretched cards. From 320 px up nothing may overflow.
- Touch targets: 48 x 48 minimum for anything tappable (icon buttons, chips, mark buttons, list rows are 52+).

### Components

- **Buttons**: one gold button per view for the main action (48 high, gloss, dips on press, shows busy spinner and a "Saved" tick).
  Outlined button for secondary actions (radius 12). Text button for tertiary and dialog actions. Destructive actions are red outlined or red text.
- **Cards**: `GlassCard` (blur 18, sheen, shadow). Every card starts with `CardHeading`: gold icon, 16/700 title, optional count badge or action.
- **Inputs**: filled, radius 12, gold 2 px focus ring, label inside, helper and error text below. Numeric fields get numeric keyboards.
- **Chips**: status chip (dot + label), filter pill (label + count, gold when selected), count badge.
- **Icons**: Material outlined set, 22 px in headings, 20 px in rows. No text inside illustrations. Emoji only in empty states and success toasts.
- **Empty state**: code-drawn illustration + one sentence saying what to do next. **Loading**: skeleton cards with shimmer.
  **Error**: glass card with the message and a gold "Try again".
- **Snackbar**: floating, radius 12, icon + message (tick for success, warning for errors).
- **Sheets**: bottom sheets (drag handle, title, content, action at the bottom) for anything picked or confirmed with one thumb. Dialogs only for small forms.

### Motion

| What | Duration | Curve |
| --- | --- | --- |
| Press dip (scale 0.97) | 110-120 ms | ease out |
| Mark button, chip, day selection | 180-220 ms | ease out |
| Tab cross-fade with a slight rise | 220 ms | ease out cubic |
| Step swap, expand / collapse | 240-260 ms | ease out cubic |
| Card entrance (fade + 12 px rise), 55 ms stagger | 350 ms | ease out cubic |
| Numbers, bars, rings, charts | 650-900 ms | ease out cubic |

Everything is finite except the loading shimmer and the thin refresh line. With "reduce motion" on, every animation jumps to its final state.

## 2. What the member app did better (before this pass)

1. Card headings have an icon (`CardHeading`); the trainer app had bare text headings.
2. Hero header on Today: greeting, date and a progress ring with a one-line summary. The trainer hero had only text.
3. `MarkButton` pops and gives haptic feedback when it becomes active.
4. Tabs cross-fade with a slight rise; the trainer tabs only faded.
5. Theme: outlined buttons with 12 radius and a visible edge, rounded snackbars, soft dividers. The trainer theme lacked these.
6. Numbers count with fixed-width digits (no jitter).
7. Hero art turns into place once; the trainer art was static.
8. Me: the deletion request turns into a confirmation card after sending.

What the trainer app already did better and keeps: entrance groups that do not replay on scroll, the step swap on sign-in, the "Saved" tick on gold buttons, the sliding tab marker.

Problems in both: every tab loaded on launch (4 to 6 slow calls at once), every visit showed skeletons again, no content max width on tablets, no legal documents anywhere.

## 3. Screen by screen

### 3.1 Sign in: phone step
- Purpose: enter the mobile number, get a code.
- Problems: no icon on the field; no link to the terms a user accepts by signing in; help text and button compete.
- Fix: phone icon in the field; help text under the button in muted caption; "By continuing you agree to the Terms and Privacy Policy" as a 48 px text link that opens the legal screen (works signed out).

### 3.2 Sign in: code step
- Purpose: enter the 6-digit code.
- Problems: three stacked text buttons of the same weight ("Sign in", "Send a new code", "Use a different number").
- Fix: keep the gold primary; the two secondary actions stay text buttons but in one wrapped row with icons, so the card is shorter on 320 px phones. Auto-submit at 6 digits stays.

### 3.3 Sign in: gym choice
- Purpose: pick the gym when the number belongs to several.
- Problems: plain outlined buttons, no icon, "Back" looks like a fourth gym.
- Fix: each gym is a 52 px row button with a storefront icon and a chevron; "Back" gets a back arrow and sits apart.

### 3.4 Today
- Purpose: who needs the trainer today.
- Problems: the most urgent list ("Follow up today") was fourth, below the greeting, five counters and a tall score card: one to two screens of scrolling before the first action. "Remind" was a small text button. Section headings had no icons. Empty sections were plain grey text. The score card loaded with the screen even when not visible, and switching 7/14/30 days blanked it.
- Fix: order is now hero (greeting, date, ring showing clients on track, one-line summary), **Follow up today**, **Needs a plan**, client status counters, score, Came today. Every follow-up row has a 48 px tonal **Remind** button; every "needs a plan" row has a **Plan** button. Headings get icons and count badges. Empty sections get a short illustrated line. The counters become a two-column grid of labelled tiles (colour + label + number). The score remembers each period, so switching back is instant.

### 3.5 Clients list
- Purpose: find a client, see their 7-day picture, open them.
- Problems: search only; no way to see "everyone at risk" without scrolling the whole list; no result count; the search field had no clear button; Remind was a text link in the card footer.
- Fix: search (with clear button) plus a horizontally scrolling row of filter pills: All, At risk, Needs attention, Away, On track, New, each with its count, computed from the list already loaded. A caption says how many are shown. "No clients match" offers "Clear filters". Card rows keep avatar, name, status chip (dot + label), two labelled bars; the away line gets a tonal Remind button.

### 3.6 Client detail: shell
- Purpose: one client, Plan and Profile.
- Problems: segmented control without icons; both tabs loaded at once (4 calls) although only Plan is visible.
- Fix: icons on the two segments; Profile loads on first visit; both tabs show remembered data instantly on a second visit.

### 3.7 Plan editor: day strip
- Purpose: choose the day to plan (6 days back, 13 ahead).
- Problems: opened scrolled to the oldest day, so today was off screen on small phones; "has a plan" was only a grey caption; changing day silently threw away unsaved typing.
- Fix: the strip opens with today in view; each day shows a gold dot when it has a plan (a tick when the workout is done) plus the caption; changing day with unsaved changes asks Save / Discard first.

### 3.8 Plan editor: meals
- Purpose: write up to five meals for the day and tick them off for the client.
- Problems: one very long card with 15 always-open fields; no way to see at a glance which meals are planned; "Save meals" sat below all of them, far from the thumb; the hint "Empty rows are removed" was easy to miss.
- Fix: one collapsible glass card per meal. The header shows a meal icon, the name, a one-line summary and a labelled indicator (green tick "Planned", hollow circle "Empty", or "Had" / "Skipped"). Tapping opens the fields and the Had it / Skipped buttons. The first empty meal opens by itself. A summary line above says "2 of 5 meals planned".

### 3.9 Plan editor: workout
- Purpose: set the day's workout, from the library or typed.
- Problems: a dropdown for the library that reset after picking; the title label carried an instruction ("empty clears the workout"); its own save button.
- Fix: card heading with icon and status; a "Pick from library" button opens the library picker sheet; helper text under the title explains clearing; the shared save bar saves it.

### 3.10 Plan editor: library picker (new sheet)
- Purpose: choose a saved workout.
- Problems (dropdown): long names were cut, no details visible, small targets.
- Fix: bottom sheet listing each workout with name and two lines of details, 56 px rows. Empty library says where to add workouts.

### 3.11 Plan editor: copy day
- Purpose: repeat this day on the next days.
- Problems: a button plus a separate dropdown for the number of days; the "replace" checkbox was shared with templates and sat far below.
- Fix: one "Copy this day forward" row opens a sheet: day-count pills (1, 2, 3, 5, 7), a "Replace days that already have a plan" switch with its explanation, and a gold Copy button at the bottom. Disabled, with a reason, while there are unsaved changes.

### 3.12 Plan editor: diet template
- Purpose: fill meals from a saved template.
- Problems: dropdown + button + another dropdown; hidden entirely when there were no templates, with no hint that the feature exists.
- Fix: one "Fill meals from a template" row opens a sheet: template list (name, veg / non-veg, meal count), day-count pills (1, 3, 7), the replace switch, gold Fill button. With no templates the row says "Add one in Library".

### 3.13 Plan editor: saving
- Problems: two save buttons in two places; no sign of unsaved changes; success was a snackbar only.
- Fix: a sticky glass save bar slides up from the bottom while there are unsaved changes ("Unsaved: meals, workout", Discard, gold Save). It saves what changed with the same API calls as before, shows the "Saved" tick, then a success toast. Leaving the screen with unsaved changes asks first.

### 3.14 Client detail: Profile
- Purpose: the client's body data, goals, activity and weight history.
- Problems: ten label/value rows of equal weight; the two actions stacked full width in the middle of the card; headings without icons; charts had a legend only as a sentence.
- Fix: a stat grid on top (Weight now, Target, BMI, To target) in two columns, then the details card (phone, goal, diet, height, ideal weight, healthy range) with icons; "Log weight" (gold) and "Set goals" (outlined) side by side; Activity, Weight trend and Weight history each with an icon heading; the activity legend is three labelled colour keys.

### 3.15 Remind (was a dialog, now a sheet)
- Purpose: review the ready WhatsApp message and send it.
- Problems: centre dialog, small text buttons at the top right of the keyboard, no hint of what happens.
- Fix: bottom sheet with the client name, days away, the editable message, a caption ("Opens WhatsApp and logs the reminder") and a full-width gold "Open WhatsApp". Same API call.

### 3.16 Log weight dialog
- Problems: no busy state (double taps could log twice); no success feedback.
- Fix: busy state on Save, kg suffix, success toast "Weight logged".

### 3.17 Weight goals dialog
- Problems: long labels were cut on 320 px; narrow dialog.
- Fix: wider dialog (16 px inset), shorter labels with the explanation in helper text; unchanged validation and API call.

### 3.18 Library tab
- Purpose: saved workouts and diet templates.
- Problems: heading art differed from every other card; rows had no leading icon; empty states did not say what a workout or template is for; after every edit the whole screen went back to skeletons.
- Fix: icon headings with count badges and a tonal "Add" button; rows with leading icon, two-line details, 48 px edit and delete buttons; empty states explain the benefit; after an edit the list refreshes in place with the thin progress line.

### 3.19 Library dialogs (workout, diet template, delete)
- Problems: narrow dialogs squeezed the calories / protein fields; "Delete" looked the same as "Keep it".
- Fix: 16 px inset so fields have room; Delete is red; success toasts ("Workout saved").

### 3.20 Me
- Purpose: who is signed in, gym information, legal, sign out.
- Problems: details card without heading or icons; the gym section was an outlined button that looked like an action; no legal documents; the red deletion button had the same visual weight as Sign out.
- Fix: hero card (avatar, name, gym, art) like the member app; "My details" card with icon rows; two 60 px menu rows in glass cards: "Gym details" (expands in place) and "Terms and policies" (opens the legal screen); Sign out as the outlined button; "Request account deletion" as a quieter red text button below.

### 3.21 Gym section (inside Me)
- Problems: headings without icons; facility status was colour + word but small; skeleton every time it was opened.
- Fix: icon headings, open-now chip, facility status chips (dot + label), remembered data shown at once when reopened.

### 3.22 Deletion request dialog
- Problems: after sending, nothing on screen showed that a request was pending.
- Fix: same dialog and API call; after sending, the button is replaced by a confirmation card ("Request sent to your gym owner").

### 3.23 Terms and policies (new)
- Purpose: read the Terms, Privacy Policy and data policies, signed in or not.
- Fix: list from `GET /public/legal` (title, version, updated date), each opening `GET /public/legal/:slug` (note + headed sections). Skeleton while loading, friendly error with Try again, remembered copy shown instantly next time.

## 4. Perceived speed

- Stale-while-revalidate: GET answers are remembered in memory (`api.cached(path, query)`). A screen that has a remembered answer shows it at once and refreshes behind a thin gold line; skeletons only on the very first load.
- Identical GETs that overlap share one request.
- The memory is cleared on sign-out and after any change (POST, PUT, PATCH, DELETE), so nothing stale survives an edit.
- Only the visible tab loads; the others load on first visit and then stay alive.

## 5. Responsive rules

- 320 px: every row lets its text shrink or wrap; pills and the day strip scroll sideways; button pairs wrap.
- 600 px and up: content is centred at 560 px; sheets and dialogs are limited to 560 px.
- Two columns: status counters, profile stats, calories / protein fields.
