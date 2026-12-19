# Member app: UI/UX audit and direction

Scope: the Flutter member app in `member_mobile/trainer_mobile` (the folder is misnamed; it is the member app).
Every screen, sheet and dialog was read in code and checked at 320x640 and 800x1280 in widget tests.
Each entry lists the purpose, the problems found, and the fix. Fixes marked "shared" are made once in
`lib/glass.dart`, `lib/widgets.dart`, `lib/motion.dart` or `lib/api.dart` and reused.

## 1. Shared mobile design system

These rules apply to the member app and are meant to be the same in the trainer app.

### Colour roles (dark first)

| Role | Token | Value | Used for |
| --- | --- | --- | --- |
| Canvas | `FQ.graphite` | `#0d0d0f` | App background, under the gold and blue glow |
| Panel | `FQ.surfaceDark` | `#202023` | Glass cards, dialogs, bottom bar (64 to 72% opaque, solid in high contrast) |
| Edge | `FQ.edge` | `#323237` | Card borders, dividers, input outlines |
| Ink | `FQ.ink` | `#f7f7f8` | Primary text |
| Muted | `FQ.muted` | `#a6a8b2` | Secondary text, hints, inactive icons |
| Gold | `FQ.gold` | `#e9c447` | The one accent: primary button, active tab, heading icons, progress |
| Gold ink | `FQ.goldInk(context)` | gold on dark, `#7a5a06` on light | Small gold text and links, so they stay readable on light |
| Good / Warn / Bad | `FQ.good` `FQ.warn` `FQ.bad` | `#3fb56a` `#e0a030` `#e5645a` | Status only, and always with a text label and an icon |

Light theme stays available (it follows the phone), using white panels on `#f7f7fa`.
Rule: colour never carries meaning alone. Every status colour is paired with a word ("Paid up", "Under repair") and an icon.

### Type scale (`FQText`)

| Style | Size / weight | Used for |
| --- | --- | --- |
| display | 26 / 800 | Screen titles, greeting |
| title | 20 / 800 | Big numbers, names |
| heading | 16 / 700 | Card headings |
| body | 15 / 400, line height 1.35 | Content |
| label | 13 / 600 | Row labels, chips, overlines |
| caption | 12 / 400 | Dates, footnotes |

Text scales with the phone's font size setting; rows wrap rather than truncate.

### Spacing, radii, elevation

- Spacing steps: 4, 8, 12, 16, 24 (`Gap.xs/s/m/l/xl`). Screen gutter 16. Gap between cards 12. Card padding 16.
- Radii: cards and dialogs 18, buttons and inputs 12, chips fully round.
- One elevation: the glass card shadow. No nested cards; rows inside a card are separated by a hairline divider.
- Content column is at most 560 px wide and centred, so tablets do not get stretched lines (`PageList`).

### Components

- Buttons: one gold primary per screen or dialog (`GoldButton`, 48 px high). Secondary is outlined. Tertiary is a text button. All are at least 48 px high.
- Cards: `GlassCard` with `CardHeading` (gold Material icon, title, optional trailing chip).
- Inputs: filled, outlined, 12 radius, gold focus ring, label always visible, error text below and announced.
- Chips: `StatusChip` (icon + label, tone good/warn/bad/neutral/gold).
- Rows: `InfoRow` (icon, label, value) for read-only facts, `NavRow` (icon, title, chevron, 56 px) for things you can open, `TickTile` for things you tick off.
- Dialogs: `FqDialog` (icon in title, scrollable body, text Cancel plus one primary action, 16 px screen inset so it fits 320 px phones).
- Empty content: `EmptyState` (illustration + sentence) for a whole screen, `QuietLine` (icon + neutral sentence) inside a card, `GuidanceCard` for general default content, always labelled "General guidance".
- Loading: skeleton cards only on a true first load. If anything is remembered, the remembered data is shown with a 2 px gold progress line on top.
- Errors: `ErrorState` (icon, plain sentence, Try again). If remembered data exists the data stays and a small "Could not refresh" bar appears instead.

### Icons

Material icons, outlined or rounded, 20 to 22 px, gold on card headings and muted on rows. The code-drawn art
(dumbbell, kettlebell, pulse, bowl) is used only as illustration: hero, empty states. No text inside illustrations.
Emoji only in empty states and success toasts, never in headings, buttons or data.

### Motion

| Use | Duration |
| --- | --- |
| Press feedback | 110 ms |
| State change (tick, chip, colour) | 220 ms |
| Tab change, step change | 220 to 280 ms |
| Card entrance (staggered 55 ms) | 350 ms |
| Counts, bars, rings | 700 to 900 ms, once |
| Celebration | 1100 ms, once |

Everything is finite except the loading shimmer. With "reduce motion" on, every animation jumps to its end state
and the celebration is replaced by its still end state and a message.

### Touch and accessibility

- Touch targets are at least 48x48.
- Decorative art is hidden from screen readers; tick rows announce their state ("Breakfast, had it").
- Glass turns solid when the phone asks for high contrast.
- Content never hides behind the bottom bar (lists add the bar height to their bottom padding).

## 2. Cross-cutting problems found

| # | Problem | Fix |
| --- | --- | --- |
| C1 | Tokens were the old gold `#e0b43f` on `#171717`/`#242428`; error red and success green were hard-coded in six files. | Tokens updated to the values above; status colours come from `FQ`. Shared. |
| C2 | Every tab loaded on launch (9 calls, `/me/profile` three times, `/me/reminders` twice, plus `/me/profile` again from the consent gate). On a 0.4 s API this is the main cause of the slow start. | In-memory GET cache with stale-while-revalidate, identical in-flight GETs shared, tabs load on first visit. Shared (`api.dart`, `LoadView`, `HomeShell`). |
| C3 | A tab that had loaded never refreshed unless pulled. Editing the goal in Progress left Me showing the old one. | A tab refreshes quietly when it is opened after any change was saved. Shared. |
| C4 | List bottom padding ignored the frosted bottom bar, so the last 80 px of every tab (for example Sign out) sat under it. | `PageList` adds the bar height. Shared. |
| C5 | On tablets cards stretched to the full 800 px. | `PageList` centres a 560 px column. Shared. |
| C6 | Error states were a bare sentence in a card; a failed refresh silently did nothing. | `ErrorState`, and a "Could not refresh" bar over remembered data. Shared. |
| C7 | Empty sections were either a single grey sentence or hidden (events, messages, payments), so the screen changed shape between gyms. | Sections always show; empty ones carry a `QuietLine` or a `GuidanceCard`. Shared, text in `lib/defaults.dart`. |
| C8 | Headings mixed code-drawn art and Material icons at different sizes; info rows had no icons. | Material icon on every card heading and info row; art only for illustration. |
| C9 | Dialogs used default insets (240 px wide content on a 320 px phone), two text buttons of equal weight, and log-weight had no busy state (double submit possible). | `FqDialog`: 16 px inset, one filled primary action, busy state. Shared. |
| C10 | Some targets were 44 px (tick buttons, text buttons). | 48 px minimum in the theme and in `TickTile`. Shared. |
| C11 | No way to read terms or policies anywhere. | "Terms and policies" screen, reachable from Me, sign-in and the privacy notice. |

## 3. Screen by screen

### 3.1 Launch (session check)

- Purpose: wait while the stored session is checked.
- Problems: a bare spinner on an empty screen; looks like a hang on a slow network.
- Fix: branded splash (hero art, app name, thin progress line), announced as "Loading".

### 3.2 Sign in: phone step

- Purpose: enter the mobile number and ask for a code.
- Problems: the helper text sits below the button, where it is read after the action; no legal line; error text is only red; number field accepts letters.
- Fix: helper moved above the field as the step subtitle; digits-only input; error text gets an icon; a 48 px "By continuing you agree to the Terms and Privacy Policy" link under the button opens the legal screen without being signed in.

### 3.3 Sign in: code step

- Purpose: enter the 6-digit code.
- Problems: three stacked text actions of equal weight below the button; resend countdown is fine.
- Fix: "Send a new code" and "Use a different number" kept as two clear 48 px text buttons, auto-submit at 6 digits kept. Same legal line.

### 3.4 Sign in: gym choice

- Purpose: pick a gym when the number belongs to several.
- Problems: plain outlined buttons with no affordance that they are a list; "Which gym?" is a weak prompt; Back is easy to miss.
- Fix: each gym is a `NavRow` with a gym icon and chevron, prompt reads "Which gym are you signing in to?", Back is a 48 px text button with an arrow.

### 3.5 Privacy notice (consent gate)

- Purpose: read and accept the notice before first use.
- Problems: loading is a bare spinner; the error card is unstyled; nothing tells the member the text scrolls; no link to the full policies; on a tablet the text runs 760 px wide.
- Fix: same splash while loading, `ErrorState` with Try again and Sign out, 560 px column, a "Read all terms and policies" link, the notice version shown as a caption. GET `/privacy-notice` and POST `/me/consent` unchanged.

### 3.6 Today (with a plan)

- Purpose: the heart of the app. See today's workout and meals and tick them off.
- Problems:
  - Ticking took one tap, then a full reload (0.8 s or more) before anything changed, and all buttons were disabled meanwhile.
  - Two equal buttons per item ("Had it" / "Skipped") made the common action no more obvious than the rare one; five meals meant ten buttons.
  - Nothing happened when the day was complete.
  - The weekly numbers sat above today's list, pushing the things to do below the fold on small phones.
  - 44 px targets.
- Fix:
  - `TickTile`: the whole row and its large round check are one tap for "done"; it flips instantly (optimistic), with a haptic, and saves in the background. A failed save flips back and says so. Several items can be ticked in a row without waiting.
  - "Skip" is a quiet secondary text action on the right; a skipped item shows a labelled "Skipped" state and "Undo".
  - Order is now: greeting with ring, gym message, workout, meals, then "This week".
  - When the last item is ticked: the ring becomes a check, a short gold burst plays once, and a toast says the day is done (still, with the toast only, under reduce motion).

### 3.7 Today (no plan, or part of a plan)

- Purpose: reassure the member and give them something useful.
- Problems: one grey sentence; "0/0" in the ring and two "0 of 0" bars looked broken.
- Fix: friendly illustrated card ("Your plan is on its way"), the ring and weekly bars are hidden when nothing is planned, and a "While you wait for your plan" guidance card with five general habits, labelled as general guidance and not the trainer's plan. If only the workout or only the meals are missing, that card shows a neutral line with an icon.

### 3.8 Plan

- Purpose: read-only view of the next 7 days.
- Problems: empty state was a sentence; days with nothing planned looked like errors; today's card was marked only by a small pill; meal lines were all muted text, hard to scan.
- Fix: same illustrated state plus the guidance card when the week is empty; "Rest day" neutral line with an icon for empty days; today's card gets a gold "Today" chip; workout and meal lines carry Material icons, meal slot in label style and the dish in body style.

### 3.9 Progress

- Purpose: see weight, BMI, target and trend; log a weight; edit details.
- Problems: six-cell grid with an empty sixth cell and 12 px labels; cramped at 320 px; the chart has no start and end labels; with fewer than two weights there was one line of hint; two full-width buttons inside the stats card blurred what the card is.
- Fix: responsive `FactGrid` (2 columns on phones, 3 when wide) with icons; chart gets first and latest labels and a text summary for screen readers; "How to weigh yourself" guidance card when there are fewer than two weights; actions move to their own row (gold "Log my weight", outlined "Edit my details"); history rows show the change since the previous entry with an arrow icon and a word.

### 3.10 Log my weight (dialog)

- Purpose: record today's weight.
- Problems: no busy state (double taps saved twice), Save was a text button equal to Cancel, keyboard "done" did nothing, the field started empty.
- Fix: `FqDialog`, gold Save with busy state, keyboard submit saves, last weight shown as helper text, error stays in the field.

### 3.11 Edit my details (dialog)

- Purpose: change height, target weight, goal and diet.
- Problems: only reachable from Progress although the goal is shown on Me; chips had no icons; same button weight issue.
- Fix: `FqDialog`, also opened from Me ("Edit my details" row); diet chips keep a check mark when selected; validation and the PATCH body unchanged.

### 3.12 Gym

- Purpose: gym details, hours, membership, reminders, facilities, events, messages.
- Problems: label/value rows without icons; fee status was plain text; events and messages disappeared when empty; facility "Under repair" and "Closed" used the same red; long page with no order of importance.
- Fix: order is gym card (open-now chip), membership (fee `StatusChip`: paid good, due soon warn, overdue bad, each with icon and word), hours (today highlighted and labelled "Today"), reminders, facilities, events, messages. Every section always shows; empty ones use a neutral line with an icon from `defaults.dart`. Icons on every row.

### 3.13 Me

- Purpose: identity, goal, payments, legal, deletion request, sign out.
- Problems: goal was shown but could not be edited here; payments hidden when empty; two identical outlined buttons for "Request account deletion" and "Sign out" (a destructive and a routine action looking the same); sign out was one accidental tap away from needing a new SMS code; no legal entry.
- Fix: profile header; "My details" card (goal, diet, height, target) with an "Edit my details" row; payments always shown; an "Account" card of `NavRow`s: Terms and policies, Request account deletion, Sign out. Sign out asks for one confirmation.

### 3.14 Request account deletion (dialog and sent state)

- Purpose: ask the gym to delete the account.
- Problems: plain dialog; after sending, a bare sentence card.
- Fix: `FqDialog` with a warning icon, the same explanatory text, primary "Send request"; the sent state is a labelled row with a check icon. POST `/account/deletion-request` unchanged.

### 3.15 Terms and policies (new)

- Purpose: list the legal documents and read one.
- Design: list of `NavRow`s (title, version and date) from `GET /public/legal`; a document screen with title, version, date, optional note and headed sections from `GET /public/legal/:slug`. Works signed out. Remembered after the first load; a failure shows `ErrorState` with Try again.

## 4. Proposed direction, in one paragraph

Keep the graphite and gold glass look, but make it quieter and more consistent: one accent, one card style,
one primary action per screen, icons with words for every status. Put what the member came to do first
(tick off today), make it instant, and never show a blank section. Make the app feel fast by showing what it
already knows and refreshing behind it, and by loading only the tab that is open.

## 5. Implementation status

Implemented in code and covered by widget tests at 320x640 and 800x1280 (dark and light): everything in sections 2 and 3.

Not done, or only partly:

- Not checked on a real device or emulator; verification is by widget tests and test-rendered screenshots only.
- The `Inter` font is named in the theme but not bundled, so devices fall back to their system font (unchanged from before).
- The remembered answers live in memory only. A cold start still waits for the network once.
- Any save clears all remembered answers (simple and safe). Ticking a meal therefore makes the other tabs refetch once when next opened.
- The legal screens depend on `GET /public/legal` and `GET /public/legal/:slug`; they were built against the agreed contract with a mocked server, not the live backend.
- Phone numbers and addresses on the Gym tab are still plain text (no tap to call or open maps; that would need a new package).
- Tablets get a centred 560 px column with the same bottom bar, not a dedicated two-pane layout.
