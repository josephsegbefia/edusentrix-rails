# ED2 — Solution Marketing Pages Specification

**Checkpoint:** ED2-WEB-02  
**Status:** Implemented — awaiting owner acceptance  
**Date:** 2026-12-08  
**Depends on:** ED2-WEB-01 CLOSED (homepage baseline locked)

## Purpose

Dedicated public marketing pages for each independently adoptable EduSentrix solution, with truthful early-access framing and fictional interactive product previews.

## Public routes

| Path | Purpose |
|---|---|
| `/solutions` | Discovery index |
| `/solutions/finance` | Finance landing |
| `/solutions/timetable` | Timetable landing |
| `/solutions/academics` | Academics landing |
| `/solutions/connect` | Connect landing |
| `/solutions/admissions` | Admissions landing |
| `/solutions/attendance` | Attendance landing |
| `/sitemap.xml` | Canonical URL list (host from request / `EDUSENTRIX_PUBLIC_HOST`) |

## Shared catalogue

`Marketing::SolutionCatalogue` is the single registry for slug, display name, accents, copy, capabilities, FAQs, SEO and enquiry interest mapping.

Enquiry contract remains Title Case names via `MarketingEnquiry::SOLUTIONS`. Query param `?solution=` accepts slug or name.

## Page composition

Each solution page: hero → challenges → capabilities → interactive preview → workflow → standalone message → FAQ → conversion CTA.

## Interactive previews

Stimulus controllers under `marketing-demo-*` use isolated fictional fixtures only. No school records, no persistence, no external services.

## Navigation

Accessible Solutions discovery menu in the marketing header (desktop panel + mobile expandable list). Homepage explorer links to dedicated pages. Footer lists all solutions.

## Truthfulness

Marketing/preview only. No invented customers, prices, providers, certifications or released-capability claims.
