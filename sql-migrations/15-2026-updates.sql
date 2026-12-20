-- Consolidated schema updates from TicketsBot-cloud/database (PR #23 through PR #50, commit 8759c7cd)

---- Panels: per-panel settings, mention_behaviour, emoji_animated, nullable colour
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/49)
ALTER TABLE panels ALTER COLUMN "colour" DROP NOT NULL;
ALTER TABLE panels
    ADD COLUMN IF NOT EXISTS "emoji_animated" bool NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS "mention_behaviour" varchar(20) NOT NULL DEFAULT 'none',
    ADD COLUMN IF NOT EXISTS "show_in_open_command" bool NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS "store_transcripts" bool NOT NULL DEFAULT true,
    ADD COLUMN IF NOT EXISTS "overflow_enabled" bool NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS "overflow_category_id" int8 DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS "users_can_close" bool NOT NULL DEFAULT true,
    ADD COLUMN IF NOT EXISTS "close_confirmation" bool NOT NULL DEFAULT true,
    ADD COLUMN IF NOT EXISTS "feedback_enabled" bool NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS "support_can_view" bool NOT NULL DEFAULT true,
    ADD COLUMN IF NOT EXISTS "support_can_type" bool NOT NULL DEFAULT false;

-- Migrate legacy delete_mentions boolean into mention_behaviour if present
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'panels' AND column_name = 'delete_mentions'
    ) THEN
        UPDATE panels SET "mention_behaviour" = 'delete'
        WHERE "delete_mentions" = true AND "mention_behaviour" = 'none';
    END IF;
END $$;

---- Settings & claim_settings updates
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/43)
ALTER TABLE settings ADD COLUMN IF NOT EXISTS "ticket_limit" int2 NOT NULL DEFAULT 10;
ALTER TABLE settings DROP CONSTRAINT IF EXISTS ticket_notification_channel_check;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'claim_settings' AND column_name = 'support_can_view'
    ) THEN
        ALTER TABLE claim_settings ALTER COLUMN "support_can_view" DROP NOT NULL;
    END IF;
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'claim_settings' AND column_name = 'support_can_type'
    ) THEN
        ALTER TABLE claim_settings ALTER COLUMN "support_can_type" DROP NOT NULL;
    END IF;
END $$;

---- Panel auto-close & close reasons & support hours nullable colour
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/47, https://github.com/TicketsBot-cloud/database/pull/49)
CREATE TABLE IF NOT EXISTS panel_auto_close (
    "panel_id" int NOT NULL,
    "enabled" bool NOT NULL DEFAULT false,
    "since_open_with_no_response" interval,
    "since_last_message" interval,
    "on_user_leave" bool,
    FOREIGN KEY ("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE,
    PRIMARY KEY ("panel_id")
);

CREATE TABLE IF NOT EXISTS panel_close_reasons (
    "panel_id" int NOT NULL,
    "reasons" text[] NOT NULL DEFAULT '{}',
    "allow_custom" bool NOT NULL DEFAULT true,
    FOREIGN KEY ("panel_id") REFERENCES panels("panel_id") ON DELETE CASCADE ON UPDATE CASCADE,
    PRIMARY KEY ("panel_id")
);

ALTER TABLE panel_support_hours_settings ALTER COLUMN "out_of_hours_colour" DROP NOT NULL;
ALTER TABLE panel_support_hours_settings ALTER COLUMN "out_of_hours_colour" DROP DEFAULT;

---- Embeds, embed fields, and custom colours
---- (https://github.com/TicketsBot-cloud/database/pull/40, https://github.com/TicketsBot-cloud/database/pull/49)
ALTER TABLE embeds ALTER COLUMN "colour" DROP NOT NULL;
ALTER TABLE embeds ALTER COLUMN "title" TYPE VARCHAR(256);
ALTER TABLE embeds ALTER COLUMN "author_name" TYPE VARCHAR(256);
ALTER TABLE embed_fields ALTER COLUMN "name" TYPE VARCHAR(256);
ALTER TABLE custom_colours ALTER COLUMN "colour_code" DROP NOT NULL;

---- Form inputs, API config, and options index
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/45)
ALTER TABLE form_input ADD COLUMN IF NOT EXISTS "content" VARCHAR(4000) DEFAULT NULL;
ALTER TABLE form_input_api_config ADD COLUMN IF NOT EXISTS "no_options_message" VARCHAR(100);
ALTER TABLE form_input_api_config ADD COLUMN IF NOT EXISTS "body_template" TEXT DEFAULT NULL;
CREATE INDEX IF NOT EXISTS form_input_option_form_input_id ON form_input_option("form_input_id");

---- Tickets, participants, ticket members, ticket message counts
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/50)
ALTER TABLE tickets ADD COLUMN IF NOT EXISTS "source" int2 NOT NULL DEFAULT 0;
CREATE INDEX IF NOT EXISTS tickets_guild_id_open_time ON tickets("guild_id", "open_time");
CREATE INDEX IF NOT EXISTS tickets_user_id_idx ON tickets("user_id");
CREATE INDEX IF NOT EXISTS participant_user_id_idx ON participant("user_id");
CREATE INDEX IF NOT EXISTS ticket_members_user_id_idx ON ticket_members("user_id");

CREATE TABLE IF NOT EXISTS ticket_message_counts (
    "guild_id" int8 NOT NULL,
    "ticket_id" int4 NOT NULL,
    "staff_messages" int4 NOT NULL DEFAULT 0,
    "user_messages" int4 NOT NULL DEFAULT 0,
    FOREIGN KEY ("guild_id", "ticket_id") REFERENCES tickets("guild_id", "id"),
    PRIMARY KEY ("guild_id", "ticket_id")
);
CREATE INDEX IF NOT EXISTS ticket_message_counts_guild_id ON ticket_message_counts("guild_id");

---- Bot staff, blacklists, audit logs, custom integrations
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/46)
ALTER TABLE bot_staff ADD COLUMN IF NOT EXISTS "tier" TEXT NOT NULL DEFAULT 'helper';
ALTER TABLE bot_staff ADD COLUMN IF NOT EXISTS "global_view" bool NOT NULL DEFAULT false;

ALTER TABLE global_blacklist ADD COLUMN IF NOT EXISTS "reason" TEXT;
ALTER TABLE global_blacklist ALTER COLUMN "reason" TYPE TEXT;
ALTER TABLE server_blacklist ADD COLUMN IF NOT EXISTS "reason" TEXT;
ALTER TABLE server_blacklist ALTER COLUMN "reason" TYPE TEXT;
ALTER TABLE server_blacklist ADD COLUMN IF NOT EXISTS "owner_id" int8;
ALTER TABLE server_blacklist ADD COLUMN IF NOT EXISTS "real_owner_id" int8;

CREATE TABLE IF NOT EXISTS submission_blacklist (
    "feature" TEXT NOT NULL,
    "target_type" TEXT NOT NULL,
    "target_id" int8 NOT NULL,
    "reason" TEXT,
    PRIMARY KEY ("feature", "target_type", "target_id")
);

ALTER TABLE audit_logs ADD COLUMN IF NOT EXISTS "category" INT2 NOT NULL DEFAULT 0;
UPDATE audit_logs SET "category" = 0 WHERE "category" IS NULL;
ALTER TABLE audit_logs ALTER COLUMN "category" SET DEFAULT 0;
ALTER TABLE audit_logs ALTER COLUMN "category" SET NOT NULL;
CREATE INDEX IF NOT EXISTS audit_logs_category_created_at_idx ON audit_logs("category", "created_at" DESC);

ALTER TABLE custom_integrations ADD COLUMN IF NOT EXISTS "rejection_reason" TEXT DEFAULT NULL;
ALTER TABLE custom_integrations ADD COLUMN IF NOT EXISTS "reviewed_by" int8 DEFAULT NULL;
ALTER TABLE custom_integrations ADD COLUMN IF NOT EXISTS "reviewed_at" TIMESTAMP DEFAULT NULL;

---- Whitelabel token encryption
---- (https://github.com/TicketsBot-cloud/database/pull/51)
ALTER TABLE whitelabel ADD COLUMN IF NOT EXISTS "token_ciphertext" BYTEA;
ALTER TABLE whitelabel ADD COLUMN IF NOT EXISTS "token_key_version" SMALLINT;
ALTER TABLE whitelabel ALTER COLUMN "token" DROP NOT NULL;

---- Knowledge base tables & tag link
---- (https://github.com/TicketsBot-cloud/database/pull/38)
ALTER TABLE tags ADD COLUMN IF NOT EXISTS "kb_article_id" int4 DEFAULT NULL;

CREATE TABLE IF NOT EXISTS kb_categories (
    "id" SERIAL,
    "guild_id" int8 NOT NULL,
    "name" varchar(50) NOT NULL,
    "emoji" varchar(64) DEFAULT NULL,
    "position" int4 NOT NULL DEFAULT 0,
    PRIMARY KEY ("id"),
    UNIQUE ("guild_id", "name")
);
CREATE INDEX IF NOT EXISTS kb_categories_guild_id_idx ON kb_categories("guild_id");

CREATE TABLE IF NOT EXISTS kb_articles (
    "id" SERIAL,
    "guild_id" int8 NOT NULL,
    "title" varchar(100) NOT NULL,
    "slug" varchar(100) NOT NULL,
    "description" varchar(255) DEFAULT NULL,
    "content" text DEFAULT NULL CONSTRAINT kb_content_length CHECK (length(content) <= 4096),
    "embed" JSONB DEFAULT NULL,
    "category_ids" int4[] DEFAULT '{}',
    "keywords" text[] DEFAULT '{}',
    "position" int4 NOT NULL DEFAULT 0,
    "published" bool NOT NULL DEFAULT true,
    "show_helpful_count" bool NOT NULL DEFAULT false,
    "helpful_count" int4 NOT NULL DEFAULT 0,
    "not_helpful_count" int4 NOT NULL DEFAULT 0,
    "search_vector" tsvector,
    "created_at" timestamptz NOT NULL DEFAULT NOW(),
    "updated_at" timestamptz NOT NULL DEFAULT NOW(),
    PRIMARY KEY ("id"),
    UNIQUE ("guild_id", "slug")
);
CREATE INDEX IF NOT EXISTS kb_articles_guild_id_idx ON kb_articles("guild_id");
CREATE INDEX IF NOT EXISTS kb_articles_keywords_idx ON kb_articles USING GIN("keywords");
CREATE INDEX IF NOT EXISTS kb_articles_search_idx ON kb_articles USING GIN("search_vector");

CREATE OR REPLACE FUNCTION kb_articles_search_vector_update() RETURNS trigger AS $$
BEGIN
    NEW.search_vector :=
        setweight(to_tsvector('english', coalesce(NEW.title, '')), 'A') ||
        setweight(to_tsvector('english', coalesce(NEW.content, '')), 'B') ||
        setweight(to_tsvector('english', coalesce(array_to_string(NEW.keywords, ' '), '')), 'C');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS kb_articles_search_vector_trigger ON kb_articles;
CREATE TRIGGER kb_articles_search_vector_trigger
    BEFORE INSERT OR UPDATE ON kb_articles
    FOR EACH ROW EXECUTE FUNCTION kb_articles_search_vector_update();

CREATE TABLE IF NOT EXISTS kb_article_feedback (
    "id" serial NOT NULL,
    "guild_id" int8 NOT NULL,
    "article_id" int4 NOT NULL,
    "panel_id" int4 NULL,
    "user_id" int8 NOT NULL,
    "helpful" bool NOT NULL,
    "created_at" timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY ("article_id") REFERENCES kb_articles("id") ON DELETE CASCADE,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS kb_article_feedback_article_user_uindex ON kb_article_feedback("article_id", "user_id");
CREATE INDEX IF NOT EXISTS kb_article_feedback_guild_id_idx ON kb_article_feedback("guild_id");

CREATE TABLE IF NOT EXISTS kb_settings (
    "guild_id" int8 NOT NULL PRIMARY KEY,
    "primary_bg" int4 DEFAULT NULL,
    "card_bg" int4 DEFAULT NULL,
    "text_colour" int4 DEFAULT NULL,
    "accent_colour" int4 DEFAULT NULL,
    "logo_url" text DEFAULT NULL,
    "hide_branding" bool NOT NULL DEFAULT false
);

CREATE TABLE IF NOT EXISTS panel_kb_categories (
    "panel_id" int4 NOT NULL,
    "category_id" int4 NOT NULL,
    PRIMARY KEY ("panel_id", "category_id")
);

---- Gallery tables
---- (https://github.com/TicketsBot-cloud/database/pull/38, https://github.com/TicketsBot-cloud/database/pull/49)
CREATE TABLE IF NOT EXISTS gallery_listings (
    "id"                 SERIAL PRIMARY KEY,
    "submitter_user_id"  INT8 NOT NULL,
    "source_guild_id"    INT8 NOT NULL,
    "listing_type"       VARCHAR(20) NOT NULL DEFAULT 'panel',
    "name"               VARCHAR(100) NOT NULL,
    "description"        TEXT NOT NULL,
    "category"           VARCHAR(50) NOT NULL,
    "status"             VARCHAR(20) NOT NULL DEFAULT 'pending',
    "review_note"        TEXT,
    "reviewed_by"        INT8,
    "reviewed_at"        TIMESTAMPTZ,
    "import_count"       INT NOT NULL DEFAULT 0,
    "featured"           BOOL NOT NULL DEFAULT false,
    "snapshot_data"      JSONB,
    "title"              VARCHAR(255) NOT NULL DEFAULT '',
    "content"            TEXT NOT NULL DEFAULT '',
    "colour"             INT4 NULL,
    "image_url"          TEXT,
    "thumbnail_url"      TEXT,
    "button_style"       INT2 DEFAULT 1,
    "button_label"       VARCHAR(80) NOT NULL DEFAULT '',
    "emoji_name"         VARCHAR(32),
    "welcome_message"    JSONB,
    "created_at"         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at"         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE gallery_listings ALTER COLUMN "colour" DROP NOT NULL;
ALTER TABLE gallery_listings ALTER COLUMN "colour" DROP DEFAULT;
CREATE INDEX IF NOT EXISTS gallery_listings_status_idx ON gallery_listings("status");
CREATE INDEX IF NOT EXISTS gallery_listings_category_idx ON gallery_listings("category");
CREATE INDEX IF NOT EXISTS gallery_listings_listing_type_idx ON gallery_listings("listing_type");
CREATE INDEX IF NOT EXISTS gallery_listings_submitter_user_id_idx ON gallery_listings("submitter_user_id");
CREATE INDEX IF NOT EXISTS gallery_listings_source_guild_id_idx ON gallery_listings("source_guild_id");
CREATE INDEX IF NOT EXISTS gallery_listings_featured_idx ON gallery_listings("featured") WHERE "featured" = true;
CREATE INDEX IF NOT EXISTS gallery_listings_import_count_idx ON gallery_listings("import_count" DESC);
CREATE INDEX IF NOT EXISTS gallery_listings_created_at_idx ON gallery_listings("created_at" DESC);

CREATE TABLE IF NOT EXISTS gallery_listing_tags (
    "listing_id"  INT NOT NULL REFERENCES gallery_listings("id") ON DELETE CASCADE,
    "tag"         VARCHAR(30) NOT NULL,
    PRIMARY KEY ("listing_id", "tag")
);
CREATE INDEX IF NOT EXISTS gallery_listing_tags_tag_idx ON gallery_listing_tags("tag");

---- Dashboard onboarding, experiments, notifications, emails
---- (https://github.com/TicketsBot-cloud/database/pull/38)
CREATE TABLE IF NOT EXISTS dashboard_onboarding (
    "guild_id"                INT8 NOT NULL,
    "onboarding_completed"    BOOL NOT NULL DEFAULT false,
    "onboarding_completed_at" TIMESTAMPTZ DEFAULT NULL,
    "current_step"            INT2 NOT NULL DEFAULT 0,
    "skipped"                 BOOL NOT NULL DEFAULT false,
    PRIMARY KEY ("guild_id")
);

CREATE TABLE IF NOT EXISTS experiments (
    "id" SERIAL NOT NULL UNIQUE,
    "name" VARCHAR(255) NOT NULL,
    "rollout_percentage" INT NOT NULL,
    PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX IF NOT EXISTS experiments_name ON experiments("name");

CREATE TABLE IF NOT EXISTS votes (
    "user_id" int8 NOT NULL UNIQUE,
    "vote_time" timestamp NOT NULL,
    PRIMARY KEY ("user_id")
);

CREATE TABLE IF NOT EXISTS experiment_exposures (
    "experiment_key" VARCHAR(255) NOT NULL,
    "variation_id" INT NOT NULL,
    "identifier_type" VARCHAR(64) NOT NULL,
    "identifier" VARCHAR(64) NOT NULL,
    "feature_key" VARCHAR(255) NOT NULL DEFAULT '',
    "exposed_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS experiment_exposures_experiment_exposed_at ON experiment_exposures("experiment_key", "exposed_at");
CREATE INDEX IF NOT EXISTS experiment_exposures_exposed_at ON experiment_exposures("exposed_at");

CREATE TABLE IF NOT EXISTS user_emails (
    "user_id"    INT8 NOT NULL PRIMARY KEY,
    "email"      TEXT NOT NULL,
    "verified"   BOOLEAN NOT NULL DEFAULT FALSE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS email_verification_codes (
    "user_id"         INT8 NOT NULL PRIMARY KEY,
    "code"            TEXT NOT NULL,
    "expires_at"      TIMESTAMPTZ NOT NULL,
    "created_at"      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "failed_attempts" INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS notifications (
    "id"         BIGSERIAL PRIMARY KEY,
    "user_id"    INT8 NOT NULL,
    "category"   TEXT NOT NULL,
    "title"      TEXT NOT NULL,
    "body"       TEXT NOT NULL,
    "link"       TEXT,
    "read"       BOOLEAN NOT NULL DEFAULT FALSE,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id_read ON notifications("user_id", "read");
CREATE INDEX IF NOT EXISTS idx_notifications_user_id_created ON notifications("user_id", "created_at" DESC);

CREATE TABLE IF NOT EXISTS notification_preferences (
    "user_id"    INT8 NOT NULL,
    "category"   TEXT NOT NULL,
    "discord_dm" BOOLEAN NOT NULL DEFAULT TRUE,
    "email"      BOOLEAN NOT NULL DEFAULT FALSE,
    "in_app"     BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY ("user_id", "category")
);

---- Polar billing & affiliates
---- (https://github.com/TicketsBot-cloud/database/pull/38)
DO $$ BEGIN
    ALTER TYPE premium_source ADD VALUE IF NOT EXISTS 'affiliate';
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS polar_entitlements (
    "polar_subscription_id" TEXT NOT NULL,
    "entitlement_id" UUID NOT NULL,
    "user_id" INT8 NOT NULL,
    "polar_product_id" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'active',
    PRIMARY KEY ("polar_subscription_id"),
    FOREIGN KEY ("entitlement_id") REFERENCES entitlements ("id") ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS polar_entitlements_user_id_idx ON polar_entitlements("user_id");
CREATE INDEX IF NOT EXISTS polar_entitlements_entitlement_id_idx ON polar_entitlements("entitlement_id");

CREATE TABLE IF NOT EXISTS polar_products (
    "id" UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "polar_product_id" TEXT NOT NULL UNIQUE,
    "sku_id" UUID NOT NULL REFERENCES skus("id"),
    "name" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "interval" TEXT NOT NULL DEFAULT 'month',
    "price" INT NOT NULL,
    "currency" TEXT NOT NULL DEFAULT 'usd',
    "features" TEXT[] NOT NULL DEFAULT '{}',
    "highlighted" BOOLEAN NOT NULL DEFAULT false,
    "sort_order" INT NOT NULL DEFAULT 0,
    "tier" TEXT NOT NULL DEFAULT 'premium',
    "servers_permitted" INT DEFAULT NULL
);

CREATE TABLE IF NOT EXISTS affiliate_codes (
    "id"                     UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "user_id"                INT8 NOT NULL UNIQUE,
    "code"                   TEXT NOT NULL UNIQUE,
    "polar_discount_id"      TEXT,
    "status"                 TEXT NOT NULL DEFAULT 'pending',
    "discount_basis_points"  INT NOT NULL DEFAULT 500,
    "credit_percentage"      INT,
    "created_at"             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "approved_at"            TIMESTAMPTZ,
    "approved_by"            INT8,
    "revoked_at"             TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_affiliate_codes_user_id ON affiliate_codes("user_id");
CREATE INDEX IF NOT EXISTS idx_affiliate_codes_status ON affiliate_codes("status");

CREATE TABLE IF NOT EXISTS affiliate_referrals (
    "id"                     UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    "affiliate_code_id"      UUID NOT NULL REFERENCES affiliate_codes("id"),
    "affiliate_user_id"      INT8 NOT NULL,
    "referred_user_id"       INT8 NOT NULL,
    "polar_subscription_id"  TEXT NOT NULL UNIQUE,
    "referred_tier"          TEXT NOT NULL,
    "referred_sku_id"        UUID NOT NULL,
    "purchased_days"         INT NOT NULL,
    "credit_days"            INT NOT NULL,
    "status"                 TEXT NOT NULL DEFAULT 'pending',
    "created_at"             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    "redeemable_at"          TIMESTAMPTZ NOT NULL,
    "redeemed_at"            TIMESTAMPTZ,
    "entitlement_id"         UUID,
    "voided_at"              TIMESTAMPTZ,
    "voided_reason"          TEXT
);
CREATE INDEX IF NOT EXISTS idx_affiliate_referrals_affiliate_user_id ON affiliate_referrals("affiliate_user_id");
CREATE INDEX IF NOT EXISTS idx_affiliate_referrals_status ON affiliate_referrals("status");
CREATE INDEX IF NOT EXISTS idx_affiliate_referrals_redeemable_at ON affiliate_referrals("redeemable_at");

---- GDPR logs index & GDPR exports
---- (https://github.com/TicketsBot-cloud/database/pull/50)
CREATE INDEX IF NOT EXISTS gdpr_logs_requester_request_date ON gdpr_logs(requester, request_date DESC);

CREATE TABLE IF NOT EXISTS gdpr_exports (
    id BIGSERIAL PRIMARY KEY,
    type TEXT NOT NULL,
    requester_id INT8 NOT NULL,
    guild_ids INT8[] NOT NULL DEFAULT '{}',
    categories TEXT[] NOT NULL,
    ticket_ids INT4[] DEFAULT NULL,
    status TEXT NOT NULL,
    object_key TEXT DEFAULT NULL,
    gdpr_log_id INT4 NOT NULL REFERENCES gdpr_logs(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL DEFAULT NOW() + INTERVAL '30 days'
);
CREATE INDEX IF NOT EXISTS gdpr_exports_requester_type_created_at ON gdpr_exports(requester_id, type, created_at DESC);
CREATE INDEX IF NOT EXISTS gdpr_exports_expires_at ON gdpr_exports(expires_at);

---- Admin analytics materialized views
---- (https://github.com/TicketsBot-cloud/database/pull/38)
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_usage AS
SELECT
    COUNT(*) FILTER (WHERE open_time > NOW() - INTERVAL '1 day') AS tickets_created_today,
    COUNT(DISTINCT guild_id) FILTER (WHERE open_time > NOW() - INTERVAL '1 day') AS active_guilds_daily,
    COUNT(DISTINCT guild_id) FILTER (WHERE open_time > NOW() - INTERVAL '7 days') AS active_guilds_weekly,
    COUNT(DISTINCT guild_id) FILTER (WHERE open_time > NOW() - INTERVAL '30 days') AS active_guilds_monthly,
    COUNT(DISTINCT guild_id) AS total_guilds
FROM tickets;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_tickets_per_day AS
SELECT date_trunc('day', open_time AT TIME ZONE 'UTC')::date AS date, COUNT(*)::int AS count
FROM tickets
WHERE open_time > NOW() - INTERVAL '90 days'
GROUP BY 1
ORDER BY 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_feature_adoption AS
SELECT 'Panels' AS feature, COUNT(DISTINCT guild_id)::int AS guild_count FROM panels
UNION ALL SELECT 'Multipanels', COUNT(DISTINCT guild_id)::int FROM multi_panels
UNION ALL SELECT 'Forms', COUNT(DISTINCT guild_id)::int FROM forms
UNION ALL SELECT 'Teams', COUNT(DISTINCT guild_id)::int FROM support_team
UNION ALL SELECT 'Labels', COUNT(DISTINCT guild_id)::int FROM ticket_labels
UNION ALL SELECT 'Feedback', COUNT(DISTINCT guild_id)::int FROM service_ratings
UNION ALL SELECT 'Integrations', COUNT(DISTINCT guild_id)::int FROM custom_integration_guilds
UNION ALL SELECT 'Close Reasons', COUNT(DISTINCT guild_id)::int FROM close_reason WHERE close_reason IS NOT NULL;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_retention AS
WITH active AS (
    SELECT DISTINCT guild_id FROM tickets WHERE open_time > NOW() - INTERVAL '30 days'
), previously_active AS (
    SELECT DISTINCT guild_id FROM tickets
    WHERE open_time > NOW() - INTERVAL '60 days' AND open_time <= NOW() - INTERVAL '30 days'
), churned AS (
    SELECT pa.guild_id, (SELECT MAX(open_time) FROM tickets t WHERE t.guild_id = pa.guild_id) AS last_ticket_time
    FROM previously_active pa
    WHERE NOT EXISTS (SELECT 1 FROM active a WHERE a.guild_id = pa.guild_id)
)
SELECT
    (SELECT COUNT(*) FROM active) AS active_guilds_30d,
    (SELECT COUNT(*) FROM churned) AS churned_guilds_30d,
    COALESCE(json_agg(json_build_object('guild_id', c.guild_id, 'last_ticket_time', c.last_ticket_time) ORDER BY c.last_ticket_time DESC) FILTER (WHERE c.guild_id IS NOT NULL), '[]'::json) AS recently_churned
FROM (SELECT * FROM churned ORDER BY last_ticket_time DESC LIMIT 50) c;

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_admin_config_patterns AS
SELECT setting, value, count FROM (
    SELECT 'Feedback Enabled' AS setting, 'Yes' AS value, COUNT(DISTINCT guild_id)::int AS count FROM service_ratings
    UNION ALL
    SELECT 'Panels per Guild', panel_bucket, COUNT(*)::int FROM (
        SELECT CASE
            WHEN cnt = 1 THEN '1'
            WHEN cnt <= 3 THEN '2-3'
            WHEN cnt <= 5 THEN '4-5'
            WHEN cnt <= 10 THEN '6-10'
            ELSE '11+'
        END AS panel_bucket
        FROM (SELECT guild_id, COUNT(*)::int AS cnt FROM panels GROUP BY guild_id) sub
    ) bucketed GROUP BY panel_bucket
) combined;

CREATE UNIQUE INDEX IF NOT EXISTS mv_admin_tickets_per_day_date ON mv_admin_tickets_per_day(date);
CREATE UNIQUE INDEX IF NOT EXISTS mv_admin_feature_adoption_feature ON mv_admin_feature_adoption(feature);
CREATE UNIQUE INDEX IF NOT EXISTS mv_admin_config_patterns_idx ON mv_admin_config_patterns(setting, value);
