# 16 · Open questions and decisions needed

Unclear or missing requirements are recorded here rather than guessed. Each has a default the blueprint assumes so that planning can continue; the default is **not** a decision.

**Blocking** = must be answered before the phase named.

## A. Carried over from the BRD (p.9, still open)

| ID | Question | Blocks | Assumed default |
|---|---|---|---|
| Q-03 | Does the Prozone trial end in a go or a no-go, and who decides? | Phase 0 | Go; the trial continues on the MVP until Milestone A |
| Q-04 | Are the proposed success targets right (90% plans ready, 70% workouts marked, 80% reminded within 3 days, overdue lower than last month)? | Phase 7 | Used as stated |
| Q-20 | Is the next release a website only, or also Android and iPhone apps? | Phase 0 | Apps (the brief assumes them) |
| Q-19 | Should members pay fees online, and through which provider? | Phase 6B | Yes; Razorpay, each gym's own account |
| Q-07 | Is front-desk or QR check-in needed, and does it replace "attendance = workout marked done"? | Phase 6B | QR and desk; a member "came" if checked in **or** workout marked done |
| Q-06 | How long is a former member's data kept? Should "remove" still delete everything (BRD O3)? | Phase 2 | Remove = archive; erase after a gym-set period with a platform maximum; payment records kept anonymised |

## B. Scope and strategy

| ID | Question | Blocks | Assumed default |
|---|---|---|---|
| Q-01 | The BRD covers one gym and three roles and excludes online payment, store apps, push, automatic WhatsApp, in-app gym creation, multi-branch and class booking. The brief asks for all of them. **Who approves this as version 3 scope, and in what order?** | Phase 0 | Horizons in [01](01-vision-and-strategy.md) §7; phases in [14](14-risks-roadmap-testing.md) |
| Q-02 | Rebuild everything in NestJS + Vue + Flutter (as scaffolded), or keep the working Expo app for mobile? What are the team's size and skills? | Phase 0 | Full rebuild, MVP as the specification ([04](04-workspace-audit-and-tech-stack.md) §5) |
| Q-22 | Is the white-label app (₹1,49,999 + ₹14,999 a month on the MVP sales page) offered in version 3? | Phase 6C | Not at launch |
| Q-24 | Who owns the MVP code, data and brand (repository is in a personal account; site says "by Inraa Solution")? May its code, tests and data be reused? One monorepo or separate repositories? | Phase 1 | Reuse permitted; one monorepo |

## C. Identity, roles, data rules

| ID | Question | Blocks | Assumed default |
|---|---|---|---|
| Q-05 | The BRD says a mobile number belongs to one person across all gyms, with one gym and one role. May one person hold several gyms or roles (owner of two gyms; trainer here, member there)? | Phase 2 | Yes: one user per number, many assignments |
| Q-08 | What exactly do Receptionist and Accountant do? (Not in the BRD.) | Phase 5 | Matrix in [06](06-roles-and-permissions.md) §4 |
| Q-16 | Diet types: the BRD says veg and non-veg; the MVP sales page says veg, egg or non-veg. Which? | Phase 6A | Veg and non-veg; egg easy to add |
| Q-17 | What is a "fitness assessment"? Which tests, how often, who performs them? | Phase 6B | Gym-defined templates |
| Q-18 | Class and PT rules: capacity, waitlist, cancellation window, no-show, package expiry | Phase 6C | Defined at module kick-off |
| Q-21 | Languages at launch: English and Tamil (BRD proposes)? Others? | Phase 1 | English and Tamil |
| Q-26 | Should status thresholds (70%, 40%, 3 and 5 days) and BMI cut-offs be editable per gym, or fixed platform-wide? | Phase 6A | Per-gym settings with BRD defaults |
| Q-27 | May members use any branch of their gym? | Phase 5 | Plan-level setting, default yes |

## D. Commercial

| ID | Question | Blocks | Assumed default |
|---|---|---|---|
| Q-09 | Pricing: band prices and setup fee (the sales-page figures were not recoverable); trial length and whether a card is needed; definition of "active member" (do frozen members count?); auto-approve or manual approval of new gyms; grace and suspension days; **what a suspended gym's members can still do** | Phase 4 | All Super Admin settings; members keep read access and marking while staff are read-only ([08](08-subscription-and-billing.md) §5) |
| Q-10 | Tax: GST rate and SAC for the SaaS; place-of-supply handling; rate for gym services to members (reported as 5% without input credit since 22 Sep 2025, from secondary sources); receipts for unregistered gyms | Phase 4 | Rates as settings; chartered accountant to confirm |
| Q-23 | WhatsApp: direct Cloud API or a provider? One platform number or per-gym numbers? Who pays for messages and how is it shown on the invoice? | Phase 9 | Platform number for utility templates; gym-owned number for promotions; metered at cost |
| Q-28 | Refund policy for SaaS fees on cancellation | Phase 4 | No refund for the unused period unless Super Admin issues one |

## E. Design and brand

| ID | Question | Blocks | Assumed default |
|---|---|---|---|
| Q-11 | Is the dark, gold Figma direction approved, or an exploration (the file is named "Convert to Dark Theme (Copy)")? Which theme is the default? Is there a logo and brand guide? | Phase 0 | Graphite & Gold palette in [11](11-ux-research-and-design-system.md); follow device theme |
| Q-25 | The Figma connector could not open the file (access refused), so layers, variables and any screens outside the owner flow could not be inspected. Can access be granted, and are there other design files? | Phase 0 | Analysis based on the running prototype only |
| Q-12 | Final app names, application ids, and which legal entity owns the Apple and Google developer accounts | Phase 1 | `com.fitcheq.member`, `com.fitcheq.trainer` |

## F. Technical

| ID | Question | Blocks | Assumed default |
|---|---|---|---|
| Q-13 | Which database does `backend/.env` point to? Is it the free project shared with another product? Which host and region for production? | Phase 1 | A new dedicated paid Postgres in India with point-in-time recovery |
| Q-14 | Can password hashes be exported from the MVP's auth provider, or must migrated users reset by OTP? | Milestone A | Reset by OTP on first sign-in |
| Q-15 | Legal review of privacy notice, consent wording, data-processing terms, minors' consent and breach procedure under the DPDP Act | Phase 2 | Drafts prepared; lawyer to review |
| Q-29 | Do the first-party NestJS packages named in `backend/AGENTS.md` (authentication, authorization, storage, mail, outbox, webhooks, locks) behave as this blueprint assumes? | Phase 1 | Verify by spike in phase 1 |
| Q-30 | Performance targets beyond BRD Q4 (API p95, report generation time), and recovery targets (RPO, RTO) | Phase 12 | RPO ≤ 5 min, RTO ≤ 4 h proposed |

## G. Things this research could not verify

- Standard-plan band prices on the MVP sales page (computed in script).
- Depth of diet and workout features in Okfit, Gymex and MyGymDesk (claimed on their sites; not tested).
- Exact colours and variables in the Figma file (sampled from screenshots).
- Review-site ratings (search summaries only; sites blocked direct access).
- Meta's India rate card for WhatsApp (figures from secondary sources).
- GST rate on gym services (press and tax-site reports; the official page was unreachable).
- Whether the MVP's signed-in screens differ from its sample-data preview (the preview was used; no login was performed).
