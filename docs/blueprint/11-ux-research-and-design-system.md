# 11 · UI/UX research report, centralised design system and final colour palette

Deliverables 14, 15 and 16. **This file is the single source of truth for visual decisions.** When implementation starts, §4 to §6 become one token file (`packages/tokens`) from which CSS variables, the Tailwind theme and Dart constants are generated. Nobody types a hex value into a component.

## 1. What exists

### 1.1 MVP (live, light theme)
Read from `native/src/theme/tokens.ts` and the running preview.
- Inter, weights 400 to 800. White background, `#f2f2f7` surfaces, `#161616` text, `#6e6e73` muted.
- Primary action is near-black. One blue accent `#1f63c6`. Semantic green `#2a9d4a`, red `#d9443a`, amber `#b26b07`, each with a soft tint.
- Staff: left sidebar from 900 px; bottom tab bar plus slide-out menu on phones; tables become cards below 600 px.
- Character: calm, dense, utilitarian. Reads like a well-made tool. Little brand presence.

### 1.2 Figma Make file "Convert to Dark Theme (Copy)"
Viewed as a running prototype (the Figma connector was refused access to the file, so layers and variables could not be read; colours below were sampled from screenshots and are approximate).
- 12 screens, all owner console: Login, Business, Members, Client performance, Trainer performance, Trainers, Fee plans, Gym profile, Facilities, Diets, Workouts, My profile.
- Near-black background (~`#171717`), raised cards (~`#242428`), **gold accent** as a gradient (~`#C8962C` → `#E4C048`) with dark text on gold buttons.
- Grouped sidebar (Overview / Performance / Management), breadcrumb top bar, branch chip ("Prozone"), "Demo workspace" banner.
- Each page opens with a large "hero" card: eyebrow label, very large title, description, primary action.
- Login uses a full-bleed gym photograph behind a glass card.

### 1.3 Assessment of the Figma direction

| Works | Risk or problem |
|---|---|
| Gold on graphite is distinctive and fits a gym brand; nobody in [03](03-competitor-research.md) looks like this | Gold is used for brand, active navigation, primary buttons, eyebrow labels, selected filters **and** progress bars. When everything is gold, nothing is. Reserve it |
| Dark theme suits a gym floor and phone use at night | The hero card takes roughly a third of the first screen on every page. Owners open Business to see four numbers; they should not scroll past a title |
| Clear grouping in the sidebar | Amber "due soon" badges sit next to gold brand elements and are hard to tell apart. Warning needs a distinct hue from brand |
| Status colours are present | Every surface has a border, a glow or a gradient. Dense tables will be noisy. Use elevation by surface colour, not by decoration |
| | Light theme is not designed. The brief requires both |
| | Only the owner console exists. No Super Admin, no mobile, no website |
| | The file is titled "Convert to Dark Theme (Copy)": it looks like an exploration, not an approved design (Q-11) |

**Conclusion.** Adopt the Figma file's *identity* (graphite + gold, Inter, grouped navigation) and the MVP's *discipline* (density, restraint, plain language). The system below does that and adds the missing light theme.

## 2. Research: what good looks like

Patterns observed across well-regarded SaaS consoles (Linear, Stripe Dashboard, Vercel, Attio) and fitness apps (Whoop, Strava, Hevy, Apple Fitness, HealthifyMe, Cult.fit). These are design observations, not measured findings.

| Pattern | Seen in | Apply to Fitcheq |
|---|---|---|
| One accent colour, used sparingly; neutrals carry the layout | Linear, Stripe, Vercel | Gold for primary action and brand moments only |
| Data first: the number is the hero, chrome recedes | Stripe, Whoop | KPI value in large tabular figures; label small; no decorative icons per card |
| Dense tables with strong typography instead of boxes | Linear, Attio | Row dividers, no cell borders; sticky header; row hover; bulk actions |
| Command palette and keyboard shortcuts | Linear, Vercel | Later (P3); design the search field so it can grow into one |
| One daily "ring" or score as the emotional centre | Apple Fitness, Whoop | Member Today: one adherence ring (meals + workout) |
| Large thumb targets, bottom navigation, one primary action per screen | Hevy, Strava | Member and trainer apps |
| Streaks and gentle celebration, not gamified noise | Strava, Apple Fitness | Haptic + small animation on marking; weekly streak; no confetti on every tap |
| Vernacular food names and photos | HealthifyMe | Meal names in the member's language |
| Skeletons that match final layout; optimistic updates | Linear | Marking a meal updates instantly; sync happens behind |
| Empty states that teach the next action | Stripe, Attio | "No plans for tomorrow. Copy today's plan?" with the button |

What makes a dashboard look generic or machine-generated, and is therefore banned here: purple-to-blue gradients, glassmorphism on data surfaces, an icon in a tinted circle on every card, four identical KPI cards with sparkline decorations that mean nothing, centred hero text on operational pages, emoji as icons, drop shadows on everything, rounded-full pills for all buttons.

## 3. Experience principles

1. **Answer first.** The first screen shows the answer to the user's daily question without scrolling at 375 × 667.
2. **One primary action per screen.** It is the only gold element in view.
3. **Numbers are typography.** Tabular figures, right-aligned in tables, units smaller than values.
4. **Colour means something.** Green, amber, red and blue are for status only and are always paired with a word or icon.
5. **Quiet by default, clear on change.** Motion and colour appear when state changes, not at rest.
6. **Same words everywhere.** "Fee plan", "Paid until", "At risk", "Away" mean one thing across all four surfaces (glossary in the README of this package).
7. **Works in the gym.** One-handed, glanceable, legible in bright light and at night, tolerant of bad signal.

## 4. Final colour palette (deliverable 16)

Name: **Graphite & Gold.** Contrast ratios below were calculated (WCAG 2.x relative luminance), not estimated.

### 4.1 Brand: gold
| Token | Hex | Use |
|---|---|---|
| `gold.50` | `#FDF8E8` | Light-theme tint background |
| `gold.100` | `#FBF1D3` | Light-theme selected row, chip background |
| `gold.300` | `#EBCB6B` | Dark-theme hover on gold |
| `gold.400` | `#E4C048` | Gradient end; dark-theme focus ring |
| **`gold.500`** | **`#E0B43F`** | **Primary fill, both themes** |
| `gold.600` | `#C8962C` | Gradient start; pressed |
| `gold.700` | `#8A6410` | Gold **text and icons on light** backgrounds |
| `gold.900` | `#2E2A1E` | Dark-theme tint surface (selected nav, highlighted card) |

Rule: text on a gold fill is always `ink.900` (9.19:1). **White on gold is forbidden (1.95:1).** Gold as text on white uses `gold.700` (5.37:1), never `gold.500`.

### 4.2 Neutrals: ink
| Token | Hex | Light theme | Dark theme |
|---|---|---|---|
| `ink.0` | `#FFFFFF` | Background, cards | Text on danger fill |
| `ink.50` | `#F7F7FA` | App background (web) | – |
| `ink.100` | `#F2F2F7` | Surface, inputs | – |
| `ink.200` | `#E5E5EA` | Divider | – |
| `ink.300` | `#D1D1D6` | Border | – |
| `ink.400` | `#A1A1A6` | Placeholder, disabled | Secondary text (6.97:1 on bg) |
| `ink.500` | `#6E6E73` | Secondary text (5.07:1 on white) | Disabled text |
| `ink.600` | `#4A4A52` | – | Border strong |
| `ink.700` | `#3A3A40` | – | Border, divider |
| `ink.800` | `#242428` | – | Card / raised surface |
| `ink.850` | `#1E1E20` | – | Sunken surface, inputs |
| `ink.900` | `#171717` | Primary text; text on gold; secondary button fill | App background |
| `ink.950` | `#0F0F10` | – | Sidebar, top bar |

Secondary text on `ink.100` surfaces in light theme uses `#636368` (5.35:1) rather than `ink.500` (4.54:1, borderline).

### 4.3 Semantic
| Meaning | Light: text / fill | Light: soft bg | Dark: text / icon | Dark: soft bg |
|---|---|---|---|---|
| Success (on track, paid, done) | `#1F7A38` (5.39:1) | `#E6F5EA` | `#4CC38A` (6.98:1 on card) | `#13352A` |
| Danger (overdue, at risk, failed) | `#B5322A` text; `#C7382F` fill with white (5.20:1) | `#FDECEA` | `#F0736A` (5.42:1) | `#3A1D1B` |
| Warning (due soon, needs attention) | `#8F5606` (5.43:1 on soft) | `#FDF3DC` | `#F2A65A` | `#3A2A14` |
| Info (getting started, neutral notice) | `#1F63C6` (5.74:1) | `#E8F0FC` | `#6EA8FF` (6.41:1) | `#16263F` |

Dark-theme warning is deliberately **orange** (`#F2A65A`), not amber, so "due soon" is distinguishable from gold brand elements; this fixes the collision seen in the Figma file. It measures 7.64:1 on the card surface. Dark semantic text on its own soft background measures: success 6.04, danger 5.37, warning 6.82, info 6.30. Selected-state pairs: gold on `gold.900` 7.35; `gold.700` on `gold.100` 4.76.

### 4.4 Data visualisation
Series order: `#E0B43F` gold · `#6EA8FF` blue · `#4CC38A` green · `#B48CF2` violet · `#F2A65A` orange · `#8E8E93` grey. Single-series charts use gold. Comparison (this period vs last) uses gold vs `ink.400`. Status charts use the semantic colours. Never rely on colour alone: label series directly.

### 4.5 Theme mapping (semantic tokens components actually use)
| Token | Light | Dark |
|---|---|---|
| `bg.app` | `ink.50` | `ink.900` |
| `bg.surface` | `ink.0` | `ink.800` |
| `bg.sunken` | `ink.100` | `ink.850` |
| `bg.nav` | `ink.0` | `ink.950` |
| `bg.selected` | `gold.100` | `gold.900` |
| `text.primary` | `ink.900` | `#F5F5F7` (16.47:1) |
| `text.secondary` | `ink.500` | `ink.400` |
| `text.brand` | `gold.700` | `gold.500` (9.19:1) |
| `border.default` | `ink.200` | `ink.700` |
| `action.primary.bg` / `.fg` | `gold.500` / `ink.900` | `gold.500` / `ink.900` |
| `action.secondary.bg` / `.fg` | `ink.900` / `ink.0` | `ink.700` / `#F5F5F7` |
| `focus.ring` | `gold.700` | `gold.400` |

Default theme: follow the device setting. Member and trainer apps and the gym console support both. The marketing site is dark-first with a light pricing and legal section (Q-11).

Per-gym branding ([09](09-mobile-app-management.md) §7) replaces `gold.*` with a scale generated from the gym's accent, only after it passes the same contrast checks; semantic colours never change.

## 5. Foundations

### 5.1 Typography
Family: **Inter** (variable), with `font-feature-settings: "tnum", "cv11"` for numbers. Tamil: **Noto Sans Tamil**, line-height +15%. Monospace (ids, codes): JetBrains Mono.

| Style | Size / line | Weight | Use |
|---|---|---|---|
| Display | 32 / 40 | 700 | Marketing headings; one KPI on mobile |
| H1 | 24 / 32 | 700 | Page title |
| H2 | 20 / 28 | 600 | Section title |
| H3 | 16 / 24 | 600 | Card title |
| Body | 14 / 20 (web), 16 / 24 (mobile) | 400 | Default |
| Body strong | same | 600 | Names, emphasised values |
| Small | 13 / 18 | 400 | Secondary lines, table meta |
| Caption | 12 / 16 | 500 | Labels, badges |
| Overline | 11 / 16 | 600, +6% tracking, uppercase | Group labels only; at most one per section |
| KPI | 28 / 32 | 700, tabular | Dashboard values |

Page titles are H1, not the oversized hero titles in the Figma file. Minimum text size 12 px web, 13 px mobile.

### 5.2 Spacing, grid, breakpoints
4 px base: 0, 2, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64.
Card padding 16 (mobile) / 20 (web). Section gap 24. Page gutter 16 / 24 / 32.
Breakpoints: `sm` 520 · `md` 768 · `lg` 1024 · `xl` 1280 · `2xl` 1536. Content max-width 1280; forms max 640.
Console layout: sidebar 248 px (collapsed 64) from `lg`; below `lg` a top bar plus drawer. Tables become stacked cards below `md` (MVP behaviour, kept).

### 5.3 Radius
`xs` 4 (badges) · `sm` 8 (inputs, buttons) · `md` 12 (cards) · `lg` 16 (sheets, modals) · `full` (avatars, switches only). Buttons are not pills.

### 5.4 Elevation
Light: `shadow.1` `0 1px 2px rgba(16,16,16,.06)` (cards) · `shadow.2` `0 4px 12px rgba(16,16,16,.08)` (menus) · `shadow.3` `0 12px 32px rgba(16,16,16,.14)` (modals).
Dark: no shadows on cards; elevation is the surface step (`ink.900` → `ink.800` → `ink.700`). Menus and modals get `0 12px 32px rgba(0,0,0,.5)` plus a 1 px `ink.700` border. No glows.

### 5.5 Iconography and imagery
Lucide icons (1.5 px stroke; 20 px default, 16 in dense rows, 24 in mobile tab bar); the same set on Flutter via an icon font or SVGs generated from one source. Icons accompany labels; icon-only buttons need a tooltip and an accessible name. Photography only on marketing and login; never behind data.

### 5.6 Motion
| Token | Value | Use |
|---|---|---|
| `duration.fast` | 120 ms | Hover, press, toggle |
| `duration.base` | 200 ms | Menus, tabs, fades |
| `duration.slow` | 320 ms | Sheets, drawers, page transitions |
| `ease.standard` | `cubic-bezier(.2, 0, 0, 1)` | Most |
| `ease.exit` | `cubic-bezier(.4, 0, 1, 1)` | Leaving |
| Spring (mobile) | damping 20, stiffness 300 | Sheets, mark animation |

Honour "reduce motion": replace movement with fades.

## 6. Components

| Component | Specification |
|---|---|
| **Button** | Sizes 32 / 40 / 48 (mobile default 48). Variants: primary (gold, ink text), secondary (ink fill), tertiary (transparent, border), ghost, danger. States: hover (+4% lightness), pressed (`gold.600`), focus (2 px ring, 2 px offset), disabled (40% opacity, no pointer), loading (spinner replaces icon, label stays, width fixed). One primary per view |
| **Input** | Height 40 web / 48 mobile; label above, always visible; help text below; error replaces help text, with icon and `danger` border. Phone input fixed `+91` prefix and numeric keypad. Money input right-aligned with `₹` |
| **Select / combobox** | Searchable beyond 7 options. Mobile uses a bottom sheet |
| **Date / time** | Native pickers on mobile; calendar popover on web; dates shown as `18 Dec 2026` |
| **Card** | `bg.surface`, radius `md`, 1 px border in light, none in dark. Header: title left, one action right. No nested cards |
| **KPI tile** | Label (caption) → value (KPI) → delta with arrow and word ("−50% vs Nov"). Tinted only when it signals a problem (overdue > 0) |
| **Table** | Row 48 (comfortable) / 40 (compact). Header caption style, sticky. Row dividers only. Numbers right-aligned, tabular. Sort, filter chips, column chooser, pagination 25/50/100, selection with bulk bar, row click opens detail. Empty, loading (skeleton rows) and error states built in |
| **Status badge** | Soft background + text of same hue + 6 px dot. Fixed vocabulary: On track (success), Needs attention (warning), At risk (danger), Getting started (info), Away (neutral); Paid (success), Due soon (warning), Overdue (danger), Frozen (info), Cancelled (neutral); subscription states likewise |
| **Navigation: console** | Sidebar with groups; active item = `bg.selected` + 3 px gold bar + `text.brand`; no gold fill. Branch switcher at top; user menu at bottom. Breadcrumb in top bar |
| **Navigation: mobile** | Bottom bar, 4 or 5 items, labels always shown; active = gold icon + label. Member: Today · Diet · Workouts · Progress · Gym. Trainer: Today · Clients · Plans · Library · More |
| **Tabs** | Underline style; gold 2 px indicator; scrollable on mobile |
| **Modal / sheet** | Web: modal ≤ 560 px for forms, drawer 480 px for detail. Mobile: bottom sheet with grab handle. Destructive confirmations name the object and the consequence ("Remove Arjun Mehta? His plans and history will be archived.") |
| **Toast** | Bottom on mobile, top-right on web; 4 s; includes Undo where the action is reversible (marking, deleting a plan day) |
| **Banner** | Full-width, for subscription state, maintenance, offline; one at a time by priority |
| **Avatar** | Initials on tinted neutral; photo when present; 32 / 40 / 56 |
| **Progress** | Bar 6 px; ring for the daily adherence score; colour by threshold (≥70 success, 40 to 69 warning, <40 danger) matching BRD rules |
| **Charts** | ECharts (web) and fl_chart (Flutter) themed from tokens. Bar for money by month, line for weight, stacked bar for adherence, heat-strip for 14-day activity. Axis labels caption style; gridlines `border.default` at 50%; direct value labels on bars when ≤ 12 points; tooltip on hover/tap. Always a text summary above ("₹2,800 collected, 50% lower than November") |
| **Meal / workout mark control** | Two large buttons, Done and Skip, 48 px; chosen state fills (success or neutral); tap again to clear; haptic tick; works offline with a small "waiting to sync" dot |
| **Calendar strip** | 14 days, today centred, dot per day coloured by adherence |

## 7. States and micro-interactions

| State | Rule |
|---|---|
| **Loading** | Skeletons shaped like the final content, shimmer 1.2 s; no full-page spinners after first load. Keep previous data visible while refetching |
| **Empty** | One line of what this is, one line of what to do, one button. No illustrations in operational screens; a small line icon at most |
| **Error** | Say what failed and what to do; keep the user's input; offer Retry. Field errors next to the field |
| **Offline** | Banner "You're offline. Marks will sync when you're back." Marking still works. Actions that need the server are disabled with the reason |
| **Permission denied** | The control is absent. If reached by link: plain page "You don't have access to this. Ask your gym owner." |
| **Plan limit** | Inline notice with current usage and an Upgrade link (owner) or "Ask the owner" (staff) |
| **Success** | Inline change of state plus a toast only when the result is off-screen |
| **Mark a meal** | Button fills in 120 ms, check draws in 200 ms, light haptic, day ring advances. All meals done: ring completes with one 400 ms pulse |
| **Workout done** | Medium haptic; streak counter ticks up |
| **Pull to refresh** | Mobile lists; last-updated time shown |
| **Number change** | KPI values count to the new value in 320 ms on first view only |
| **Hover (web)** | Rows and cards lighten by one surface step; cursor pointer only on clickable things |

## 8. Accessibility and localisation

- WCAG 2.2 AA: text 4.5:1, large text and UI components 3:1 (palette above complies where measured).
- Targets ≥ 44 × 44 pt on mobile, ≥ 32 px on web with adequate spacing.
- Visible focus on every interactive element; full keyboard operation of the console; logical heading order.
- Status never by colour alone.
- Respect system text scaling to 200% without loss of content; test Tamil strings, which run about 30% longer.
- All strings externalised; numbers, dates and currency formatted by locale; Indian digit grouping for rupees (₹1,49,999).
- Screen-reader labels for charts via the text summary.

## 9. Consistency across the four surfaces

| | Gym console + Super Admin (web) | Member app | Trainer app | Marketing site |
|---|---|---|---|---|
| Tokens | Same file | Same file | Same file | Same file |
| Density | Compact, 14 px body | Comfortable, 16 px | Comfortable, 16 px | Spacious |
| Navigation | Sidebar | Bottom bar | Bottom bar | Top bar |
| Default theme | Device setting | Device setting | Device setting | Dark-first |
| Gold use | Primary button, active nav marker | Primary button, daily ring | Primary button | Headlines accents, CTAs |
| Super Admin distinction | Same system; a persistent "Platform" label and a neutral (not gold) top bar so staff always know they are outside a gym | – | – | – |

## 10. Design deliverables still to be produced (not part of this research)

A design file with: token variables for both themes; the component library above; and screens for every row in [05](05-feature-matrix-and-gap-analysis.md) §2.4. Until that exists, front-end work beyond the shell and shared components will stall (R-06).
