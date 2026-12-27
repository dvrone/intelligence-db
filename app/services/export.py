"""Markdown export. All stored text is escaped, so it cannot add links, images or HTML."""

import re

from ..db import get_db
from ..repositories import graph
from ..repositories import records as repo

SKIP = {
    "id",
    "entity_type",
    "created_at",
    "updated_at",
    "created_by",
    "archived_at",
    "photo_evidence_id",
    "derived_from_source_id",
    "source_entity_id",
    "target_entity_id",
}
SLUG = {
    "person": "persons",
    "organization": "organizations",
    "location": "locations",
    "digital_account": "digital-accounts",
}


def esc(value):
    return re.sub(r"([\\`*_\[\]<>#|!~&])", r"\\\1", " ".join(str(value).split()))


def fields(row):
    return [
        f"- {k.replace('_', ' ').capitalize()}: {esc(v)}"
        for k, v in row.items()
        if k not in SKIP and v is not None
    ]


def rows(sql, *args):
    return [dict(r) for r in get_db().execute(sql, args)]


def entity_extras(rid, sensitive):
    out = [
        f"- Alias: {esc(a['alias'])}"
        for a in rows("SELECT * FROM aliases WHERE entity_id=?", rid)
    ]
    for i in rows("SELECT * FROM identifiers WHERE entity_id=?", rid):
        value = esc(i["value"]) if sensitive or not i["is_sensitive"] else "(hidden)"
        out.append(f"- {esc(i['identifier_type']).capitalize()}: {value}")
    return out


def cited(table, column, rid, used):
    """Source references for one observation or connection."""
    links = rows(
        f"SELECT source_id, stance, locator FROM {table} WHERE {column}=?", rid
    )
    used.update(link["source_id"] for link in links)
    text = [
        f"S{l['source_id']} ({l['stance']}{', ' + esc(l['locator']) if l['locator'] else ''})"
        for l in links
    ]
    return "Sources: " + (", ".join(text) or "none linked")


def record(resource, rid, sensitive=False):
    """Return (filename, markdown)."""
    row = repo.get(resource, rid)
    if resource == "cases":
        return f"{row['case_number']}.md", case(row, sensitive)
    name = f"{resource}-{rid:06d}"
    out = [f"# {name}", "", *fields(row)]
    if resource in repo.ENTITIES:
        out += entity_extras(rid, sensitive)
    used = set()
    if resource in ("observations", "connections"):
        if resource == "connections":
            names = graph.labels()
            out += [
                f"- From: {esc(names[row['source_entity_id']][0])}",
                f"- To: {esc(names[row['target_entity_id']][0])}",
            ]
        column = resource[:-1] + "_id"
        out += ["", cited(resource[:-1] + "_sources", column, rid, used)] + source_list(
            used
        )
    return f"{name}.md", "\n".join(out) + "\n"


def source_list(ids):
    out = []
    for sid in sorted(ids):
        out += ["", f"### S{sid}", "", *fields(repo.get("sources", sid))]
    return ["", "## Sources", *out] if out else []


def case(row, sensitive):
    cid, names = row["id"], graph.labels()
    out = [
        f"# Case {row['case_number']}",
        "",
        "> Unverified claims, allegations and hypotheses are not established facts. "
        "A connection does not imply wrongdoing.",
        "",
        *fields(row),
        "",
        "## Records",
    ]
    for link in rows("SELECT entity_id FROM case_entities WHERE case_id=?", cid):
        eid = link["entity_id"]
        resource = SLUG[names[eid][1]]
        out += [
            "",
            f"### {esc(names[eid][0])}",
            "",
            f"- Type: {names[eid][1].replace('_', ' ')}",
            *fields(repo.get(resource, eid)),
            *entity_extras(eid, sensitive),
        ]
    used = {
        r["source_id"]
        for r in rows("SELECT source_id FROM case_sources WHERE case_id=?", cid)
    }
    out += ["", "## Observations"]
    for link in rows(
        "SELECT observation_id FROM case_observations WHERE case_id=?", cid
    ):
        oid = link["observation_id"]
        obs = repo.get("observations", oid)
        about = [
            names[r["entity_id"]][0]
            for r in rows(
                "SELECT entity_id FROM observation_entities WHERE observation_id=?", oid
            )
        ]
        out += [
            "",
            f"### O{oid} {esc(obs.pop('title') or '')}".rstrip(),
            "",
            *fields(obs),
        ]
        if about:
            out.append("- About: " + ", ".join(map(esc, about)))
        out += ["", cited("observation_sources", "observation_id", oid, used)]
    out += ["", "## Connections", ""]
    for link in rows("SELECT connection_id FROM case_connections WHERE case_id=?", cid):
        con = repo.get("connections", link["connection_id"])
        arrow = "→" if con["is_directed"] else "↔"
        out.append(
            f"- {esc(names[con['source_entity_id']][0])} {arrow} {esc(names[con['target_entity_id']][0])}: "
            f"{esc(con['relationship_type'])} ({con['verification_status'].replace('_', ' ')}). "
            + cited("connection_sources", "connection_id", con["id"], used)
        )
    return "\n".join(out + source_list(used)) + "\n"
