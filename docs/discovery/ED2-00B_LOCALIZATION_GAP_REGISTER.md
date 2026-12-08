# ED2-00B — Localization gap register

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

Ghana-specific assumptions extracted as rules (BR-LOC-* plus cross-domain). This is not a claim of pan-African readiness.

| Gap | V1 assumption | V2 need | Related rules |
|---|---|---|---|
| Phone | Ghana E.164 / ghana-phone-input | International E.164 + country selector | BR-IAM-0008, BR-LOC-0002 |
| Money | GHS, ×100, en-GH | Currency exponents LOC-03 | BR-FIN-0001 |
| School types | Basic/SHS | Country institution packs | BR-ACA-0007 |
| Curriculum default | ghana_nacca | Verified country/curriculum packs | BR-ACA-0006 |
| Banks | Ghana sort codes CSV | Country bank directories | BR-FIN-0014 |
| Timezone default | Africa/Accra | Country default TZ | BR-LOC-0001 |
| Regions | ghanaRegions | Address format packs | BR-LOC-0004 |
| SMS provider | Arkesel | Per-market SMS adapters | BR-IAM-0007 |
| Payments | Paystack | Per-market payment adapters | BR-FIN-0007 |
| Learn languages | ghanaian-languages APIs | Extensible language packs | BR-LOC-0003 |

### BR-LOC-0001
- **domain:** LOC
- **description:** Default school timeZone Africa/Accra
- **business_purpose:** Local time for schedules/notifications
- **trigger:** School create default
- **preconditions:** unset TZ
- **authorized_actors:** system
- **inputs_outputs:** timeZone
- **state_transitions:** n/a
- **validation:** IANA TZ
- **invariants:** Ghana default
- **exceptions_edge_cases:** Country packs set defaults
- **evidence:** `src/models/School.ts timeZone default Africa/Accra`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0001
- **v2_requirement_ids:** LOC-01;LOC-02
- **v2_disposition:** improve
- **localization_implications:** Per-country default TZ
- **migration_implications:** Map existing Accra schools
- **confidence:** high
- **outstanding_decisions:** O-04
- **behaviour_class:** verified-source

### BR-LOC-0002
- **domain:** LOC
- **description:** Ghana phone UI component and lib/phone/ghana formatting
- **business_purpose:** Phone input UX
- **trigger:** Enter phone
- **preconditions:** GH numbers
- **authorized_actors:** users
- **inputs_outputs:** formatted local
- **state_transitions:** n/a
- **validation:** 233/local digits
- **invariants:** Blocks international phones
- **exceptions_edge_cases:** Replace with country selector
- **evidence:** `src/lib/phone/ghana.ts;src/components/ui/ghana-phone-input.tsx`
- **test_evidence:** tests/ghana-phone.test.ts
- **v1_feature_ids:** V1-F-1505
- **v2_requirement_ids:** IAM-01;LOC-01;D-008
- **v2_disposition:** improve
- **localization_implications:** International phone control
- **migration_implications:** Legacy number mapping
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-LOC-0003
- **domain:** LOC
- **description:** Learn ghanaian-languages mobile API module
- **business_purpose:** Local language learning content
- **trigger:** Learn language practice
- **preconditions:** Learn auth
- **authorized_actors:** student
- **inputs_outputs:** progress
- **state_transitions:** n/a
- **validation:** content packs
- **invariants:** Africa-first content opportunity
- **exceptions_edge_cases:** Not only Ghana long-term
- **evidence:** `src/app/api/learn/mobile/ghanaian-languages`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1101
- **v2_requirement_ids:** LOC-02;S-11
- **v2_disposition:** improve
- **localization_implications:** Extend language packs
- **migration_implications:** Preserve progress
- **confidence:** medium
- **outstanding_decisions:** Content licensing
- **behaviour_class:** verified-source

### BR-LOC-0004
- **domain:** LOC
- **description:** Ghana regions constant used in enroll
- **business_purpose:** Address/region taxonomy
- **trigger:** Enroll form
- **preconditions:** GH regions
- **authorized_actors:** prospects
- **inputs_outputs:** region field
- **state_transitions:** n/a
- **validation:** GH list
- **invariants:** Not multi-country address formats
- **exceptions_edge_cases:** Country address packs
- **evidence:** `src/constants/ghanaRegions.ts;src/app/enroll`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0001
- **v2_requirement_ids:** LOC-01
- **v2_disposition:** improve
- **localization_implications:** Address formats
- **migration_implications:** Map regions
- **confidence:** high
- **outstanding_decisions:** O-04
- **behaviour_class:** verified-source
