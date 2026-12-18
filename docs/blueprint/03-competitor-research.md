# 03 · Competitor research report

Deliverable 4. Researched 18 Dec 2026 from vendor sites, pricing pages and help centres.

**Reliability notes.** Vendor pages were read directly unless marked. Capterra and G2 blocked direct access, so every rating and review theme is from search-result summaries, marked *(snippet)*. Feature claims are vendor marketing, not hands-on tests. "Not verified" means no readable source confirmed it. Prices are as seen on the day and should be re-checked before being quoted externally.

## 1. Summary of findings

1. **The global products are billing-and-booking systems.** Their centre of gravity is recurring payments, class schedules, door access and lead pipelines. Coaching is an add-on (PushPress Train, Zen Planner via SugarWOD), an integration (Glofox via Trainerize) or absent (Mindbody).
2. **Only Virtuagym has real nutrition coaching**, and it is quote-led, priced by client band in EUR/USD, on a 12-month auto-renewing licence, with no WhatsApp found.
3. **No product found scores the trainer.** Churn or "at-risk member" indicators are common; a follow-up score that holds a trainer accountable for planning and chasing clients (BRD rule, [02](02-brd-analysis-and-traceability.md) §3) was not found anywhere.
4. **WhatsApp is a paid extra globally and table stakes in India.** PushPress puts it in Grow ($329/mo), Zen Planner in Engage (from $249/mo). MyGymDesk includes WhatsApp automation at ₹699/mo.
5. **The Indian price ceiling is low.** Local tools sit at about ₹500 to ₹2,500 a month with unlimited members; one is ₹2,199 a **year**. They bundle biometric attendance, UPI and GST invoices at entry level.
6. **Three pricing levers are in use:** features (Mindbody, Glofox), active-member count (GymMaster, Zen Planner, Virtuagym) and payment-processing margin (PushPress Free). Fitcheq's existing sales page already uses active-member bands, which matches the lever that scales with a gym's ability to pay.
7. **Branded apps are always a paid add-on**, roughly $97 to $150 a month plus setup, and require the gym's own Apple developer account.
8. **Common complaints are an opening:** opaque pricing, features gated to top tiers, auto-renewing contracts, paid data export, slow support, buggy apps.

## 2. Global products

| | Mindbody | ABC Glofox | GymMaster | Virtuagym | Zen Planner | PushPress |
|---|---|---|---|---|---|---|
| Owner | Playlist (Vista); merged with EGYM, Mar 2026 | ABC Fitness (Thoma Bravo), 2022 | Treshna Enterprises, NZ, private | Vesta / Jonas / Constellation, Oct 2026 | Daxko (GI Partners), 2017 | Independent, VC-backed |
| Core segment | Studios, wellness, spa; franchise | Boutique studios; franchise | Traditional and 24/7 gyms | SMB gyms, PTs, chains | CrossFit, martial arts, boutique | Independent gyms |
| Entry price | $79 to $99/mo per location (vendor page inconsistent) | $275/mo; $99/mo first year for new studios | $89/mo per site (100 members) | Not published; third-party: €19 to €58 at 20 clients | From $99/mo | **$0** |
| Top published | Quote | $625/mo | $209/mo (1,300 members) | Third-party: $394/mo at 2,500 clients | From $348/mo | $229/mo; ~$559 with all add-ons |
| Tiers limited by | Features | Features, SMS volume | **Member count only**; same features on every tier | Client band × locations | Active members | Flat; processing rate falls as plan rises |
| Trial / free | Demo only | Not verified | No-card trial; 60-day money back | 14-day trial (third-party) | Demo only | **Permanent free tier** |
| Contract | 12/24/36 months or monthly with 90-day minimum; auto-renew | Monthly or annual | No lock-in | 12-month auto-renew (competitor source) | Month-to-month | None |
| Onboarding | Sales-led; migration may cost | Sales-led; "live within weeks" | Self-serve trial + demo | Sales-led | Sales-led; free migration | Self-serve |
| Multi-location | Corporate dashboard, cross-location memberships, royalty calculator | HQ dashboard, roaming memberships, royalty billing, bulk config | Shared-database or per-club database; interclub access | Multi-Club add-on | Yes, quote | Limited |
| Failed payments | Alerts; paid card updater | Configurable retries, payment links, late fees | Re-collection, SMS, fees, **door blocked for debtors** | AutoCollect: email reminders, penalty fees | "Failed payment recovery" | Stripe retries |
| Freeze | Staff suspend (30/60 days) | Member requests in app | Member self-serve | Not verified | Not verified | Immediate or future-dated pause |
| Check-in / access | Kiosk app; door partners | Barcode in app, kiosk; door partners | Own RFID/Bluetooth hardware, works offline | Turnstile, RFID, barcode, fingerprint, QR | Self check-in in app | Kiosk; Kisi doors |
| Member app | Marketplace app + paid branded app | App on all tiers; branded add-on | Shared app; branded $150/mo + $450 | Branded add-on | Shared; branded $99/mo | Shared; branded $97/mo |
| Workouts in app | Not mentioned | Embedded content only | Yes, with measurements | Yes: 6,000+ exercises, AI plans | Via SugarWOD | Train add-on $79/mo |
| Meal plans | No | No | No | **Yes**: builder, food diary, barcode, macros | No | No (habit tick only) |
| Trainer app | Business app: schedule, sell, check in | Glofox Pro: schedule, sell, check in | No separate app | Coach app | Staff app | Staff app with chat, Tap to Pay |
| WhatsApp | Not found | Not found | Not found | Not found | In Engage add-on | In Grow add-on |
| Analytics | Tiered; AI insights | Revenue, funnel, AI "members at risk" | Custom report builder, at-risk alerts | Analytics add-on | Dashboards | Dashboards on Pro |
| Rating *(snippet)* | Capterra ~4.0; G2 3.7 | Capterra ~4.4; Trustpilot 3.5 | Capterra ~4.7 | Capterra 3.8 | Capterra: 81% positive | G2 4.8 |
| Top complaints *(snippet)* | Price rises, hard to cancel, add-on creep, paid export | Bugs, slow support, billing errors | Learning curve, rigid reports | Support, bugs, unclear price | Bugs, complexity | Thin reports, add-on cost |

Other details that inform the specification:
- **Mindbody** charges 20% of a new client's first marketplace booking (max $30). Fitcheq has no marketplace and should not build one.
- **Glofox** lists membership types that are a good checklist: recurring, single, fixed-term, group, credit pack, family, trial.
- **GymMaster** revokes door access automatically on debt, lapse or freeze. The same rule should drive Fitcheq's QR check-in result.
- **PushPress Free** earns from a card-processing premium (4.99% + $0.30 against 2.89% on Pro). This does not transfer to India, where UPI carries little or no merchant fee.
- **Virtuagym** white-label setup needs the gym's Apple developer account and a D-U-N-S number and takes one to three weeks (competitor source).

## 3. India-focused products

| Product | Published price (ex-GST) | Selling points |
|---|---|---|
| MyGymDesk | ₹699, ₹1,499, ₹2,499 a month; Enterprise ₹39,999 a year. Unlimited members; staff capped 3 / 10 / unlimited. 7-day trial | WhatsApp automation, biometric attendance, UPI QR, GST invoices and freeze on the lowest tier; trainer portal and CRM mid-tier; gateway and branded app on Pro |
| GymBook | ₹2,199 to ₹2,599 **a year** | QR attendance, WhatsApp and SMS. Claims 3,000+ gyms |
| Okfit | ₹500 to ₹3,000 a month; 20% off yearly | GST invoices and diet/workout plans (including AI-generated) on the lowest tier; RFID, fingerprint, face check-in; UPI |
| Gymex (Mumbai) | Not published | WhatsApp campaigns, biometric access, workout and diet planner, three apps |
| FitnessForce (Mumbai; Daxko since Jul 2026) | Demo only | Enterprise and franchise; Anytime Fitness India reference |
| GymSmart, GymBoss | From ₹9,999 (period unstated); ₹499/mo *(snippets)* | WhatsApp renewals, UPI links, GST receipts, biometric sync |

Traqade, Wellyx and Gymdesk could not be verified. The depth of the diet and workout features claimed by Okfit, Gymex and MyGymDesk was **not tested**; before Fitcheq claims "nobody does daily plans", someone should try those three.

## 4. Industry-standard baseline

Present in essentially every product reviewed. A gym owner comparing tools will expect these.

| # | Baseline feature | Fitcheq today (MVP) | In this blueprint |
|---|---|---|---|
| 1 | Membership plans and renewals | Fee plans, paid-until | M08 |
| 2 | Online recurring or link-based payment | No (manual) | M09 |
| 3 | Failed and overdue payment follow-up | Manual reminder | M09, M16 |
| 4 | Freeze / hold | No | M08 |
| 5 | Check-in (QR, kiosk or door) | No (attendance inferred) | M10 |
| 6 | Staff roles and permissions | Owner / trainer only | M02 |
| 7 | Member app | Web/PWA | M18 |
| 8 | Staff or trainer mobile capability | Web/PWA | M19 |
| 9 | Push, SMS, email, automation | WhatsApp click-to-chat, in-app notice | M16 |
| 10 | Revenue, attendance, retention reports with export | Business overview | M17 |
| 11 | Multi-location with shared membership | No | M05 |
| 12 | Class and appointment booking | No | M14 (late) |
| 13 | Lead pipeline | No | Out of scope for v3; listed as an opportunity |
| 14 | POS / retail, payroll | No | Out of scope (BRD excludes stock and payroll) |
| 15 | GST invoices, UPI (India) | No | M09 |
| 16 | Biometric attendance (India) | No | Out of scope; integration risk noted in [14](14-risks-roadmap-testing.md) |

## 5. Where Fitcheq can be different

| Opportunity | Evidence | What it requires |
|---|---|---|
| **Daily plan adherence as the product**, not a module | No competitor leads with it; Virtuagym gates it behind price | Protect the core loop; make marking a meal or workout a one-tap, offline-safe action |
| **Trainer accountability score** | Not found in any product | Keep the follow-up score; make it explainable (show the four components) |
| **Indian meal content, veg / non-veg / egg, Tamil** | Virtuagym's Indian food coverage unverified; BRD Q7 proposes Tamil | A curated South Indian meal library; localisation from day one |
| **WhatsApp as a first-class channel at every tier** | Paid add-on globally | Click-to-chat free on all plans; API sending metered at cost |
| **Transparent pricing with a public calculator** | Opaque pricing is a top complaint | Already on the MVP sales page; keep it |
| **No lock-in, free data export** | Mindbody charges for bulk export | One-click export; stated on the pricing page |
| **Results reporting to the owner** | MVP footer: "We set it up, run it and report your results every month" | A monthly owner report (retention, adherence, collections) generated automatically |

## 6. Where Fitcheq should not compete yet

- **Door hardware and biometrics.** GymMaster's advantage is proprietary hardware. Indian tools integrate fingerprint devices cheaply. QR check-in is the affordable first step; biometric integration is a later, per-device project.
- **Marketplace and lead generation.** Mindbody and ClassPass own this.
- **Franchise royalty billing.** Needed only for chains; not Fitcheq's first customers.
- **Price.** Fitcheq cannot win on being cheapest against ₹2,199 a year. It has to justify a premium through member retention and trainer productivity, and should measure both from the first paying gym.

## 7. Sources

Mindbody: mindbodyonline.com/business/pricing · /business/education/blog/new-mindbody-pricing-united-states · /business/education/blog/mindbody-contracts-cancellation-data · /business/multi-location-management · /business/client-management · /business/branded-app · /business/business-app · techcrunch.com/2026/03/31/the-company-behind-classpass-and-mindbody-just-got-a-lot-bigger-with-a-7-5b-merger/

ABC Glofox: glofox.com/plans/ · /features/membership-management/ · /features/billing/ · /features/multi-location/ · /features/staff-management/ · /features/access-control-check-in/ · /features/crm-marketing/ · /features/custom-branded-app/ · /features/reporting/ · frontdeskreview.com/software/gym-management/glofox/ (aggregator; disputes the published tier prices)

GymMaster: gymmaster.com/pricing/ · /features/ · /membership-management/ · /billing-management/ · /gym-member-app/ · /gym-access-control/ · /enterprise-gym-software/

Virtuagym: business.virtuagym.com · /our-prices · /news/virtuagym-vesta/ · /nutrition-software/ · /coach · /ai-coach-business/ · /custom-mobile-app/ · /membership-management-software/ · /AutoCollect-Automated-Payment-Follow-up · /multi-club-management/ · coachway.io/articles/virtuagym-pricing/ (third party) · recess.tv/virtuagym-vs-recess (competitor)

Zen Planner: zenplanner.com/pricing/ · /features/ · prnewswire.com (Daxko acquisition, 2017)

PushPress: pushpress.com/pricing · /free-gym-management-software · /features · /products/train · help.pushpress.com/en/articles/8766429 (WhatsApp in Grow) · help.pushpress.com/en/articles/574447-pause-a-plan

India: mygymdesk.com/pricing · gymbook.in · okfit.in · gymex.online · fitnessforce.com · barandbench.com (Daxko–FitnessForce) · easygymsoftware.com/blog/gym-software-pricing-in-india (vendor blog; rough)

Review sites (snippets only): capterra.com, g2.com, softwareadvice.com, trustpilot.com product pages for each vendor.
