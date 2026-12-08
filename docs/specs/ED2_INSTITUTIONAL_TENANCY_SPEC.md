# ED2 Institutional Tenancy Specification

**Checkpoint:** ED2-02B  
**Hierarchy:** Organisation → School → Campus (optional)  
**Isolation:** Application-level scoped queries + DB constraints. PostgreSQL RLS remains OPEN (not activated).

## Entity relationship diagram

```mermaid
erDiagram
  COUNTRY_CONFIGURATION ||--o{ ORGANISATION : configures
  COUNTRY_CONFIGURATION ||--o{ SCHOOL : configures
  ORGANISATION ||--o{ SCHOOL : owns
  ORGANISATION ||--o{ CAMPUS : ancestry
  SCHOOL ||--o{ CAMPUS : contains
  ORGANISATION ||--o{ MEMBERSHIP : scopes
  SCHOOL ||--o{ MEMBERSHIP : scopes
  CAMPUS ||--o{ MEMBERSHIP : scopes
  ORGANISATION ||--o{ SOLUTION_ENTITLEMENT : gates
  SCHOOL ||--o{ SOLUTION_ENTITLEMENT : gates

  COUNTRY_CONFIGURATION {
    uuid id PK
    string country_code UK
    string default_currency
    boolean commercially_supported
  }
  ORGANISATION {
    uuid id PK
    string display_name
    string status
    string country_code FK
  }
  SCHOOL {
    uuid id PK
    uuid organisation_id FK
    string display_name
    string school_classification
    string status
  }
  CAMPUS {
    uuid id PK
    uuid organisation_id FK
    uuid school_id FK
    string display_name
    string status
  }
```

## Models

| Model | Key rules |
|---|---|
| `CountryConfiguration` | ISO country code; currency/locale/TZ/phone; **not** a commercial availability claim |
| `Organisation` | Stable UUID; display/legal name; lifecycle; country + default TZ |
| `School` | Required organisation; classification enum (`early_childhood|primary|secondary|mixed|other`); no Ghana-hardcoding |
| `Campus` | Required school; denormalized `organisation_id` synced from school; composite FK enforces ancestry |

## Lifecycle

Institutions: `active`, `suspended`, `archived`.  
Destroy with dependents → restricted. No unsafe cascading deletes. No commercial subscription states on institutional models.

## Tenant context

`Current` attributes: `actor`, `membership`, `organisation`, `school`, `campus`, `platform_context`, `request_id`.

- Established from trusted relationships only
- Structural ancestry validated on establish
- Membership coverage enforced by `Authorization::Gate`
- Reset after every request (middleware)
- Not a security boundary by itself

## Isolation strategy

1. Explicit FKs + composite ancestry FKs  
2. Check constraints for status/classification/scope shape  
3. `Tenancy::ScopedQuery` helpers (no `default_scope`)  
4. Authorization policy checks  
5. RLS **not** enabled

## Privileged platform plane

`User#platform_operator` + `Current.platform_context` — separate from school memberships. No magic bypass when tenant context is missing.
