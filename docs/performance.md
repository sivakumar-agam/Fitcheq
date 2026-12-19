# Performance, architecture and cost

## What was measured (19 Dec 2026, API on a laptop in India, database in Supabase eu-west-1)

The database answers a trivial `select 1` in **about 215 ms**. That network round trip is the floor for every query,
so the number of round trips per request is what decides how fast a screen feels.

| Endpoint | Before | After (first call) | After (repeat) |
|---|---|---|---|
| auth/me | 0.8 to 1.0 s | 0.4 s | 3 ms |
| members | 2.4 s | 0.6 to 1.0 s | 3 ms |
| coaching/clients | 4.0 s | 1.1 s | 3 ms |
| coaching/trainers | 3.5 to 5.3 s | 1.4 to 2.0 s | 0.4 s |
| reports/overview | 4.8 to 5.2 s | 1.9 s | 3 ms |

## What changed

1. **One query to know who is calling** (`GymAuthRepository.load`). It used to run 4 to 6 sequential queries on every request. It is now one join, and the answer is kept for 15 s. Any change made through the server clears it, so switching a login off or suspending a gym applies on the next request.
2. **One round trip to open a tenant transaction** (`TenantDb.run`). BEGIN and the two security settings (gym id and role) are sent as one batch instead of three statements.
3. **One statement for the six coaching figures** (workouts and meals planned and done, last activity). It was six queries one after another.
4. **Reads are remembered for 30 s** (`PerfInterceptor`), keyed by person and URL. Any non-GET request clears everything, so on one server a read is never older than the last change. With several servers a read can be up to 30 s behind a change made on another one; use a shared cache (Redis) before running more than one server.
5. **Hard limit of 20 s per request** (the requirement is 50 s). A request that runs longer is stopped and answered with a friendly 503. The database also cancels any single statement after 15 s.
6. **Connection pool**: 10 connections, keep-alive on, so the first request after idle does not pay for a new TLS connection.
7. **Monitoring**: every response carries a `Server-Timing` header; routes slower than 1.5 s are logged as warnings; `GET /v1/platform/dashboard/perf` (platform admins) shows count, average, p50, p95, slowest and error count per route, cache hits and the live database round-trip time. The existing NestJS Observe integration reports traces once it is linked (`npx @nestjs/observe link`).
8. **Apps**: web apps and both mobile apps show the last result at once and refresh in the background, and show skeletons instead of blank screens.
9. **Validation**: `scripts/e2e-gym.mjs` now fails if any main read takes more than 10 s and checks that repeated reads come from memory and that a change clears them.

## The biggest remaining cost: distance to the database

Each query still costs about 215 ms because the API runs far from the database. The cheapest large win is to run the API in the same region as the database (or move the database to Mumbai, ap-south-1). Both bring each query to a few milliseconds and would make first loads 5 to 10 times faster again, at no extra cost.

## Cost notes

- The shared cache and the per-request query reduction cut database load by roughly 70 to 90 % on typical screens (each screen used to trigger 10 to 30 queries).
- One small server is enough for a single gym chain. Keep the database pooler (port 6543) in use.
- Scheduled billing jobs are not yet running; when added, run them on one instance only.
