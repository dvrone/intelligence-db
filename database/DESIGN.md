# SSS-DB, Phase 1: database design (for approval)

`schema.sql` loads on SQLite 3.45.1. FTS5 trigram search needs 3.34 or later.

## 1. Core idea

`entities` holds what every person, organization, location and account shares: ID, type, description, timestamps, archive flag and creator. Each subtype table uses the same ID. A composite foreign key on `(id, entity_type)` stops a person row from attaching to an organization.

So aliases, identifiers, connections and case links each need only one real foreign key.

## 2. Tables

| Table | Purpose |
|---|---|
| `users` | Login, role, permission to see sensitive data |
| `app_settings` | Local configuration |
| `schema_migrations` | Applied schema version |
| `entities` | Shared parent of the four entity types |
| `persons`, `organizations`, `locations`, `digital_accounts` | Type-specific fields |
| `aliases` | Alternative names, each optionally sourced |
| `identifiers` | Email, phone, domain and so on; sensitive by default |
| `sources` | Provenance, reliability A–F, origin of a republished item |
| `evidence` | File metadata and SHA-256; files stay on disk |
| `observations` | One piece of information: assertion type, confidence, status |
| `observation_relations` | Contradicts, corroborates, duplicates, supersedes |
| `connections` | Documented relationship between two entities |
| `cases`, `case_notes` | Investigations and their notes |
| `timeline_events` | Dated events within a case |
| `audit_logs` | Append-only record with hash-chain columns |
| `search_documents`, `search_fts` | Search text and its FTS5 index, kept current by triggers |

Junction tables (many-to-many):

- `case_entities`, `case_observations`, `case_sources`, `case_evidence`, `case_connections`
- `observation_sources`, `connection_sources`, `timeline_event_sources` (with stance and page or timestamp locator)
- `observation_entities`, `observation_evidence`, `connection_observations`
- `evidence_sources`, `evidence_entities`, `timeline_event_entities`

## 3. Foreign keys

| From | To | On delete |
|---|---|---|
| Subtype `(id, entity_type)` | `entities` | Cascade |
| `aliases.entity_id`, `identifiers.entity_id` | `entities` | Cascade |
| `case_notes.case_id`, `timeline_events.case_id` | `cases` | Cascade |
| Junction, first column (the owner, as in the table name) | Its parent | Cascade (the link only) |
| Junction, second column | Its parent | Restrict |
| `connections.source_entity_id`, `target_entity_id` | `entities` | Restrict |
| `observation_relations.from_id`, `to_id` | `observations` | Restrict |
| `aliases.source_id`, `identifiers.source_id` | `sources` | Restrict |
| `sources.derived_from_source_id` | `sources` | Restrict |
| `persons.photo_evidence_id` | `evidence` | Restrict |
| `created_by`, `audit_logs.user_id` | `users` | Restrict |

Normal removal is archiving (`entities.archived_at`, or a `retracted` or `archived` status). Hard deletion is a separate, confirmed purge.

## 4. Nullable fields

- Descriptive fields are nullable. Blank strings are rejected, so "unknown" is always NULL.
- A person can be created with every field empty. A lone username is a `digital_account`; do not invent a person for it.
- Dates accept `YYYY`, `YYYY-MM` or a full date. Approximate age is a min/max range plus the date it applied.
- `full_name` is stored as recorded, never generated.
- NULL confidence or reliability means "not assessed", not "low".
- Mandatory beyond keys and timestamps: values that define the row (alias text, identifier type and value, file hash, size and path, relationship type, case number, note body) and system defaults (status, flags).

## 5. Conflicts and multiple sources

- Conflicting claims are separate observations linked by `contradicts`. Nothing is overwritten.
- One observation can have many sources, each supporting, contradicting or mentioning it.
- Title, content, date and assertion type cannot be edited. A correction is a new observation that `supersedes` the old one.
- `confirmed` requires at least one supporting source. Allegations and hypotheses cannot be confirmed; record the proof as a new observation.
- Ten articles copying one report are not ten confirmations. `derived_from_source_id` records this.

## 6. Changes from your specification

- `observations.entity_id` and `source_id` became junction tables, so one observation can cover several entities and sources.
- `connections.source_id` and `timeline_events.source_id` became junction tables too.
- `photo_path` became `photo_evidence_id`, so photos are hashed like other evidence.
- Entity timestamps and description live only in `entities`.

## 7. Potential problems

1. **No encryption at rest.** The database, search index, files and backups are plaintext. Start with Linux disk encryption (LUKS) and encrypted backups; SQLCipher is an option, but adds a dependency.
2. **Access control is in the app.** Anyone who can read the file bypasses roles and `is_sensitive`. Search must filter on that flag, which only identifiers set today.
3. **Audit log is tamper-evident at best.** Triggers can be dropped. The app must compute the hash chain, and the latest hash should be kept elsewhere.
4. **Immutability versus erasure.** A lawful deletion request needs a purge routine covering links, files, audit details and old backups.
5. **Duplicates.** There is no automatic merging. A reviewed, reversible merge needs its own design.
6. **Search limits.** Terms under 3 characters need a `LIKE` fallback. Phone numbers need normalizing in the app.
7. **Files and database can drift.** Phase 2 needs hash verification, and backups must include both. Use SQLite's backup API, not a file copy.
8. **Per-connection settings.** `foreign_keys=ON` must be set on every connection. Avoid `INSERT OR REPLACE`, which can bypass delete triggers.
9. **No per-case permissions.** Every user can reach every case. A `case_members` table would be needed to restrict this.
