# ED2-00B — Mobile integration rules (Konect & Learn)

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

**Missing evidence:** Konect and Learn mobile UI repositories were not supplied. Rules below are API/backend only — no invented client behaviour.

### BR-KON-0001
- **domain:** KON
- **description:** Konect admin API v1: assess scanner, email inbox, notifications, reports, calendar, documents
- **business_purpose:** Konect ops subset
- **trigger:** Konect client calls
- **preconditions:** requireSchoolAdmin
- **authorized_actors:** school_admin
- **inputs_outputs:** JSON
- **state_transitions:** n/a
- **validation:** school scoped
- **invariants:** No konect parent/teacher namespace in-tree
- **exceptions_edge_cases:** Parent uses /api/parent
- **evidence:** `src/app/api/konect/v1/admin/**`
- **test_evidence:** tests/konect/admin-integration-persistence.test.ts;docs/PARENT_MOBILE_API_CONTRACT.md
- **v1_feature_ids:** V1-F-1401;V1-F-1402
- **v2_requirement_ids:** MOB-01;MOB-02;D-006
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Versioned /api/v1
- **confidence:** high
- **outstanding_decisions:** O-08 mobile repos
- **behaviour_class:** verified-source

### BR-KON-0002
- **domain:** KON
- **description:** Parent device tokens Expo push registration school-scoped
- **business_purpose:** Push notifications
- **trigger:** POST/DELETE devices
- **preconditions:** parent auth
- **authorized_actors:** parent
- **inputs_outputs:** ParentDeviceToken
- **state_transitions:** n/a
- **validation:** token unique-ish
- **invariants:** Delivery not guaranteed
- **exceptions_edge_cases:** Konect naming vs Jedi docs drift
- **evidence:** `src/models/ParentDeviceToken.ts;src/app/api/parent/devices`
- **test_evidence:** docs/PARENT_MOBILE_API_CONTRACT.md
- **v1_feature_ids:** V1-F-1402
- **v2_requirement_ids:** MOB-02;NTF-02
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve tokens carefully
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-KON-0003
- **domain:** KON
- **description:** Parent mobile contract documents Clerk Bearer + /api/parent; checklist stale
- **business_purpose:** API contract hygiene
- **trigger:** Mobile client integration
- **preconditions:** Clerk token
- **authorized_actors:** parent app
- **inputs_outputs:** JSON
- **state_transitions:** n/a
- **validation:** requireParent
- **invariants:** Do not invent missing mobile UI
- **exceptions_edge_cases:** Doc drift risk
- **evidence:** `docs/PARENT_MOBILE_API_CONTRACT.md;docs/MOBILE_API_CONTRACT_CHECKLIST.md`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1402
- **v2_requirement_ids:** MOB-01;R-11;R-12
- **v2_disposition:** improve
- **localization_implications:** SMS onboarding vs email docs
- **migration_implications:** Rebuild OpenAPI from code
- **confidence:** high
- **outstanding_decisions:** O-08
- **behaviour_class:** verified-source

### BR-LEARN-0001
- **domain:** LEARN
- **description:** Learn mobile auth username/password + Bearer session separate from Clerk
- **business_purpose:** Child learner access without mandatory phone
- **trigger:** login/session
- **preconditions:** LearnStudentAccount
- **authorized_actors:** student
- **inputs_outputs:** session token
- **state_transitions:** login→session→logout
- **validation:** passwordHash stored
- **invariants:** Guardian-mediated activation design V2
- **exceptions_edge_cases:** Independent learner OPEN
- **evidence:** `src/app/api/learn/mobile/auth;src/models/LearnStudentAccount.ts`
- **test_evidence:** docs/EDUSENTRIX_WEB_LEARN_MANAGEMENT_SPEC.md
- **v1_feature_ids:** V1-F-1101
- **v2_requirement_ids:** S-11;MOB-03;D-006
- **v2_disposition:** improve
- **localization_implications:** Ghanaian languages content
- **migration_implications:** Preserve accounts/progress
- **confidence:** high
- **outstanding_decisions:** Child identity O-02/O-08
- **behaviour_class:** verified-source

### BR-LEARN-0002
- **domain:** LEARN
- **description:** Learn surfaces Explore, Daily Quest, Tutor, Leo, journey, offline APIs
- **business_purpose:** Learning product scope
- **trigger:** Mobile Learn API calls
- **preconditions:** entitled seat
- **authorized_actors:** student
- **inputs_outputs:** learning progress
- **state_transitions:** quest attempts etc
- **validation:** school entitlement
- **invariants:** Mobile UI repo missing — no UI rules invented
- **exceptions_edge_cases:** Curriculum alignment required
- **evidence:** `src/app/api/learn/mobile/**`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1101
- **v2_requirement_ids:** MOB-03;S-11
- **v2_disposition:** keep
- **localization_implications:** Local languages
- **migration_implications:** API contract versioning
- **confidence:** medium
- **outstanding_decisions:** Mobile repo evidence
- **behaviour_class:** verified-source

### BR-LEARN-0003
- **domain:** LEARN
- **description:** Parent Learn credentials and payment intents mediate student Learn access
- **business_purpose:** Guardian-mediated learner activation
- **trigger:** Parent Learn flows
- **preconditions:** ward link
- **authorized_actors:** parent
- **inputs_outputs:** credentials/payment
- **state_transitions:** n/a
- **validation:** entitlement seats
- **invariants:** No mandatory child phone
- **exceptions_edge_cases:** Commercial seats
- **evidence:** `src/app/(app)/parent/learn;src/models/LearnPaymentIntent.ts`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1103
- **v2_requirement_ids:** S-11;MOB-03;D-003
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve
- **confidence:** high
- **outstanding_decisions:** Child identity
- **behaviour_class:** verified-source
