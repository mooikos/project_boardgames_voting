# Legal, Privacy & Compliance Reference

> **Disclaimer**: Operational engineering checklist and legal-hygiene notes — not formal legal advice. Consult a qualified lawyer before commercializing or opening broad public registration.

- **Last reviewed**: `2026-12-21`
- **Review cadence**: Every **3 months** (`Next review due: 2027-03-21`) **or immediately on any trigger event below**.
- **Reference checklist**: [GDPR for Small Businesses (gdprregulation.eu)](https://www.gdprregulation.eu/gdpr-for-small-businesses)

> **AI Periodic Review Rule**: Whenever working on this repository, check the `Last reviewed` date above. If more than **3 months** have elapsed — or if the current task touches any trigger event listed in Section 6 — proactively alert the user, re-research current EU/German web privacy laws and BoardGameGeek API Terms of Use, update this document (and `app/views/privacy.erb` / `app/views/legal.erb`), and bump `Last reviewed` + `Next review due`.

---

## 1. Personal Data Inventory & Retention (GDPR Art. 12–13)

Even as a non-commercial, invite-gated personal app, storing registered user accounts constitutes processing personal data under the GDPR:

| Data Category | Stored Fields | Purpose & Legal Basis | Retention |
| --- | --- | --- | --- |
| **Account credentials & profile** | `users.email`, `users.display_name`, `users.password_digest` (salted `bcrypt`) | Account authentication & display inside playgroups (Art. 6(1)(b) service delivery) | Until account deletion |
| **Gameplay preferences & library** | `votes`, `users_unplayed`, `users_owned` (`expanded_max_players`) | Pairwise rankings and group game recommendations (Art. 6(1)(b)) | Until removed by user or account deletion |
| **Playgroup collaboration** | `groups`, `group_memberships`, `group_invitations`, `group_events`, `group_plays`, `group_play_participants` | Shared group recommendations, invitation/membership audit trail, and play-history rotation (Art. 6(1)(b)) | Until member leaves / group empties / account deletion |
| **Signup invite code usage** | `signup_invite_codes.used_by_user_id`, `used_at` (code stored only as SHA-256 digest) | One-time invite abuse prevention (Art. 6(1)(f) legitimate interest) | Retained while account exists |
| **Edge security telemetry** | Client IP in bounded in-memory sliding window (`Security::IpRateLimiter`) + short-lived platform HTTP logs | Brute-force & DoS protection (Art. 6(1)(f) legitimate interest) | Rate-limit counters in RAM only (60s window); Fly.io ephemeral logs |

### Data Subject Requests (DSR) Workflow (30-Day SLA)

Per GDPR Art. 12(3) and [gdprregulation.eu](https://www.gdprregulation.eu/gdpr-for-small-businesses), requests from users to access, export, rectify, or delete their personal data must be answered **within 30 days**:
- Users contact the operator via `OPERATOR_CONTACT_EMAIL` listed on `/privacy` and `/legal`.
- Display name updates are self-service via `/users/me/edit`.
- Account export or erasure is handled manually by the operator against Neon PostgreSQL until a self-service account-deletion endpoint is added.
- **No unsolicited email marketing**: we do not send newsletters or promotional emails.

## 2. Cookies & Browser Storage Audit (EU ePrivacy Art. 5(3) / German TDDDG §25)

**Current status: NO cookie consent banner is required**, because **Boardgames Voting** uses **zero** analytics, ads, marketing pixels, or third-party tracking scripts:

| Mechanism | Key / Name | Purpose | Classification |
| --- | --- | --- | --- |
| Signed cookie (`HttpOnly`, `Secure` in prod, `SameSite=Lax`, 30-day expiry) | `boardgames_voting.session` | Login session (`user_id`), CSRF authenticity token, and one-time flash notices | **Strictly necessary** (consent-exempt) |
| Browser `sessionStorage` (`preserve_scroll.js`) | `bgv:scroll:<pathname>` | Restores scroll position across form submit reload; deleted immediately on read | **Strictly necessary** / transient UI state |

> Even when consent is not required, **transparency is required** — document the session cookie clearly on `/privacy`.

## 3. Sub-Processors & Third-Party Requests

| Provider | Region / Role | Data Exposed |
| --- | --- | --- |
| **Fly.io** | `fra` (Frankfurt, EU) — application hosting & edge TLS termination | HTTP requests, IP address, application traffic |
| **Neon PostgreSQL** | `eu-central-1` (Frankfurt, EU) — managed PostgreSQL database | Persisted application tables listed in Section 1 |
| **BoardGameGeek** (`boardgamegeek.com`, `cf.geekdo-images.com`) | Server-side XML API2 calls (`BGG_API_TOKEN`) + browser-loaded game cover images | Server-side API calls send only search queries / BGG IDs (no user PII). Game thumbnails/images loaded directly from `cf.geekdo-images.com` expose the visitor's IP address and User-Agent to BGG's CDN (allowed by our CSP `img-src`). |

## 4. Statutory & Contractual Footer Requirements

All legal and privacy pages must be **publicly accessible without logging in** and linked in the global footer (`app/views/layout.erb`):

1. **Privacy Notice (`GET /privacy`, GDPR Art. 12–13)**:
   - Operator contact details (injected via `OPERATOR_NAME` / `OPERATOR_CONTACT_EMAIL` ENV secrets, never hardcoded in git).
   - Data inventory, legal basis, retention, 30-day DSR workflow, cookie disclosure, sub-processors (including `cf.geekdo-images.com`), and GDPR rights (access, rectification, erasure, restriction, portability, objection, right to lodge a complaint with a supervisory authority).
2. **Legal Notice / Imprint (`GET /legal`, German DDG §5 & MStV §18)**:
   - Purely private, invite-only friends/family sites with zero monetization and no public editorial content are generally exempt; setting only a secondary `OPERATOR_CONTACT_EMAIL` is sufficient while private and non-commercial.
   - **Mandatory as soon as ads, PayPal donations, public registration, or public editorial content exist**: full name (`OPERATOR_NAME`), summonable postal address (`OPERATOR_ADDRESS`, *ladungsfähige Anschrift* — a plain PO Box / *Postfach* is not accepted), and fast electronic contact (`OPERATOR_CONTACT_EMAIL`), plus tax/VAT ID if applicable. To keep a personal residential address private, solo developers can rent a compliant virtual business address / *Impressum-Service* authorized to accept legal mail.
3. **BoardGameGeek XML API Terms of Use (Contractual)**:
   - Keep the official **"Powered by BoardGameGeek"** logo (`public/images/powered-by-bgg-rgb.svg`) linked to `https://boardgamegeek.com` in the global footer.
   - Cache game metadata locally in PostgreSQL and never use BGG data for AI/LLM training.

## 5. Pre-Monetization Checklist (PayPal Donations & Ads)

Complete **every** item below before shipping a PayPal donation link or any ad placement:

1. **BoardGameGeek Commercial API License (Hard Blocker)**:
   - Free BGG XML API tokens are granted strictly for **non-commercial use** (`https://boardgamegeek.com/xmlapi/termsofuse`).
   - Ads violate non-commercial terms, and even voluntary donations can require BGG commercial licensing / written approval. Obtain approval from BoardGameGeek before enabling monetization (or remove BGG API/image usage).
2. **Mandatory Imprint (`GET /legal`)**:
   - Ensure `OPERATOR_NAME`, `OPERATOR_ADDRESS`, and `OPERATOR_CONTACT_EMAIL` are configured in production Fly secrets so `/legal` displays complete DDG §5 provider details.
3. **PayPal Donations**:
   - Prefer a **plain outbound link** (`target="_blank" rel="noopener noreferrer"`) rather than an embedded PayPal JS button so zero PayPal scripts/cookies load until the user actively chooses to donate.
   - Disclose **PayPal (Europe) S.à r.l. et Cie, S.C.A.** (Luxembourg) on `/privacy`.
4. **Ad Network & Consent Banner (ePrivacy Art. 5(3) / German TDDDG §25)**:
   - Any ad platform that sets cookies, accesses device storage, or profiles users requires a **compliant opt-in consent banner** that **blocks all ad/tracking scripts before affirmative user consent** (no pre-ticked boxes, easy reject and withdraw).
   - Update CSP headers in `app/web.rb` and disclose the chosen ad processor on `/privacy`.
   - Alternatively, choose strictly contextual, zero-cookie ads that do not track or store data on user devices.
5. **Tax & Local Business Registration**:
   - Verify local tax/business registration rules (e.g., German *Kleingewerbe* / income tax reporting) before accepting recurring ad revenue or donations.

## 6. Immediate Review Triggers (Do Not Wait 3 Months)

Re-audit this document and update `/privacy` + `/legal` in the same PR whenever any of the following changes:
- Adding any new cookie, `localStorage`/`sessionStorage` key, analytics tool, error tracker (e.g., Sentry), or third-party script/font/CDN.
- Adding a new personal-data column or new external API / sub-processor.
- Changing `REQUIRE_SIGNUP_INVITE` from `"true"` to `"false"` (opening public registration).
- Adding **any** monetization (PayPal donations, tips, ads, affiliate links, paid tiers) or public editorial/blog content.
- Changing hosting regions or database providers.
