# ED2-00B — Commercial and modular solution rules

Snapshot: `git:f87810e83069868108a49ea0498d483923962015@feat/sms-arkesel-s1`

## Critical invariants
- Unknown feature keys rejected (BR-COMCL-0001).
- Enforcement flag currently opens access when disabled (BR-COMCL-0003) — V2 production must be fail-closed.
- Missing module keys block independent adoption (BR-COMCL-0002).

## Independent adoption changes needed
- Add entitlements for Timetable, Attendance, Library, Commerce, Connect baselines vs paid Connect.
- Minimal onboarding paths per solution (MOD-01).
- Prices/trials OPEN O-07.

### BR-COMCL-0001
- **domain:** COMCL
- **description:** Unknown feature keys rejected by assertKnownFeatureKey
- **business_purpose:** Fail-closed key registry
- **trigger:** Any entitlement check
- **preconditions:** key string
- **authorized_actors:** system
- **inputs_outputs:** boolean/throw
- **state_transitions:** n/a
- **validation:** must be in FEATURE_KEYS
- **invariants:** Reject unknown
- **exceptions_edge_cases:** Legacy flat keys unsupported
- **evidence:** `src/lib/subscriptions/feature-keys.ts:1-10,417-433`
- **test_evidence:** tests/subscription.feature-keys*.test.ts
- **v1_feature_ids:** V1-F-1301
- **v2_requirement_ids:** MOD-02
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Port registry
- **confidence:** high
- **outstanding_decisions:** Add missing module keys
- **behaviour_class:** verified-source

### BR-COMCL-0002
- **domain:** COMCL
- **description:** FEATURE_KEYS omit timetable/library/attendance/store despite UI modules
- **business_purpose:** Independent adoption gap
- **trigger:** Entitlement map
- **preconditions:** n/a
- **authorized_actors:** platform
- **inputs_outputs:** missing keys
- **state_transitions:** n/a
- **validation:** Cannot gate missing keys cleanly
- **invariants:** Hiding nav insufficient
- **exceptions_edge_cases:** R-15
- **evidence:** `src/lib/subscriptions/feature-keys.ts:16-78`
- **test_evidence:** tests/subscription.*
- **v1_feature_ids:** V1-F-1301;V1-F-0101;V1-F-0901
- **v2_requirement_ids:** MOD-01;MOD-02;D-001
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Add solution keys
- **confidence:** high
- **outstanding_decisions:** Key taxonomy approval
- **behaviour_class:** verified-source

### BR-COMCL-0003
- **domain:** COMCL
- **description:** While SUBSCRIPTION_ENFORCEMENT_ENABLED!==true, accessMode forced full and hasFeature true for known keys
- **business_purpose:** Soft enforcement flag
- **trigger:** resolveSchoolEntitlements
- **preconditions:** env flag
- **authorized_actors:** system
- **inputs_outputs:** snapshot
- **state_transitions:** n/a
- **validation:** flag default open
- **invariants:** Production must enable for MOD fail-closed
- **exceptions_edge_cases:** UI still shows subscription data
- **evidence:** `src/lib/subscriptions/resolve-school-entitlements.ts:14-22,49-51`
- **test_evidence:** tests/subscription.access-mode.test.ts
- **v1_feature_ids:** V1-F-1301
- **v2_requirement_ids:** MOD-02;ENG-02
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Fail-closed in V2 prod
- **confidence:** high
- **outstanding_decisions:** When to enable
- **behaviour_class:** verified-source

### BR-COMCL-0004
- **domain:** COMCL
- **description:** Access modes control create/read/payment collection via canCreate/Read/CollectPayments helpers
- **business_purpose:** Lifecycle degradation
- **trigger:** Write/pay actions
- **preconditions:** resolved accessMode
- **authorized_actors:** guards
- **inputs_outputs:** allow/deny
- **state_transitions:** status→accessMode mapping in access-mode.ts
- **validation:** mode-specific messages
- **invariants:** Grace/read-only behaviours
- **exceptions_edge_cases:** Manual override possible
- **evidence:** `src/lib/subscriptions/access-mode.ts:20-128;src/lib/subscriptions/guards.ts:219-262`
- **test_evidence:** tests/subscription.access-mode.test.ts
- **v1_feature_ids:** V1-F-1301
- **v2_requirement_ids:** MOD-03;O-07
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Preserve modes after price approval
- **confidence:** high
- **outstanding_decisions:** O-07 pricing
- **behaviour_class:** verified-source

### BR-COMCL-0005
- **domain:** COMCL
- **description:** Learn seat entitlements with addon seats and deny messaging
- **business_purpose:** Metered Learn access
- **trigger:** Learn seat guard
- **preconditions:** school Learn limits
- **authorized_actors:** admin/parent
- **inputs_outputs:** seat current/limit
- **state_transitions:** n/a
- **validation:** usage audit events
- **invariants:** Seats independent commercial axis
- **exceptions_edge_cases:** Independent learner offering OPEN
- **evidence:** `src/lib/subscriptions/guards.ts:176-200`
- **test_evidence:** tests/learn-seat-addon-pricing.test.ts
- **v1_feature_ids:** V1-F-1102;V1-F-1301
- **v2_requirement_ids:** S-11;MOD-04;O-08
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Preserve seat balances
- **confidence:** high
- **outstanding_decisions:** O-08
- **behaviour_class:** verified-source

### BR-COMCL-0006
- **domain:** COMCL
- **description:** Entitlement consistency scanner detects leakage (no sub but entitlements; expired but accessMode stale)
- **business_purpose:** Ops detection of entitlement drift
- **trigger:** Scanner job/admin
- **preconditions:** subscriptions
- **authorized_actors:** platform
- **inputs_outputs:** alerts
- **state_transitions:** n/a
- **validation:** non-blocking patterns
- **invariants:** Does not itself fix
- **exceptions_edge_cases:** Needed for production monitoring
- **evidence:** `src/lib/subscriptions/consistency-scanner.ts:1-25`
- **test_evidence:** unknown
- **v1_feature_ids:** V1-F-1302
- **v2_requirement_ids:** ENG-02;MOD-02
- **v2_disposition:** keep
- **localization_implications:** n/a
- **migration_implications:** Port scanner
- **confidence:** medium
- **outstanding_decisions:** none
- **behaviour_class:** verified-source

### BR-COMCL-0007
- **domain:** COMCL
- **description:** Platform billing settings separate from school fee ledger
- **business_purpose:** Separate SaaS billing from school finance
- **trigger:** Platform subscription invoice
- **preconditions:** platform plans
- **authorized_actors:** platform_admin
- **inputs_outputs:** SubscriptionInvoice
- **state_transitions:** lifecycle
- **validation:** payment ready checks
- **invariants:** MOD-05 separation
- **exceptions_edge_cases:** Prices OPEN
- **evidence:** `src/models/PlatformBillingSettings.ts;src/lib/platform-billing`
- **test_evidence:** SUBSCRIPTION_BILLING_SPEC.md
- **v1_feature_ids:** V1-F-1302
- **v2_requirement_ids:** MOD-05;ENG-02
- **v2_disposition:** keep
- **localization_implications:** Market currency
- **migration_implications:** Preserve obligations
- **confidence:** high
- **outstanding_decisions:** O-07
- **behaviour_class:** verified-source

### BR-COMCL-0008
- **domain:** COMCL
- **description:** UsageEvent/UsageBalance meter AI/SMS-like credits
- **business_purpose:** Usage metering commercial axis
- **trigger:** Metered action
- **preconditions:** requiresUsageCheck features
- **authorized_actors:** system
- **inputs_outputs:** balances
- **state_transitions:** increment/consume
- **validation:** non-blocking resolve errors noted
- **invariants:** SMS/AI metering V2 proposed
- **exceptions_edge_cases:** Exact metrics set evolving
- **evidence:** `src/models/UsageBalance.ts;src/lib/subscriptions/resolve-school-entitlements.ts:285`
- **test_evidence:** tests/subscription.*
- **v1_feature_ids:** V1-F-1202;V1-F-1301
- **v2_requirement_ids:** MOD-04;O-07
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Preserve balances
- **confidence:** medium
- **outstanding_decisions:** Pricing units
- **behaviour_class:** verified-source

### BR-COMCL-0009
- **domain:** COMCL
- **description:** Route registry maps API routes to feature keys and allowed access modes
- **business_purpose:** Server entitlement enforcement points
- **trigger:** API hit
- **preconditions:** registry entry
- **authorized_actors:** system
- **inputs_outputs:** allow/deny
- **state_transitions:** n/a
- **validation:** known keys
- **invariants:** Incomplete registry ⇒ leakage risk
- **exceptions_edge_cases:** Must cover all modules
- **evidence:** `src/lib/subscriptions/route-registry.ts`
- **test_evidence:** tests/subscription.*
- **v1_feature_ids:** V1-F-1301
- **v2_requirement_ids:** MOD-02
- **v2_disposition:** improve
- **localization_implications:** n/a
- **migration_implications:** Complete registry in V2
- **confidence:** high
- **outstanding_decisions:** Key coverage
- **behaviour_class:** verified-source
