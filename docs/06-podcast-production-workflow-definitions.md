# 06. Podcast Production Workflow Definitions

| Stage | Inputs → outputs | Gate | Execution |
|---|---|---|---|
| Pre-production | Brief → concept, audience hypothesis, season, guest brief, budget | Editor checks sources and consent needs | Model assistance; research needs current sources |
| Production | Approved brief → multitrack uploads, notes, timestamps | Recordist checks consent and clipping | Manual checklist now; diagnostics later |
| Post-production | Quarantine media → clean master, transcript, EDL, captions | Human reviews speaker labels, Arabic names and audio | External/worker integrations pending |
| Packaging | Approved master → artwork, titles, description, chapters | Metadata and rights validation | Text assistance and metadata validation now |
| Hosting/distribution | Approved revision → public due RSS entry | Authorized publisher; immutable media | RSS source; directory submission manual |
| Promotion | Published episode → clip brief, social copy, newsletter, calendar | Brand approval + authorized destination | Draft content now; API posting pending |
| Optimization | Sourced metrics → comparative report and recommendations | Source/method/time-window shown | Workflow counts now; listener data pending |

Episode lifecycle: draft → approved → published (future timestamp means scheduled visibility) → draft on unpublish. Approval refers to version; optimistic concurrency rejects stale writes. Source code currently freezes published metadata until unpublish. Future production revision model allows atomic approved replacement with new enclosure and retained GUID.

`saas/workflows.json` defines production events, retries, compensation and dependencies. Jobs use deterministic idempotency keys such as tenant:episode:revision:operation; leases/heartbeats; bounded retry with jitter, dead-letter queue and operator retry. Never retry charging, posting or publishing without deduplication. Cancellation must not erase rights records prematurely. Approval invalidates if audio, script, consent or publication metadata changes.
