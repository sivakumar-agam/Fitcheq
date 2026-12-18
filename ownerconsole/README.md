# Fitcheq owner console

Web console for a gym's owner, admins, accountants, receptionists and trainers (members use the mobile app).
Vue 3 + Vite + TypeScript. Talks to the backend gym API (`/v1/auth/sign-in`, `/v1/members`, `/v1/staff` …).

## Run
```bash
cp .env.example .env     # VITE_API_URL=http://localhost:3000/v1
pnpm install
pnpm dev --port 5174     # the API's ADMIN_ORIGINS must include this origin
pnpm build               # type-check + production build
```

## Screens (menu depends on role)
Overview · Members (+ add, filters) · Member detail (profile, diet/workout plan editor with copy/template/marks, payments, weight)
· Client performance · Trainer performance · Today (trainer) · Workouts and diets · Staff · Fee plans.

## Look
`src/style.css` holds the Graphite & Gold tokens. `src/glass.css` is the glass layer (frosted cards, dialogs and nav,
gold gloss on primary buttons). It keeps surfaces at least 64–70% opaque for contrast and falls back to solid surfaces
when `backdrop-filter` is unsupported or the user asks for reduced transparency or more contrast.

Reminders are recorded and opened as WhatsApp click-to-chat; nothing is sent automatically.
