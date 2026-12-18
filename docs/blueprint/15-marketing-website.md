# 15 · Marketing website strategy

Module M20. Brief section 10.

## 1. What exists

- `ladningpage/`: an empty Vite + Vue starter ([04](04-workspace-audit-and-tech-stack.md)).
- MVP `demo/` page: a working sales page with strong, specific copy ("Eat to plan. Train to plan."), **self-playing live demos** of the member app and owner console, a pricing calculator, and a per-prospect personalisation ("Prepared for Firm Fit Factory").
- MVP preview mode: `#preview=owner|trainer|member` opens the real app on sample data with nothing saved (BRD A4).

The live, playable demo is the best marketing asset Fitcheq has. No competitor reviewed lets a visitor use the product without a sales call except PushPress (free tier) and GymMaster (trial). Keep it and build the site around it.

## 2. Goals and audience

| Audience | What they need to believe | Primary action |
|---|---|---|
| Gym owner (decision maker) | "This will keep my members and get my fees in" | Start free trial |
| Head trainer / manager (influencer) | "This saves me time planning and chasing" | Try the demo |
| Owner of 2+ branches | "It handles my branches and staff" | Book a demo |
| Member who was sent a link | "Where do I get the app?" | Download |

Conversion goals in order: trial sign-up → demo request → WhatsApp enquiry.

## 3. Site map

| Page | Purpose | Key content |
|---|---|---|
| **Home** | Explain in one screen; prove; convert | Headline on member results; the three roles and their one daily job; embedded live demo; the three provable claims ([01](01-vision-and-strategy.md) §4); pricing teaser; testimonials when real ones exist; final CTA |
| **Product → Member app** | Show the daily loop | Today, diet, workouts, progress, gym; live demo |
| **Product → Trainer app** | Show planning speed and follow-up | Plan a week from a template; who to chase; score explained |
| **Product → Owner console** | Show control | Business view, trainer performance, fees, branches, roles |
| **Product → Payments and check-in** | Operations | UPI and cards via the gym's own gateway, receipts, QR check-in, freeze |
| **Solutions** | Speak to a segment | Personal-training gyms · Multi-branch gyms · PT studios. One page each, same structure: problem, how Fitcheq fits, proof, CTA |
| **Pricing** | Transparent, self-serve | Live calculator fed by the plan API: active members, cycle, branches; GST note; what is included; plan comparison table; add-ons (white-label, WhatsApp usage at cost); FAQ; "No lock-in. Export your data any time." |
| **Mobile apps** | Store links | Badges, screenshots, QR to download, "your gym sends you an invite" explainer |
| **Demo** | Try now | Role picker → preview mode; "book a guided demo" form beside it |
| **Sign up** | Start trial | Hands off to the app's sign-up ([07](07-workflows.md) §2) |
| **FAQ** | Remove objections | Data ownership, export, WhatsApp cost, biometric question, switching from another tool, Tamil support, what happens if I stop paying |
| **Contact** | Reach a person | WhatsApp click-to-chat, phone, form, address |
| **About** | Trust | Who builds it; the Prozone story when publishable |
| **Legal** | Compliance | Terms, privacy notice, data-processing terms, refund and cancellation policy, account-deletion instructions (store requirement) |
| **Blog / guides** (later) | Search traffic | Retention, diet-coaching and fee-collection guides for gym owners |

## 4. Messaging

- Lead with the outcome, not the feature list: members follow the plan; trainers follow up; fees come in.
- Use the product's own words (glossary in the package README): "fee plan", "at risk", "follow-up score".
- Show the product, do not illustrate it: real screens, the live demo, short screen recordings.
- State prices and terms plainly; competitors hide them ([03](03-competitor-research.md)).
- Claims must be supportable. Until Fitcheq has its own results, describe what the product does, not what it achieves. Do not publish invented statistics, logos or testimonials.
- English first; Tamil version of Home, Pricing and FAQ at launch if Q-21 confirms.

## 5. Conversion design

| Element | Rule |
|---|---|
| Primary CTA | "Start free trial" in the header on every page; one gold button per viewport |
| Secondary CTA | "Try the demo" (no form) |
| Tertiary | WhatsApp chat button, bottom-right on mobile |
| Forms | Demo request: name, mobile, gym name, city, members (band). Nothing else. Creates a lead in Super Admin |
| Pricing | Calculator shows the monthly figure, the cycle total and GST before sign-up; "what happens after the trial" stated under the button |
| Trust | Data stays the gym's; export any time; hosted in India; store ratings when available |
| Friction | Trial needs a mobile OTP only; no card (subject to Q-09) |
| Personalised links | Keep the MVP's "Prepared for <gym>" via a signed link created in Super Admin for sales outreach |
| Measurement | Privacy-respecting analytics: page → demo → sign-up → activation funnel; UTM capture stored on the lead and tenant |

## 6. SEO and technical

| Topic | Requirement |
|---|---|
| Rendering | Pre-rendered static HTML (Nuxt) so content and metadata are in the page source. Reason for changing the scaffold: a client-rendered SPA ships an empty shell |
| Performance | Core Web Vitals in the "good" range on a mid-range phone; images in modern formats with explicit sizes; fonts self-hosted and subset (Inter, Noto Sans Tamil); demo iframe lazy-loaded on interaction |
| Metadata | Unique title and description per page; Open Graph and Twitter cards; canonical URLs; `hreflang` for en-IN and ta-IN |
| Structured data | `SoftwareApplication` with offers on Pricing; `FAQPage` on FAQ; `Organization` |
| Crawl | `sitemap.xml`, `robots.txt`; app and admin hosts set to noindex |
| Keywords (starting set, to be validated with search data) | gym management software India · gym software with diet plan · personal trainer client app · gym fee reminder WhatsApp · gym member app |
| Local | Business profile listing; city pages only when there are real customers there |
| Content source | Plans and prices from `GET /v1/public/plans` at build time and refreshed on publish; copy in Markdown files in the repo |
| Accessibility | Same tokens and rules as [11](11-ux-research-and-design-system.md) |
| Hosting | CDN static hosting; preview deploys per pull request |
| Consent | No tracking cookies before consent; essential-only by default |

## 7. Branding consistency

Same token package as the apps ([11](11-ux-research-and-design-system.md)). Dark-first hero with gym photography allowed here (and only here and on login); gold for CTAs and one accent per section; screenshots of both themes. Header and footer link to the same legal documents the apps show.

## 8. Acceptance criteria

1. Every page's main content and metadata are present in the HTML with scripting disabled.
2. A price changed in Super Admin appears on the Pricing page after the next publish with no code change.
3. A visitor can reach a working demo in one click and a trial account in under two minutes.
4. A demo request appears as a lead in Super Admin with its source.
5. Lighthouse performance, accessibility and SEO scores meet the agreed thresholds on mobile.
6. No claim, statistic, logo or testimonial on the site is unverified.
