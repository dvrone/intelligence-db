from ..db import get_db

SLUG = {
    "persons": "persons",
    "organizations": "organizations",
    "locations": "locations",
    "digital_accounts": "digital-accounts",
    "sources": "sources",
    "observations": "observations",
    "cases": "cases",
    "connections": "connections",
}


def run(q, kind=""):
    """Partial match. The trigram index needs 3 characters; shorter terms use LIKE."""
    db = get_db()
    if len(q) >= 3:
        where = "d.id IN (SELECT rowid FROM search_fts WHERE search_fts MATCH ?)"
        arg = '"' + q.replace('"', '""') + '"'
    else:
        where, arg = "d.body LIKE ?", f"%{q}%"
    found = {}
    for hit in db.execute(
        f"SELECT * FROM search_documents d WHERE {where} LIMIT 200", (arg,)
    ):
        table, rid = hit["object_type"], hit["object_id"]
        text = hit["body"]
        if table in ("aliases", "identifiers"):
            rid = db.execute(
                f"SELECT entity_id FROM {table} WHERE id=?", (rid,)
            ).fetchone()[0]
        if table == "case_notes":
            table, rid = (
                "cases",
                db.execute(
                    "SELECT case_id FROM case_notes WHERE id=?", (rid,)
                ).fetchone()[0],
            )
        if table in ("aliases", "identifiers", "entities"):
            kind_of = db.execute(
                "SELECT entity_type FROM entities WHERE id=?", (rid,)
            ).fetchone()[0]
            table = kind_of + "s"
        slug = SLUG.get(table)
        if slug and (not kind or kind == slug):
            found.setdefault(
                (slug, rid),
                "Sensitive identifier matches" if hit["is_sensitive"] else text[:160],
            )
    return [(slug, rid, text) for (slug, rid), text in found.items()]
