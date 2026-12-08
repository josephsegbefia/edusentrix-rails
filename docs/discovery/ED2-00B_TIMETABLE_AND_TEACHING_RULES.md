# ED2-00B — Timetable and teaching rules

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

## Critical invariants
- Teacher/class overlap conflicts are errors (BR-TIM-0001).
- Only drafts publish; previous published archived (BR-TIM-0002).

## Existing vs proposed
- Conflict engine: existing keep.
- School-wide master planner UX: gap/improvement (R-26).
- Advanced solver: OPEN O-11.
- Teaching lesson notes/schemes: existing but P2 disposition.

### BR-TEA-0001
- **domain:** TEA
- **description:** Lesson notes use stepped wizard with approval workflow
- **business_purpose:** Teaching documentation quality
- **trigger:** Lesson note create/submit
- **preconditions:** teacher assignment
- **authorized_actors:** teacher/approver
- **inputs_outputs:** LessonNote statuses
- **state_transitions:** draft→review→approved paths
- **validation:** approval permissions
- **invariants:** AI draft assist optional
- **exceptions_edge_cases:** P2 in master
- **evidence:** `src/components/teacher/lesson-notes/LessonNoteWizard.tsx;src/models/LessonNote.ts`
- **test_evidence:** tests/approvals/lesson-note-decisions.test.ts;edusentrix-lesson-notes-spec.md
- **v1_feature_ids:** V1-F-0702
- **v2_requirement_ids:** S-07;UX-04
- **v2_disposition:** defer
- **localization_implications:** Curriculum language packs
- **migration_implications:** Preserve notes
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-TEA-0002
- **domain:** TEA
- **description:** Schemes of work importable via background jobs
- **business_purpose:** Curriculum planning
- **trigger:** scheme import
- **preconditions:** file + school
- **authorized_actors:** teacher/admin
- **inputs_outputs:** SchemeOfWork/items
- **state_transitions:** job lifecycle
- **validation:** validation on import
- **invariants:** Async TASK integration
- **exceptions_edge_cases:** JHS templates Ghana-leaning
- **evidence:** `src/lib/schemes;src/lib/background/functions/scheme-import.ts`
- **test_evidence:** tests/background-engine/scheme-import.test.ts
- **v1_feature_ids:** V1-F-0701
- **v2_requirement_ids:** S-07;TASK-01
- **v2_disposition:** defer
- **localization_implications:** Pack templates
- **migration_implications:** Preserve
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-TEA-0003
- **domain:** TEA
- **description:** Lesson sessions support attendance capture links
- **business_purpose:** Teaching↔attendance integration
- **trigger:** Teach session
- **preconditions:** lesson session
- **authorized_actors:** teacher
- **inputs_outputs:** LessonAttendance*
- **state_transitions:** n/a
- **validation:** session scoped
- **invariants:** Attendance without Timetable subscription (MOD)
- **exceptions_edge_cases:** Multiple attendance sources
- **evidence:** `src/models/LessonAttendance.ts;src/lib/lessons`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0401;V1-F-0703
- **v2_requirement_ids:** S-04;S-07
- **v2_disposition:** consolidate
- **localization_implications:** n/a
- **migration_implications:** Unify attendance sources
- **confidence:** medium
- **outstanding_decisions:** R attendance consolidate
- **behaviour_class:** verified-source

### BR-TIM-0001
- **domain:** TIM
- **description:** Detect TEACHER_OVERLAP and CLASS_OVERLAP on same day overlapping times; severity error
- **business_purpose:** Hard conflict prevention
- **trigger:** detectTimetableConflicts
- **preconditions:** slots with day/time
- **authorized_actors:** timetable editor
- **inputs_outputs:** conflicts[]
- **state_transitions:** n/a
- **validation:** end>start; integer day
- **invariants:** Teacherless slots skip teacher overlap
- **exceptions_edge_cases:** Room conflicts not in this detector
- **evidence:** `src/lib/timetable/conflicts.ts:5-30,118-149`
- **test_evidence:** tests/timetable.conflicts.test.ts
- **v1_feature_ids:** V1-F-0101
- **v2_requirement_ids:** TIM-01
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Port deterministic checks
- **confidence:** high
- **outstanding_decisions:** Room/workload constraints completeness
- **behaviour_class:** verified-source

### BR-TIM-0002
- **domain:** TIM
- **description:** Only draft timetable versions publish; previous published archived; archived cannot publish
- **business_purpose:** Version publish state machine
- **trigger:** publishTimetableVersion
- **preconditions:** draft version
- **authorized_actors:** school_admin
- **inputs_outputs:** version status
- **state_transitions:** draft→published; prior published→archived
- **validation:** idempotent if already published
- **invariants:** Never publish invalid (conflicts checked elsewhere)
- **exceptions_edge_cases:** Master UX class-embedded (R-26)
- **evidence:** `src/lib/timetable/publish.ts:37-186`
- **test_evidence:** tests/timetable.*
- **v1_feature_ids:** V1-F-0101
- **v2_requirement_ids:** TIM-01
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve versions
- **confidence:** high
- **outstanding_decisions:** School-wide UX
- **behaviour_class:** verified-source

### BR-TIM-0003
- **domain:** TIM
- **description:** Draft can be created from published slots (copy forward)
- **business_purpose:** Edit without mutating live
- **trigger:** get/create draft
- **preconditions:** published exists optional
- **authorized_actors:** school_admin
- **inputs_outputs:** draft version
- **state_transitions:** n/a
- **validation:** school scoped
- **invariants:** Live schedule remains published until publish
- **exceptions_edge_cases:** Parity tooling exists
- **evidence:** `src/lib/timetable/get-draft-version.ts;src/lib/timetable/parity.ts`
- **test_evidence:** tests/timetable.*
- **v1_feature_ids:** V1-F-0101
- **v2_requirement_ids:** TIM-01
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-TIM-0004
- **domain:** TIM
- **description:** School daily schedule defines periods/day structure for timetable
- **business_purpose:** Time grid configuration
- **trigger:** Schedule wizard/API
- **preconditions:** school settings
- **authorized_actors:** school_admin
- **inputs_outputs:** SchoolDailySchedule
- **state_transitions:** n/a
- **validation:** period validity
- **invariants:** Independent of Finance
- **exceptions_edge_cases:** Ghana school-day assumptions possible
- **evidence:** `src/models/SchoolDailySchedule.ts;src/lib/school-day`
- **test_evidence:** tests/schoolDailySchedule.smoke.test.ts
- **v1_feature_ids:** V1-F-0103
- **v2_requirement_ids:** TIM-01;S-00
- **v2_disposition:** keep
- **localization_implications:** Local calendars
- **migration_implications:** Preserve
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-TIM-0005
- **domain:** TIM
- **description:** Timetable change logs and schedule change events record mutations
- **business_purpose:** Auditability of schedule edits
- **trigger:** Slot mutate/publish
- **preconditions:** version draft
- **authorized_actors:** school_admin
- **inputs_outputs:** TimetableChangeLog
- **state_transitions:** n/a
- **validation:** school scoped
- **invariants:** Supports rollback analysis
- **exceptions_edge_cases:** Notifications optional
- **evidence:** `src/models/TimetableChangeLog.ts;src/models/ScheduleChangeEvent.ts`
- **test_evidence:** tests/timetable.audit*.test.ts
- **v1_feature_ids:** V1-F-0101
- **v2_requirement_ids:** TIM-01;ENG-01
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve logs
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-TIM-0006
- **domain:** TIM
- **description:** Unallocated gap fill presets for timetable holes
- **business_purpose:** Explain/fill free periods
- **trigger:** Gap actions
- **preconditions:** class day gaps
- **authorized_actors:** school_admin
- **inputs_outputs:** SchoolUnallocatedGapFill
- **state_transitions:** n/a
- **validation:** class/day scoped
- **invariants:** Leo may suggest text
- **exceptions_edge_cases:** Not a solver
- **evidence:** `src/models/SchoolUnallocatedGapFill.ts;src/lib/timetable`
- **test_evidence:** tests/timetable.unallocatedGapPresets.test.ts
- **v1_feature_ids:** V1-F-0101
- **v2_requirement_ids:** TIM-01;S-12
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve
- **confidence:** low
- **outstanding_decisions:** none
- **behaviour_class:** verified-source
