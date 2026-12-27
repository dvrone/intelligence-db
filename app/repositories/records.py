"""All record SQL. Table and column names come from this module or the schema, never from input."""

from flask import abort

from ..db import get_db, transaction
from ..services import audit
from ..services.validation import ValidationError, clean, normalize_identifier

ENTITIES = {
    "persons": "person",
    "organizations": "organization",
    "locations": "location",
    "digital-accounts": "digital_account",
}
PLAIN = ["sources", "observations", "connections", "cases", "aliases", "identifiers"]
RESOURCES = [*ENTITIES, *PLAIN]


def table_of(resource):
    if resource not in RESOURCES:
        abort(404)
    return resource.replace("-", "_")


def columns(table):
    return {
        r["name"]: r["type"] for r in get_db().execute(f"PRAGMA table_info({table})")
    }


def select(resource):
    table = table_of(resource)
    if resource in ENTITIES:
        return (
            f"SELECT t.*, e.description, e.created_at, e.updated_at, e.archived_at "
            f"FROM {table} t JOIN entities e USING (id)"
        )
    return f"SELECT t.* FROM {table} t"


def get(resource, rid):
    row = get_db().execute(select(resource) + " WHERE t.id=?", (rid,)).fetchone()
    return dict(row) if row else abort(404)


def list_(resource, limit, offset):
    where = " WHERE e.archived_at IS NULL" if resource in ENTITIES else ""
    sql = select(resource) + where + " ORDER BY t.id DESC LIMIT ? OFFSET ?"
    return [dict(r) for r in get_db().execute(sql, (limit, offset))]


def insert(con, table, values):
    if not values:
        return con.execute(f"INSERT INTO {table} DEFAULT VALUES").lastrowid
    names = ",".join(values)
    marks = ",".join("?" * len(values))
    return con.execute(
        f"INSERT INTO {table}({names}) VALUES ({marks})", list(values.values())
    ).lastrowid


def update(con, table, rid, values):
    if values:
        sets = ",".join(f"{k}=?" for k in values)
        con.execute(f"UPDATE {table} SET {sets} WHERE id=?", [*values.values(), rid])


def split(resource, data):
    """Return (table values, entity values)."""
    cols = columns(table_of(resource))
    if resource in ENTITIES:
        cols["description"] = "TEXT"
    values = clean(data, cols)
    shared = (
        {"description": values.pop("description")}
        if resource in ENTITIES and "description" in values
        else {}
    )
    return values, shared


def prepare(resource, values, current):
    if resource == "identifiers":
        values.pop("normalized_value", None)
        merged = {**current, **values}
        if merged.get("value"):
            values["normalized_value"] = normalize_identifier(
                merged.get("identifier_type"), merged["value"]
            )


def create(resource, data):
    table = table_of(resource)
    values, shared = split(resource, data)
    prepare(resource, values, {})
    with transaction() as con:
        if resource in ENTITIES:
            rid = insert(con, "entities", {"entity_type": ENTITIES[resource], **shared})
            insert(con, table, {"id": rid, **values})
        else:
            if resource == "cases":
                if "case_number" in values:
                    raise ValidationError("case_number is assigned automatically")
                last = con.execute(
                    "SELECT seq FROM sqlite_sequence WHERE name='cases'"
                ).fetchone()
                values["case_number"] = f"C-{(last[0] if last else 0) + 1:06d}"
            rid = insert(con, table, values)
        audit.record(con, "create", table, rid, [*values, *shared])
    return get(resource, rid)


def change(resource, rid, data):
    table = table_of(resource)
    current = get(resource, rid)
    values, shared = split(resource, data)
    if "case_number" in values:
        raise ValidationError("case_number cannot be changed")
    prepare(resource, values, current)
    with transaction() as con:
        update(con, table, rid, values)
        update(con, "entities", rid, shared)
        audit.record(con, "update", table, rid, [*values, *shared])
    return get(resource, rid)


def delete(resource, rid):
    get(resource, rid)
    table = "entities" if resource in ENTITIES else table_of(resource)
    with transaction() as con:
        con.execute(f"DELETE FROM {table} WHERE id=?", (rid,))
        audit.record(con, "delete", table_of(resource), rid)


def archive(resource, rid):
    if resource not in ENTITIES:
        abort(404)
    get(resource, rid)
    with transaction() as con:
        con.execute(
            "UPDATE entities SET archived_at=strftime('%Y-%m-%dT%H:%M:%fZ','now') WHERE id=?",
            (rid,),
        )
        audit.record(con, "archive", table_of(resource), rid)


LINKS = {  # (owner, child): (table, owner column, child column)
    ("observations", "sources"): ("observation_sources", "observation_id", "source_id"),
    ("observations", "entities"): (
        "observation_entities",
        "observation_id",
        "entity_id",
    ),
    ("connections", "sources"): ("connection_sources", "connection_id", "source_id"),
    ("cases", "entities"): ("case_entities", "case_id", "entity_id"),
    ("cases", "observations"): ("case_observations", "case_id", "observation_id"),
    ("cases", "sources"): ("case_sources", "case_id", "source_id"),
    ("cases", "connections"): ("case_connections", "case_id", "connection_id"),
}


def link(owner, rid, child, data):
    if (owner, child) not in LINKS:
        abort(404)
    table, a, b = LINKS[owner, child]
    values = clean(data, columns(table))
    if a in values or not values.get(b):
        raise ValidationError(f"send {b}; {a} comes from the URL")
    with transaction() as con:
        names = ",".join([a, *values])
        marks = ",".join("?" * (len(values) + 1))
        con.execute(
            f"INSERT INTO {table}({names}) VALUES ({marks})", [rid, *values.values()]
        )
        audit.record(con, "link", table, rid, values)


def links(owner, rid, child):
    if (owner, child) not in LINKS:
        abort(404)
    table, a, _ = LINKS[owner, child]
    return [
        dict(r) for r in get_db().execute(f"SELECT * FROM {table} WHERE {a}=?", (rid,))
    ]
