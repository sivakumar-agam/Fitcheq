# 09 · Mobile application management specification

Deliverable 12. How Super Admin controls the Member app and the Trainer app, independently, per platform.

## 1. Research summary

| Finding | Source | Effect on design |
|---|---|---|
| Standard pattern: a `minimum_version` that blocks and a `latest_version` that prompts, with in-app defaults for offline use | Firebase Remote Config docs | Adopt the pattern; serve it from Fitcheq's own API so it is tenant-aware and audited |
| Google Play In-App Updates: *flexible* (background download) and *immediate* (blocking); Android only; app must be installed from Play | Android docs; `in_app_update` package | Use for Android; fall back to a store link |
| iOS has no in-app update API; apps look up the store version and link out. `upgrader` defaults to the US store unless a country code is set | `upgrader` package | iOS always uses "open App Store"; set country to IN |
| Apple 3.1.3(e): services consumed outside the app (gym membership) must **not** use in-app purchase. Google Play policy names gym memberships the same way | Apple guidelines; Play policy | Member fees may be paid in-app through the gym's gateway |
| Apple 3.1.3(d): one-to-one real-time services may use other payment; one-to-many live services need in-app purchase. Digital-only content sold separately is in-app-purchase territory | Apple guidelines | Do not sell stand-alone digital plans or paid live group classes inside the iOS app without legal review (R-11) |
| Apple 5.1.1(v): in-app account deletion required. 5.1.3: health data not for advertising | Apple guidelines | Deletion request flow (exists in MVP) is mandatory |
| Apple 4.2.6 / 4.3: template apps must be submitted by the content owner; near-identical apps under one account are rejected | Apple guidelines | **White-label = the gym's own developer account.** Default product is one Fitcheq app themed per gym after sign-in |
| Apple developer programme $99 a year, D-U-N-S for organisations; Google Play $25 once | Apple, Google | Cost and lead time fall on the white-label gym; matches the MVP sales page ("app store fees paid by the gym") |
| FCM gives no per-message delivery receipt; reporting is aggregate | Firebase docs | Keep an in-app inbox and own delivery log ([10](10-notifications.md)) |

## 2. Apps and identities

| App | Audience | Proposed store id | Notes |
|---|---|---|---|
| Fitcheq (Member) | Members of any gym | `com.fitcheq.member` | Themed with the gym's logo and accent after sign-in |
| Fitcheq Coach (Trainer) | Trainers; later receptionists for check-in | `com.fitcheq.trainer` | Owners use the web console; a compact owner view is optional |
| White-label variants | One gym each | Gym's own ids, gym's own accounts | Same code, build-time flavour; managed as extra "app" records |

Ids are permanent after first release and are an open decision (Q-12). Each app × platform is configured **independently**: four records at launch (member-android, member-ios, trainer-android, trainer-ios).

## 3. Configuration model

```
App                  key (member | trainer | wl-<tenant>), name, tenant (white-label only)
└─ AppPlatform       platform (android | ios), store URL, bundle / application id
   ├─ Version policy   latest_version, latest_build
   │                   min_supported_version, min_supported_build      → below this: FORCE update
   │                   recommended_version                             → below this: OPTIONAL update
   │                   optional prompt frequency (days), update title/body per language
   │                   Android update mode: flexible | immediate | store-link
   ├─ Releases         version, build, release date, release notes per language,
   │                   status (draft | rolling out | live | withdrawn), rollout %
   ├─ Maintenance      enabled, start, end, message per language, scope (all | tenants | roles),
   │                   allow-list (platform staff can still enter)
   ├─ Remote config    key → typed value, with defaults compiled into the app
   ├─ Feature flags    key, default, rules: tenant, plan feature, app version range,
   │                   platform, % rollout, user allow-list
   └─ Branding         default splash, icon set reference, default theme
Tenant branding      logo, accent colour, splash image, gym display name  (applied after sign-in)
Legal documents      terms, privacy notice: version, effective date, per language, re-consent required?
```

## 4. Bootstrap contract

The app calls one unauthenticated endpoint on every cold start and on resume if the cached copy is older than a set interval.

`GET /v1/app-config?app=member&platform=android&version=1.4.0&build=37&locale=ta`

Response (shape):
```
update:       { status: none | optional | required, latest_version, store_url, title, body, android_mode }
maintenance:  { active, message, until }
config:       { api_min_interval_s, support_whatsapp, support_email, ... }
flags:        { qr_checkin: true, online_payments: false, ... }     // pre-auth flags only
legal:        { terms_version, privacy_version }
server_time
```
After sign-in a second call, `GET /v1/me/bootstrap`, returns tenant branding, the user's permissions, tenant-level flags (plan features and rollout rules resolved) and whether re-consent is needed.

### Client behaviour
| Condition | Behaviour |
|---|---|
| `required` | Blocking full screen: title, body, "Update" button. No dismiss. Android immediate flow if available, else store link |
| `optional` | Dismissible sheet, at most once per prompt-frequency period. Android flexible flow |
| `maintenance.active` | Blocking screen with message and expected end; retry button. Offline marking still queues locally |
| Config unreachable | Use last cached config; if none, compiled defaults. **Never lock users out because the config call failed** |
| Flag missing | Compiled default (off for new features) |
| Tenant branding | Applied after sign-in; cached for the next launch's splash-to-home transition |
| Legal version newer than accepted | Show the notice and require acceptance before continuing |

## 5. Rules

1. **Force update is a last resort.** Raising `min_supported_version` requires a reason and shows how many active installs will be blocked (from last-seen version data) before confirming.
2. `min_supported ≤ recommended ≤ latest`; the editor refuses anything else.
3. A version cannot be set as `latest` until the release is marked live in the store, so the app never tells a user to update to something they cannot download. Store review delays are normal; staged rollout percentages are entered by hand to mirror the store.
4. The API keeps serving every app version at or above `min_supported`. API versioning rules are in [12](12-architecture-data-api-security.md) §6.
5. Maintenance mode applies per app and can target specific tenants (e.g. during a single gym's data migration).
6. Feature flags resolve in a fixed order: kill switch → user allow-list → tenant rule → plan entitlement → version range → percentage rollout → default. A flag can never grant a feature the tenant's plan does not include.
7. Flags are for rollout and safety, not for permanent configuration. Each flag has an owner and a review date; stale flags are listed for removal.
8. Every change is audited with actor, before, after and reason, and can be reverted in one action.
9. Devices report app, platform, version, build, OS version and last-seen on each bootstrap; this feeds the "installs by version" chart.
10. White-label apps are extra `App` records with their own version policy, because their store releases lag the main app.

## 6. Super Admin screens

| Screen | Content |
|---|---|
| Apps overview | One card per app × platform: latest, minimum, installs by version, maintenance state, crash-free rate (from crash reporting) |
| Version policy | Edit latest / recommended / minimum, update copy per language, Android mode; impact preview |
| Releases | List and editor: version, notes per language, status, rollout % |
| Maintenance | Schedule, message, scope, allow-list; "end now" |
| Remote config | Typed key-value editor with defaults and history |
| Feature flags | List, rule builder, per-tenant override, rollout slider, kill switch |
| Branding | Default splash and theme; per-tenant branding review |
| Legal documents | Versions, effective dates, re-consent switch |
| Devices | Search by user or tenant: app, version, OS, last seen, push token status |
| Change history | All of the above, filterable |

## 7. Splash and branding

- **Native splash** (shown by the OS before Flutter starts) is fixed at build time: Fitcheq mark on the brand background. It cannot be changed remotely.
- **In-app splash** (first Flutter frame) uses cached tenant branding when present, so a returning member sees their gym's logo.
- Tenant branding is limited to logo, display name and one accent colour, validated for contrast against both themes. Gyms cannot change typography, layout or semantic colours; this protects consistency and accessibility.

## 8. Acceptance criteria

1. Raising the member-android minimum version blocks an older build within one app resume and does not affect member-ios or either trainer app.
2. With the API unreachable, both apps start from cache and marking a meal still works.
3. A flag at 10% rollout reaches roughly 10% of users and the same user gets the same answer on every device.
4. Maintenance mode scoped to one tenant blocks only that tenant's users.
5. Release notes appear in the user's language with English fallback.
6. Every policy change appears in the audit log and can be reverted.
7. An install on a version below minimum can always reach the update screen and the store.
