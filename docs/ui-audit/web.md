# Fitcheq web UI/UX audit and redesign plan

Scope: `Adminpanel/` (Super Admin panel), `ownerconsole/` (gym owner and staff console), `ladningpage/` (marketing site).
Method: every view, dialog and form was read in source and checked against the rules below. Each entry lists purpose, problems found, and the fix applied. Business logic, API calls and routes are untouched.

## 1. Shared design system ("Graphite and Gold")

These rules are implemented once, in files that are byte-identical in the admin panel and the console
(`src/style.css`, `src/glass.css`, `src/motion.css`, `src/ui.css`, and the components listed in section 2).

### Colour roles
| Role | Dark (default) | Light | Used for |
|---|---|---|---|
| canvas `--bg` | `#0d0d0f` | `#f7f7fa` | page background |
| panel `--surface` | `#202023` | `#ffffff` | cards, dialogs, inputs |
| sunken `--sunken` | `#161618` | `#f2f2f7` | table header, wells, code |
| edge `--border` / `--divider` | `#323237` | `#d1d1d6` / `#e5e5ea` | control borders / hairlines |
| ink `--text` | `#f7f7f8` | `#171717` | primary text |
| muted `--text-2` | `#a6a8b2` | `#636368` | secondary text, labels |
| gold `--primary` | `#e9c447` | `#e0b43f` | one primary action per screen, active nav, focus ring |
| status | success / warning / danger / info, each with a `-soft` fill | same roles | badges, notices, KPI tiles |

Gold is never used for body text on light surfaces (`--accent-text` is the readable variant). Status is never colour-only: every badge has a dot plus a word, KPI tiles have an icon plus a label.

### Type scale
Inter / system UI. 12 (eyebrow, table header, uppercase 0.12em tracking) · 12.5 (`.small`, hints) · 14 (body) · 15 (card title `h2`) · 17 (dialog title) · 26/800 (page title `h1`, 22 under 560px) · 28/800 (KPI value, tabular numerals).

### Spacing and radius
4-point scale: 4, 8, 12, 16, 24, 32. Page padding 24/28 (16 under 860px). Card padding 18, card gap 16. Radius: 8 controls, 10 tiles, 14 dialogs, 16 cards.

### Buttons
`.btn` 36px high (30 `.sm`, 40 on auth pages). Variants: `.primary` (gold, exactly one per screen, always top-right in the page header), default (glass outline), `.ghost` (tertiary), `.danger` (destructive, only inside a confirmation dialog). Buttons that open a create flow carry a leading `plus` icon; destructive row actions carry a `trash` icon. Busy state changes the label ("Saving…") and disables the button.

### Cards and glass
`.card` is the only container: glass fill (64-70% opaque), 1px light edge, soft shadow. `.card.flush` holds lists and tables with a `.card-head`. Glass is used on cards, dialogs, sidebar, top bar and toasts only; text blocks stay on at least 64% opaque surfaces; `prefers-reduced-transparency` and `prefers-contrast` fall back to solid.

### Forms
`<label class="field"><span>Label</span><input class="input"></label>`, hint in `<small>`. `.form-grid` auto-fits 220px columns, one column under 560px. First field of every dialog is focused on open; Enter submits; errors render inside the dialog in a `.notice.danger` with `role="alert"`. Password inputs always use `PasswordField` (show/hide toggle). Read-only state uses `disabled` on a `fieldset`.

### Tables
Always inside `.table-wrap` (horizontal scroll under the card, sticky header, max height 70vh), row hover, clickable rows are `tr.link` with a pointer cursor and keyboard focus through a link in the first cell where one existed. Numbers right-aligned with tabular numerals. Row actions are `.btn.sm` at the right edge.

### Filters bar
`.toolbar`: search input (with search icon) first, then selects, then segmented status tabs; wraps on small screens; search input becomes full width under 560px.

### Badges and status
`.badge` + tone (`success`, `warning`, `danger`, `info`, neutral). `.chip` for neutral facts (member number, diet type).

### Icons
One inline-SVG set, `components/Icon.vue`: 24px grid, 1.8 stroke, round caps, `currentColor`, sizes 14 (inline), 16 (buttons), 18 (nav), 20-24 (tiles). Decorative icons are `aria-hidden`. Emoji are limited to empty states and celebratory toasts and never carry meaning alone.

### Feedback
- Loading: `Skeleton` (table, list, cards, KPI, detail, form) with `aria-busy`; never bare "Loading…".
- Empty: `EmptyState` (icon tile, title, one sentence, optional primary action).
- Success: toast (`lib/toast.ts` + `ToastHost.vue`, `role="status"`, 3.5s, top layer so it shows above dialogs, never intercepts clicks).
- Error: inline `.notice.danger` with `role="alert"` next to what failed.
- Destructive actions always confirm in a dialog that says what happens.

### Motion
`motion.css`: staggered entrance (max 0.2s delay), 0.22s route cross-fade, count-up on KPI values, bars grow, dialog pop, skeleton shimmer. Everything is disabled under `prefers-reduced-motion`.

### Responsive breakpoints
- 1280: sidebar 236px + content, KPI grid 4-up, two-column card grids.
- 768-860: sidebar becomes a drawer with a scrim (under 860px); KPI grid 2-up; card grids one column where a column would be under 260px.
- 375: one column everywhere; page header actions wrap under the title and stretch; tables scroll horizontally inside their card; dialogs are full width minus 16px with a scrolling body; toolbar controls go full width; hero artwork hidden.

### Perceived speed
`lib/useLoad.ts` is stale-while-revalidate: the last successful result per screen is shown at once on return visits and refreshed silently. Screens that are edited in place (settings, app versions, gym profile, plan editor, activity log paging) opt out with `{ fresh: true }` so a background refresh can never overwrite typing. The cache is cleared on sign-in and sign-out.

## 2. Shared components (same file in both apps unless noted)

| Component | Purpose |
|---|---|
| `Icon.vue` | the icon set |
| `PageHeader.vue` | eyebrow, back link, icon tile, `h1`, description, title badges slot, actions slot; `hero` variant with artwork |
| `EmptyState.vue` | icon tile + title + text + action slot |
| `Skeleton.vue` | loading placeholders by kind |
| `PasswordField.vue` | labelled password input with show/hide |
| `ToastHost.vue` + `lib/toast.ts` | success feedback |
| `AppDialog.vue` | header with close button, autofocus, scrolling body, Enter submits, "Done" when there is nothing to confirm |
| `AuthLegal.vue` | Terms / Privacy / Data policy links under sign-in and invite cards |
| `AppShell.vue` (per app, same structure) | grouped icon nav, breadcrumb top bar, avatar footer, theme toggle, drawer + scrim on small screens |

## 3. Admin panel (`Adminpanel/src`)

### Shell (`components/AppShell.vue`)
- Purpose: navigation frame.
- Problems: older shell than the console (text-only links, no icons, no top bar or breadcrumb, a text "Menu" button, no avatar), so the two products looked unrelated; drawer had no scrim and no Escape to close; theme toggle was a text button.
- Fix: same shell as the console: grouped icon nav (Overview / Billing / Configuration), pending-approval count pill, breadcrumb top bar with a "Platform" chip, avatar footer, icon theme toggle, drawer with scrim, Escape closes.

### Sign in (`views/LoginView.vue`)
- Problems: password could not be revealed (typos on a long password meant retyping blind); no legal links; no hint about session expiry styling consistency.
- Fix: `PasswordField` (hidden by default, resets to hidden on submit, `autocomplete="current-password"`), legal footer links to the marketing site, icons in the "points" row.

### Owner invite (`views/InviteView.vue`)
- Problems: two blind password fields; no rule feedback until the server rejected; success state had no next step or icon; no brand mark.
- Fix: `PasswordField` on both, live "passwords match" hint, brand header, success state with a check tile and a line saying what to do next (the panel does not know the console's address, so it is text, not a link), legal links ("By creating an account you agree…").

### Dashboard (`views/DashboardView.vue`)
- Problems: KPI cards had no icon tiles (the console's did); lists used bare tables without scroll wrappers; empty lists were bare text; "Subscriptions by state" had no visual weight; loading skeleton covered only the KPI row.
- Fix: hero `PageHeader`, KPI tiles with icons, share bars for subscription states, `EmptyState` in each panel, full-page skeleton, section titles.

### Gyms list (`views/GymsView.vue`)
- Problems: ad-hoc header; filter tabs and search not in a consistent bar; "Loading…" text; table could overflow at 375px; empty state text only.
- Fix: `PageHeader` with icon and count, `.toolbar` with search icon, table skeleton, `EmptyState` with "Onboard the first gym", avatar initials in the gym cell.

### Onboard a gym (`views/GymOnboardView.vue`)
- Problems: long form with numbered plain headings and no sense of progress; plan summary buried; no success feedback beyond a heading; submit row not sticky so on long screens the primary action is off-screen.
- Fix: `PageHeader` with back link, numbered step tiles on each section, price summary as a highlighted notice with icon, sticky action bar, success state with check tile and toast. Labels and the "Onboard gym" / "Open the gym" names are unchanged.

### Gym detail (`views/GymDetailView.vue`)
- Problems: back link and header hand-rolled; "Loading…" text; "Done." inline notice was easy to miss; five header buttons with equal weight; sub-tables without scroll wrappers; 14 dialogs with no autofocus.
- Fix: `PageHeader` (back, status badge, grouped actions with icons, destructive ones ghost), detail skeleton, toasts that say what happened ("Gym approved", "Invoice marked paid"…), `EmptyState` in panels, icons on card heads, scroll wrappers, dialog autofocus through `AppDialog`.

### Invoices (`views/InvoicesView.vue`)
- Problems: ad-hoc header; "No open invoices." bare; "Loading…"; the billing-run result was a long sentence.
- Fix: `PageHeader`, toolbar tabs, table skeleton, `EmptyState`, result shown as chips plus a toast.

### Plans (`views/PlansView.vue`)
- Problems: "Loading…"; no empty state at all (blank page with no plans); plan cards had no icon or emphasis on price; long dialog with 16 fields and no grouping.
- Fix: `PageHeader`, card skeleton, `EmptyState` with "New plan", plan cards with price emphasis and check-list features, dialog fields grouped under "Pricing", "Limits", "Visibility" sub-headings, toast on save.

### Platform settings (`views/SettingsView.vue`)
- Problems: "Loading…"; "Saved" was grey text beside the button; four cards with plain titles; no icons.
- Fix: `PageHeader`, form skeleton, icon tiles on each card head, toast on save, read-only notice with lock icon.
- Note: there is no "change my own password" screen or API in the panel; passwords are set in Admin users.

### Mobile apps (`views/AppsView.vue`)
- Problems: "Loading…"; three version inputs forced into three columns overflow at 375px; "Saved" grey text; min card width 380px overflows on phones.
- Fix: `PageHeader`, card skeleton, responsive version grid (one column under 420px), app icon tile, toast on save, cards shrink to the screen width, default-style placeholders for the update and maintenance messages.

### Admin users (`views/AdminsView.vue`)
- Problems: "Loading…"; password field in "Add admin" / "Edit admin" was blind (explicit requirement); no feedback after save.
- Fix: `PageHeader`, table skeleton, `PasswordField` (new-password, hidden by default, only what is being typed can be revealed; stored passwords are hashed and are never shown), avatar initials, toast on save.

### Activity log (`views/AuditView.vue`)
- Problems: "Loading…"; table with four columns overflowed on phones; "Show older" detached from the card.
- Fix: `PageHeader`, table skeleton, `EmptyState`, scroll wrapper, "Show older" inside the card foot. Paging refactored so the first page is plain data (no change to requests).

### Dialogs (`components/AppDialog.vue`), invite link (`components/InviteLink.vue`)
- Problems: no close button, title not associated with the dialog, focus landed on "Cancel", long forms overflowed the viewport on phones; copy button gave no toast and failed silently without clipboard permission.
- Fix: header with close icon button, `aria-labelledby`, first field autofocus, body scrolls (max 85vh), "Done" replaces "Cancel" when there is nothing to confirm; copy button with icon, toast, and a select-the-text fallback.

## 4. Owner console (`ownerconsole/src`)

### Shell (`components/AppShell.vue`)
- Problems: icons were a local path map (not reusable); drawer had no scrim; theme toggle text-only; read-only banner had no icon.
- Fix: uses `Icon`, scrim + Escape, icon theme toggle, banner with lock icon. Link names unchanged.

### Sign in (`views/LoginView.vue`)
- Problems: blind password; gym chooser buttons had no icon or hint; no legal links.
- Fix: `PasswordField`, chooser rows with building icon and chevron, legal links.

### Invite (`views/InviteView.vue`)
- Problems: as admin invite; the "Go to sign in" button sat above the explanation.
- Fix: `PasswordField` x2, match hint, check tile, explanation then action, legal links.

### Business overview (`views/OverviewView.vue`)
- Problems: KPI tiles used text glyphs (₹ ! ↻ ◍) as icons; member-status list had no colour cue; empty chart was bare text.
- Fix: hero `PageHeader`, `Icon` tiles, status rows with tone dots and share bars, `EmptyState` in chart and at-risk panels. No new navigation links were added to this page.

### Today (`views/TodayView.vue`, trainers)
- Problems: used the old `.stat` cards (not `.kpi`), "Loading…", bare tables, empty text.
- Fix: `PageHeader` with greeting, KPI tiles with icons and tones, skeleton, `EmptyState` (positive wording when nothing needs doing), scroll wrappers.

### Members (`views/MembersView.vue`)
- Problems: filters were a loose row; "Loading…"; five-column table overflow; add dialog with ten fields and no grouping; after adding, no obvious "add another".
- Fix: `PageHeader` with count, `.toolbar`, table skeleton, avatar initials, `EmptyState`, dialog autofocus, "Add another" on the success step, toast.

### Member detail (`views/MemberDetailView.vue`)
- Problems: hand-rolled header; "Loading…"; inline "Saved." notice; details as plain lists with no icons; archive hidden among small buttons; weight history bare table.
- Fix: `PageHeader` (back, chips, grouped actions with icons), detail skeleton, toasts, tabs with icons, card heads with icons, body stats as mini tiles, `EmptyState` for payments and weights.

### Plan editor (`components/PlanEditor.vue`)
- Problems: "Loading…"; day strip statuses text-only; "Had/Skip" buttons had no pressed state for assistive tech; inline success notice pushed the form down.
- Fix: skeleton, status dot on each day, `aria-pressed` on marks, toasts for success (errors stay inline), card heads with icons.

### Staff (`views/StaffView.vue`)
- Problems: h1 said "Staff and trainers" while nav says "Trainers and staff"; "Loading…"; role as plain text.
- Fix: `PageHeader` titled "Trainers and staff", skeleton, role chips with icons, avatar initials, `EmptyState`, toast on edit.

### Fee plans (`views/FeePlansView.vue`)
- Problems: "Loading…"; empty text only; no per-month price to compare plans.
- Fix: `PageHeader`, skeleton, `EmptyState` with action, "per month" hint under the price, toast on save.

### Workouts and diets (`views/LibraryView.vue`)
- Problems: "Loading…"; delete used the browser `confirm()` (inconsistent, unstyled); two bare tables.
- Fix: `PageHeader`, skeleton, list rows with icons, `EmptyState` per column with its own create action, styled delete confirmation dialog, toasts.

### Client performance (`views/ClientsView.vue`, `components/ClientTable.vue`)
- Problems: header controls wrapped unpredictably; "Loading…"; status tabs had no counts styling; seven-column table.
- Fix: `PageHeader` with period segmented control in actions, `.toolbar`, skeleton, `EmptyState`, table with labelled progress bars (`role="progressbar"`).

### Trainer performance (`views/TrainersView.vue`)
- Problems: "Loading…"; score as bare number; rank as "#1" text.
- Fix: `PageHeader` (title follows the nav: "My score" for a trainer), skeleton, score ring with tone, medal tile for first place and a rank number for the rest, labelled progress bars, `EmptyState`.

### Gym profile (`views/GymView.vue`)
- Problems: "Loading…"; hours editor rows broke at 375px (fixed 120px time inputs); save bar not sticky.
- Fix: `PageHeader` with open-now badge, skeleton, responsive hours rows, sticky save bar, toast when hours are copied to all days, inline "Saved." status kept.

### Facilities (`views/FacilitiesView.vue`)
- Problems: "Loading…"; status text badge only; no summary.
- Fix: `PageHeader` with working/under-repair counts, list rows with icon tiles, skeleton, `EmptyState`, toasts.

### Events and messages (`views/PostsView.vue`)
- Problems: "Loading…"; kind shown only as a badge; empty text.
- Fix: `PageHeader`, list rows with megaphone/calendar tiles, skeleton, `EmptyState`, toasts.

### Deletion requests (`views/RequestsView.vue`)
- Problems: "Loading…"; destructive button directly in the row with equal weight; empty text.
- Fix: `PageHeader`, skeleton, `EmptyState` ("Nothing to review"), row with avatar and role chip; confirmation dialog unchanged in behaviour.

### Remind dialog (`components/RemindDialog.vue`)
- Problems: primary link had no icon; success notice only.
- Fix: send icon, toast on record.

## 5. Marketing site (`ladningpage/src`)

### Header and footer (`components/SiteHeader.vue`, `components/SiteFooter.vue`)
- Problems: footer had no legal links at all.
- Fix: footer "Legal" column: Terms, Privacy, Data policy.

### Home (`views/HomeView.vue`), pricing (`components/PricingSection.vue`)
- Problems: hero was a flat two-column block with a small static SVG; feature cards were all equal weight; no mobile app preview, no role explanation and no closing call to action.
- Fix: gradient hero with animated orb/grid backdrop, a CSS phone mockup with floating owner/plan/score cards and a trust strip; role tags on the "how it works" steps; 12-column bento feature grid with mini plan, tracking and dashboard visuals; new "Built for every role" section; pricing cards with a gold "Best value" highlight (most members per rupee), best-value badge and save-up-to pill on the billing toggle; two-column FAQ; dark closing CTA band; three-column footer. Cards reveal on scroll through a `v-reveal` directive that is skipped for reduced motion and removes its class after the animation so hover transforms keep working. All routes, API calls, copy meaning and dark-mode tokens are unchanged.

### Sign up (`views/SignupView.vue`)
- Problems: no consent to terms (required before collecting a phone number).
- Fix: required checkbox "I agree to the Terms and the Privacy Policy" with links (opens in a new tab so typed data is kept), validated with the other fields.

### Thanks (`views/ThanksView.vue`)
- Reviewed, no change.

### Legal pages (new: `views/LegalView.vue`, routes `/terms`, `/privacy`, `/data-policy`)
- Purpose: render `GET /v1/public/legal/:slug` in one shared view with a document switcher, version and date, template note, loading skeleton and an error state with retry.

## 6. Not done / follow-ups
- The marketing home and pricing sections were restyled (see section 5) and checked in a headless browser at 1440, 390 and 320px in light and dark, plus the sign-up page for regressions.
- The marketing sign-up form does not move focus to the error summary after a failed submit (errors are announced through `role="alert"` and `aria-invalid`).
- Tables scroll sideways inside their card on phones; they are not reflowed into stacked cards.
- The landing dev server was not running during this pass, so the legal pages and sign-up consent were checked against the production build.
- No automated visual regression suite was added. Checks were: type-check, build, and a scripted browser pass that rendered every admin and console screen against a mocked API at 1280, 768 and 375px (no JavaScript errors, no page-level horizontal overflow, no stuck skeletons), plus interaction checks for the password toggle, dialogs, toasts, drawer and the cache.
- A self-service "change my password" screen does not exist in either web app (no API); the show/hide control is on every password input that does exist.
