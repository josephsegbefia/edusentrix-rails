# ED2-07B+ R1 — Browser notes

## Client findings (SDD-001/002)

On isolated Sunrise session `8123459c-6cd9-4047-9eae-2b9e4481482a` (hours step), Runtime.evaluate set dismissal to `16:30` with closes `16:00`. Live findings immediately returned:

`Dismissal cannot continue after school closing.`

Server-side progression block covered by `WorkspaceSchoolDayGuidedValidationTest`.

## Owner session access

`718c9214-0886-40ce-998c-7d3530ad061e` belongs to Test School / original actor. Opening it while signed into Sunrise Academy correctly redirects to structures (tenant/actor isolation). Resume as the owning actor on Test School.

## Agent limitations

- Selenium system tests: 17 DNS `EPERM` errors in agent environment.
- Interactive screenshot pack incomplete after workspace session drop to marketing root; automated + CDP evidence retained.
