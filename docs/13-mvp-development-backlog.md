# 13. MVP Development Backlog

| Priority | Work item | Done when | Current |
|---|---|---|---|
| P0 | Independent API and domain rules | CRUD, exact revision approval, RSS and isolation tests pass | Core source supplied |
| P0 | Production identity + BFF | Own OIDC provider, session rotation, invitations and browser login verified | Planned |
| P0 | Upload → scan → promotion | Size/checksum/sniff/AV, immutable URL, CDN HEAD/Range checked | Upload policy/completion source; scanner CLI source; live pipeline untested |
| P0 | PostgreSQL migrations/RLS | Non-owner runtime role and cross-tenant database tests | Target DDL only |
| P0 | Draft scripting experience | Arabic editor saves script and metadata | Frontend/API source |
| P0 | Publishing | Readiness, revisions, due RSS, ETag and timezone cases verified | Core source; live CDN test pending |
| P0 | Basic analytics | Real workflow counts, no fabricated consumption | Core source |
| P0 | Metering + billing | Atomic quotas, webhook replay and reconciliation pass | Design only |
| P0 | Privacy/operability | Export including media, deletion, restore drill, logs, rate limit, alerts | Metadata export/audit source; rest planned |
| P1 | Import/migration/private feeds | SSRF protection, GUID preservation, 301, token revocation | Planned |
| P1 | AI transcription/captions | Provider consent, Arabic QA, usage caps, review | External API pending |
| P1 | Guest CRM and approvals | Project ACLs, release forms and notifications | Planned |
| P2 | Audio mastering/EDL | FFmpeg jobs, measured loudness, approved versions | Planned |
| P2 | Social integrations and retention | Approved provider scopes and provenance | Authorization pending |
| P3 | Video editing/monetization | Validated demand and sustainable compute cost | Future |

Dependency order: identity + schema → uploads/scanner → publishing/CDN → telemetry + quotas → billing → compliance/security → pilot. Do not charge subscribers while P0 gates remain open. Core development is not completion of these gates.
