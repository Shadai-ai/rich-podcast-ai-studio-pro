# 02. SaaS System Architecture

Standalone: Next.js App Router → HTTPS REST API / FastAPI → PostgreSQL. Separate workers process quarantined S3 objects, queue jobs, run FFmpeg and authorized AI calls. CDN serves immutable published media from a platform-controlled custom domain. OIDC provider belongs to the platform (self-hosted or contracted provider); server validates issuer, audience, signature and tenant membership. Browser BFF holds tokens in encrypted HttpOnly Secure SameSite cookies; never store long-lived access/refresh tokens in browser storage.

ChatGPT → authenticated companion MCP → local validation/planning operations today. Future SaaS access uses a user-specific OAuth authorization-code + PKCE connection to the standalone API with scopes projects:read/write, episodes:read/write, publishing:write, analytics:read. No shared tenant admin key. Companion never trusts an arbitrary tenant header without platform membership. Sites headers are trusted only behind its verified platform ingress, never accepted by standalone API.

Provider interfaces: Identity.verify; Storage.issue_upload/head/promote/delete; AI.generate/transcribe; Billing.checkout/portal/verify_event/reconcile; Telemetry.query; Workflow.enqueue. Keep provider IDs in adapters, domain IDs as UUIDs. Module boundaries: identity/tenancy, editorial, assets, publishing/RSS, billing/entitlements, analytics, integrations, compliance.

The included FastAPI core uses SQLAlchemy tables and explicit tenant predicates. Full normalized production SQL is a separate target migration design. Generic JSON record tables in the core are not the full production schema. PostgreSQL RLS is a launch gate; SQLite is test/local convenience only. Start as modular monolith plus workers, split services after measured bottlenecks. Use transactional outbox for reliable cross-module events.

```mermaid
flowchart TD
  A["Arabic Next.js dashboard"] --> B["Platform identity / BFF"]
  B --> C["FastAPI domain API"]
  C --> D["PostgreSQL / tenant policies"]
  C --> E["Queue / isolated workers"]
  E --> F["S3 / immutable media"]
  F --> G["CDN / public RSS clients"]
  H["ChatGPT companion"] -. "future user OAuth" .-> C
  C --> I["Billing / metering adapters"]
```
