-- Production target schema DESIGN. Review/migrate/test before use. PostgreSQL 17+.

CREATE TABLE organizations (id uuid PRIMARY KEY, name text NOT NULL, locale text NOT NULL DEFAULT 'ar-AE', created_at timestamptz NOT NULL DEFAULT now());

CREATE TABLE users (id uuid PRIMARY KEY, oidc_subject text UNIQUE NOT NULL, email text NOT NULL);

CREATE TABLE memberships (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), user_id uuid NOT NULL REFERENCES users(id), role text NOT NULL CHECK (role IN ('owner','admin','producer','editor','reviewer','analyst','billing')), UNIQUE(tenant_id,user_id), UNIQUE(tenant_id,id));

CREATE INDEX memberships_tenant_idx ON memberships(tenant_id);

ALTER TABLE memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE memberships FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON memberships USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE shows (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), title text NOT NULL, description text NOT NULL, language text NOT NULL DEFAULT 'ar-AE', website text NOT NULL, artwork_asset_id uuid, explicit boolean NOT NULL DEFAULT false, category text NOT NULL, public_slug text UNIQUE NOT NULL, UNIQUE(tenant_id,id));

CREATE INDEX shows_tenant_idx ON shows(tenant_id);

ALTER TABLE shows ENABLE ROW LEVEL SECURITY;
ALTER TABLE shows FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON shows USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE seasons (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), show_id uuid NOT NULL, number integer NOT NULL CHECK(number>0), title text, FOREIGN KEY (tenant_id,show_id) REFERENCES shows(tenant_id,id), UNIQUE(tenant_id,show_id,number), UNIQUE(tenant_id,id));

CREATE INDEX seasons_tenant_idx ON seasons(tenant_id);

ALTER TABLE seasons ENABLE ROW LEVEL SECURITY;
ALTER TABLE seasons FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON seasons USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE episodes (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), show_id uuid NOT NULL, season_id uuid, guid text NOT NULL UNIQUE, state text NOT NULL CHECK(state IN ('draft','in_review','approved','scheduled','published','unpublished','archived')), revision integer NOT NULL DEFAULT 1, publish_at timestamptz, schedule_zone text, FOREIGN KEY (tenant_id,show_id) REFERENCES shows(tenant_id,id), FOREIGN KEY (tenant_id,season_id) REFERENCES seasons(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX episodes_tenant_idx ON episodes(tenant_id);

ALTER TABLE episodes ENABLE ROW LEVEL SECURITY;
ALTER TABLE episodes FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON episodes USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE episode_revisions (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, number integer NOT NULL, metadata jsonb NOT NULL, script text NOT NULL DEFAULT '', checksum text NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,episode_id,number), UNIQUE(tenant_id,id));

CREATE INDEX episode_revisions_tenant_idx ON episode_revisions(tenant_id);

ALTER TABLE episode_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE episode_revisions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON episode_revisions USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE guests (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), name text NOT NULL, contact_encrypted bytea, bio text, sources jsonb NOT NULL DEFAULT '[]'::jsonb, UNIQUE(tenant_id,id));

CREATE INDEX guests_tenant_idx ON guests(tenant_id);

ALTER TABLE guests ENABLE ROW LEVEL SECURITY;
ALTER TABLE guests FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON guests USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE episode_guests (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, guest_id uuid NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), FOREIGN KEY(tenant_id,guest_id) REFERENCES guests(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX episode_guests_tenant_idx ON episode_guests(tenant_id);

ALTER TABLE episode_guests ENABLE ROW LEVEL SECURITY;
ALTER TABLE episode_guests FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON episode_guests USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE consents (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), guest_id uuid, episode_id uuid, purpose text NOT NULL, version text NOT NULL, evidence_object_key text NOT NULL, granted_at timestamptz NOT NULL, expires_at timestamptz, withdrawn_at timestamptz, FOREIGN KEY(tenant_id,guest_id) REFERENCES guests(tenant_id,id), FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX consents_tenant_idx ON consents(tenant_id);

ALTER TABLE consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE consents FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON consents USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE recording_sessions (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, scheduled_at timestamptz, checklist jsonb NOT NULL DEFAULT '{}'::jsonb, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX recording_sessions_tenant_idx ON recording_sessions(tenant_id);

ALTER TABLE recording_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE recording_sessions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON recording_sessions USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE session_notes (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), session_id uuid NOT NULL, at_ms bigint NOT NULL CHECK(at_ms>=0), note text NOT NULL, FOREIGN KEY(tenant_id,session_id) REFERENCES recording_sessions(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX session_notes_tenant_idx ON session_notes(tenant_id);

ALTER TABLE session_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE session_notes FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON session_notes USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE assets (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid, object_key text NOT NULL, bytes bigint NOT NULL CHECK(bytes>0), mime text NOT NULL, sha256 text, state text NOT NULL, public_url text, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,object_key), UNIQUE(tenant_id,id));

CREATE INDEX assets_tenant_idx ON assets(tenant_id);

ALTER TABLE assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE assets FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON assets USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE asset_versions (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), asset_id uuid NOT NULL, version integer NOT NULL, object_key text NOT NULL, checksum text NOT NULL, FOREIGN KEY(tenant_id,asset_id) REFERENCES assets(tenant_id,id), UNIQUE(tenant_id,asset_id,version), UNIQUE(tenant_id,id));

CREATE INDEX asset_versions_tenant_idx ON asset_versions(tenant_id);

ALTER TABLE asset_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE asset_versions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON asset_versions USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE transcripts (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, language text NOT NULL, revision integer NOT NULL, provider text, text_object_key text NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX transcripts_tenant_idx ON transcripts(tenant_id);

ALTER TABLE transcripts ENABLE ROW LEVEL SECURITY;
ALTER TABLE transcripts FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON transcripts USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE transcript_segments (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), transcript_id uuid NOT NULL, start_ms bigint NOT NULL, end_ms bigint NOT NULL CHECK(end_ms>start_ms), speaker text, content text NOT NULL, FOREIGN KEY(tenant_id,transcript_id) REFERENCES transcripts(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX transcript_segments_tenant_idx ON transcript_segments(tenant_id);

ALTER TABLE transcript_segments ENABLE ROW LEVEL SECURITY;
ALTER TABLE transcript_segments FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON transcript_segments USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE chapters (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, start_ms bigint NOT NULL CHECK(start_ms>=0), title text NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX chapters_tenant_idx ON chapters(tenant_id);

ALTER TABLE chapters ENABLE ROW LEVEL SECURITY;
ALTER TABLE chapters FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON chapters USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE approvals (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, revision integer NOT NULL, actor_id uuid NOT NULL REFERENCES users(id), revision_hash text NOT NULL, decision text NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX approvals_tenant_idx ON approvals(tenant_id);

ALTER TABLE approvals ENABLE ROW LEVEL SECURITY;
ALTER TABLE approvals FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON approvals USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE feeds (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), show_id uuid NOT NULL, canonical_url text NOT NULL UNIQUE, private boolean NOT NULL DEFAULT false, FOREIGN KEY(tenant_id,show_id) REFERENCES shows(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX feeds_tenant_idx ON feeds(tenant_id);

ALTER TABLE feeds ENABLE ROW LEVEL SECURITY;
ALTER TABLE feeds FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON feeds USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE feed_redirects (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), feed_id uuid NOT NULL, destination text NOT NULL, verified_at timestamptz, FOREIGN KEY(tenant_id,feed_id) REFERENCES feeds(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX feed_redirects_tenant_idx ON feed_redirects(tenant_id);

ALTER TABLE feed_redirects ENABLE ROW LEVEL SECURITY;
ALTER TABLE feed_redirects FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON feed_redirects USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE private_feed_tokens (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), feed_id uuid NOT NULL, token_hash bytea NOT NULL UNIQUE, revoked_at timestamptz, expires_at timestamptz, FOREIGN KEY(tenant_id,feed_id) REFERENCES feeds(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX private_feed_tokens_tenant_idx ON private_feed_tokens(tenant_id);

ALTER TABLE private_feed_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE private_feed_tokens FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON private_feed_tokens USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE directory_submissions (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), show_id uuid NOT NULL, provider text NOT NULL, remote_id text, status text NOT NULL, evidence jsonb, checked_at timestamptz, FOREIGN KEY(tenant_id,show_id) REFERENCES shows(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX directory_submissions_tenant_idx ON directory_submissions(tenant_id);

ALTER TABLE directory_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE directory_submissions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON directory_submissions USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE integrations (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), provider text NOT NULL, scopes text[] NOT NULL, encrypted_tokens bytea NOT NULL, revoked_at timestamptz, UNIQUE(tenant_id,id));

CREATE INDEX integrations_tenant_idx ON integrations(tenant_id);

ALTER TABLE integrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE integrations FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON integrations USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE jobs (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), operation text NOT NULL, state text NOT NULL, dedupe_key text NOT NULL, attempts integer NOT NULL DEFAULT 0, lease_until timestamptz, payload jsonb NOT NULL, error jsonb, UNIQUE(tenant_id,dedupe_key), UNIQUE(tenant_id,id));

CREATE INDEX jobs_tenant_idx ON jobs(tenant_id);

ALTER TABLE jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE jobs FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON jobs USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE outbox (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), topic text NOT NULL, aggregate_id uuid NOT NULL, payload jsonb NOT NULL, dispatched_at timestamptz, UNIQUE(tenant_id,id));

CREATE INDEX outbox_tenant_idx ON outbox(tenant_id);

ALTER TABLE outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE outbox FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON outbox USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE subscriptions (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), provider text NOT NULL, remote_id text NOT NULL UNIQUE, plan_code text NOT NULL, state text NOT NULL, period_end timestamptz, cancel_at_period_end boolean NOT NULL DEFAULT false, UNIQUE(tenant_id,id));

CREATE INDEX subscriptions_tenant_idx ON subscriptions(tenant_id);

ALTER TABLE subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE subscriptions FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON subscriptions USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE invoices (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), provider text NOT NULL, remote_id text NOT NULL UNIQUE, amount_minor bigint NOT NULL, currency char(3) NOT NULL, status text NOT NULL, paid_at timestamptz, UNIQUE(tenant_id,id));

CREATE INDEX invoices_tenant_idx ON invoices(tenant_id);

ALTER TABLE invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE invoices FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON invoices USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE webhook_events (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), provider text NOT NULL, remote_event_id text NOT NULL, payload_hash text NOT NULL, processed_at timestamptz, UNIQUE(provider,remote_event_id), UNIQUE(tenant_id,id));

CREATE INDEX webhook_events_tenant_idx ON webhook_events(tenant_id);

ALTER TABLE webhook_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_events FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON webhook_events USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE usage_reservations (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), metric text NOT NULL, amount bigint NOT NULL CHECK(amount>=0), dedupe_key text NOT NULL, expires_at timestamptz NOT NULL, state text NOT NULL, UNIQUE(tenant_id,dedupe_key), UNIQUE(tenant_id,id));

CREATE INDEX usage_reservations_tenant_idx ON usage_reservations(tenant_id);

ALTER TABLE usage_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE usage_reservations FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON usage_reservations USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE usage_ledger (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), metric text NOT NULL, amount bigint NOT NULL, cost_micro bigint NOT NULL, currency char(3) NOT NULL, dedupe_key text NOT NULL, occurred_at timestamptz NOT NULL, UNIQUE(tenant_id,dedupe_key), UNIQUE(tenant_id,id));

CREATE INDEX usage_ledger_tenant_idx ON usage_ledger(tenant_id);

ALTER TABLE usage_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE usage_ledger FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON usage_ledger USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE campaigns (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, name text NOT NULL, calendar jsonb NOT NULL DEFAULT '[]'::jsonb, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX campaigns_tenant_idx ON campaigns(tenant_id);

ALTER TABLE campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE campaigns FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON campaigns USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE campaign_links (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), campaign_id uuid NOT NULL, url text NOT NULL, attribution_key text UNIQUE NOT NULL, FOREIGN KEY(tenant_id,campaign_id) REFERENCES campaigns(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX campaign_links_tenant_idx ON campaign_links(tenant_id);

ALTER TABLE campaign_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE campaign_links FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON campaign_links USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE raw_delivery_events (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid NOT NULL, at timestamptz NOT NULL, bytes bigint NOT NULL, range_start bigint, range_end bigint, response_status integer NOT NULL, rotating_client_hash bytea, bot boolean NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX raw_delivery_events_tenant_idx ON raw_delivery_events(tenant_id);

ALTER TABLE raw_delivery_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE raw_delivery_events FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON raw_delivery_events USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE metric_aggregates (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), episode_id uuid, source text NOT NULL, metric text NOT NULL, method_version text NOT NULL, window_start timestamptz NOT NULL, window_end timestamptz NOT NULL, value numeric NOT NULL, FOREIGN KEY(tenant_id,episode_id) REFERENCES episodes(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX metric_aggregates_tenant_idx ON metric_aggregates(tenant_id);

ALTER TABLE metric_aggregates ENABLE ROW LEVEL SECURITY;
ALTER TABLE metric_aggregates FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON metric_aggregates USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE audit_events (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), actor_id uuid, action text NOT NULL, target_id uuid, revision integer, at timestamptz NOT NULL, request_id text NOT NULL, redacted_metadata jsonb NOT NULL DEFAULT '{}'::jsonb, UNIQUE(tenant_id,id));

CREATE INDEX audit_events_tenant_idx ON audit_events(tenant_id);

ALTER TABLE audit_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_events FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON audit_events USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE export_jobs (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), job_id uuid NOT NULL, manifest_object_key text, expires_at timestamptz, FOREIGN KEY(tenant_id,job_id) REFERENCES jobs(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX export_jobs_tenant_idx ON export_jobs(tenant_id);

ALTER TABLE export_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE export_jobs FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON export_jobs USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE deletion_jobs (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), job_id uuid NOT NULL, scope jsonb NOT NULL, execute_after timestamptz NOT NULL, FOREIGN KEY(tenant_id,job_id) REFERENCES jobs(tenant_id,id), UNIQUE(tenant_id,id));

CREATE INDEX deletion_jobs_tenant_idx ON deletion_jobs(tenant_id);

ALTER TABLE deletion_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE deletion_jobs FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON deletion_jobs USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

CREATE TABLE retention_policies (id uuid PRIMARY KEY, tenant_id uuid NOT NULL REFERENCES organizations(id), created_at timestamptz NOT NULL DEFAULT now(), data_class text NOT NULL, days integer NOT NULL CHECK(days>=0), UNIQUE(tenant_id,data_class), UNIQUE(tenant_id,id));

CREATE INDEX retention_policies_tenant_idx ON retention_policies(tenant_id);

ALTER TABLE retention_policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE retention_policies FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_scope ON retention_policies USING (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid) WITH CHECK (tenant_id = nullif(current_setting('app.tenant_id', true),'')::uuid);

-- organizations/users require dedicated authenticated identity policies before exposure.

-- Migration runner owns DDL. Runtime role must not own tables or have BYPASSRLS.

-- BEGIN; SELECT set_config('app.tenant_id', :verified_tenant, true); ... COMMIT;

-- Plans are global read-only catalog; implement server-controlled versioned entitlements.
