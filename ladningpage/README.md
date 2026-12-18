# Fitcheq marketing website

The public marketing site for Fitcheq, a gym management app for Indian gyms. It is a single-page Vue 3 + Vite + TypeScript site with pricing loaded live from the Fitcheq API, plus `/signup` and `/thanks` pages handled by Vue Router.

## Run locally

```sh
pnpm install
cp .env.example .env.local
pnpm dev
```

`pnpm dev` starts Vite on its default local port. The site expects the Fitcheq backend to be running at the API URL below.

## Environment

| Variable       | Default                     | Description                                              |
| -------------- | --------------------------- | -------------------------------------------------------- |
| `VITE_API_URL` | `http://localhost:3000/v1`  | Base URL of the Fitcheq public API, without a trailing slash. |

Copy `.env.example` to `.env.local` and change `VITE_API_URL` to point at another backend if needed. Vite only exposes variables prefixed with `VITE_`.

## API calls

- `GET {VITE_API_URL}/public/plans` loads pricing plans, GST percent and whether sign-ups are open.
- `POST {VITE_API_URL}/public/signup` sends the sign-up form as JSON.

## Build

```sh
pnpm build
```

The production files are written to `dist/`. The site uses HTML5 history routing (`/`, `/signup`, `/thanks`), so configure the static host to serve `index.html` for unknown paths.
