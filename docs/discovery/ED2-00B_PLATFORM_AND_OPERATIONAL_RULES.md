# ED2-00B — Platform and operational rules

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

## Existing vs approved V2 UX/platform requirements
| Concern | V1 existing | V2 required |
|---|---|---|
| Task Centre | BackgroundJob + background-tasks UI | Global durable TASK-01/02 with richer states |
| Realtime | Partial SSE + polling + LiveKit | Committed-event sync RT-01/02 without refresh |
| Toasts | Sonner (+ inconsistent direct imports) | Mature centralized NTF-01 |
| Components/wizards | Fragments (premium-select, date picker, wizards) | Design system ED2-01 |

### BR-PLAT-0001
- **domain:** PLAT
- **description:** BackgroundJob statuses and legal transitions defined; terminal succeeded|failed|cancelled
- **business_purpose:** Durable task lifecycle
- **trigger:** Job state changes
- **preconditions:** valid from status
- **authorized_actors:** workers/API
- **inputs_outputs:** status
- **state_transitions:** see LEGAL_BACKGROUND_JOB_TRANSITIONS
- **validation:** canTransition check
- **invariants:** Progress percent honest stages V2
- **exceptions_edge_cases:** V1 statuses differ naming from V2 TASK-01 list
- **evidence:** `src/lib/background/job-status.ts:1-55`
- **test_evidence:** tests/background-engine/*
- **v1_feature_ids:** V1-F-1501
- **v2_requirement_ids:** TASK-01;TASK-02;D-009
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Map to V2 state machine
- **confidence:** high
- **outstanding_decisions:** Align status vocabulary
- **behaviour_class:** verified-source

### BR-PLAT-0002
- **domain:** PLAT
- **description:** 19 job kinds with policies userVisible/schoolScoped/retry/cancel
- **business_purpose:** Workload classification
- **trigger:** enqueue kind
- **preconditions:** kind known
- **authorized_actors:** system
- **inputs_outputs:** BackgroundJob
- **state_transitions:** per kind policy
- **validation:** requireBackgroundJobKind
- **invariants:** TenantKey school:|platform
- **exceptions_edge_cases:** Inngest-specific run ids
- **evidence:** `src/lib/background/job-kinds.ts:1-48`
- **test_evidence:** tests/background-engine/*
- **v1_feature_ids:** V1-F-1501
- **v2_requirement_ids:** TASK-01
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Solid Queue mapping
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-PLAT-0003
- **domain:** PLAT
- **description:** Task Centre UI on background-tasks not /admin/tasks docs page
- **business_purpose:** User-facing job recovery
- **trigger:** Navigate tasks
- **preconditions:** auth
- **authorized_actors:** admin/teacher/platform
- **inputs_outputs:** job list/progress
- **state_transitions:** live updates via polling
- **validation:** permission scoped
- **invariants:** Survive navigation
- **exceptions_edge_cases:** V2 requires stronger realtime
- **evidence:** `src/components/background/BackgroundTaskCenter.tsx;src/app/(app)/admin/background-tasks`
- **test_evidence:** tests/background-engine/task-center.test.ts
- **v1_feature_ids:** V1-F-1501
- **v2_requirement_ids:** TASK-02;R-27;D-009
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Port UX
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-PLAT-0004
- **domain:** PLAT
- **description:** Admin SSE via EventSource /api/admin/metrics/stream for some fee/guardian updates; else React Query polling
- **business_purpose:** Partial realtime
- **trigger:** Subscribe SSE/poll
- **preconditions:** admin pages
- **authorized_actors:** admin
- **inputs_outputs:** invalidations
- **state_transitions:** reconnect via sse-manager
- **validation:** auth on stream
- **invariants:** Not universal RT-01
- **exceptions_edge_cases:** Parent often 60s poll
- **evidence:** `src/hooks/admin/useFeesSSE.ts;src/lib/network/sse-manager.ts;src/hooks/parent/useParentNotifications.ts`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1504
- **v2_requirement_ids:** RT-01;RT-02;RT-03;D-010;R-30
- **v2_disposition:** improve
- **localization_implications:** Low-bandwidth mode disables polling
- **migration_implications:** Outbox+Action Cable
- **confidence:** high
- **outstanding_decisions:** Latency targets
- **behaviour_class:** verified-source

### BR-PLAT-0005
- **domain:** PLAT
- **description:** Toast via Sonner provider + widespread direct sonner imports
- **business_purpose:** Immediate UX feedback
- **trigger:** Mutations
- **preconditions:** client
- **authorized_actors:** all web personas
- **inputs_outputs:** toast
- **state_transitions:** n/a
- **validation:** n/a
- **invariants:** Dual patterns inconsistent
- **exceptions_edge_cases:** V2 mature centralized engine
- **evidence:** `src/providers/toast-provider.tsx;src/hooks/useToast.ts`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1503
- **v2_requirement_ids:** NTF-01;D-009
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Design Studio
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-PLAT-0006
- **domain:** PLAT
- **description:** Notification model schoolId+userId typed events with read state and push flags
- **business_purpose:** Persistent notification centre
- **trigger:** Create notification
- **preconditions:** school scoped
- **authorized_actors:** system
- **inputs_outputs:** Notification
- **state_transitions:** unread→read
- **validation:** recipient scoped
- **invariants:** Toast ≠ Notification ≠ Task
- **exceptions_edge_cases:** Push delivery not guaranteed offline
- **evidence:** `src/models/Notification.ts:4-40`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1502
- **v2_requirement_ids:** NTF-02
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Preserve
- **confidence:** high
- **outstanding_decisions:** Preferences completeness
- **behaviour_class:** verified-source

### BR-PLAT-0007
- **domain:** PLAT
- **description:** AuditEvent/AuditStreamHead provide append-only style audit
- **business_purpose:** Accountability
- **trigger:** Sensitive mutations
- **preconditions:** actor context
- **authorized_actors:** system
- **inputs_outputs:** audit records
- **state_transitions:** n/a
- **validation:** tenant scoped
- **invariants:** Required for finance/auth
- **exceptions_edge_cases:** Retention OPEN
- **evidence:** `src/models/AuditEvent.ts;src/lib/audit`
- **test_evidence:** docs/EDUSENTRIX_AUDIT_*
- **v1_feature_ids:** V1-F-0021
- **v2_requirement_ids:** ENG-01
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve
- **confidence:** high
- **outstanding_decisions:** Retention
- **behaviour_class:** verified-source

### BR-PLAT-0008
- **domain:** PLAT
- **description:** Platform assisted access and proposals/demo are platform-ops not school runtime
- **business_purpose:** Separate ops plane
- **trigger:** Platform console
- **preconditions:** platform_admin
- **authorized_actors:** Appsentrix staff
- **inputs_outputs:** audited sessions
- **state_transitions:** n/a
- **validation:** audited
- **invariants:** Never implicit broad school access
- **exceptions_edge_cases:** Demo isolation
- **evidence:** `src/models/PlatformAssistedAccessSession.ts;src/lib/demo;src/lib/proposals`
- **test_evidence:** tests/platform.admin-teaching-access.test.ts
- **v1_feature_ids:** V1-F-0017;V1-F-1604;V1-F-1605
- **v2_requirement_ids:** TEN-02;ENG-02
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Separate DB schemas possible
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-PLAT-0009
- **domain:** PLAT
- **description:** Bulk/student/teacher imports run as BULK_IMPORT background jobs with intelligence helpers
- **business_purpose:** Resumable onboarding imports
- **trigger:** Import upload
- **preconditions:** file + school
- **authorized_actors:** school_admin
- **inputs_outputs:** import job results
- **state_transitions:** queued→running→succeeded/failed
- **validation:** validation rows
- **invariants:** TASK durable progress
- **exceptions_edge_cases:** AI import assist optional
- **evidence:** `src/lib/imports;src/lib/import-intelligence;src/lib/background/functions/bulk-import.ts`
- **test_evidence:** tests/background-engine/bulk-import.test.ts;tests/import-intelligence.test.ts
- **v1_feature_ids:** V1-F-0009
- **v2_requirement_ids:** S-00;TASK-01;LOC-04
- **v2_disposition:** keep
- **localization_implications:** Locale CSV formats
- **migration_implications:** Preserve job history optional
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-PLAT-0010
- **domain:** PLAT
- **description:** Stored assets via storage APIs; UploadThing migration history
- **business_purpose:** File management
- **trigger:** Upload/download
- **preconditions:** authz
- **authorized_actors:** multi
- **inputs_outputs:** StoredAsset
- **state_transitions:** n/a
- **validation:** signed access
- **invariants:** Secure file access ENG-01
- **exceptions_edge_cases:** Provider OPEN
- **evidence:** `src/models/StoredAsset.ts;src/lib/storage;docs/UPLOADTHING_MIGRATION_PLAN.md`
- **test_evidence:** tests/storage/**
- **v1_feature_ids:** V1-F-0022
- **v2_requirement_ids:** ENG-01
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** URL crosswalk
- **confidence:** high
- **outstanding_decisions:** O-10 storage
- **behaviour_class:** verified-source

### BR-PLAT-0011
- **domain:** PLAT
- **description:** Wizards exist (Launch, lesson notes, reconciliation, imports) with uneven draft persistence
- **business_purpose:** Guided multi-step UX
- **trigger:** Wizard flows
- **preconditions:** auth
- **authorized_actors:** personas
- **inputs_outputs:** step state
- **state_transitions:** back/forward/review
- **validation:** step validation
- **invariants:** V2 reusable wizard + server drafts
- **exceptions_edge_cases:** OTP/payment secrets must not persist in drafts
- **evidence:** `src/components/onboarding/LaunchWizard.tsx;src/components/teacher/lesson-notes/LessonNoteWizard.tsx`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1507;V1-F-0019
- **v2_requirement_ids:** UX-04;D-008
- **v2_disposition:** improve
- **localization_implications:** RTL/long strings
- **migration_implications:** n/a
- **confidence:** medium
- **outstanding_decisions:** Design Studio
- **behaviour_class:** partial

### BR-PLAT-0012
- **domain:** PLAT
- **description:** Primary brand color already #6d28d9 Modern Violet
- **business_purpose:** Visual identity continuity
- **trigger:** Theme CSS
- **preconditions:** n/a
- **authorized_actors:** design
- **inputs_outputs:** CSS vars
- **state_transitions:** n/a
- **validation:** contrast validate
- **invariants:** Design Studio still required
- **exceptions_edge_cases:** Supporting tokens proposed
- **evidence:** `src/app/globals.css:20`
- **test_evidence:** docs/EDUSENTRIX_LIGHT_DARK_THEME_MIGRATION_MASTER_SPEC.md
- **v1_feature_ids:** V1-F-1609
- **v2_requirement_ids:** UX-01;D-007
- **v2_disposition:** improve
- **localization_implications:** Font/script fallbacks
- **migration_implications:** n/a
- **confidence:** high
- **outstanding_decisions:** O-09
- **behaviour_class:** verified-source
