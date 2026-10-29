# 12. Automated Testing Strategy

Run `python -m unittest discover -s saas/backend/tests -p test_core.py -v` for pure RSS/domain tests without external services. API tests require requirements installation and `PYTHONPATH=saas/backend pytest saas/backend/tests/test_api.py`. Node tests run `node --test tests/*.test.mjs` for hosted companion MCP, escaping and capability behavior. `VERIFICATION.md` records actual commands/results; unrun cases below are a strategy, not results.

P0 required: forged/missing/expired/wrong-audience token; every cross-tenant read/write; roles and self-approval policy; stale version conflicts; edit invalidates approval; publication before verified audio blocked; drafts/future episodes excluded; persistent GUID across edits; duplicate enclosure failure; hostile XML/HTML rendered safely; negative size; HEAD/Range/416 and immutable CDN object; DNS rebinding/redirect SSRF import tests.

Billing contract tests: raw signature failure, replay/out-of-order events, concurrent upgrades, failed-payment grace, scheduled cancellation, quota reservations under concurrency and retry refunds. Worker tests: malformed/oversized media, AV rejection, crashes/retries/cancellation, output checksum and sandbox resource ceilings. Private feed revocation invalidates XML and media access.

Integration environment: PostgreSQL with non-superuser RLS, MinIO/S3, OIDC test realm and sandbox billing provider. Browser E2E Arabic/English, mobile, keyboard, screen-reader labels and timezone DST schedules. Load tests on RSS/CDN, 1,000 tenants as a proposed fixture, no unbounded queries; restore and incident drills. Public launch CI gates: all P0 pass, no critical vulnerabilities, dependency lockfiles/SBOM, real directory feed validation and legal signoff.
