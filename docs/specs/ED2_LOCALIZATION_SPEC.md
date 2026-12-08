# ED2 — African localization architecture

**Status:** Proposed · D-002 · Ghana = one supported pack, not global default

## Independent axes

1. **Country configuration** — currency, exponent, phone meta, TZ defaults, banking metadata, privacy notes.
2. **Curriculum packs** — levels, calendars, grading systems, subject catalogs (NaCCA = Ghana pack example).
3. **Language/i18n** — translations, RTL readiness, locale date/number formats.
4. **Integration packs** — payment providers, SMS routes.

School selects country + curriculum + language; business rules reference pack interfaces, not hardcoded GH.

## Readiness (do not declare legal/commercial ready without evidence)

Candidate markets listed in master remain **candidates**. Required before launch claim: regulatory review, payment rail test, SMS delivery test, curriculum accuracy sign-off, data residency note if any.

## Remove from global logic

GHS×100 assumptions, Ghana phone-only normalization, Africa/Accra as sole TZ, NaCCA-only grading — relocate to packs (R-05).

## Hosting readiness (cross-ref)

Country packs should eventually record data-residency constraints and acceptable hosting regions. Hetzner self-host topology is global platform default; **per-country cells** only when evidence requires. See `ED2_HOSTING_AND_DEPLOYMENT_ARCHITECTURE.md` §12. Do not mark markets ready without regulatory review (O-04).
