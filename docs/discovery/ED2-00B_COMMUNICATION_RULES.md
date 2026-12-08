# ED2-00B — Communication rules

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

## Critical invariants
- Reply token aliases bind scope+tenant+token (BR-COM-0001).
- Outbound dispatch rejects schoolId mismatch (BR-COM-0003).
- SMS invitations gated and Ghana-normalized (cross IAM).

## Routing risks (hypotheses)
- Platform fallback / unrouted attach paths need tenant consistency verification (BR-COM-0002; R-08).
- Inbound email ≠ guardian entitlement proof (BR-COM-0006).

### BR-COM-0001
- **domain:** COM
- **description:** Reply aliases encode scope+school/platform+routingToken; tokens 16 hex (legacy 32)
- **business_purpose:** Secure inbound routing
- **trigger:** Outbound reply-to generation / inbound parse
- **preconditions:** EMAIL_REPLY_DOMAIN set
- **authorized_actors:** email system
- **inputs_outputs:** alias string / ParsedReplyAlias
- **state_transitions:** n/a
- **validation:** regex match or null
- **invariants:** Token bound to thread
- **exceptions_edge_cases:** Domain/DNS OPEN
- **evidence:** `src/lib/email/routing.ts:17-109`
- **test_evidence:** tests/background-engine/email-dispatch.test.ts
- **v1_feature_ids:** V1-F-0301;V1-F-0302
- **v2_requirement_ids:** COM-01;COM-03;D-005;O-05
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Preserve tokens/threads
- **confidence:** high
- **outstanding_decisions:** O-05
- **behaviour_class:** verified-source

### BR-COM-0002
- **domain:** COM
- **description:** Inbound processing: parse alias → else In-Reply-To/References → else platform mailbox; dedupe by messageId
- **business_purpose:** Inbound routing pipeline
- **trigger:** Provider inbound webhook/IMAP
- **preconditions:** provider payload
- **authorized_actors:** system
- **inputs_outputs:** EmailMessage+Thread
- **state_transitions:** received statuses
- **validation:** dedupe messageId
- **invariants:** SchoolId from alias preferred
- **exceptions_edge_cases:** Unrouted attach by routingToken; platform fallback hypothesis
- **evidence:** `src/lib/email/services/process-inbound-email.ts;src/lib/email/attach-unrouted-inbound.ts:24-45`
- **test_evidence:** tests/background-engine/email-dispatch.test.ts
- **v1_feature_ids:** V1-F-0302
- **v2_requirement_ids:** COM-03;R-08
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Quarantine mismatches
- **confidence:** high
- **outstanding_decisions:** Tenant consistency audit
- **behaviour_class:** verified-source

### BR-COM-0003
- **domain:** COM
- **description:** Outbound email dispatch async via BackgroundJob EMAIL_DISPATCH; reject schoolId mismatch
- **business_purpose:** Durable outbound + tenant check
- **trigger:** enqueue dispatch
- **preconditions:** message+school
- **authorized_actors:** system/staff
- **inputs_outputs:** EmailDispatchJob
- **state_transitions:** queued→running→succeeded/failed
- **validation:** tenant match required
- **invariants:** No silent cross-tenant send
- **exceptions_edge_cases:** Provider Brevo primary path
- **evidence:** `src/lib/email/dispatch-outbound-message.ts;src/lib/background/job-kinds.ts:2`
- **test_evidence:** tests/background-engine/email-dispatch.test.ts;tests/email.dispatch-async.test.ts
- **v1_feature_ids:** V1-F-0303
- **v2_requirement_ids:** COM-04;TASK-01;TEN-02
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve suppressions
- **confidence:** high
- **outstanding_decisions:** Provider O-05
- **behaviour_class:** verified-source

### BR-COM-0004
- **domain:** COM
- **description:** Communications outbox supports in_app|email|whatsapp|sms channels
- **business_purpose:** Unified messaging
- **trigger:** execute outbox
- **preconditions:** CommunicationOutboxJob
- **authorized_actors:** school_admin/teacher
- **inputs_outputs:** deliveries
- **state_transitions:** queued→sent/failed
- **validation:** channel-specific adapters
- **invariants:** WhatsApp stub only
- **exceptions_edge_cases:** SMS via Arkesel
- **evidence:** `src/models/CommunicationOutboxJob.ts;src/lib/communications/delivery/execute-communication-outbox.ts`
- **test_evidence:** tests/background-engine/communication-outbox.test.ts
- **v1_feature_ids:** V1-F-0304
- **v2_requirement_ids:** COM-04
- **v2_disposition:** improve
- **localization_implications:** Country SMS providers
- **migration_implications:** Preserve delivery history
- **confidence:** high
- **outstanding_decisions:** WhatsApp optional
- **behaviour_class:** verified-source

### BR-COM-0005
- **domain:** COM
- **description:** Operational invitations must not require Connect purchase (V2); V1 invitations under core.invitations feature
- **business_purpose:** MOD-05 separation
- **trigger:** Invite user
- **preconditions:** core.invitations entitlement
- **authorized_actors:** school_admin
- **inputs_outputs:** Invitation
- **state_transitions:** n/a
- **validation:** feature key core.invitations
- **invariants:** Baseline messaging ≠ paid Connect
- **exceptions_edge_cases:** Nav hiding ≠ auth
- **evidence:** `src/lib/subscriptions/feature-keys.ts:24,39-42`
- **test_evidence:** tests/subscription.*
- **v1_feature_ids:** V1-F-0013;V1-F-1301
- **v2_requirement_ids:** MOD-05;D-004
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Enforce server-side
- **confidence:** high
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-COM-0006
- **domain:** COM
- **description:** Inbound email identity is not proof of guardian entitlement (V2 req); V1 must verify association separately
- **business_purpose:** Prevent data disclosure
- **trigger:** Inbound from parent email
- **preconditions:** thread routing
- **authorized_actors:** system
- **inputs_outputs:** quarantine/review if unknown
- **state_transitions:** n/a
- **validation:** Do not auto-disclose student/finance
- **invariants:** Authenticated links for sensitive
- **exceptions_edge_cases:** Implementation completeness of quarantine unknown
- **evidence:** `COM master COM-02; process-inbound`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0301
- **v2_requirement_ids:** COM-02
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Explicit verify association
- **confidence:** medium
- **outstanding_decisions:** Confirm V1 enforcement depth
- **behaviour_class:** intended-spec

### BR-COM-0007
- **domain:** COM
- **description:** Email suppressions and preferences gate outbound
- **business_purpose:** Respect consent/deliverability
- **trigger:** Outbound send
- **preconditions:** suppression list
- **authorized_actors:** system
- **inputs_outputs:** skip/send
- **state_transitions:** n/a
- **validation:** preference checks
- **invariants:** Bounce health before prod V2
- **exceptions_edge_cases:** Provider events tracked
- **evidence:** `src/lib/email/suppressions.ts;src/lib/email/preferences.ts;src/models/EmailSuppression.ts`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-0303
- **v2_requirement_ids:** COM-04
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve suppressions
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-COM-0008
- **domain:** COM
- **description:** IMAP recovery job kind for mailbox sync failures
- **business_purpose:** Inbound resilience
- **trigger:** IMAP_RECOVERY job
- **preconditions:** provider outage
- **authorized_actors:** platform/system
- **inputs_outputs:** recovered messages
- **state_transitions:** retry/backoff
- **validation:** durable job
- **invariants:** Dead-letter/operator triage V2
- **exceptions_edge_cases:** Spaceship/IMAP dependency
- **evidence:** `src/lib/background/job-kinds.ts:17;src/lib/jobs/imapRecoverySync.ts`
- **test_evidence:** docs/BACKGROUND_WORK_ENGINE*
- **v1_feature_ids:** V1-F-0302;V1-F-1501
- **v2_requirement_ids:** COM-03;TASK-01
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Port recovery
- **confidence:** medium
- **outstanding_decisions:** O-05
- **behaviour_class:** verified-source
