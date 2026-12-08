# ED2 — Product & Institutional Marketing Specification

**Checkpoint:** ED2-WEB-03  
**Status:** Implemented — awaiting owner acceptance  
**Date:** 2026-12-08

## Routes

| Path | Purpose |
|---|---|
| `/products` | Product discovery index |
| `/products/edusentrix` | EduSentrix platform page |
| `/products/konect` | Konect mobile community page |
| `/products/learn` | EduSentrix Learn page |
| `/for-schools` | Institutional marketing |
| `/about` | Brand / mission |

## Product catalogue

`Marketing::ProductCatalogue` owns slug, accents, copy, FAQs, SEO and enquiry product interest names.

## Enquiry taxonomy

- `solution_interest` — existing Title Case solutions (+ Not sure yet)
- `product_interest` — EduSentrix, Konect, EduSentrix Learn, General school enquiry

Preselect via `?solution=` and/or `?product=`.

## Illustrations

Uses existing assets only (`getting-started`, `konect`, `learn`, `leadership`, `cta-community`, `faq-conversation`, solution illustrations). Prompt filenames that differ map to existing files (`hero-community`, `leadership`, `cta-community`).

## Interactive demos

HTML/Stimulus concepts only — no mobile APIs, no AI API, no child data collection.
