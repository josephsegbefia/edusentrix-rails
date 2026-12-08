# ED2 — Public Marketing Website Specification

**Checkpoint:** ED2-WEB-01-H1  
**Status:** Implemented — awaiting owner acceptance  
**Date:** 2026-12-08

## Purpose

Public marketing presence for EduSentrix that persuades school decision-makers with illustrated, human-centered storytelling — without fabricating customers, pricing, certifications or release claims.

## Creative direction

- Light mode only for public marketing (dark infrastructure preserved, deferred).
- Colored editorial line-art illustrations (see illustration style guide).
- Seven homepage sections: Hero, Benefits, Solutions, Showcase, Ecosystem, FAQ, Final CTA.
- Warm cream / white backgrounds with restrained violet accents.

## Routes

| Path | Purpose |
|---|---|
| `/` | Homepage |
| `/get-started` | Early-access form (`?solution=` preselect supported) |
| `/request-demo` | Demo form (`?solution=` preselect supported) |
| `POST /enquiries` | Persist marketing enquiry |
| `/thank-you` | Confirmed receipt only after successful persistence |

## Enquiry integrity

- Confirmation requires a session mark set only after `MarketingEnquiry` save.
- Direct `/thank-you` visits do not claim success.
- Honeypot bots are redirected home without a receipt message.
- Cache rate limit is best-effort (concurrency races possible) — not full production anti-abuse.
- Collected fields: name, organisation, country, contact, solution interest; plus referrer, user agent and IP digest for abuse review. Retention/privacy notice required before public launch.

## SEO

- Canonical host from `EDUSENTRIX_PUBLIC_HOST` when set; otherwise request base URL (do not assume production domain).
- Development/staging: `noindex`.
- Thank-you: `noindex,nofollow`.

## Related

- `docs/design/ED2_MARKETING_CONTENT_AND_VISUAL_GUIDE.md`
- `docs/design/ED2_ILLUSTRATION_STYLE_GUIDE.md`
- `docs/design/ED2_MARKETING_ASSET_MANIFEST.md`
- `docs/reports/ED2-WEB-01-H1_COMPLETION_REPORT.md`
