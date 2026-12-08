# ED2-00B — Academic rules

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

## Critical invariants
- finalScore = Σ weighted component scores then rounding policy (BR-ACA-0001/0002).
- Pass from boundary.isPassing else passMark (BR-ACA-0003).
- Report release only from approved (BR-ACA-0005).

## Dual-path analysis (proposal, not approved decision)
**Proposal P-ACA-001:** Treat assessment-engine (`calculate-subject-result`, Marks & Reports) as canonical V2 calculation path; keep legacy gradebook retired; retain compatibility adapters only for read/migration of historical artefacts (supported by BR-ACA-0004). Owner must approve in ED2-00C/00-M.

### BR-ACA-0001
- **domain:** ACA
- **description:** Subject finalScore = sum component weightedScores; then applyRoundingRule
- **business_purpose:** Canonical subject result calculation
- **trigger:** calculateSubjectResult
- **preconditions:** plan components+scores+policy
- **authorized_actors:** teacher/assessment engine
- **inputs_outputs:** finalScore, roundedFinalScore, grade, isPassed
- **state_transitions:** blocked if component errors
- **validation:** required components must contribute
- **invariants:** Deterministic given inputs
- **exceptions_edge_cases:** Missing required → issues severity error
- **evidence:** `src/lib/academics/assessment-engine/calculate-subject-result.ts:58-146`
- **test_evidence:** tests/assessment-engine.calculation.test.ts
- **v1_feature_ids:** V1-F-0601
- **v2_requirement_ids:** ACA-01;S-06
- **v2_disposition:** keep
- **localization_implications:** Weights/boundaries from curriculum packs
- **migration_implications:** Preserve scores/policies
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-ACA-0002
- **domain:** ACA
- **description:** RoundingRule: none|nearest_integer|one_decimal|two_decimals via Math.round scales
- **business_purpose:** Configurable rounding
- **trigger:** applyRoundingRule
- **preconditions:** finite number
- **authorized_actors:** grading policy
- **inputs_outputs:** rounded value
- **state_transitions:** n/a
- **validation:** non-finite→0
- **invariants:** Policy-driven not hardcoded
- **exceptions_edge_cases:** Default policy may be Ghana NaCCA
- **evidence:** `src/lib/academics/assessment-engine/resolve-grade-boundary.ts:14-31`
- **test_evidence:** tests/assessment-engine.calculation.test.ts
- **v1_feature_ids:** V1-F-0602
- **v2_requirement_ids:** ACA-01;LOC-01
- **v2_disposition:** keep
- **localization_implications:** Packs supply defaults
- **migration_implications:** Preserve policy versions
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-ACA-0003
- **domain:** ACA
- **description:** Grade boundary match inclusive min/max percentage; pass from boundary.isPassing else passMark
- **business_purpose:** Grade labels and pass/fail
- **trigger:** resolveGradeBoundary/resolvePassStatus
- **preconditions:** rounded score + boundaries
- **authorized_actors:** system
- **inputs_outputs:** gradeLabel gradePoint isPassed
- **state_transitions:** n/a
- **validation:** boundaries list non-empty for label
- **invariants:** No match → empty gradeLabel
- **exceptions_edge_cases:** Overlapping boundaries undefined first-match
- **evidence:** `src/lib/academics/assessment-engine/resolve-grade-boundary.ts:34-64`
- **test_evidence:** tests/assessment-engine.grading-policy-service.test.ts
- **v1_feature_ids:** V1-F-0602
- **v2_requirement_ids:** ACA-01
- **v2_disposition:** keep
- **localization_implications:** NaCCA A–F presets Ghana
- **migration_implications:** Preserve boundaries
- **confidence:** high
- **outstanding_decisions:** Gap handling if no boundary
- **behaviour_class:** verified-source

### BR-ACA-0004
- **domain:** ACA
- **description:** Legacy gradebook retired; successor Marks & Reports assessment engine
- **business_purpose:** Dual-path resolution toward engine
- **trigger:** Legacy gradebook routes
- **preconditions:** deprecated
- **authorized_actors:** teachers
- **inputs_outputs:** 410/redirect messaging
- **state_transitions:** legacy retired
- **validation:** Must use assessment plan/policy
- **invariants:** Canonical V2 proposal: assessment-engine only
- **exceptions_edge_cases:** Compatibility shims remain for profiles
- **evidence:** `src/lib/academics/legacy-gradebook-deprecation.ts:1-48;docs/LEGACY_GRADEBOOK_MIGRATION.md`
- **test_evidence:** tests/assessment-engine.legacy-gradebook-deprecation.test.ts
- **v1_feature_ids:** V1-F-0601
- **v2_requirement_ids:** ACA-01;R-28
- **v2_disposition:** consolidate
- **localization_implications:** n/a
- **migration_implications:** Migrate legacy scores via adapters
- **confidence:** high
- **outstanding_decisions:** Approve canonical engine (proposal)
- **behaviour_class:** verified-source

### BR-ACA-0005
- **domain:** ACA
- **description:** Report run approve only from submitted_for_approval; release only from approved; return from submitted|approved
- **business_purpose:** Report card approval state machine
- **trigger:** approve/return/release admin actions
- **preconditions:** run exists in school
- **authorized_actors:** school_admin/approver
- **inputs_outputs:** ReportCardRun + StudentReportCard statuses
- **state_transitions:** submitted_for_approval→approved→released; return paths
- **validation:** 409 on illegal status
- **invariants:** Released artefacts should be snapshot-based
- **exceptions_edge_cases:** Re-release correction path needs clarity
- **evidence:** `src/lib/academics/reporting/report-card-approval-service.ts:84-93,392-468`
- **test_evidence:** tests/assessment-engine.report-card-approval-service.test.ts
- **v1_feature_ids:** V1-F-0603
- **v2_requirement_ids:** ACA-01
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve snapshots/approvals
- **confidence:** high
- **outstanding_decisions:** Re-release rules
- **behaviour_class:** verified-source

### BR-ACA-0006
- **domain:** ACA
- **description:** Curriculum profiles include ghana_nacca default with CA/exam weights 0.3/0.7 pass 50 three terms
- **business_purpose:** Default academic configuration
- **trigger:** School curriculum setup
- **preconditions:** curriculumCode
- **authorized_actors:** school_admin
- **inputs_outputs:** profile defaults
- **state_transitions:** n/a
- **validation:** codes enum
- **invariants:** Defaults Ghana-centric but multi-profile exists
- **exceptions_edge_cases:** Other packs Cambridge/IB etc present
- **evidence:** `src/constants/curriculum-profiles.ts:1-70;src/models/School.ts curriculum default`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0008
- **v2_requirement_ids:** LOC-01;ACA-01
- **v2_disposition:** improve
- **localization_implications:** Activate packs with authoritative review
- **migration_implications:** Map curriculumCode
- **confidence:** high
- **outstanding_decisions:** O-04
- **behaviour_class:** verified-source

### BR-ACA-0007
- **domain:** ACA
- **description:** SchoolType Basic|SHS constrains structure/templates
- **business_purpose:** Institution structure
- **trigger:** School create
- **preconditions:** type set
- **authorized_actors:** platform/school_admin
- **inputs_outputs:** School.type
- **state_transitions:** n/a
- **validation:** enum only two
- **invariants:** Not international institution model
- **exceptions_edge_cases:** enroll form Secondary vs SHS naming drift
- **evidence:** `src/models/School.ts:24-25,128`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0001
- **v2_requirement_ids:** TEN-01;LOC-01
- **v2_disposition:** improve
- **localization_implications:** Country institution types
- **migration_implications:** Map types carefully
- **confidence:** high
- **outstanding_decisions:** O-03 org model
- **behaviour_class:** verified-source

### BR-ACA-0008
- **domain:** ACA
- **description:** Promotion cycles/policies/decisions persisted with execution logs
- **business_purpose:** Progression integrity
- **trigger:** Promotion run
- **preconditions:** policy+results+attendance inputs
- **authorized_actors:** school_admin
- **inputs_outputs:** PromotionDecision
- **state_transitions:** cycle lifecycle
- **validation:** preview vs execute
- **invariants:** AI must not auto-alter finals (V2)
- **exceptions_edge_cases:** Leo promotion assist exists
- **evidence:** `src/models/Promotion*.ts;src/lib/promotions`
- **test_evidence:** docs/PROMOTION_SERVICE_SPEC.md;tests/leo-promotion-index-script.test.ts
- **v1_feature_ids:** V1-F-0604
- **v2_requirement_ids:** ACA-01;ENG-03
- **v2_disposition:** keep
- **localization_implications:** Country promotion rules packs
- **migration_implications:** Preserve decisions
- **confidence:** medium
- **outstanding_decisions:** Pack rules
- **behaviour_class:** verified-source

### BR-ACA-0009
- **domain:** ACA
- **description:** Exam scheduling/invigilation engine present; advanced scope likely P2
- **business_purpose:** Exam operations
- **trigger:** Exam session publish
- **preconditions:** venues papers
- **authorized_actors:** exam officers
- **inputs_outputs:** ExamTimetable*
- **state_transitions:** draft/publish conflicts
- **validation:** conflict snapshots
- **invariants:** Separate from class timetable
- **exceptions_edge_cases:** Scope split basic vs advanced OPEN
- **evidence:** `EXAM_SCHEDULING_INVIGILATION_ENGINE_SPEC.md;src/lib/exams`
- **test_evidence:** tests/exam-engine.*
- **v1_feature_ids:** V1-F-0605
- **v2_requirement_ids:** S-06;O-11
- **v2_disposition:** defer
- **localization_implications:** n/a
- **migration_implications:** Preserve history
- **confidence:** medium
- **outstanding_decisions:** O-11
- **behaviour_class:** verified-source

### BR-ACA-0010
- **domain:** ACA
- **description:** Academic profile builders prefer report card snapshots with legacy fallbacks
- **business_purpose:** Read models for parent/student
- **trigger:** Profile fetch
- **preconditions:** released data
- **authorized_actors:** parent/student/admin
- **inputs_outputs:** DTO
- **state_transitions:** n/a
- **validation:** permission resolve
- **invariants:** Snapshot over live mutable scores for released
- **exceptions_edge_cases:** Dual DTO builders risk drift
- **evidence:** `src/lib/academics/profile/*;src/lib/academics/compatibility/*`
- **test_evidence:** tests/student-academic-profile.*
- **v1_feature_ids:** V1-F-0606;V1-F-0607
- **v2_requirement_ids:** ACA-01
- **v2_disposition:** consolidate
- **localization_implications:** n/a
- **migration_implications:** Single read model
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-ACA-0011
- **domain:** ACA
- **description:** Component contribution modes include average_all and teacher-selected item sets
- **business_purpose:** Flexible assessment composition
- **trigger:** calculateComponent
- **preconditions:** assessment items/scores
- **authorized_actors:** teacher
- **inputs_outputs:** component weightedScore
- **state_transitions:** n/a
- **validation:** rules per componentKey
- **invariants:** Blocked components block subject result
- **exceptions_edge_cases:** Missing scores policies
- **evidence:** `src/lib/academics/assessment-engine/calculate-component.ts;calculate-subject-result.ts:45-55`
- **test_evidence:** tests/assessment-engine.contribution-rules.test.ts
- **v1_feature_ids:** V1-F-0601
- **v2_requirement_ids:** ACA-01
- **v2_disposition:** keep
- **localization_implications:** Pack defaults
- **migration_implications:** Preserve plans
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-ACA-0012
- **domain:** ACA
- **description:** Subject results submit/preview via teacher marks APIs
- **business_purpose:** Controlled release into results ledger
- **trigger:** Submit subject result
- **preconditions:** gradebook complete
- **authorized_actors:** teacher
- **inputs_outputs:** SubjectResult
- **state_transitions:** draft/preview→submitted
- **validation:** authorization class/subject
- **invariants:** No AI auto final grades
- **exceptions_edge_cases:** Approval may be higher level
- **evidence:** `src/lib/academics/legacy-gradebook-deprecation.ts:19-23;src/lib/academics/assessment-engine/subject-result-service.ts`
- **test_evidence:** tests/assessment-engine.teacher-gradebook-service.test.ts
- **v1_feature_ids:** V1-F-0601
- **v2_requirement_ids:** ACA-01;ENG-03
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-ACA-0013
- **domain:** ACA
- **description:** NaCCA grading preset letter A–F pass 50 CA/exam 30/70 in constants
- **business_purpose:** Ghana grading default pack
- **trigger:** New grading policy from preset
- **preconditions:** ghana_nacca
- **authorized_actors:** school_admin
- **inputs_outputs:** boundaries+weights
- **state_transitions:** n/a
- **validation:** preset values
- **invariants:** Configurable not sole hardcode if engine used
- **exceptions_edge_cases:** Must not embed as only global logic
- **evidence:** `src/constants/curriculum-grading-presets.ts:17-31`
- **test_evidence:** tests/assessment-engine.grading-policy-service.test.ts
- **v1_feature_ids:** V1-F-0602
- **v2_requirement_ids:** LOC-01;ACA-01
- **v2_disposition:** improve
- **localization_implications:** Other country presets
- **migration_implications:** Migrate policies
- **confidence:** high
- **outstanding_decisions:** O-04
- **behaviour_class:** verified-source
