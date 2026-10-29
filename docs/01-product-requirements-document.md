# 01. Product Requirements Document

**Owner:** Shadi Rizk / Rich Valley. **Release:** 0.1.0 engineering foundation, 17 October 2026. No paid service is live. Arabic-first, English-ready. Intended customers: independent GCC creators, media teams, agencies, training institutions.

Two products: independently deployed SaaS with platform OIDC identity, billing, PostgreSQL, object storage and dashboard; private ChatGPT companion with local validation and planning tools. No ChatGPT account or plugin installation is required by the standalone product. Sites authentication protects only the companion. It is not the SaaS identity provider. There is no existing source or plugin ID in the supplied task; this is a new PRO foundation, not an in-place upgrade of an inspected legacy installation.

## MVP acceptance
A tenant member creates a show and drafts an episode/script, uploads audio to quarantine, a trusted scanner verifies it, a reviewer approves the exact revision, an authorized publisher releases it, and public RSS exposes only due, published episodes with stable GUIDs and immutable enclosure URLs. Another tenant cannot read or mutate the records. Workflow analytics reports real counts and absent listening data as null. Export returns tenant metadata; media export needs a dedicated asynchronous archive before commercial launch.

## Status legend
**M** functional with existing model capabilities (human-reviewed text assistance). **B** custom backend required. **E** external API/provider required. **A** third-party authorization required. **F** future release. Multiple flags identify multiple dependencies. “Source” means implemented source with the verification report below, not a production-operated service. A design is not an implemented feature.

Every requested feature is classified in FEATURE-MATRIX.csv, with one row per feature, dependency flags, release, and current implementation status. This matrix is authoritative. No claims of directory auto-submission, certified analytics, active billing, live audio editing, or production readiness.

## Goals and non-goals
First validate reliable Arabic publishing, ease of workflow, and cost per active show. Advanced waveform/video editing, dynamic ads, voice cloning, and marketplace billing are excluded from MVP. Voice cloning requires separate explicit speaker authorization before future work. Arabic copy supports MSA and optional GCC dialect; never silently normalize names or religious/cultural terms.

## Proposed success gates (targets, not measured results)
10 design partners; 80% complete first draft unassisted; 95% feed validation pass before submission; no unresolved critical security findings; measured gross margin by plan before setting final prices. Public launch requires real payment sandbox-to-live checks, backup restore, external security review and customer support readiness.
