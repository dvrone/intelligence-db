-- SSS-DB schema v1. Every connection must run: PRAGMA foreign_keys=ON;

PRAGMA foreign_keys=ON;

PRAGMA journal_mode=WAL;

PRAGMA secure_delete=ON;

BEGIN;

CREATE TABLE schema_migrations (
    version INTEGER PRIMARY KEY,
    applied_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT NOT NULL UNIQUE COLLATE NOCASE,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('admin','analyst','viewer')),
    can_view_sensitive INTEGER NOT NULL DEFAULT 0 CHECK (can_view_sensitive IN (0,1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE app_settings (
    key TEXT PRIMARY KEY,
    value TEXT
);

CREATE TABLE entities (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    entity_type TEXT NOT NULL CHECK (entity_type IN ('person','organization','location','digital_account')),
    description TEXT CHECK (description IS NULL OR length(trim(description))>0),
    archived_at TEXT,
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    UNIQUE (id, entity_type)
);

CREATE TABLE sources (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT CHECK (title IS NULL OR length(trim(title))>0),
    source_type TEXT CHECK (source_type IN ('website','news_article','public_document','social_media','official_publication','image','video','other')),
    url TEXT CHECK (url IS NULL OR length(trim(url))>0),
    publisher TEXT CHECK (publisher IS NULL OR length(trim(publisher))>0),
    author TEXT CHECK (author IS NULL OR length(trim(author))>0),
    publication_date TEXT CHECK (publication_date IS NULL OR publication_date GLOB '[0-9][0-9][0-9][0-9]' OR publication_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR publication_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    access_date TEXT CHECK (access_date IS NULL OR access_date GLOB '[0-9][0-9][0-9][0-9]' OR access_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR access_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    reliability_rating TEXT CHECK (reliability_rating IN ('A','B','C','D','E','F')),
    description TEXT CHECK (description IS NULL OR length(trim(description))>0),
    derived_from_source_id INTEGER REFERENCES sources(id) ON DELETE RESTRICT,
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE evidence (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    original_filename TEXT NOT NULL,
    stored_path TEXT NOT NULL UNIQUE,
    mime_type TEXT,
    file_size INTEGER NOT NULL CHECK (file_size>=0),
    sha256 TEXT NOT NULL CHECK (length(sha256)=64 AND sha256 NOT GLOB '*[^0-9a-f]*'),
    imported_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    description TEXT CHECK (description IS NULL OR length(trim(description))>0),
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT
);

CREATE TABLE persons (
    id INTEGER PRIMARY KEY,
    entity_type TEXT NOT NULL DEFAULT 'person' CHECK (entity_type='person'),
    first_name TEXT CHECK (first_name IS NULL OR length(trim(first_name))>0),
    last_name TEXT CHECK (last_name IS NULL OR length(trim(last_name))>0),
    middle_name TEXT CHECK (middle_name IS NULL OR length(trim(middle_name))>0),
    full_name TEXT CHECK (full_name IS NULL OR length(trim(full_name))>0),
    birth_date TEXT CHECK (birth_date IS NULL OR birth_date GLOB '[0-9][0-9][0-9][0-9]' OR birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    approx_age_min INTEGER CHECK (approx_age_min BETWEEN 0 AND 130),
    approx_age_max INTEGER CHECK (approx_age_max BETWEEN 0 AND 130),
    age_as_of TEXT CHECK (age_as_of IS NULL OR age_as_of GLOB '[0-9][0-9][0-9][0-9]' OR age_as_of GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR age_as_of GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    gender TEXT CHECK (gender IS NULL OR length(trim(gender))>0),
    nationality TEXT CHECK (nationality IS NULL OR length(trim(nationality))>0),
    country TEXT CHECK (country IS NULL OR length(trim(country))>0),
    region TEXT CHECK (region IS NULL OR length(trim(region))>0),
    city TEXT CHECK (city IS NULL OR length(trim(city))>0),
    address TEXT CHECK (address IS NULL OR length(trim(address))>0),
    occupation TEXT CHECK (occupation IS NULL OR length(trim(occupation))>0),
    biography TEXT CHECK (biography IS NULL OR length(trim(biography))>0),
    photo_evidence_id INTEGER REFERENCES evidence(id) ON DELETE RESTRICT,
    CHECK (approx_age_min IS NULL OR approx_age_max IS NULL OR approx_age_min<=approx_age_max),
    FOREIGN KEY (id, entity_type) REFERENCES entities(id, entity_type) ON DELETE CASCADE
);

CREATE TABLE organizations (
    id INTEGER PRIMARY KEY,
    entity_type TEXT NOT NULL DEFAULT 'organization' CHECK (entity_type='organization'),
    name TEXT CHECK (name IS NULL OR length(trim(name))>0),
    alternative_name TEXT CHECK (alternative_name IS NULL OR length(trim(alternative_name))>0),
    organization_type TEXT CHECK (organization_type IS NULL OR length(trim(organization_type))>0),
    registration_number TEXT CHECK (registration_number IS NULL OR length(trim(registration_number))>0),
    country TEXT CHECK (country IS NULL OR length(trim(country))>0),
    region TEXT CHECK (region IS NULL OR length(trim(region))>0),
    city TEXT CHECK (city IS NULL OR length(trim(city))>0),
    address TEXT CHECK (address IS NULL OR length(trim(address))>0),
    website TEXT CHECK (website IS NULL OR length(trim(website))>0),
    FOREIGN KEY (id, entity_type) REFERENCES entities(id, entity_type) ON DELETE CASCADE
);

CREATE TABLE locations (
    id INTEGER PRIMARY KEY,
    entity_type TEXT NOT NULL DEFAULT 'location' CHECK (entity_type='location'),
    name TEXT CHECK (name IS NULL OR length(trim(name))>0),
    location_type TEXT CHECK (location_type IS NULL OR length(trim(location_type))>0),
    country TEXT CHECK (country IS NULL OR length(trim(country))>0),
    region TEXT CHECK (region IS NULL OR length(trim(region))>0),
    city TEXT CHECK (city IS NULL OR length(trim(city))>0),
    address TEXT CHECK (address IS NULL OR length(trim(address))>0),
    latitude REAL CHECK (latitude BETWEEN -90 AND 90),
    longitude REAL CHECK (longitude BETWEEN -180 AND 180),
    CHECK ((latitude IS NULL)=(longitude IS NULL)),
    FOREIGN KEY (id, entity_type) REFERENCES entities(id, entity_type) ON DELETE CASCADE
);

CREATE TABLE digital_accounts (
    id INTEGER PRIMARY KEY,
    entity_type TEXT NOT NULL DEFAULT 'digital_account' CHECK (entity_type='digital_account'),
    platform TEXT CHECK (platform IS NULL OR length(trim(platform))>0),
    username TEXT CHECK (username IS NULL OR length(trim(username))>0),
    display_name TEXT CHECK (display_name IS NULL OR length(trim(display_name))>0),
    account_id TEXT CHECK (account_id IS NULL OR length(trim(account_id))>0),
    profile_url TEXT CHECK (profile_url IS NULL OR length(trim(profile_url))>0),
    FOREIGN KEY (id, entity_type) REFERENCES entities(id, entity_type) ON DELETE CASCADE
);

CREATE TABLE aliases (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE CASCADE,
    alias TEXT NOT NULL CHECK (length(trim(alias))>0),
    alias_type TEXT CHECK (alias_type IN ('nickname','pseudonym','spelling','previous_name','online')),
    source_id INTEGER REFERENCES sources(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE identifiers (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE CASCADE,
    identifier_type TEXT NOT NULL CHECK (identifier_type IN ('email','phone','social_id','domain','other')),
    value TEXT NOT NULL CHECK (length(trim(value))>0),
    normalized_value TEXT CHECK (normalized_value IS NULL OR length(trim(normalized_value))>0),
    notes TEXT CHECK (notes IS NULL OR length(trim(notes))>0),
    is_sensitive INTEGER NOT NULL DEFAULT 1 CHECK (is_sensitive IN (0,1)),
    source_id INTEGER REFERENCES sources(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE observations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT CHECK (title IS NULL OR length(trim(title))>0),
    content TEXT CHECK (content IS NULL OR length(trim(content))>0),
    observation_type TEXT CHECK (observation_type IS NULL OR length(trim(observation_type))>0),
    assertion_type TEXT NOT NULL DEFAULT 'reported_claim' CHECK (assertion_type IN ('direct_observation','reported_claim','allegation','hypothesis')),
    confidence_level TEXT CHECK (confidence_level IN ('low','moderate','high')),
    verification_status TEXT NOT NULL DEFAULT 'unverified' CHECK (verification_status IN ('unverified','partially_verified','confirmed','disputed','refuted','retracted')),
    observed_at TEXT CHECK (observed_at IS NULL OR observed_at GLOB '[0-9][0-9][0-9][0-9]' OR observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    notes TEXT CHECK (notes IS NULL OR length(trim(notes))>0),
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    CHECK (verification_status<>'confirmed' OR assertion_type IN ('direct_observation','reported_claim'))
);

CREATE TABLE connections (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    source_entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE RESTRICT,
    target_entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE RESTRICT,
    relationship_type TEXT NOT NULL CHECK (length(trim(relationship_type))>0),
    is_directed INTEGER NOT NULL DEFAULT 1 CHECK (is_directed IN (0,1)),
    description TEXT CHECK (description IS NULL OR length(trim(description))>0),
    confidence_level TEXT CHECK (confidence_level IN ('low','moderate','high')),
    verification_status TEXT NOT NULL DEFAULT 'unverified' CHECK (verification_status IN ('unverified','partially_verified','confirmed','disputed','refuted','retracted')),
    valid_from TEXT CHECK (valid_from IS NULL OR valid_from GLOB '[0-9][0-9][0-9][0-9]' OR valid_from GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR valid_from GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    valid_to TEXT CHECK (valid_to IS NULL OR valid_to GLOB '[0-9][0-9][0-9][0-9]' OR valid_to GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR valid_to GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    CHECK (source_entity_id<>target_entity_id)
);

CREATE TABLE cases (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    case_number TEXT NOT NULL UNIQUE,
    title TEXT CHECK (title IS NULL OR length(trim(title))>0),
    description TEXT CHECK (description IS NULL OR length(trim(description))>0),
    category TEXT CHECK (category IS NULL OR length(trim(category))>0),
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open','on_hold','closed','archived')),
    priority TEXT CHECK (priority IN ('low','medium','high','critical')),
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE case_notes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    body TEXT NOT NULL,
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE timeline_events (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    title TEXT CHECK (title IS NULL OR length(trim(title))>0),
    description TEXT CHECK (description IS NULL OR length(trim(description))>0),
    event_date TEXT CHECK (event_date IS NULL OR event_date GLOB '[0-9][0-9][0-9][0-9]' OR event_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR event_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    end_date TEXT CHECK (end_date IS NULL OR end_date GLOB '[0-9][0-9][0-9][0-9]' OR end_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]' OR end_date GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]*'),
    is_approximate INTEGER NOT NULL DEFAULT 0 CHECK (is_approximate IN (0,1)),
    confidence_level TEXT CHECK (confidence_level IN ('low','moderate','high')),
    verification_status TEXT NOT NULL DEFAULT 'unverified' CHECK (verification_status IN ('unverified','partially_verified','confirmed','disputed','refuted','retracted')),
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE observation_sources (
    observation_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE CASCADE,
    source_id INTEGER NOT NULL REFERENCES sources(id) ON DELETE RESTRICT,
    stance TEXT NOT NULL DEFAULT 'supports' CHECK (stance IN ('supports','contradicts','mentions')),
    locator TEXT,
    PRIMARY KEY (observation_id,source_id)
) WITHOUT ROWID;

CREATE INDEX ix_observation_sources_source_id ON observation_sources(source_id);

CREATE TABLE connection_sources (
    connection_id INTEGER NOT NULL REFERENCES connections(id) ON DELETE CASCADE,
    source_id INTEGER NOT NULL REFERENCES sources(id) ON DELETE RESTRICT,
    stance TEXT NOT NULL DEFAULT 'supports' CHECK (stance IN ('supports','contradicts','mentions')),
    locator TEXT,
    PRIMARY KEY (connection_id,source_id)
) WITHOUT ROWID;

CREATE INDEX ix_connection_sources_source_id ON connection_sources(source_id);

CREATE TABLE timeline_event_sources (
    event_id INTEGER NOT NULL REFERENCES timeline_events(id) ON DELETE CASCADE,
    source_id INTEGER NOT NULL REFERENCES sources(id) ON DELETE RESTRICT,
    stance TEXT NOT NULL DEFAULT 'supports' CHECK (stance IN ('supports','contradicts','mentions')),
    locator TEXT,
    PRIMARY KEY (event_id,source_id)
) WITHOUT ROWID;

CREATE INDEX ix_timeline_event_sources_source_id ON timeline_event_sources(source_id);

CREATE TABLE observation_entities (
    observation_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE CASCADE,
    entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE RESTRICT,
    role TEXT,
    PRIMARY KEY (observation_id,entity_id)
) WITHOUT ROWID;

CREATE INDEX ix_observation_entities_entity_id ON observation_entities(entity_id);

CREATE TABLE observation_evidence (
    observation_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE CASCADE,
    evidence_id INTEGER NOT NULL REFERENCES evidence(id) ON DELETE RESTRICT,
    PRIMARY KEY (observation_id,evidence_id)
) WITHOUT ROWID;

CREATE INDEX ix_observation_evidence_evidence_id ON observation_evidence(evidence_id);

CREATE TABLE connection_observations (
    connection_id INTEGER NOT NULL REFERENCES connections(id) ON DELETE CASCADE,
    observation_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE RESTRICT,
    PRIMARY KEY (connection_id,observation_id)
) WITHOUT ROWID;

CREATE INDEX ix_connection_observations_observation_id ON connection_observations(observation_id);

CREATE TABLE evidence_sources (
    evidence_id INTEGER NOT NULL REFERENCES evidence(id) ON DELETE CASCADE,
    source_id INTEGER NOT NULL REFERENCES sources(id) ON DELETE RESTRICT,
    PRIMARY KEY (evidence_id,source_id)
) WITHOUT ROWID;

CREATE INDEX ix_evidence_sources_source_id ON evidence_sources(source_id);

CREATE TABLE evidence_entities (
    evidence_id INTEGER NOT NULL REFERENCES evidence(id) ON DELETE CASCADE,
    entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE RESTRICT,
    PRIMARY KEY (evidence_id,entity_id)
) WITHOUT ROWID;

CREATE INDEX ix_evidence_entities_entity_id ON evidence_entities(entity_id);

CREATE TABLE timeline_event_entities (
    event_id INTEGER NOT NULL REFERENCES timeline_events(id) ON DELETE CASCADE,
    entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE RESTRICT,
    PRIMARY KEY (event_id,entity_id)
) WITHOUT ROWID;

CREATE INDEX ix_timeline_event_entities_entity_id ON timeline_event_entities(entity_id);

CREATE TABLE case_entities (
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    entity_id INTEGER NOT NULL REFERENCES entities(id) ON DELETE RESTRICT,
    role TEXT,
    PRIMARY KEY (case_id,entity_id)
) WITHOUT ROWID;

CREATE INDEX ix_case_entities_entity_id ON case_entities(entity_id);

CREATE TABLE case_observations (
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    observation_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE RESTRICT,
    PRIMARY KEY (case_id,observation_id)
) WITHOUT ROWID;

CREATE INDEX ix_case_observations_observation_id ON case_observations(observation_id);

CREATE TABLE case_sources (
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    source_id INTEGER NOT NULL REFERENCES sources(id) ON DELETE RESTRICT,
    PRIMARY KEY (case_id,source_id)
) WITHOUT ROWID;

CREATE INDEX ix_case_sources_source_id ON case_sources(source_id);

CREATE TABLE case_evidence (
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    evidence_id INTEGER NOT NULL REFERENCES evidence(id) ON DELETE RESTRICT,
    PRIMARY KEY (case_id,evidence_id)
) WITHOUT ROWID;

CREATE INDEX ix_case_evidence_evidence_id ON case_evidence(evidence_id);

CREATE TABLE case_connections (
    case_id INTEGER NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    connection_id INTEGER NOT NULL REFERENCES connections(id) ON DELETE RESTRICT,
    PRIMARY KEY (case_id,connection_id)
) WITHOUT ROWID;

CREATE INDEX ix_case_connections_connection_id ON case_connections(connection_id);

CREATE TABLE observation_relations (
    from_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE RESTRICT,
    to_id INTEGER NOT NULL REFERENCES observations(id) ON DELETE RESTRICT,
    relation TEXT NOT NULL CHECK (relation IN ('contradicts','corroborates','duplicates','supersedes')),
    rationale TEXT CHECK (rationale IS NULL OR length(trim(rationale))>0),
    created_by INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    PRIMARY KEY (from_id,to_id,relation),
    CHECK (from_id<>to_id)
);

CREATE TABLE audit_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    occurred_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    user_id INTEGER REFERENCES users(id) ON DELETE RESTRICT,
    action TEXT NOT NULL,
    object_type TEXT,
    object_id INTEGER,
    details_json TEXT CHECK (details_json IS NULL OR json_valid(details_json)),
    prev_hash TEXT,
    entry_hash TEXT NOT NULL
);

CREATE INDEX ix_entities_0 ON entities(entity_type);

CREATE INDEX ix_entities_1 ON entities(archived_at);

CREATE INDEX ix_persons_0 ON persons(last_name);

CREATE INDEX ix_persons_1 ON persons(first_name);

CREATE INDEX ix_persons_2 ON persons(full_name);

CREATE INDEX ix_persons_3 ON persons(birth_date);

CREATE INDEX ix_organizations_0 ON organizations(name);

CREATE INDEX ix_organizations_1 ON organizations(registration_number);

CREATE INDEX ix_locations_0 ON locations(country,city);

CREATE INDEX ix_digital_accounts_0 ON digital_accounts(platform,username);

CREATE INDEX ix_aliases_0 ON aliases(entity_id);

CREATE INDEX ix_aliases_1 ON aliases(alias COLLATE NOCASE);

CREATE INDEX ix_identifiers_0 ON identifiers(entity_id);

CREATE INDEX ix_identifiers_1 ON identifiers(identifier_type,normalized_value);

CREATE INDEX ix_sources_0 ON sources(url);

CREATE INDEX ix_sources_1 ON sources(derived_from_source_id);

CREATE INDEX ix_evidence_0 ON evidence(sha256);

CREATE INDEX ix_observations_0 ON observations(verification_status);

CREATE INDEX ix_observations_1 ON observations(observed_at);

CREATE INDEX ix_observation_relations_0 ON observation_relations(to_id);

CREATE INDEX ix_connections_0 ON connections(source_entity_id);

CREATE INDEX ix_connections_1 ON connections(target_entity_id);

CREATE INDEX ix_cases_0 ON cases(status);

CREATE INDEX ix_case_notes_0 ON case_notes(case_id);

CREATE INDEX ix_timeline_events_0 ON timeline_events(case_id,event_date);

CREATE INDEX ix_audit_logs_0 ON audit_logs(object_type,object_id);

CREATE INDEX ix_audit_logs_1 ON audit_logs(occurred_at);

CREATE TRIGGER users_touch AFTER UPDATE ON users BEGIN
    UPDATE users SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER entities_touch AFTER UPDATE ON entities BEGIN
    UPDATE entities SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER sources_touch AFTER UPDATE ON sources BEGIN
    UPDATE sources SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER aliases_touch AFTER UPDATE ON aliases BEGIN
    UPDATE aliases SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER identifiers_touch AFTER UPDATE ON identifiers BEGIN
    UPDATE identifiers SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER observations_touch AFTER UPDATE ON observations BEGIN
    UPDATE observations SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER connections_touch AFTER UPDATE ON connections BEGIN
    UPDATE connections SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER cases_touch AFTER UPDATE ON cases BEGIN
    UPDATE cases SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER case_notes_touch AFTER UPDATE ON case_notes BEGIN
    UPDATE case_notes SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER timeline_events_touch AFTER UPDATE ON timeline_events BEGIN
    UPDATE timeline_events SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER persons_touch AFTER UPDATE ON persons BEGIN
    UPDATE entities SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER organizations_touch AFTER UPDATE ON organizations BEGIN
    UPDATE entities SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER locations_touch AFTER UPDATE ON locations BEGIN
    UPDATE entities SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER digital_accounts_touch AFTER UPDATE ON digital_accounts BEGIN
    UPDATE entities SET updated_at=(strftime('%Y-%m-%dT%H:%M:%fZ','now')) WHERE id=NEW.id;
END;

CREATE TRIGGER observations_immutable BEFORE UPDATE OF title,content,assertion_type,observed_at ON observations WHEN OLD.title IS NOT NEW.title OR OLD.content IS NOT NEW.content OR OLD.assertion_type IS NOT NEW.assertion_type OR OLD.observed_at IS NOT NEW.observed_at BEGIN
    SELECT RAISE(ABORT,'observation is immutable; add a superseding one');
END;

CREATE TRIGGER evidence_immutable BEFORE UPDATE OF original_filename,stored_path,file_size,sha256,imported_at ON evidence BEGIN
    SELECT RAISE(ABORT,'evidence file metadata is immutable');
END;

CREATE TRIGGER audit_no_update BEFORE UPDATE ON audit_logs BEGIN
    SELECT RAISE(ABORT,'audit log is append-only');
END;

CREATE TRIGGER audit_no_delete BEFORE DELETE ON audit_logs BEGIN
    SELECT RAISE(ABORT,'audit log is append-only');
END;

CREATE TRIGGER observations_confirm_ins BEFORE INSERT ON observations WHEN NEW.verification_status='confirmed' BEGIN
    SELECT RAISE(ABORT,'add a supporting source before confirming');
END;

CREATE TRIGGER observations_confirm_upd BEFORE UPDATE OF verification_status ON observations WHEN NEW.verification_status='confirmed' AND NOT EXISTS (SELECT 1 FROM observation_sources WHERE observation_id=NEW.id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'confirmed requires a supporting source');
END;

CREATE TRIGGER observation_sources_guard_delete AFTER DELETE ON observation_sources WHEN EXISTS (SELECT 1 FROM observations WHERE id=OLD.observation_id AND verification_status='confirmed') AND NOT EXISTS (SELECT 1 FROM observation_sources WHERE observation_id=OLD.observation_id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'record is confirmed; downgrade it first');
END;

CREATE TRIGGER observation_sources_guard_update AFTER UPDATE ON observation_sources WHEN EXISTS (SELECT 1 FROM observations WHERE id=OLD.observation_id AND verification_status='confirmed') AND NOT EXISTS (SELECT 1 FROM observation_sources WHERE observation_id=OLD.observation_id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'record is confirmed; downgrade it first');
END;

CREATE TRIGGER connections_confirm_ins BEFORE INSERT ON connections WHEN NEW.verification_status='confirmed' BEGIN
    SELECT RAISE(ABORT,'add a supporting source before confirming');
END;

CREATE TRIGGER connections_confirm_upd BEFORE UPDATE OF verification_status ON connections WHEN NEW.verification_status='confirmed' AND NOT EXISTS (SELECT 1 FROM connection_sources WHERE connection_id=NEW.id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'confirmed requires a supporting source');
END;

CREATE TRIGGER connection_sources_guard_delete AFTER DELETE ON connection_sources WHEN EXISTS (SELECT 1 FROM connections WHERE id=OLD.connection_id AND verification_status='confirmed') AND NOT EXISTS (SELECT 1 FROM connection_sources WHERE connection_id=OLD.connection_id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'record is confirmed; downgrade it first');
END;

CREATE TRIGGER connection_sources_guard_update AFTER UPDATE ON connection_sources WHEN EXISTS (SELECT 1 FROM connections WHERE id=OLD.connection_id AND verification_status='confirmed') AND NOT EXISTS (SELECT 1 FROM connection_sources WHERE connection_id=OLD.connection_id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'record is confirmed; downgrade it first');
END;

CREATE TRIGGER timeline_events_confirm_ins BEFORE INSERT ON timeline_events WHEN NEW.verification_status='confirmed' BEGIN
    SELECT RAISE(ABORT,'add a supporting source before confirming');
END;

CREATE TRIGGER timeline_events_confirm_upd BEFORE UPDATE OF verification_status ON timeline_events WHEN NEW.verification_status='confirmed' AND NOT EXISTS (SELECT 1 FROM timeline_event_sources WHERE event_id=NEW.id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'confirmed requires a supporting source');
END;

CREATE TRIGGER timeline_event_sources_guard_delete AFTER DELETE ON timeline_event_sources WHEN EXISTS (SELECT 1 FROM timeline_events WHERE id=OLD.event_id AND verification_status='confirmed') AND NOT EXISTS (SELECT 1 FROM timeline_event_sources WHERE event_id=OLD.event_id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'record is confirmed; downgrade it first');
END;

CREATE TRIGGER timeline_event_sources_guard_update AFTER UPDATE ON timeline_event_sources WHEN EXISTS (SELECT 1 FROM timeline_events WHERE id=OLD.event_id AND verification_status='confirmed') AND NOT EXISTS (SELECT 1 FROM timeline_event_sources WHERE event_id=OLD.event_id AND stance='supports') BEGIN
    SELECT RAISE(ABORT,'record is confirmed; downgrade it first');
END;

CREATE TABLE search_documents (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    object_type TEXT NOT NULL,
    object_id INTEGER NOT NULL,
    body TEXT NOT NULL,
    is_sensitive INTEGER NOT NULL DEFAULT 0,
    UNIQUE (object_type, object_id)
);

CREATE VIRTUAL TABLE search_fts USING fts5(body, content='search_documents', content_rowid='id', tokenize='trigram');

CREATE TRIGGER sd_ai AFTER INSERT ON search_documents BEGIN
    INSERT INTO search_fts(rowid,body) VALUES (NEW.id,NEW.body);
END;

CREATE TRIGGER sd_ad AFTER DELETE ON search_documents BEGIN
    INSERT INTO search_fts(search_fts,rowid,body) VALUES ('delete',OLD.id,OLD.body);
END;

CREATE TRIGGER sd_au AFTER UPDATE ON search_documents BEGIN
    INSERT INTO search_fts(search_fts,rowid,body) VALUES ('delete',OLD.id,OLD.body);
    INSERT INTO search_fts(rowid,body) VALUES (NEW.id,NEW.body);
END;

CREATE TRIGGER entities_fts_ai AFTER INSERT ON entities BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('entities',NEW.id,trim(coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER entities_fts_au AFTER UPDATE ON entities BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('entities',NEW.id,trim(coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER entities_fts_ad AFTER DELETE ON entities BEGIN
    DELETE FROM search_documents WHERE object_type='entities' AND object_id=OLD.id;
END;

CREATE TRIGGER persons_fts_ai AFTER INSERT ON persons BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('persons',NEW.id,trim(coalesce(NEW.first_name,'')||' '||coalesce(NEW.middle_name,'')||' '||coalesce(NEW.last_name,'')||' '||coalesce(NEW.full_name,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER persons_fts_au AFTER UPDATE ON persons BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('persons',NEW.id,trim(coalesce(NEW.first_name,'')||' '||coalesce(NEW.middle_name,'')||' '||coalesce(NEW.last_name,'')||' '||coalesce(NEW.full_name,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER persons_fts_ad AFTER DELETE ON persons BEGIN
    DELETE FROM search_documents WHERE object_type='persons' AND object_id=OLD.id;
END;

CREATE TRIGGER organizations_fts_ai AFTER INSERT ON organizations BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('organizations',NEW.id,trim(coalesce(NEW.name,'')||' '||coalesce(NEW.alternative_name,'')||' '||coalesce(NEW.registration_number,'')||' '||coalesce(NEW.website,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER organizations_fts_au AFTER UPDATE ON organizations BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('organizations',NEW.id,trim(coalesce(NEW.name,'')||' '||coalesce(NEW.alternative_name,'')||' '||coalesce(NEW.registration_number,'')||' '||coalesce(NEW.website,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER organizations_fts_ad AFTER DELETE ON organizations BEGIN
    DELETE FROM search_documents WHERE object_type='organizations' AND object_id=OLD.id;
END;

CREATE TRIGGER locations_fts_ai AFTER INSERT ON locations BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('locations',NEW.id,trim(coalesce(NEW.name,'')||' '||coalesce(NEW.address,'')||' '||coalesce(NEW.city,'')||' '||coalesce(NEW.region,'')||' '||coalesce(NEW.country,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER locations_fts_au AFTER UPDATE ON locations BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('locations',NEW.id,trim(coalesce(NEW.name,'')||' '||coalesce(NEW.address,'')||' '||coalesce(NEW.city,'')||' '||coalesce(NEW.region,'')||' '||coalesce(NEW.country,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER locations_fts_ad AFTER DELETE ON locations BEGIN
    DELETE FROM search_documents WHERE object_type='locations' AND object_id=OLD.id;
END;

CREATE TRIGGER digital_accounts_fts_ai AFTER INSERT ON digital_accounts BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('digital_accounts',NEW.id,trim(coalesce(NEW.platform,'')||' '||coalesce(NEW.username,'')||' '||coalesce(NEW.display_name,'')||' '||coalesce(NEW.account_id,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER digital_accounts_fts_au AFTER UPDATE ON digital_accounts BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('digital_accounts',NEW.id,trim(coalesce(NEW.platform,'')||' '||coalesce(NEW.username,'')||' '||coalesce(NEW.display_name,'')||' '||coalesce(NEW.account_id,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER digital_accounts_fts_ad AFTER DELETE ON digital_accounts BEGIN
    DELETE FROM search_documents WHERE object_type='digital_accounts' AND object_id=OLD.id;
END;

CREATE TRIGGER aliases_fts_ai AFTER INSERT ON aliases BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('aliases',NEW.id,trim(coalesce(NEW.alias,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER aliases_fts_au AFTER UPDATE ON aliases BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('aliases',NEW.id,trim(coalesce(NEW.alias,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER aliases_fts_ad AFTER DELETE ON aliases BEGIN
    DELETE FROM search_documents WHERE object_type='aliases' AND object_id=OLD.id;
END;

CREATE TRIGGER identifiers_fts_ai AFTER INSERT ON identifiers BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('identifiers',NEW.id,trim(coalesce(NEW.value,'')||' '||coalesce(NEW.normalized_value,'')),NEW.is_sensitive)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER identifiers_fts_au AFTER UPDATE ON identifiers BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('identifiers',NEW.id,trim(coalesce(NEW.value,'')||' '||coalesce(NEW.normalized_value,'')),NEW.is_sensitive)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER identifiers_fts_ad AFTER DELETE ON identifiers BEGIN
    DELETE FROM search_documents WHERE object_type='identifiers' AND object_id=OLD.id;
END;

CREATE TRIGGER sources_fts_ai AFTER INSERT ON sources BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('sources',NEW.id,trim(coalesce(NEW.title,'')||' '||coalesce(NEW.publisher,'')||' '||coalesce(NEW.author,'')||' '||coalesce(NEW.url,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER sources_fts_au AFTER UPDATE ON sources BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('sources',NEW.id,trim(coalesce(NEW.title,'')||' '||coalesce(NEW.publisher,'')||' '||coalesce(NEW.author,'')||' '||coalesce(NEW.url,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER sources_fts_ad AFTER DELETE ON sources BEGIN
    DELETE FROM search_documents WHERE object_type='sources' AND object_id=OLD.id;
END;

CREATE TRIGGER observations_fts_ai AFTER INSERT ON observations BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('observations',NEW.id,trim(coalesce(NEW.title,'')||' '||coalesce(NEW.content,'')||' '||coalesce(NEW.notes,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER observations_fts_au AFTER UPDATE ON observations BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('observations',NEW.id,trim(coalesce(NEW.title,'')||' '||coalesce(NEW.content,'')||' '||coalesce(NEW.notes,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER observations_fts_ad AFTER DELETE ON observations BEGIN
    DELETE FROM search_documents WHERE object_type='observations' AND object_id=OLD.id;
END;

CREATE TRIGGER cases_fts_ai AFTER INSERT ON cases BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('cases',NEW.id,trim(coalesce(NEW.case_number,'')||' '||coalesce(NEW.title,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER cases_fts_au AFTER UPDATE ON cases BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('cases',NEW.id,trim(coalesce(NEW.case_number,'')||' '||coalesce(NEW.title,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER cases_fts_ad AFTER DELETE ON cases BEGIN
    DELETE FROM search_documents WHERE object_type='cases' AND object_id=OLD.id;
END;

CREATE TRIGGER case_notes_fts_ai AFTER INSERT ON case_notes BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('case_notes',NEW.id,trim(coalesce(NEW.body,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER case_notes_fts_au AFTER UPDATE ON case_notes BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('case_notes',NEW.id,trim(coalesce(NEW.body,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER case_notes_fts_ad AFTER DELETE ON case_notes BEGIN
    DELETE FROM search_documents WHERE object_type='case_notes' AND object_id=OLD.id;
END;

CREATE TRIGGER connections_fts_ai AFTER INSERT ON connections BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('connections',NEW.id,trim(coalesce(NEW.relationship_type,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER connections_fts_au AFTER UPDATE ON connections BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('connections',NEW.id,trim(coalesce(NEW.relationship_type,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER connections_fts_ad AFTER DELETE ON connections BEGIN
    DELETE FROM search_documents WHERE object_type='connections' AND object_id=OLD.id;
END;

CREATE TRIGGER timeline_events_fts_ai AFTER INSERT ON timeline_events BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('timeline_events',NEW.id,trim(coalesce(NEW.title,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER timeline_events_fts_au AFTER UPDATE ON timeline_events BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('timeline_events',NEW.id,trim(coalesce(NEW.title,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER timeline_events_fts_ad AFTER DELETE ON timeline_events BEGIN
    DELETE FROM search_documents WHERE object_type='timeline_events' AND object_id=OLD.id;
END;

CREATE TRIGGER evidence_fts_ai AFTER INSERT ON evidence BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('evidence',NEW.id,trim(coalesce(NEW.original_filename,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER evidence_fts_au AFTER UPDATE ON evidence BEGIN
    INSERT INTO search_documents(object_type,object_id,body,is_sensitive) VALUES ('evidence',NEW.id,trim(coalesce(NEW.original_filename,'')||' '||coalesce(NEW.description,'')),0)
    ON CONFLICT(object_type,object_id) DO UPDATE SET body=excluded.body, is_sensitive=excluded.is_sensitive;
END;

CREATE TRIGGER evidence_fts_ad AFTER DELETE ON evidence BEGIN
    DELETE FROM search_documents WHERE object_type='evidence' AND object_id=OLD.id;
END;

INSERT INTO schema_migrations(version) VALUES (1);

COMMIT;
