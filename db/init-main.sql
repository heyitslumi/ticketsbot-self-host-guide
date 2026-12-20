-- Generated from https://github.com/TicketsBot-cloud/database (commit 8759c7cd0f8fdc395fa7b92cceac445dba4a3c92)
-- Fresh-install schema for the main TicketsBot PostgreSQL database.

--
-- PostgreSQL database dump
--

\restrict PnnUkzXQbDVGg0MR7Nn5T1oog4OxcMEdh17dQVY1v8s4BqXIUC8geAr9oFpaRnH

-- Dumped from database version 15.20 (Debian 15.20-1.pgdg13+1)
-- Dumped by pg_dump version 15.20 (Debian 15.20-1.pgdg13+1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;


--
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- Name: premium_source; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.premium_source AS ENUM (
    'discord',
    'patreon',
    'voting',
    'key',
    'affiliate'
);


--
-- Name: premium_tier; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.premium_tier AS ENUM (
    'premium',
    'whitelabel'
);


--
-- Name: sku_type; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.sku_type AS ENUM (
    'subscription',
    'consumable',
    'durable'
);


--
-- Name: ticket_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.ticket_status AS ENUM (
    'OPEN',
    'PENDING',
    'CLOSED'
);


--
-- Name: kb_articles_search_vector_update(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.kb_articles_search_vector_update() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
	NEW.search_vector :=
		setweight(to_tsvector('english', coalesce(NEW.title, '')), 'A') ||
		setweight(to_tsvector('english', coalesce(NEW.content, '')), 'B') ||
		setweight(to_tsvector('english', coalesce(array_to_string(NEW.keywords, ' '), '')), 'C');
	RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: active_language; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_language (
    guild_id bigint NOT NULL,
    language character varying(8) NOT NULL
);


--
-- Name: affiliate_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.affiliate_codes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id bigint NOT NULL,
    code text NOT NULL,
    polar_discount_id text,
    status text DEFAULT 'pending'::text NOT NULL,
    discount_basis_points integer DEFAULT 500 NOT NULL,
    credit_percentage integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    approved_at timestamp with time zone,
    approved_by bigint,
    revoked_at timestamp with time zone
);


--
-- Name: affiliate_referrals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.affiliate_referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    affiliate_code_id uuid NOT NULL,
    affiliate_user_id bigint NOT NULL,
    referred_user_id bigint NOT NULL,
    polar_subscription_id text NOT NULL,
    referred_tier text NOT NULL,
    referred_sku_id uuid NOT NULL,
    purchased_days integer NOT NULL,
    credit_days integer NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    redeemable_at timestamp with time zone NOT NULL,
    redeemed_at timestamp with time zone,
    entitlement_id uuid,
    voided_at timestamp with time zone,
    voided_reason text
);


--
-- Name: archive_dm_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.archive_dm_messages (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    message_id bigint NOT NULL
);


--
-- Name: archive_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.archive_messages (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    channel_id bigint NOT NULL,
    message_id bigint NOT NULL
);


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    id bigint NOT NULL,
    category smallint NOT NULL,
    guild_id bigint,
    user_id bigint NOT NULL,
    action_type smallint NOT NULL,
    resource_type smallint NOT NULL,
    resource_id text,
    old_data jsonb,
    new_data jsonb,
    metadata jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_logs_id_seq OWNED BY public.audit_logs.id;


--
-- Name: auto_close_exclude; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.auto_close_exclude (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL
);


--
-- Name: blacklist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blacklist (
    guild_id bigint NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: bot_staff; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bot_staff (
    user_id bigint NOT NULL,
    tier text DEFAULT 'helper'::text NOT NULL,
    global_view boolean DEFAULT false NOT NULL
);


--
-- Name: category_update_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.category_update_queue (
    guild_id bigint NOT NULL,
    ticket_id bigint NOT NULL,
    new_status public.ticket_status NOT NULL,
    status_changed_at timestamp with time zone NOT NULL
);


--
-- Name: channel_category; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.channel_category (
    guild_id bigint NOT NULL,
    category_id bigint NOT NULL
);


--
-- Name: claim_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.claim_settings (
    guild_id bigint NOT NULL,
    switch_panel_claim_behavior smallint DEFAULT 0 NOT NULL
);


--
-- Name: close_reason; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.close_reason (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    close_reason text,
    closed_by bigint
);


--
-- Name: close_request; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.close_request (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    user_id bigint NOT NULL,
    close_at timestamp with time zone,
    close_reason character varying(255)
);


--
-- Name: custom_colours; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_colours (
    guild_id bigint NOT NULL,
    colour_id smallint NOT NULL,
    colour_code integer
);


--
-- Name: custom_integration_guilds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_integration_guilds (
    integration_id integer NOT NULL,
    guild_id bigint NOT NULL
);


--
-- Name: custom_integration_headers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_integration_headers (
    id integer NOT NULL,
    integration_id integer NOT NULL,
    name character varying(32) NOT NULL,
    value character varying(255) NOT NULL
);


--
-- Name: custom_integration_headers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.custom_integration_headers_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: custom_integration_headers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.custom_integration_headers_id_seq OWNED BY public.custom_integration_headers.id;


--
-- Name: custom_integration_placeholders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_integration_placeholders (
    id integer NOT NULL,
    integration_id integer NOT NULL,
    name character varying(32) NOT NULL,
    json_path character varying(255) NOT NULL
);


--
-- Name: custom_integration_placeholders_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.custom_integration_placeholders_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: custom_integration_placeholders_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.custom_integration_placeholders_id_seq OWNED BY public.custom_integration_placeholders.id;


--
-- Name: custom_integration_secret_values; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_integration_secret_values (
    secret_id integer NOT NULL,
    integration_id integer NOT NULL,
    guild_id bigint NOT NULL,
    value character varying(255) NOT NULL
);


--
-- Name: custom_integration_secret_values_secret_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.custom_integration_secret_values_secret_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: custom_integration_secret_values_secret_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.custom_integration_secret_values_secret_id_seq OWNED BY public.custom_integration_secret_values.secret_id;


--
-- Name: custom_integration_secrets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_integration_secrets (
    id integer NOT NULL,
    integration_id integer NOT NULL,
    name character varying(32) NOT NULL,
    description character varying(255)
);


--
-- Name: custom_integration_secrets_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.custom_integration_secrets_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: custom_integration_secrets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.custom_integration_secrets_id_seq OWNED BY public.custom_integration_secrets.id;


--
-- Name: custom_integrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_integrations (
    id integer NOT NULL,
    owner_id bigint NOT NULL,
    webhook_url character varying(255) NOT NULL,
    validation_url character varying(255),
    http_method character varying(4) NOT NULL,
    name character varying(32) NOT NULL,
    description character varying(255) NOT NULL,
    image_url character varying(255),
    privacy_policy_url character varying(255),
    public boolean DEFAULT false NOT NULL,
    approved boolean DEFAULT false NOT NULL,
    rejection_reason text,
    reviewed_by bigint,
    reviewed_at timestamp without time zone
);


--
-- Name: custom_integrations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.custom_integrations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: custom_integrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.custom_integrations_id_seq OWNED BY public.custom_integrations.id;


--
-- Name: dashboard_onboarding; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dashboard_onboarding (
    guild_id bigint NOT NULL,
    onboarding_completed boolean DEFAULT false NOT NULL,
    onboarding_completed_at timestamp with time zone,
    current_step smallint DEFAULT 0 NOT NULL,
    skipped boolean DEFAULT false NOT NULL
);


--
-- Name: dashboard_users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dashboard_users (
    user_id bigint NOT NULL,
    last_seen timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: discord_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.discord_entitlements (
    discord_id bigint NOT NULL,
    entitlement_id uuid NOT NULL
);


--
-- Name: discord_store_skus; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.discord_store_skus (
    discord_id bigint NOT NULL,
    sku_id uuid NOT NULL
);


--
-- Name: email_verification_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_verification_codes (
    user_id bigint NOT NULL,
    code text NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    failed_attempts integer DEFAULT 0 NOT NULL
);


--
-- Name: embed_fields; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.embed_fields (
    id integer NOT NULL,
    embed_id integer NOT NULL,
    name character varying(256) NOT NULL,
    value text NOT NULL,
    inline boolean NOT NULL,
    CONSTRAINT value_length CHECK ((length(value) <= 1024))
);


--
-- Name: embed_fields_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.embed_fields_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: embed_fields_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.embed_fields_id_seq OWNED BY public.embed_fields.id;


--
-- Name: embeds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.embeds (
    id integer NOT NULL,
    guild_id bigint NOT NULL,
    title character varying(256),
    description text,
    url character varying(255),
    colour integer,
    author_name character varying(256),
    author_icon_url character varying(255),
    author_url character varying(255),
    image_url character varying(255),
    thumbnail_url character varying(255),
    footer_text text,
    footer_icon_url character varying(255),
    "timestamp" timestamp without time zone,
    CONSTRAINT colour_range CHECK (((colour >= 0) AND (colour <= 16777215))),
    CONSTRAINT description_length CHECK ((length(description) <= 4096)),
    CONSTRAINT footer_text_length CHECK ((length(footer_text) <= 2048))
);


--
-- Name: embeds_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.embeds_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: embeds_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.embeds_id_seq OWNED BY public.embeds.id;


--
-- Name: entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.entitlements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    guild_id bigint,
    user_id bigint,
    sku_id uuid NOT NULL,
    source public.premium_source NOT NULL,
    expires_at timestamp with time zone
);


--
-- Name: exit_survey_responses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exit_survey_responses (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    form_id integer,
    question_id integer NOT NULL,
    response text
);


--
-- Name: experiment_exposures; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.experiment_exposures (
    experiment_key character varying(255) NOT NULL,
    variation_id integer NOT NULL,
    identifier_type character varying(64) NOT NULL,
    identifier character varying(64) NOT NULL,
    feature_key character varying(255) DEFAULT ''::character varying NOT NULL,
    exposed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: experiments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.experiments (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    rollout_percentage integer NOT NULL
);


--
-- Name: experiments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.experiments_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: experiments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.experiments_id_seq OWNED BY public.experiments.id;


--
-- Name: first_response_time; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.first_response_time (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    user_id bigint NOT NULL,
    response_time interval NOT NULL
);


--
-- Name: form_input; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.form_input (
    id integer NOT NULL,
    form_id integer NOT NULL,
    type integer DEFAULT 4 NOT NULL,
    "position" integer NOT NULL,
    custom_id character varying(100) NOT NULL,
    style smallint NOT NULL,
    label character varying(255) NOT NULL,
    description character varying(100),
    placeholder character varying(100),
    required boolean DEFAULT true NOT NULL,
    min_length smallint,
    max_length smallint,
    content character varying(4000),
    CONSTRAINT form_input_position_check CHECK (("position" >= 1)),
    CONSTRAINT form_input_position_check1 CHECK (("position" <= 5))
);


--
-- Name: form_input_api_config; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.form_input_api_config (
    id integer NOT NULL,
    form_input_id integer NOT NULL,
    endpoint_url character varying(500) NOT NULL,
    method character varying(10) DEFAULT 'GET'::character varying NOT NULL,
    cache_duration_seconds integer DEFAULT 300,
    no_options_message character varying(100),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    body_template text,
    CONSTRAINT form_input_api_config_cache_duration_seconds_check CHECK ((cache_duration_seconds >= 0)),
    CONSTRAINT form_input_api_config_method_check CHECK (((method)::text = ANY ((ARRAY['GET'::character varying, 'POST'::character varying, 'PUT'::character varying, 'PATCH'::character varying, 'DELETE'::character varying])::text[])))
);


--
-- Name: form_input_api_config_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.form_input_api_config_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: form_input_api_config_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.form_input_api_config_id_seq OWNED BY public.form_input_api_config.id;


--
-- Name: form_input_api_headers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.form_input_api_headers (
    id integer NOT NULL,
    api_config_id integer NOT NULL,
    header_name character varying(255) NOT NULL,
    header_value text NOT NULL,
    is_secret boolean DEFAULT false
);


--
-- Name: form_input_api_headers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.form_input_api_headers_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: form_input_api_headers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.form_input_api_headers_id_seq OWNED BY public.form_input_api_headers.id;


--
-- Name: form_input_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.form_input_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: form_input_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.form_input_id_seq OWNED BY public.form_input.id;


--
-- Name: form_input_option; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.form_input_option (
    id integer NOT NULL,
    form_input_id integer NOT NULL,
    "position" integer NOT NULL,
    label character varying(100) NOT NULL,
    description character varying(255),
    value character varying(100) NOT NULL,
    CONSTRAINT form_input_option_position_check CHECK (("position" >= 1)),
    CONSTRAINT form_input_option_position_check1 CHECK (("position" <= 25))
);


--
-- Name: form_input_option_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.form_input_option_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: form_input_option_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.form_input_option_id_seq OWNED BY public.form_input_option.id;


--
-- Name: forms; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.forms (
    form_id integer NOT NULL,
    guild_id bigint NOT NULL,
    title character varying(255) NOT NULL,
    custom_id character varying(100) NOT NULL
);


--
-- Name: forms_form_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.forms_form_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: forms_form_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.forms_form_id_seq OWNED BY public.forms.form_id;


--
-- Name: gallery_listing_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.gallery_listing_tags (
    listing_id integer NOT NULL,
    tag character varying(30) NOT NULL
);


--
-- Name: gallery_listings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.gallery_listings (
    id integer NOT NULL,
    submitter_user_id bigint NOT NULL,
    source_guild_id bigint NOT NULL,
    listing_type character varying(20) DEFAULT 'panel'::character varying NOT NULL,
    name character varying(100) NOT NULL,
    description text NOT NULL,
    category character varying(50) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    review_note text,
    reviewed_by bigint,
    reviewed_at timestamp with time zone,
    import_count integer DEFAULT 0 NOT NULL,
    featured boolean DEFAULT false NOT NULL,
    snapshot_data jsonb,
    title character varying(255) DEFAULT ''::character varying NOT NULL,
    content text DEFAULT ''::text NOT NULL,
    colour integer,
    image_url text,
    thumbnail_url text,
    button_style smallint DEFAULT 1,
    button_label character varying(80) DEFAULT ''::character varying NOT NULL,
    emoji_name character varying(32),
    welcome_message jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: gallery_listings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.gallery_listings_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: gallery_listings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.gallery_listings_id_seq OWNED BY public.gallery_listings.id;


--
-- Name: gdpr_exports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.gdpr_exports (
    id bigint NOT NULL,
    type text NOT NULL,
    requester_id bigint NOT NULL,
    guild_ids bigint[] DEFAULT '{}'::bigint[] NOT NULL,
    categories text[] NOT NULL,
    ticket_ids integer[],
    status text NOT NULL,
    object_key text,
    gdpr_log_id integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone DEFAULT (now() + '30 days'::interval) NOT NULL
);


--
-- Name: gdpr_exports_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.gdpr_exports_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: gdpr_exports_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.gdpr_exports_id_seq OWNED BY public.gdpr_exports.id;


--
-- Name: gdpr_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.gdpr_logs (
    id integer NOT NULL,
    requester character varying(256) NOT NULL,
    request_type character varying(256) NOT NULL,
    request_date timestamp with time zone DEFAULT now() NOT NULL,
    status text NOT NULL
);


--
-- Name: gdpr_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.gdpr_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: gdpr_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.gdpr_logs_id_seq OWNED BY public.gdpr_logs.id;


--
-- Name: global_blacklist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.global_blacklist (
    user_id bigint NOT NULL,
    reason text
);


--
-- Name: guild_leave_time; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guild_leave_time (
    guild_id bigint NOT NULL,
    leave_time timestamp with time zone NOT NULL
);


--
-- Name: guild_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guild_metadata (
    guild_id bigint NOT NULL,
    on_call_role bigint
);


--
-- Name: guild_ticket_counters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guild_ticket_counters (
    guild_id bigint NOT NULL,
    last_ticket_id integer DEFAULT 0 NOT NULL
);


--
-- Name: kb_article_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kb_article_feedback (
    id integer NOT NULL,
    guild_id bigint NOT NULL,
    article_id integer NOT NULL,
    panel_id integer,
    user_id bigint NOT NULL,
    helpful boolean NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: kb_article_feedback_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.kb_article_feedback_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: kb_article_feedback_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.kb_article_feedback_id_seq OWNED BY public.kb_article_feedback.id;


--
-- Name: kb_articles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kb_articles (
    id integer NOT NULL,
    guild_id bigint NOT NULL,
    title character varying(100) NOT NULL,
    slug character varying(100) NOT NULL,
    description character varying(255) DEFAULT NULL::character varying,
    content text,
    embed jsonb,
    category_ids integer[] DEFAULT '{}'::integer[],
    keywords text[] DEFAULT '{}'::text[],
    "position" integer DEFAULT 0 NOT NULL,
    published boolean DEFAULT true NOT NULL,
    show_helpful_count boolean DEFAULT false NOT NULL,
    helpful_count integer DEFAULT 0 NOT NULL,
    not_helpful_count integer DEFAULT 0 NOT NULL,
    search_vector tsvector,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kb_content_length CHECK ((length(content) <= 4096))
);


--
-- Name: kb_articles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.kb_articles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: kb_articles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.kb_articles_id_seq OWNED BY public.kb_articles.id;


--
-- Name: kb_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kb_categories (
    id integer NOT NULL,
    guild_id bigint NOT NULL,
    name character varying(50) NOT NULL,
    emoji character varying(64) DEFAULT NULL::character varying,
    "position" integer DEFAULT 0 NOT NULL
);


--
-- Name: kb_categories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.kb_categories_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: kb_categories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.kb_categories_id_seq OWNED BY public.kb_categories.id;


--
-- Name: kb_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kb_settings (
    guild_id bigint NOT NULL,
    primary_bg integer,
    card_bg integer,
    text_colour integer,
    accent_colour integer,
    logo_url text,
    hide_branding boolean DEFAULT false NOT NULL
);


--
-- Name: legacy_premium_entitlement_guilds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.legacy_premium_entitlement_guilds (
    user_id bigint NOT NULL,
    guild_id bigint NOT NULL,
    entitlement_id uuid NOT NULL
);


--
-- Name: legacy_premium_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.legacy_premium_entitlements (
    user_id bigint NOT NULL,
    tier integer NOT NULL,
    sku_label character varying(255) NOT NULL,
    sku_id uuid NOT NULL,
    is_legacy boolean NOT NULL,
    expires_at timestamp without time zone NOT NULL
);


--
-- Name: multi_panel_targets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.multi_panel_targets (
    multi_panel_id integer NOT NULL,
    panel_id integer NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    custom_label character varying(80),
    description character varying(100),
    custom_emoji_name character varying(32),
    custom_emoji_id bigint
);


--
-- Name: multi_panels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.multi_panels (
    id integer NOT NULL,
    message_id bigint NOT NULL,
    channel_id bigint NOT NULL,
    guild_id bigint NOT NULL,
    select_menu boolean DEFAULT false,
    select_menu_placeholder character varying(150) DEFAULT NULL::character varying,
    embed jsonb
);


--
-- Name: multi_panels_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.multi_panels_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: multi_panels_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.multi_panels_id_seq OWNED BY public.multi_panels.id;


--
-- Name: multi_server_skus; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.multi_server_skus (
    sku_id uuid NOT NULL,
    servers_permitted integer NOT NULL
);


--
-- Name: panels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panels (
    panel_id integer NOT NULL,
    message_id bigint NOT NULL,
    channel_id bigint NOT NULL,
    guild_id bigint NOT NULL,
    title character varying(255) NOT NULL,
    content text NOT NULL,
    colour integer,
    target_category bigint NOT NULL,
    emoji_name character varying(32) DEFAULT NULL::character varying,
    emoji_id bigint,
    emoji_animated boolean DEFAULT false NOT NULL,
    welcome_message integer,
    default_team boolean NOT NULL,
    custom_id character varying(100) NOT NULL,
    image_url character varying(255),
    thumbnail_url character varying(255),
    button_style smallint DEFAULT 1,
    button_label character varying(80) NOT NULL,
    form_id integer,
    naming_scheme character varying(100) DEFAULT NULL::character varying,
    force_disabled boolean DEFAULT false NOT NULL,
    disabled boolean DEFAULT false NOT NULL,
    exit_survey_form_id integer,
    pending_category bigint,
    mention_behaviour character varying(20) DEFAULT 'none'::character varying NOT NULL,
    transcript_channel_id bigint,
    use_threads boolean DEFAULT false NOT NULL,
    ticket_notification_channel bigint,
    cooldown_seconds integer DEFAULT 0 NOT NULL,
    ticket_limit smallint,
    hide_close_button boolean DEFAULT false NOT NULL,
    hide_close_with_reason_button boolean DEFAULT false NOT NULL,
    hide_claim_button boolean DEFAULT false NOT NULL,
    show_in_open_command boolean DEFAULT false NOT NULL,
    store_transcripts boolean DEFAULT true NOT NULL,
    overflow_enabled boolean DEFAULT false NOT NULL,
    overflow_category_id bigint,
    users_can_close boolean DEFAULT true NOT NULL,
    close_confirmation boolean DEFAULT true NOT NULL,
    feedback_enabled boolean DEFAULT false NOT NULL,
    support_can_view boolean DEFAULT true NOT NULL,
    support_can_type boolean DEFAULT false NOT NULL
);


--
-- Name: service_ratings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.service_ratings (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    rating smallint NOT NULL
);


--
-- Name: mv_admin_config_patterns; Type: MATERIALIZED VIEW; Schema: public; Owner: -
--

CREATE MATERIALIZED VIEW public.mv_admin_config_patterns AS
 SELECT combined.setting,
    combined.value,
    combined.count
   FROM ( SELECT 'Feedback Enabled'::text AS setting,
            'Yes'::text AS value,
            (count(DISTINCT service_ratings.guild_id))::integer AS count
           FROM public.service_ratings
        UNION ALL
         SELECT 'Panels per Guild'::text,
            bucketed.panel_bucket,
            (count(*))::integer AS count
           FROM ( SELECT
                        CASE
                            WHEN (sub.cnt = 1) THEN '1'::text
                            WHEN (sub.cnt <= 3) THEN '2-3'::text
                            WHEN (sub.cnt <= 5) THEN '4-5'::text
                            WHEN (sub.cnt <= 10) THEN '6-10'::text
                            ELSE '11+'::text
                        END AS panel_bucket
                   FROM ( SELECT panels.guild_id,
                            (count(*))::integer AS cnt
                           FROM public.panels
                          GROUP BY panels.guild_id) sub) bucketed
          GROUP BY bucketed.panel_bucket) combined
  WITH NO DATA;


--
-- Name: support_team; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_team (
    id integer NOT NULL,
    guild_id bigint NOT NULL,
    name character varying(32) NOT NULL,
    on_call_role_id bigint
);


--
-- Name: ticket_labels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_labels (
    guild_id bigint NOT NULL,
    label_id integer NOT NULL,
    name character varying(32) NOT NULL,
    colour integer DEFAULT 4869178 NOT NULL
);


--
-- Name: mv_admin_feature_adoption; Type: MATERIALIZED VIEW; Schema: public; Owner: -
--

CREATE MATERIALIZED VIEW public.mv_admin_feature_adoption AS
 SELECT 'Panels'::text AS feature,
    (count(DISTINCT panels.guild_id))::integer AS guild_count
   FROM public.panels
UNION ALL
 SELECT 'Multipanels'::text AS feature,
    (count(DISTINCT multi_panels.guild_id))::integer AS guild_count
   FROM public.multi_panels
UNION ALL
 SELECT 'Forms'::text AS feature,
    (count(DISTINCT forms.guild_id))::integer AS guild_count
   FROM public.forms
UNION ALL
 SELECT 'Teams'::text AS feature,
    (count(DISTINCT support_team.guild_id))::integer AS guild_count
   FROM public.support_team
UNION ALL
 SELECT 'Labels'::text AS feature,
    (count(DISTINCT ticket_labels.guild_id))::integer AS guild_count
   FROM public.ticket_labels
UNION ALL
 SELECT 'Feedback'::text AS feature,
    (count(DISTINCT service_ratings.guild_id))::integer AS guild_count
   FROM public.service_ratings
UNION ALL
 SELECT 'Integrations'::text AS feature,
    (count(DISTINCT custom_integration_guilds.guild_id))::integer AS guild_count
   FROM public.custom_integration_guilds
UNION ALL
 SELECT 'Close Reasons'::text AS feature,
    (count(DISTINCT close_reason.guild_id))::integer AS guild_count
   FROM public.close_reason
  WHERE (close_reason.close_reason IS NOT NULL)
  WITH NO DATA;


--
-- Name: tickets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tickets (
    id integer NOT NULL,
    guild_id bigint NOT NULL,
    channel_id bigint,
    user_id bigint NOT NULL,
    open boolean NOT NULL,
    open_time timestamp with time zone NOT NULL,
    welcome_message_id bigint,
    panel_id integer,
    has_transcript boolean DEFAULT false NOT NULL,
    close_time timestamp with time zone,
    is_thread boolean DEFAULT false NOT NULL,
    join_message_id bigint,
    notes_thread_id bigint,
    status public.ticket_status NOT NULL,
    source smallint DEFAULT 0 NOT NULL
);


--
-- Name: mv_admin_retention; Type: MATERIALIZED VIEW; Schema: public; Owner: -
--

CREATE MATERIALIZED VIEW public.mv_admin_retention AS
 WITH active AS (
         SELECT DISTINCT tickets.guild_id
           FROM public.tickets
          WHERE (tickets.open_time > (now() - '30 days'::interval))
        ), previously_active AS (
         SELECT DISTINCT tickets.guild_id
           FROM public.tickets
          WHERE ((tickets.open_time > (now() - '60 days'::interval)) AND (tickets.open_time <= (now() - '30 days'::interval)))
        ), churned AS (
         SELECT pa.guild_id,
            ( SELECT max(t.open_time) AS max
                   FROM public.tickets t
                  WHERE (t.guild_id = pa.guild_id)) AS last_ticket_time
           FROM previously_active pa
          WHERE (NOT (EXISTS ( SELECT 1
                   FROM active a
                  WHERE (a.guild_id = pa.guild_id))))
        )
 SELECT ( SELECT count(*) AS count
           FROM active) AS active_guilds_30d,
    ( SELECT count(*) AS count
           FROM churned) AS churned_guilds_30d,
    COALESCE(json_agg(json_build_object('guild_id', c.guild_id, 'last_ticket_time', c.last_ticket_time) ORDER BY c.last_ticket_time DESC) FILTER (WHERE (c.guild_id IS NOT NULL)), '[]'::json) AS recently_churned
   FROM ( SELECT churned.guild_id,
            churned.last_ticket_time
           FROM churned
          ORDER BY churned.last_ticket_time DESC
         LIMIT 50) c
  WITH NO DATA;


--
-- Name: mv_admin_tickets_per_day; Type: MATERIALIZED VIEW; Schema: public; Owner: -
--

CREATE MATERIALIZED VIEW public.mv_admin_tickets_per_day AS
 SELECT (date_trunc('day'::text, (tickets.open_time AT TIME ZONE 'UTC'::text)))::date AS date,
    (count(*))::integer AS count
   FROM public.tickets
  WHERE (tickets.open_time > (now() - '90 days'::interval))
  GROUP BY ((date_trunc('day'::text, (tickets.open_time AT TIME ZONE 'UTC'::text)))::date)
  ORDER BY ((date_trunc('day'::text, (tickets.open_time AT TIME ZONE 'UTC'::text)))::date)
  WITH NO DATA;


--
-- Name: mv_admin_usage; Type: MATERIALIZED VIEW; Schema: public; Owner: -
--

CREATE MATERIALIZED VIEW public.mv_admin_usage AS
 SELECT count(*) FILTER (WHERE (tickets.open_time > (now() - '1 day'::interval))) AS tickets_created_today,
    count(DISTINCT tickets.guild_id) FILTER (WHERE (tickets.open_time > (now() - '1 day'::interval))) AS active_guilds_daily,
    count(DISTINCT tickets.guild_id) FILTER (WHERE (tickets.open_time > (now() - '7 days'::interval))) AS active_guilds_weekly,
    count(DISTINCT tickets.guild_id) FILTER (WHERE (tickets.open_time > (now() - '30 days'::interval))) AS active_guilds_monthly,
    count(DISTINCT tickets.guild_id) AS total_guilds
   FROM public.tickets
  WITH NO DATA;


--
-- Name: notification_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_preferences (
    user_id bigint NOT NULL,
    category text NOT NULL,
    discord_dm boolean DEFAULT true NOT NULL,
    email boolean DEFAULT false NOT NULL,
    in_app boolean DEFAULT true NOT NULL
);


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    category text NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    link text,
    read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;


--
-- Name: on_call; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.on_call (
    guild_id bigint NOT NULL,
    user_id bigint NOT NULL,
    is_on_call boolean NOT NULL
);


--
-- Name: panel_access_control_rules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_access_control_rules (
    panel_id integer NOT NULL,
    role_id bigint NOT NULL,
    "position" integer NOT NULL,
    action character varying(5) NOT NULL
);


--
-- Name: panel_auto_close; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_auto_close (
    panel_id integer NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    since_open_with_no_response interval,
    since_last_message interval,
    on_user_leave boolean
);


--
-- Name: panel_close_reasons; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_close_reasons (
    panel_id integer NOT NULL,
    reasons text[] DEFAULT '{}'::text[] NOT NULL,
    allow_custom boolean DEFAULT true NOT NULL
);


--
-- Name: panel_here_mentions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_here_mentions (
    panel_id integer NOT NULL,
    should_mention_here boolean NOT NULL
);


--
-- Name: panel_kb_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_kb_categories (
    panel_id integer NOT NULL,
    category_id integer NOT NULL
);


--
-- Name: panel_role_mentions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_role_mentions (
    panel_id integer NOT NULL,
    role_id bigint NOT NULL
);


--
-- Name: panel_support_hours; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_support_hours (
    id integer NOT NULL,
    panel_id integer NOT NULL,
    day_of_week integer NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    timezone character varying(50) DEFAULT 'UTC'::character varying NOT NULL,
    CONSTRAINT panel_support_hours_day_of_week_check CHECK (((day_of_week >= 0) AND (day_of_week <= 6)))
);


--
-- Name: panel_support_hours_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.panel_support_hours_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: panel_support_hours_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.panel_support_hours_id_seq OWNED BY public.panel_support_hours.id;


--
-- Name: panel_support_hours_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_support_hours_settings (
    panel_id integer NOT NULL,
    out_of_hours_behaviour character varying(50) DEFAULT 'block_creation'::character varying NOT NULL,
    out_of_hours_title character varying(100) DEFAULT 'Support is currently unavailable'::character varying NOT NULL,
    out_of_hours_message text DEFAULT ''::text NOT NULL,
    out_of_hours_colour integer
);


--
-- Name: panel_teams; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_teams (
    panel_id integer NOT NULL,
    team_id integer NOT NULL
);


--
-- Name: panel_ticket_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_ticket_permissions (
    panel_id bigint NOT NULL,
    add_reactions boolean DEFAULT false NOT NULL,
    send_tts_messages boolean DEFAULT false NOT NULL,
    embed_links boolean DEFAULT false NOT NULL,
    attach_files boolean DEFAULT false NOT NULL,
    use_external_emojis boolean DEFAULT false NOT NULL,
    use_external_stickers boolean DEFAULT false NOT NULL,
    send_voice_messages boolean DEFAULT false NOT NULL
);


--
-- Name: panel_user_mentions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.panel_user_mentions (
    panel_id integer NOT NULL,
    should_mention_user boolean NOT NULL
);


--
-- Name: panels_panel_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.panels_panel_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: panels_panel_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.panels_panel_id_seq OWNED BY public.panels.panel_id;


--
-- Name: participant; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.participant (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: patreon_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.patreon_entitlements (
    entitlement_id uuid NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permissions (
    guild_id bigint NOT NULL,
    user_id bigint NOT NULL,
    support boolean NOT NULL,
    admin boolean NOT NULL
);


--
-- Name: polar_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.polar_entitlements (
    polar_subscription_id text NOT NULL,
    entitlement_id uuid NOT NULL,
    user_id bigint NOT NULL,
    polar_product_id text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL
);


--
-- Name: polar_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.polar_products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    polar_product_id text NOT NULL,
    sku_id uuid NOT NULL,
    name text NOT NULL,
    description text DEFAULT ''::text NOT NULL,
    "interval" text DEFAULT 'month'::text NOT NULL,
    price integer NOT NULL,
    currency text DEFAULT 'usd'::text NOT NULL,
    features text[] DEFAULT '{}'::text[] NOT NULL,
    highlighted boolean DEFAULT false NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    tier text DEFAULT 'premium'::text NOT NULL,
    servers_permitted integer
);


--
-- Name: premium_guilds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.premium_guilds (
    guild_id bigint NOT NULL,
    expiry timestamp without time zone NOT NULL
);


--
-- Name: premium_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.premium_keys (
    key uuid NOT NULL,
    length interval NOT NULL,
    sku_id uuid NOT NULL,
    generated_at timestamp with time zone NOT NULL
);


--
-- Name: role_blacklist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.role_blacklist (
    guild_id bigint NOT NULL,
    role_id bigint NOT NULL
);


--
-- Name: role_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.role_permissions (
    guild_id bigint NOT NULL,
    role_id bigint NOT NULL,
    support boolean NOT NULL,
    admin boolean NOT NULL,
    CONSTRAINT role_permissions_check CHECK ((role_id <> guild_id))
);


--
-- Name: server_blacklist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.server_blacklist (
    guild_id bigint NOT NULL,
    reason text,
    owner_id bigint,
    real_owner_id bigint
);


--
-- Name: settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.settings (
    guild_id bigint NOT NULL,
    context_menu_permission_level integer DEFAULT 0,
    context_menu_add_sender boolean DEFAULT true,
    context_menu_panel integer,
    anonymise_dashboard_responses boolean DEFAULT false,
    ticket_limit smallint DEFAULT 10 NOT NULL
);


--
-- Name: skus; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.skus (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    label character varying(255) NOT NULL,
    type public.sku_type NOT NULL
);


--
-- Name: staff_override; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staff_override (
    guild_id bigint NOT NULL,
    expires timestamp with time zone NOT NULL
);


--
-- Name: submission_blacklist; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.submission_blacklist (
    feature text NOT NULL,
    target_type text NOT NULL,
    target_id bigint NOT NULL,
    reason text
);


--
-- Name: subscription_skus; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.subscription_skus (
    sku_id uuid NOT NULL,
    tier public.premium_tier NOT NULL,
    priority integer NOT NULL,
    is_global boolean DEFAULT false NOT NULL
);


--
-- Name: support_team_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.support_team_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: support_team_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.support_team_id_seq OWNED BY public.support_team.id;


--
-- Name: support_team_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_team_members (
    team_id integer NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: support_team_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_team_permissions (
    team_id integer NOT NULL,
    add_reactions boolean DEFAULT true NOT NULL,
    send_messages boolean DEFAULT true NOT NULL,
    send_tts_messages boolean DEFAULT true NOT NULL,
    embed_links boolean DEFAULT true NOT NULL,
    attach_files boolean DEFAULT true NOT NULL,
    mention_everyone boolean DEFAULT false NOT NULL,
    use_external_emojis boolean DEFAULT true NOT NULL,
    use_application_commands boolean DEFAULT true NOT NULL,
    use_external_stickers boolean DEFAULT true NOT NULL,
    send_voice_messages boolean DEFAULT true NOT NULL
);


--
-- Name: support_team_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_team_roles (
    team_id integer NOT NULL,
    role_id bigint NOT NULL
);


--
-- Name: tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tags (
    tag_id character varying(16) NOT NULL,
    guild_id bigint NOT NULL,
    content text,
    embed jsonb,
    application_command_id bigint,
    kb_article_id integer,
    CONSTRAINT content_length CHECK ((length(content) <= 4096))
);


--
-- Name: ticket_claims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_claims (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: ticket_label_assignments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_label_assignments (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    label_id integer NOT NULL
);


--
-- Name: ticket_labels_label_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ticket_labels_label_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ticket_labels_label_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ticket_labels_label_id_seq OWNED BY public.ticket_labels.label_id;


--
-- Name: ticket_last_message; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_last_message (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    last_message_id bigint,
    last_message_time timestamp with time zone,
    user_id bigint,
    user_is_staff boolean NOT NULL
);


--
-- Name: ticket_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_members (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: ticket_message_counts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_message_counts (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    staff_messages integer DEFAULT 0 NOT NULL,
    user_messages integer DEFAULT 0 NOT NULL
);


--
-- Name: used_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.used_keys (
    key uuid NOT NULL,
    guild_id bigint NOT NULL,
    activated_by bigint NOT NULL
);


--
-- Name: user_emails; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_emails (
    user_id bigint NOT NULL,
    email text NOT NULL,
    verified boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: user_guilds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_guilds (
    user_id bigint NOT NULL,
    guild_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    owner boolean NOT NULL,
    permissions bigint NOT NULL,
    icon character varying(34)
);


--
-- Name: vote_credits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vote_credits (
    user_id bigint NOT NULL,
    credits integer DEFAULT 0 NOT NULL
);


--
-- Name: votes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.votes (
    user_id bigint NOT NULL,
    vote_time timestamp without time zone NOT NULL
);


--
-- Name: webhooks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.webhooks (
    guild_id bigint NOT NULL,
    ticket_id integer NOT NULL,
    webhook_id bigint NOT NULL,
    webhook_token character varying(100) NOT NULL
);


--
-- Name: whitelabel; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whitelabel (
    user_id bigint NOT NULL,
    bot_id bigint NOT NULL,
    public_key character(64) NOT NULL,
    token character varying(84),
    token_ciphertext bytea,
    token_key_version smallint
);


--
-- Name: whitelabel_errors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whitelabel_errors (
    error_id integer NOT NULL,
    user_id bigint NOT NULL,
    error character varying(255) NOT NULL,
    error_time timestamp with time zone NOT NULL
);


--
-- Name: whitelabel_errors_error_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.whitelabel_errors_error_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: whitelabel_errors_error_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.whitelabel_errors_error_id_seq OWNED BY public.whitelabel_errors.error_id;


--
-- Name: whitelabel_guilds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whitelabel_guilds (
    bot_id bigint NOT NULL,
    guild_id bigint NOT NULL
);


--
-- Name: whitelabel_statuses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whitelabel_statuses (
    bot_id bigint NOT NULL,
    status character varying(255) NOT NULL,
    status_type smallint DEFAULT 2 NOT NULL
);


--
-- Name: whitelabel_users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whitelabel_users (
    user_id bigint NOT NULL,
    expiry timestamp without time zone NOT NULL
);


--
-- Name: audit_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs ALTER COLUMN id SET DEFAULT nextval('public.audit_logs_id_seq'::regclass);


--
-- Name: custom_integration_headers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_headers ALTER COLUMN id SET DEFAULT nextval('public.custom_integration_headers_id_seq'::regclass);


--
-- Name: custom_integration_placeholders id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_placeholders ALTER COLUMN id SET DEFAULT nextval('public.custom_integration_placeholders_id_seq'::regclass);


--
-- Name: custom_integration_secret_values secret_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secret_values ALTER COLUMN secret_id SET DEFAULT nextval('public.custom_integration_secret_values_secret_id_seq'::regclass);


--
-- Name: custom_integration_secrets id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secrets ALTER COLUMN id SET DEFAULT nextval('public.custom_integration_secrets_id_seq'::regclass);


--
-- Name: custom_integrations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integrations ALTER COLUMN id SET DEFAULT nextval('public.custom_integrations_id_seq'::regclass);


--
-- Name: embed_fields id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embed_fields ALTER COLUMN id SET DEFAULT nextval('public.embed_fields_id_seq'::regclass);


--
-- Name: embeds id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embeds ALTER COLUMN id SET DEFAULT nextval('public.embeds_id_seq'::regclass);


--
-- Name: experiments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.experiments ALTER COLUMN id SET DEFAULT nextval('public.experiments_id_seq'::regclass);


--
-- Name: form_input id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input ALTER COLUMN id SET DEFAULT nextval('public.form_input_id_seq'::regclass);


--
-- Name: form_input_api_config id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_config ALTER COLUMN id SET DEFAULT nextval('public.form_input_api_config_id_seq'::regclass);


--
-- Name: form_input_api_headers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_headers ALTER COLUMN id SET DEFAULT nextval('public.form_input_api_headers_id_seq'::regclass);


--
-- Name: form_input_option id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_option ALTER COLUMN id SET DEFAULT nextval('public.form_input_option_id_seq'::regclass);


--
-- Name: forms form_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forms ALTER COLUMN form_id SET DEFAULT nextval('public.forms_form_id_seq'::regclass);


--
-- Name: gallery_listings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gallery_listings ALTER COLUMN id SET DEFAULT nextval('public.gallery_listings_id_seq'::regclass);


--
-- Name: gdpr_exports id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gdpr_exports ALTER COLUMN id SET DEFAULT nextval('public.gdpr_exports_id_seq'::regclass);


--
-- Name: gdpr_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gdpr_logs ALTER COLUMN id SET DEFAULT nextval('public.gdpr_logs_id_seq'::regclass);


--
-- Name: kb_article_feedback id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_article_feedback ALTER COLUMN id SET DEFAULT nextval('public.kb_article_feedback_id_seq'::regclass);


--
-- Name: kb_articles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_articles ALTER COLUMN id SET DEFAULT nextval('public.kb_articles_id_seq'::regclass);


--
-- Name: kb_categories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_categories ALTER COLUMN id SET DEFAULT nextval('public.kb_categories_id_seq'::regclass);


--
-- Name: multi_panels id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_panels ALTER COLUMN id SET DEFAULT nextval('public.multi_panels_id_seq'::regclass);


--
-- Name: notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);


--
-- Name: panel_support_hours id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_support_hours ALTER COLUMN id SET DEFAULT nextval('public.panel_support_hours_id_seq'::regclass);


--
-- Name: panels panel_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panels ALTER COLUMN panel_id SET DEFAULT nextval('public.panels_panel_id_seq'::regclass);


--
-- Name: support_team id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team ALTER COLUMN id SET DEFAULT nextval('public.support_team_id_seq'::regclass);


--
-- Name: ticket_labels label_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_labels ALTER COLUMN label_id SET DEFAULT nextval('public.ticket_labels_label_id_seq'::regclass);


--
-- Name: whitelabel_errors error_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_errors ALTER COLUMN error_id SET DEFAULT nextval('public.whitelabel_errors_error_id_seq'::regclass);


--
-- Name: active_language active_language_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_language
    ADD CONSTRAINT active_language_pkey PRIMARY KEY (guild_id);


--
-- Name: affiliate_codes affiliate_codes_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.affiliate_codes
    ADD CONSTRAINT affiliate_codes_code_key UNIQUE (code);


--
-- Name: affiliate_codes affiliate_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.affiliate_codes
    ADD CONSTRAINT affiliate_codes_pkey PRIMARY KEY (id);


--
-- Name: affiliate_codes affiliate_codes_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.affiliate_codes
    ADD CONSTRAINT affiliate_codes_user_id_key UNIQUE (user_id);


--
-- Name: affiliate_referrals affiliate_referrals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.affiliate_referrals
    ADD CONSTRAINT affiliate_referrals_pkey PRIMARY KEY (id);


--
-- Name: affiliate_referrals affiliate_referrals_polar_subscription_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.affiliate_referrals
    ADD CONSTRAINT affiliate_referrals_polar_subscription_id_key UNIQUE (polar_subscription_id);


--
-- Name: archive_dm_messages archive_dm_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archive_dm_messages
    ADD CONSTRAINT archive_dm_messages_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: archive_messages archive_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archive_messages
    ADD CONSTRAINT archive_messages_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: auto_close_exclude auto_close_exclude_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auto_close_exclude
    ADD CONSTRAINT auto_close_exclude_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: blacklist blacklist_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blacklist
    ADD CONSTRAINT blacklist_pkey PRIMARY KEY (guild_id, user_id);


--
-- Name: bot_staff bot_staff_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bot_staff
    ADD CONSTRAINT bot_staff_pkey PRIMARY KEY (user_id);


--
-- Name: category_update_queue category_update_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.category_update_queue
    ADD CONSTRAINT category_update_queue_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: channel_category channel_category_category_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_category
    ADD CONSTRAINT channel_category_category_id_key UNIQUE (category_id);


--
-- Name: channel_category channel_category_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_category
    ADD CONSTRAINT channel_category_pkey PRIMARY KEY (guild_id);


--
-- Name: claim_settings claim_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.claim_settings
    ADD CONSTRAINT claim_settings_pkey PRIMARY KEY (guild_id);


--
-- Name: close_reason close_reason_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.close_reason
    ADD CONSTRAINT close_reason_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: close_request close_request_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.close_request
    ADD CONSTRAINT close_request_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: custom_colours custom_colours_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_colours
    ADD CONSTRAINT custom_colours_pkey PRIMARY KEY (guild_id, colour_id);


--
-- Name: custom_integration_guilds custom_integration_guilds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_guilds
    ADD CONSTRAINT custom_integration_guilds_pkey PRIMARY KEY (integration_id, guild_id);


--
-- Name: custom_integration_headers custom_integration_headers_integration_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_headers
    ADD CONSTRAINT custom_integration_headers_integration_id_name_key UNIQUE (integration_id, name);


--
-- Name: custom_integration_headers custom_integration_headers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_headers
    ADD CONSTRAINT custom_integration_headers_pkey PRIMARY KEY (id);


--
-- Name: custom_integration_placeholders custom_integration_placeholders_integration_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_placeholders
    ADD CONSTRAINT custom_integration_placeholders_integration_id_name_key UNIQUE (integration_id, name);


--
-- Name: custom_integration_placeholders custom_integration_placeholders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_placeholders
    ADD CONSTRAINT custom_integration_placeholders_pkey PRIMARY KEY (id);


--
-- Name: custom_integration_secret_values custom_integration_secret_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secret_values
    ADD CONSTRAINT custom_integration_secret_values_pkey PRIMARY KEY (secret_id, guild_id);


--
-- Name: custom_integration_secret_values custom_integration_secret_values_secret_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secret_values
    ADD CONSTRAINT custom_integration_secret_values_secret_id_key UNIQUE (secret_id);


--
-- Name: custom_integration_secrets custom_integration_secrets_integration_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secrets
    ADD CONSTRAINT custom_integration_secrets_integration_id_name_key UNIQUE (integration_id, name);


--
-- Name: custom_integration_secrets custom_integration_secrets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secrets
    ADD CONSTRAINT custom_integration_secrets_pkey PRIMARY KEY (id);


--
-- Name: custom_integrations custom_integrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integrations
    ADD CONSTRAINT custom_integrations_pkey PRIMARY KEY (id);


--
-- Name: dashboard_onboarding dashboard_onboarding_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dashboard_onboarding
    ADD CONSTRAINT dashboard_onboarding_pkey PRIMARY KEY (guild_id);


--
-- Name: dashboard_users dashboard_users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dashboard_users
    ADD CONSTRAINT dashboard_users_pkey PRIMARY KEY (user_id);


--
-- Name: discord_entitlements discord_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discord_entitlements
    ADD CONSTRAINT discord_entitlements_pkey PRIMARY KEY (discord_id);


--
-- Name: discord_store_skus discord_store_skus_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discord_store_skus
    ADD CONSTRAINT discord_store_skus_pkey PRIMARY KEY (discord_id);


--
-- Name: email_verification_codes email_verification_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_verification_codes
    ADD CONSTRAINT email_verification_codes_pkey PRIMARY KEY (user_id);


--
-- Name: embed_fields embed_fields_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embed_fields
    ADD CONSTRAINT embed_fields_pkey PRIMARY KEY (id);


--
-- Name: embeds embeds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embeds
    ADD CONSTRAINT embeds_pkey PRIMARY KEY (id);


--
-- Name: entitlements entitlements_guild_id_user_id_sku_id_source_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entitlements
    ADD CONSTRAINT entitlements_guild_id_user_id_sku_id_source_key UNIQUE NULLS NOT DISTINCT (guild_id, user_id, sku_id, source);


--
-- Name: entitlements entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entitlements
    ADD CONSTRAINT entitlements_pkey PRIMARY KEY (id);


--
-- Name: exit_survey_responses exit_survey_responses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exit_survey_responses
    ADD CONSTRAINT exit_survey_responses_pkey PRIMARY KEY (guild_id, ticket_id, question_id);


--
-- Name: experiments experiments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.experiments
    ADD CONSTRAINT experiments_pkey PRIMARY KEY (id);


--
-- Name: first_response_time first_response_time_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.first_response_time
    ADD CONSTRAINT first_response_time_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: form_input_api_config form_input_api_config_form_input_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_config
    ADD CONSTRAINT form_input_api_config_form_input_id_key UNIQUE (form_input_id);


--
-- Name: form_input_api_config form_input_api_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_config
    ADD CONSTRAINT form_input_api_config_pkey PRIMARY KEY (id);


--
-- Name: form_input_api_headers form_input_api_headers_api_config_id_header_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_headers
    ADD CONSTRAINT form_input_api_headers_api_config_id_header_name_key UNIQUE (api_config_id, header_name);


--
-- Name: form_input_api_headers form_input_api_headers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_headers
    ADD CONSTRAINT form_input_api_headers_pkey PRIMARY KEY (id);


--
-- Name: form_input form_input_custom_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input
    ADD CONSTRAINT form_input_custom_id_key UNIQUE (custom_id);


--
-- Name: form_input form_input_form_id_position_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input
    ADD CONSTRAINT form_input_form_id_position_key UNIQUE (form_id, "position") DEFERRABLE INITIALLY DEFERRED;


--
-- Name: form_input_option form_input_option_form_input_id_position_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_option
    ADD CONSTRAINT form_input_option_form_input_id_position_key UNIQUE (form_input_id, "position") DEFERRABLE INITIALLY DEFERRED;


--
-- Name: form_input_option form_input_option_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_option
    ADD CONSTRAINT form_input_option_pkey PRIMARY KEY (id);


--
-- Name: form_input form_input_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input
    ADD CONSTRAINT form_input_pkey PRIMARY KEY (id);


--
-- Name: forms forms_custom_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forms
    ADD CONSTRAINT forms_custom_id_key UNIQUE (custom_id);


--
-- Name: forms forms_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.forms
    ADD CONSTRAINT forms_pkey PRIMARY KEY (form_id);


--
-- Name: gallery_listing_tags gallery_listing_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gallery_listing_tags
    ADD CONSTRAINT gallery_listing_tags_pkey PRIMARY KEY (listing_id, tag);


--
-- Name: gallery_listings gallery_listings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gallery_listings
    ADD CONSTRAINT gallery_listings_pkey PRIMARY KEY (id);


--
-- Name: gdpr_exports gdpr_exports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gdpr_exports
    ADD CONSTRAINT gdpr_exports_pkey PRIMARY KEY (id);


--
-- Name: gdpr_logs gdpr_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gdpr_logs
    ADD CONSTRAINT gdpr_logs_pkey PRIMARY KEY (id);


--
-- Name: global_blacklist global_blacklist_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.global_blacklist
    ADD CONSTRAINT global_blacklist_pkey PRIMARY KEY (user_id);


--
-- Name: guild_leave_time guild_leave_time_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guild_leave_time
    ADD CONSTRAINT guild_leave_time_pkey PRIMARY KEY (guild_id);


--
-- Name: guild_metadata guild_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guild_metadata
    ADD CONSTRAINT guild_metadata_pkey PRIMARY KEY (guild_id);


--
-- Name: guild_ticket_counters guild_ticket_counters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guild_ticket_counters
    ADD CONSTRAINT guild_ticket_counters_pkey PRIMARY KEY (guild_id);


--
-- Name: kb_article_feedback kb_article_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_article_feedback
    ADD CONSTRAINT kb_article_feedback_pkey PRIMARY KEY (id);


--
-- Name: kb_articles kb_articles_guild_id_slug_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_articles
    ADD CONSTRAINT kb_articles_guild_id_slug_key UNIQUE (guild_id, slug);


--
-- Name: kb_articles kb_articles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_articles
    ADD CONSTRAINT kb_articles_pkey PRIMARY KEY (id);


--
-- Name: kb_categories kb_categories_guild_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_categories
    ADD CONSTRAINT kb_categories_guild_id_name_key UNIQUE (guild_id, name);


--
-- Name: kb_categories kb_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_categories
    ADD CONSTRAINT kb_categories_pkey PRIMARY KEY (id);


--
-- Name: kb_settings kb_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_settings
    ADD CONSTRAINT kb_settings_pkey PRIMARY KEY (guild_id);


--
-- Name: legacy_premium_entitlement_guilds legacy_premium_entitlement_guilds_entitlement_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legacy_premium_entitlement_guilds
    ADD CONSTRAINT legacy_premium_entitlement_guilds_entitlement_id_key UNIQUE (entitlement_id);


--
-- Name: legacy_premium_entitlement_guilds legacy_premium_entitlement_guilds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legacy_premium_entitlement_guilds
    ADD CONSTRAINT legacy_premium_entitlement_guilds_pkey PRIMARY KEY (user_id, guild_id);


--
-- Name: legacy_premium_entitlements legacy_premium_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legacy_premium_entitlements
    ADD CONSTRAINT legacy_premium_entitlements_pkey PRIMARY KEY (user_id);


--
-- Name: multi_panel_targets multi_panel_targets_multi_panel_id_position_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_panel_targets
    ADD CONSTRAINT multi_panel_targets_multi_panel_id_position_key UNIQUE (multi_panel_id, "position");


--
-- Name: multi_panel_targets multi_panel_targets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_panel_targets
    ADD CONSTRAINT multi_panel_targets_pkey PRIMARY KEY (multi_panel_id, panel_id);


--
-- Name: multi_panels multi_panels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_panels
    ADD CONSTRAINT multi_panels_pkey PRIMARY KEY (id);


--
-- Name: multi_server_skus multi_server_skus_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_server_skus
    ADD CONSTRAINT multi_server_skus_pkey PRIMARY KEY (sku_id);


--
-- Name: notification_preferences notification_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_pkey PRIMARY KEY (user_id, category);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: on_call on_call_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.on_call
    ADD CONSTRAINT on_call_pkey PRIMARY KEY (guild_id, user_id);


--
-- Name: panel_access_control_rules panel_access_control_rules_panel_id_position_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_access_control_rules
    ADD CONSTRAINT panel_access_control_rules_panel_id_position_key UNIQUE (panel_id, "position");


--
-- Name: panel_access_control_rules panel_access_control_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_access_control_rules
    ADD CONSTRAINT panel_access_control_rules_pkey PRIMARY KEY (panel_id, role_id);


--
-- Name: panel_auto_close panel_auto_close_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_auto_close
    ADD CONSTRAINT panel_auto_close_pkey PRIMARY KEY (panel_id);


--
-- Name: panel_close_reasons panel_close_reasons_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_close_reasons
    ADD CONSTRAINT panel_close_reasons_pkey PRIMARY KEY (panel_id);


--
-- Name: panel_here_mentions panel_here_mentions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_here_mentions
    ADD CONSTRAINT panel_here_mentions_pkey PRIMARY KEY (panel_id);


--
-- Name: panel_kb_categories panel_kb_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_kb_categories
    ADD CONSTRAINT panel_kb_categories_pkey PRIMARY KEY (panel_id, category_id);


--
-- Name: panel_role_mentions panel_role_mentions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_role_mentions
    ADD CONSTRAINT panel_role_mentions_pkey PRIMARY KEY (panel_id, role_id);


--
-- Name: panel_support_hours panel_support_hours_panel_id_day_of_week_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_support_hours
    ADD CONSTRAINT panel_support_hours_panel_id_day_of_week_key UNIQUE (panel_id, day_of_week);


--
-- Name: panel_support_hours panel_support_hours_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_support_hours
    ADD CONSTRAINT panel_support_hours_pkey PRIMARY KEY (id);


--
-- Name: panel_support_hours_settings panel_support_hours_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_support_hours_settings
    ADD CONSTRAINT panel_support_hours_settings_pkey PRIMARY KEY (panel_id);


--
-- Name: panel_teams panel_teams_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_teams
    ADD CONSTRAINT panel_teams_pkey PRIMARY KEY (panel_id, team_id);


--
-- Name: panel_ticket_permissions panel_ticket_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_ticket_permissions
    ADD CONSTRAINT panel_ticket_permissions_pkey PRIMARY KEY (panel_id);


--
-- Name: panel_user_mentions panel_user_mentions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_user_mentions
    ADD CONSTRAINT panel_user_mentions_pkey PRIMARY KEY (panel_id);


--
-- Name: panels panels_message_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panels
    ADD CONSTRAINT panels_message_id_key UNIQUE (message_id);


--
-- Name: panels panels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panels
    ADD CONSTRAINT panels_pkey PRIMARY KEY (panel_id);


--
-- Name: participant participant_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.participant
    ADD CONSTRAINT participant_pkey PRIMARY KEY (guild_id, ticket_id, user_id);


--
-- Name: patreon_entitlements patreon_entitlements_entitlement_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patreon_entitlements
    ADD CONSTRAINT patreon_entitlements_entitlement_id_user_id_key UNIQUE (entitlement_id, user_id);


--
-- Name: patreon_entitlements patreon_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patreon_entitlements
    ADD CONSTRAINT patreon_entitlements_pkey PRIMARY KEY (entitlement_id);


--
-- Name: patreon_entitlements patreon_entitlements_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patreon_entitlements
    ADD CONSTRAINT patreon_entitlements_user_id_key UNIQUE (user_id);


--
-- Name: permissions permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_pkey PRIMARY KEY (guild_id, user_id);


--
-- Name: polar_entitlements polar_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.polar_entitlements
    ADD CONSTRAINT polar_entitlements_pkey PRIMARY KEY (polar_subscription_id);


--
-- Name: polar_products polar_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.polar_products
    ADD CONSTRAINT polar_products_pkey PRIMARY KEY (id);


--
-- Name: polar_products polar_products_polar_product_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.polar_products
    ADD CONSTRAINT polar_products_polar_product_id_key UNIQUE (polar_product_id);


--
-- Name: premium_guilds premium_guilds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.premium_guilds
    ADD CONSTRAINT premium_guilds_pkey PRIMARY KEY (guild_id);


--
-- Name: premium_keys premium_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.premium_keys
    ADD CONSTRAINT premium_keys_pkey PRIMARY KEY (key);


--
-- Name: role_blacklist role_blacklist_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_blacklist
    ADD CONSTRAINT role_blacklist_pkey PRIMARY KEY (guild_id, role_id);


--
-- Name: role_permissions role_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_pkey PRIMARY KEY (role_id);


--
-- Name: server_blacklist server_blacklist_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.server_blacklist
    ADD CONSTRAINT server_blacklist_pkey PRIMARY KEY (guild_id);


--
-- Name: service_ratings service_ratings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_ratings
    ADD CONSTRAINT service_ratings_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: settings settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT settings_pkey PRIMARY KEY (guild_id);


--
-- Name: skus skus_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.skus
    ADD CONSTRAINT skus_pkey PRIMARY KEY (id);


--
-- Name: staff_override staff_override_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staff_override
    ADD CONSTRAINT staff_override_pkey PRIMARY KEY (guild_id);


--
-- Name: submission_blacklist submission_blacklist_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.submission_blacklist
    ADD CONSTRAINT submission_blacklist_pkey PRIMARY KEY (feature, target_type, target_id);


--
-- Name: subscription_skus subscription_skus_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subscription_skus
    ADD CONSTRAINT subscription_skus_pkey PRIMARY KEY (sku_id);


--
-- Name: support_team support_team_guild_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team
    ADD CONSTRAINT support_team_guild_id_name_key UNIQUE (guild_id, name);


--
-- Name: support_team_members support_team_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team_members
    ADD CONSTRAINT support_team_members_pkey PRIMARY KEY (team_id, user_id);


--
-- Name: support_team support_team_on_call_role_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team
    ADD CONSTRAINT support_team_on_call_role_id_key UNIQUE (on_call_role_id);


--
-- Name: support_team_permissions support_team_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team_permissions
    ADD CONSTRAINT support_team_permissions_pkey PRIMARY KEY (team_id);


--
-- Name: support_team support_team_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team
    ADD CONSTRAINT support_team_pkey PRIMARY KEY (id);


--
-- Name: support_team_roles support_team_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team_roles
    ADD CONSTRAINT support_team_roles_pkey PRIMARY KEY (team_id, role_id);


--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (guild_id, tag_id);


--
-- Name: ticket_claims ticket_claims_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_claims
    ADD CONSTRAINT ticket_claims_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: ticket_label_assignments ticket_label_assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_label_assignments
    ADD CONSTRAINT ticket_label_assignments_pkey PRIMARY KEY (guild_id, ticket_id, label_id);


--
-- Name: ticket_labels ticket_labels_guild_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_labels
    ADD CONSTRAINT ticket_labels_guild_id_name_key UNIQUE (guild_id, name);


--
-- Name: ticket_labels ticket_labels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_labels
    ADD CONSTRAINT ticket_labels_pkey PRIMARY KEY (guild_id, label_id);


--
-- Name: ticket_last_message ticket_last_message_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_last_message
    ADD CONSTRAINT ticket_last_message_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: ticket_members ticket_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_members
    ADD CONSTRAINT ticket_members_pkey PRIMARY KEY (guild_id, ticket_id, user_id);


--
-- Name: ticket_message_counts ticket_message_counts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_message_counts
    ADD CONSTRAINT ticket_message_counts_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: tickets tickets_channel_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT tickets_channel_id_key UNIQUE (channel_id);


--
-- Name: tickets tickets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT tickets_pkey PRIMARY KEY (id, guild_id);


--
-- Name: used_keys used_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.used_keys
    ADD CONSTRAINT used_keys_pkey PRIMARY KEY (key);


--
-- Name: user_emails user_emails_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_emails
    ADD CONSTRAINT user_emails_pkey PRIMARY KEY (user_id);


--
-- Name: user_guilds user_guilds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_guilds
    ADD CONSTRAINT user_guilds_pkey PRIMARY KEY (user_id, guild_id);


--
-- Name: vote_credits vote_credits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vote_credits
    ADD CONSTRAINT vote_credits_pkey PRIMARY KEY (user_id);


--
-- Name: votes votes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.votes
    ADD CONSTRAINT votes_pkey PRIMARY KEY (user_id);


--
-- Name: webhooks webhooks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_pkey PRIMARY KEY (guild_id, ticket_id);


--
-- Name: webhooks webhooks_webhook_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_webhook_id_key UNIQUE (webhook_id);


--
-- Name: whitelabel whitelabel_bot_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel
    ADD CONSTRAINT whitelabel_bot_id_key UNIQUE (bot_id);


--
-- Name: whitelabel_errors whitelabel_errors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_errors
    ADD CONSTRAINT whitelabel_errors_pkey PRIMARY KEY (error_id);


--
-- Name: whitelabel_guilds whitelabel_guilds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_guilds
    ADD CONSTRAINT whitelabel_guilds_pkey PRIMARY KEY (bot_id, guild_id);


--
-- Name: whitelabel whitelabel_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel
    ADD CONSTRAINT whitelabel_pkey PRIMARY KEY (user_id);


--
-- Name: whitelabel_statuses whitelabel_statuses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_statuses
    ADD CONSTRAINT whitelabel_statuses_pkey PRIMARY KEY (bot_id);


--
-- Name: whitelabel whitelabel_token_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel
    ADD CONSTRAINT whitelabel_token_key UNIQUE (token);


--
-- Name: whitelabel_users whitelabel_users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_users
    ADD CONSTRAINT whitelabel_users_pkey PRIMARY KEY (user_id);


--
-- Name: audit_logs_action_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_action_type_idx ON public.audit_logs USING btree (action_type);


--
-- Name: audit_logs_category_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_category_created_at_idx ON public.audit_logs USING btree (category, created_at DESC);


--
-- Name: audit_logs_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_created_at_idx ON public.audit_logs USING btree (created_at DESC);


--
-- Name: audit_logs_guild_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_guild_id_created_at_idx ON public.audit_logs USING btree (guild_id, created_at DESC);


--
-- Name: audit_logs_resource_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_resource_type_idx ON public.audit_logs USING btree (resource_type);


--
-- Name: audit_logs_user_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_user_id_idx ON public.audit_logs USING btree (user_id);


--
-- Name: custom_integration_guilds_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integration_guilds_guild_id ON public.custom_integration_guilds USING btree (guild_id);


--
-- Name: custom_integration_headers_integration_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integration_headers_integration_id ON public.custom_integration_headers USING btree (integration_id);


--
-- Name: custom_integration_placeholders_integration_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integration_placeholders_integration_id ON public.custom_integration_placeholders USING btree (integration_id);


--
-- Name: custom_integration_secret_values_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integration_secret_values_guild_id_idx ON public.custom_integration_secret_values USING btree (guild_id);


--
-- Name: custom_integration_secret_values_integration_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integration_secret_values_integration_id_idx ON public.custom_integration_secret_values USING btree (integration_id);


--
-- Name: custom_integration_secrets_integration_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integration_secrets_integration_id ON public.custom_integration_secrets USING btree (integration_id);


--
-- Name: custom_integrations_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX custom_integrations_owner_id ON public.custom_integrations USING btree (owner_id);


--
-- Name: embeds_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX embeds_guild_id ON public.embeds USING btree (guild_id);


--
-- Name: exit_survey_responses_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX exit_survey_responses_form_id ON public.exit_survey_responses USING btree (form_id);


--
-- Name: exit_survey_responses_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX exit_survey_responses_guild_id ON public.exit_survey_responses USING btree (guild_id);


--
-- Name: experiment_exposures_experiment_exposed_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX experiment_exposures_experiment_exposed_at ON public.experiment_exposures USING btree (experiment_key, exposed_at);


--
-- Name: experiment_exposures_exposed_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX experiment_exposures_exposed_at ON public.experiment_exposures USING btree (exposed_at);


--
-- Name: experiments_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX experiments_name ON public.experiments USING btree (name);


--
-- Name: first_response_time_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX first_response_time_guild_id ON public.first_response_time USING btree (guild_id);


--
-- Name: form_input_api_config_form_input_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX form_input_api_config_form_input_id ON public.form_input_api_config USING btree (form_input_id);


--
-- Name: form_input_api_headers_api_config_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX form_input_api_headers_api_config_id ON public.form_input_api_headers USING btree (api_config_id);


--
-- Name: form_input_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX form_input_form_id ON public.form_input USING btree (form_id);


--
-- Name: form_input_option_form_input_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX form_input_option_form_input_id ON public.form_input_option USING btree (form_input_id);


--
-- Name: forms_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX forms_guild_id ON public.forms USING btree (guild_id);


--
-- Name: gallery_listing_tags_tag_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listing_tags_tag_idx ON public.gallery_listing_tags USING btree (tag);


--
-- Name: gallery_listings_category_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_category_idx ON public.gallery_listings USING btree (category);


--
-- Name: gallery_listings_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_created_at_idx ON public.gallery_listings USING btree (created_at DESC);


--
-- Name: gallery_listings_featured_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_featured_idx ON public.gallery_listings USING btree (featured) WHERE (featured = true);


--
-- Name: gallery_listings_import_count_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_import_count_idx ON public.gallery_listings USING btree (import_count DESC);


--
-- Name: gallery_listings_listing_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_listing_type_idx ON public.gallery_listings USING btree (listing_type);


--
-- Name: gallery_listings_source_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_source_guild_id_idx ON public.gallery_listings USING btree (source_guild_id);


--
-- Name: gallery_listings_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_status_idx ON public.gallery_listings USING btree (status);


--
-- Name: gallery_listings_submitter_user_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gallery_listings_submitter_user_id_idx ON public.gallery_listings USING btree (submitter_user_id);


--
-- Name: gdpr_exports_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gdpr_exports_expires_at ON public.gdpr_exports USING btree (expires_at);


--
-- Name: gdpr_exports_requester_type_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gdpr_exports_requester_type_created_at ON public.gdpr_exports USING btree (requester_id, type, created_at DESC);


--
-- Name: gdpr_logs_requester_request_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gdpr_logs_requester_request_date ON public.gdpr_logs USING btree (requester, request_date DESC);


--
-- Name: idx_affiliate_codes_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_affiliate_codes_status ON public.affiliate_codes USING btree (status);


--
-- Name: idx_affiliate_codes_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_affiliate_codes_user_id ON public.affiliate_codes USING btree (user_id);


--
-- Name: idx_affiliate_referrals_affiliate_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_affiliate_referrals_affiliate_user_id ON public.affiliate_referrals USING btree (affiliate_user_id);


--
-- Name: idx_affiliate_referrals_redeemable_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_affiliate_referrals_redeemable_at ON public.affiliate_referrals USING btree (redeemable_at);


--
-- Name: idx_affiliate_referrals_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_affiliate_referrals_status ON public.affiliate_referrals USING btree (status);


--
-- Name: idx_notifications_user_id_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_id_created ON public.notifications USING btree (user_id, created_at DESC);


--
-- Name: idx_notifications_user_id_read; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_id_read ON public.notifications USING btree (user_id, read);


--
-- Name: kb_article_feedback_article_user_uindex; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX kb_article_feedback_article_user_uindex ON public.kb_article_feedback USING btree (article_id, user_id);


--
-- Name: kb_article_feedback_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kb_article_feedback_guild_id_idx ON public.kb_article_feedback USING btree (guild_id);


--
-- Name: kb_articles_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kb_articles_guild_id_idx ON public.kb_articles USING btree (guild_id);


--
-- Name: kb_articles_keywords_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kb_articles_keywords_idx ON public.kb_articles USING gin (keywords);


--
-- Name: kb_articles_search_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kb_articles_search_idx ON public.kb_articles USING gin (search_vector);


--
-- Name: kb_categories_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kb_categories_guild_id_idx ON public.kb_categories USING btree (guild_id);


--
-- Name: multi_panel_targets_multi_panel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX multi_panel_targets_multi_panel_id ON public.multi_panel_targets USING btree (multi_panel_id);


--
-- Name: multi_panels_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX multi_panels_guild_id ON public.multi_panels USING btree (guild_id);


--
-- Name: multi_panels_message_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX multi_panels_message_id ON public.multi_panels USING btree (message_id);


--
-- Name: mv_admin_config_patterns_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX mv_admin_config_patterns_idx ON public.mv_admin_config_patterns USING btree (setting, value);


--
-- Name: mv_admin_feature_adoption_feature; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX mv_admin_feature_adoption_feature ON public.mv_admin_feature_adoption USING btree (feature);


--
-- Name: mv_admin_tickets_per_day_date; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX mv_admin_tickets_per_day_date ON public.mv_admin_tickets_per_day USING btree (date);


--
-- Name: panel_access_control_rules_panel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panel_access_control_rules_panel_id ON public.panel_access_control_rules USING btree (panel_id);


--
-- Name: panel_role_mentions_panel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panel_role_mentions_panel_id ON public.panel_role_mentions USING btree (panel_id);


--
-- Name: panel_support_hours_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panel_support_hours_enabled ON public.panel_support_hours USING btree (panel_id, enabled);


--
-- Name: panel_support_hours_panel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panel_support_hours_panel_id ON public.panel_support_hours USING btree (panel_id);


--
-- Name: panel_teams_panel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panel_teams_panel_id ON public.panel_teams USING btree (panel_id);


--
-- Name: panels_custom_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panels_custom_id ON public.panels USING btree (custom_id);


--
-- Name: panels_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panels_form_id ON public.panels USING btree (form_id);


--
-- Name: panels_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panels_guild_id ON public.panels USING btree (guild_id);


--
-- Name: panels_guild_id_form_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panels_guild_id_form_id ON public.panels USING btree (guild_id, form_id);


--
-- Name: panels_message_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX panels_message_id ON public.panels USING btree (message_id);


--
-- Name: participant_user_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX participant_user_id_idx ON public.participant USING btree (user_id);


--
-- Name: permissions_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX permissions_guild_id ON public.permissions USING btree (guild_id);


--
-- Name: polar_entitlements_entitlement_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX polar_entitlements_entitlement_id_idx ON public.polar_entitlements USING btree (entitlement_id);


--
-- Name: polar_entitlements_user_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX polar_entitlements_user_id_idx ON public.polar_entitlements USING btree (user_id);


--
-- Name: role_permissions_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX role_permissions_guild_id ON public.role_permissions USING btree (guild_id);


--
-- Name: tags_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tags_guild_id_idx ON public.tags USING btree (guild_id);


--
-- Name: ticket_labels_guild_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ticket_labels_guild_id_idx ON public.ticket_labels USING btree (guild_id);


--
-- Name: ticket_members_guild_ticket; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ticket_members_guild_ticket ON public.ticket_members USING btree (guild_id, ticket_id);


--
-- Name: ticket_members_user_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ticket_members_user_id_idx ON public.ticket_members USING btree (user_id);


--
-- Name: ticket_message_counts_guild_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ticket_message_counts_guild_id ON public.ticket_message_counts USING btree (guild_id);


--
-- Name: tickets_channel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tickets_channel_id ON public.tickets USING btree (channel_id);


--
-- Name: tickets_guild_id_open_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tickets_guild_id_open_time ON public.tickets USING btree (guild_id, open_time);


--
-- Name: tickets_panel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tickets_panel_id ON public.tickets USING btree (panel_id);


--
-- Name: tickets_user_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tickets_user_id_idx ON public.tickets USING btree (user_id);


--
-- Name: tkla_guild_label_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tkla_guild_label_idx ON public.ticket_label_assignments USING btree (guild_id, label_id);


--
-- Name: tkla_guild_ticket_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tkla_guild_ticket_idx ON public.ticket_label_assignments USING btree (guild_id, ticket_id);


--
-- Name: whitelabel_bot_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX whitelabel_bot_id ON public.whitelabel USING btree (bot_id);


--
-- Name: kb_articles kb_articles_search_vector_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER kb_articles_search_vector_trigger BEFORE INSERT OR UPDATE ON public.kb_articles FOR EACH ROW EXECUTE FUNCTION public.kb_articles_search_vector_update();


--
-- Name: affiliate_referrals affiliate_referrals_affiliate_code_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.affiliate_referrals
    ADD CONSTRAINT affiliate_referrals_affiliate_code_id_fkey FOREIGN KEY (affiliate_code_id) REFERENCES public.affiliate_codes(id);


--
-- Name: archive_dm_messages archive_dm_messages_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archive_dm_messages
    ADD CONSTRAINT archive_dm_messages_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id) ON DELETE CASCADE;


--
-- Name: archive_messages archive_messages_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.archive_messages
    ADD CONSTRAINT archive_messages_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id) ON DELETE CASCADE;


--
-- Name: auto_close_exclude auto_close_exclude_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auto_close_exclude
    ADD CONSTRAINT auto_close_exclude_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: category_update_queue category_update_queue_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.category_update_queue
    ADD CONSTRAINT category_update_queue_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id) ON DELETE CASCADE;


--
-- Name: close_reason close_reason_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.close_reason
    ADD CONSTRAINT close_reason_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: close_request close_request_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.close_request
    ADD CONSTRAINT close_request_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: custom_integration_guilds custom_integration_guilds_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_guilds
    ADD CONSTRAINT custom_integration_guilds_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.custom_integrations(id) ON DELETE CASCADE;


--
-- Name: custom_integration_headers custom_integration_headers_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_headers
    ADD CONSTRAINT custom_integration_headers_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.custom_integrations(id) ON DELETE CASCADE;


--
-- Name: custom_integration_placeholders custom_integration_placeholders_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_placeholders
    ADD CONSTRAINT custom_integration_placeholders_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.custom_integrations(id) ON DELETE CASCADE;


--
-- Name: custom_integration_secret_values custom_integration_secret_values_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secret_values
    ADD CONSTRAINT custom_integration_secret_values_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.custom_integrations(id) ON DELETE CASCADE;


--
-- Name: custom_integration_secret_values custom_integration_secret_values_integration_id_guild_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secret_values
    ADD CONSTRAINT custom_integration_secret_values_integration_id_guild_id_fkey FOREIGN KEY (integration_id, guild_id) REFERENCES public.custom_integration_guilds(integration_id, guild_id) ON DELETE CASCADE;


--
-- Name: custom_integration_secret_values custom_integration_secret_values_secret_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secret_values
    ADD CONSTRAINT custom_integration_secret_values_secret_id_fkey FOREIGN KEY (secret_id) REFERENCES public.custom_integration_secrets(id) ON DELETE CASCADE;


--
-- Name: custom_integration_secrets custom_integration_secrets_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_integration_secrets
    ADD CONSTRAINT custom_integration_secrets_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.custom_integrations(id) ON DELETE CASCADE;


--
-- Name: discord_entitlements discord_entitlements_entitlement_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discord_entitlements
    ADD CONSTRAINT discord_entitlements_entitlement_id_fkey FOREIGN KEY (entitlement_id) REFERENCES public.entitlements(id) ON DELETE CASCADE;


--
-- Name: discord_store_skus discord_store_skus_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discord_store_skus
    ADD CONSTRAINT discord_store_skus_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: embed_fields embed_fields_embed_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.embed_fields
    ADD CONSTRAINT embed_fields_embed_id_fkey FOREIGN KEY (embed_id) REFERENCES public.embeds(id) ON DELETE CASCADE;


--
-- Name: entitlements entitlements_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.entitlements
    ADD CONSTRAINT entitlements_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: exit_survey_responses exit_survey_responses_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exit_survey_responses
    ADD CONSTRAINT exit_survey_responses_form_id_fkey FOREIGN KEY (form_id) REFERENCES public.forms(form_id) ON DELETE CASCADE;


--
-- Name: exit_survey_responses exit_survey_responses_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exit_survey_responses
    ADD CONSTRAINT exit_survey_responses_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: exit_survey_responses exit_survey_responses_question_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exit_survey_responses
    ADD CONSTRAINT exit_survey_responses_question_id_fkey FOREIGN KEY (question_id) REFERENCES public.form_input(id) ON DELETE CASCADE;


--
-- Name: first_response_time first_response_time_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.first_response_time
    ADD CONSTRAINT first_response_time_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: form_input_api_config form_input_api_config_form_input_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_config
    ADD CONSTRAINT form_input_api_config_form_input_id_fkey FOREIGN KEY (form_input_id) REFERENCES public.form_input(id) ON DELETE CASCADE;


--
-- Name: form_input_api_headers form_input_api_headers_api_config_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_api_headers
    ADD CONSTRAINT form_input_api_headers_api_config_id_fkey FOREIGN KEY (api_config_id) REFERENCES public.form_input_api_config(id) ON DELETE CASCADE;


--
-- Name: form_input form_input_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input
    ADD CONSTRAINT form_input_form_id_fkey FOREIGN KEY (form_id) REFERENCES public.forms(form_id) ON DELETE CASCADE;


--
-- Name: form_input_option form_input_option_form_input_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_input_option
    ADD CONSTRAINT form_input_option_form_input_id_fkey FOREIGN KEY (form_input_id) REFERENCES public.form_input(id) ON DELETE CASCADE;


--
-- Name: gallery_listing_tags gallery_listing_tags_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gallery_listing_tags
    ADD CONSTRAINT gallery_listing_tags_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.gallery_listings(id) ON DELETE CASCADE;


--
-- Name: gdpr_exports gdpr_exports_gdpr_log_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gdpr_exports
    ADD CONSTRAINT gdpr_exports_gdpr_log_id_fkey FOREIGN KEY (gdpr_log_id) REFERENCES public.gdpr_logs(id);


--
-- Name: kb_article_feedback kb_article_feedback_article_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kb_article_feedback
    ADD CONSTRAINT kb_article_feedback_article_id_fkey FOREIGN KEY (article_id) REFERENCES public.kb_articles(id) ON DELETE CASCADE;


--
-- Name: legacy_premium_entitlement_guilds legacy_premium_entitlement_guilds_entitlement_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legacy_premium_entitlement_guilds
    ADD CONSTRAINT legacy_premium_entitlement_guilds_entitlement_id_fkey FOREIGN KEY (entitlement_id) REFERENCES public.entitlements(id);


--
-- Name: legacy_premium_entitlement_guilds legacy_premium_entitlement_guilds_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legacy_premium_entitlement_guilds
    ADD CONSTRAINT legacy_premium_entitlement_guilds_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.legacy_premium_entitlements(user_id);


--
-- Name: legacy_premium_entitlements legacy_premium_entitlements_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legacy_premium_entitlements
    ADD CONSTRAINT legacy_premium_entitlements_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: multi_panel_targets multi_panel_targets_multi_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_panel_targets
    ADD CONSTRAINT multi_panel_targets_multi_panel_id_fkey FOREIGN KEY (multi_panel_id) REFERENCES public.multi_panels(id) ON DELETE CASCADE;


--
-- Name: multi_panel_targets multi_panel_targets_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_panel_targets
    ADD CONSTRAINT multi_panel_targets_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON DELETE CASCADE;


--
-- Name: multi_server_skus multi_server_skus_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_server_skus
    ADD CONSTRAINT multi_server_skus_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: panel_access_control_rules panel_access_control_rules_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_access_control_rules
    ADD CONSTRAINT panel_access_control_rules_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panel_auto_close panel_auto_close_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_auto_close
    ADD CONSTRAINT panel_auto_close_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON DELETE CASCADE;


--
-- Name: panel_close_reasons panel_close_reasons_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_close_reasons
    ADD CONSTRAINT panel_close_reasons_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panel_here_mentions panel_here_mentions_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_here_mentions
    ADD CONSTRAINT panel_here_mentions_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panel_role_mentions panel_role_mentions_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_role_mentions
    ADD CONSTRAINT panel_role_mentions_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panel_support_hours panel_support_hours_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_support_hours
    ADD CONSTRAINT panel_support_hours_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON DELETE CASCADE;


--
-- Name: panel_support_hours_settings panel_support_hours_settings_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_support_hours_settings
    ADD CONSTRAINT panel_support_hours_settings_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON DELETE CASCADE;


--
-- Name: panel_teams panel_teams_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_teams
    ADD CONSTRAINT panel_teams_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panel_teams panel_teams_team_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_teams
    ADD CONSTRAINT panel_teams_team_id_fkey FOREIGN KEY (team_id) REFERENCES public.support_team(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panel_user_mentions panel_user_mentions_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panel_user_mentions
    ADD CONSTRAINT panel_user_mentions_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: panels panels_exit_survey_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panels
    ADD CONSTRAINT panels_exit_survey_form_id_fkey FOREIGN KEY (exit_survey_form_id) REFERENCES public.forms(form_id);


--
-- Name: panels panels_form_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panels
    ADD CONSTRAINT panels_form_id_fkey FOREIGN KEY (form_id) REFERENCES public.forms(form_id);


--
-- Name: panels panels_welcome_message_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.panels
    ADD CONSTRAINT panels_welcome_message_fkey FOREIGN KEY (welcome_message) REFERENCES public.embeds(id) ON DELETE SET NULL;


--
-- Name: participant participant_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.participant
    ADD CONSTRAINT participant_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: patreon_entitlements patreon_entitlements_entitlement_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patreon_entitlements
    ADD CONSTRAINT patreon_entitlements_entitlement_id_fkey FOREIGN KEY (entitlement_id) REFERENCES public.entitlements(id);


--
-- Name: patreon_entitlements patreon_entitlements_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patreon_entitlements
    ADD CONSTRAINT patreon_entitlements_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.legacy_premium_entitlements(user_id);


--
-- Name: polar_entitlements polar_entitlements_entitlement_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.polar_entitlements
    ADD CONSTRAINT polar_entitlements_entitlement_id_fkey FOREIGN KEY (entitlement_id) REFERENCES public.entitlements(id) ON DELETE CASCADE;


--
-- Name: polar_products polar_products_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.polar_products
    ADD CONSTRAINT polar_products_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: premium_keys premium_keys_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.premium_keys
    ADD CONSTRAINT premium_keys_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: service_ratings service_ratings_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_ratings
    ADD CONSTRAINT service_ratings_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: settings settings_context_menu_panel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT settings_context_menu_panel_fkey FOREIGN KEY (context_menu_panel) REFERENCES public.panels(panel_id) ON DELETE SET NULL;


--
-- Name: subscription_skus subscription_skus_sku_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.subscription_skus
    ADD CONSTRAINT subscription_skus_sku_id_fkey FOREIGN KEY (sku_id) REFERENCES public.skus(id);


--
-- Name: support_team_members support_team_members_team_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team_members
    ADD CONSTRAINT support_team_members_team_id_fkey FOREIGN KEY (team_id) REFERENCES public.support_team(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: support_team_permissions support_team_permissions_team_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team_permissions
    ADD CONSTRAINT support_team_permissions_team_id_fkey FOREIGN KEY (team_id) REFERENCES public.support_team(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: support_team_roles support_team_roles_team_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_team_roles
    ADD CONSTRAINT support_team_roles_team_id_fkey FOREIGN KEY (team_id) REFERENCES public.support_team(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: ticket_claims ticket_claims_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_claims
    ADD CONSTRAINT ticket_claims_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: ticket_label_assignments ticket_label_assignments_guild_id_label_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_label_assignments
    ADD CONSTRAINT ticket_label_assignments_guild_id_label_id_fkey FOREIGN KEY (guild_id, label_id) REFERENCES public.ticket_labels(guild_id, label_id) ON DELETE CASCADE;


--
-- Name: ticket_label_assignments ticket_label_assignments_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_label_assignments
    ADD CONSTRAINT ticket_label_assignments_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id) ON DELETE CASCADE;


--
-- Name: ticket_last_message ticket_last_message_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_last_message
    ADD CONSTRAINT ticket_last_message_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: ticket_members ticket_members_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_members
    ADD CONSTRAINT ticket_members_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: ticket_message_counts ticket_message_counts_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_message_counts
    ADD CONSTRAINT ticket_message_counts_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: tickets tickets_panel_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT tickets_panel_id_fkey FOREIGN KEY (panel_id) REFERENCES public.panels(panel_id) ON UPDATE CASCADE ON DELETE SET NULL;


--
-- Name: user_guilds user_guilds_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_guilds
    ADD CONSTRAINT user_guilds_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.dashboard_users(user_id) ON DELETE CASCADE;


--
-- Name: webhooks webhooks_guild_id_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_guild_id_ticket_id_fkey FOREIGN KEY (guild_id, ticket_id) REFERENCES public.tickets(guild_id, id);


--
-- Name: whitelabel_guilds whitelabel_guilds_bot_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_guilds
    ADD CONSTRAINT whitelabel_guilds_bot_id_fkey FOREIGN KEY (bot_id) REFERENCES public.whitelabel(bot_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: whitelabel_statuses whitelabel_statuses_bot_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whitelabel_statuses
    ADD CONSTRAINT whitelabel_statuses_bot_id_fkey FOREIGN KEY (bot_id) REFERENCES public.whitelabel(bot_id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict PnnUkzXQbDVGg0MR7Nn5T1oog4OxcMEdh17dQVY1v8s4BqXIUC8geAr9oFpaRnH

