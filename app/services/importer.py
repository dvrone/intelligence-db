"""Import records from JSON in one transaction. Records are never merged: every item is new."""

import sqlite3

from werkzeug.exceptions import HTTPException

from ..db import transaction
from ..repositories import records as repo
from . import audit
from .validation import ValidationError

# Order matters: a section may only refer to sections before it (or entities).
SECTIONS = [
    "sources",
    "persons",
    "organizations",
    "locations",
    "digital-accounts",
    "observations",
    "connections",
    "cases",
]
LINKS = {
    "observations": ["sources", "entities"],
    "connections": ["sources"],
    "cases": ["entities", "observations", "sources", "connections"],
}
ID_FIELD = {
    "sources": "source_id",
    "entities": "entity_id",
    "observations": "observation_id",
    "connections": "connection_id",
}


class DryRun(Exception):
    pass


def items(value, where):
    if not isinstance(value, list) or not all(isinstance(v, dict) for v in value):
        raise ValidationError(f"{where}: expected a list of objects")
    return value


def run(data, dry_run=False):
    if not isinstance(data, dict) or set(data) - set(SECTIONS):
        raise ValidationError("top level may only contain: " + ", ".join(SECTIONS))
    refs, counts = {}, {}

    def find(ref, kind):
        found = refs.get(ref) if isinstance(ref, str) else None
        if not found or (
            found[0] not in repo.ENTITIES if kind == "entities" else found[0] != kind
        ):
            raise ValidationError(f"unknown ref {ref!r} for {kind}")
        return found[1]

    def add(section, item):
        item = dict(item)
        ref = item.pop("ref", None)
        if ref is not None and (not isinstance(ref, str) or ref in refs):
            raise ValidationError(f"ref must be a unique string: {ref!r}")
        links = {name: item.pop(name, []) for name in LINKS.get(section, [])}
        children = {}
        if section in repo.ENTITIES:
            children = {
                name: items(item.pop(name, []), name)
                for name in ("aliases", "identifiers")
            }
        if section == "connections":
            item["source_entity_id"] = find(item.pop("from", None), "entities")
            item["target_entity_id"] = find(item.pop("to", None), "entities")
        rid = repo.create(section, item)["id"]
        if ref is not None:
            refs[ref] = (section, rid)
        for name, rows in children.items():
            for row in rows:
                repo.create(name, {**row, "entity_id": rid})
        for name, wanted in links.items():
            if not isinstance(wanted, list):
                raise ValidationError(f"{name}: expected a list of refs")
            for other in wanted:
                repo.link(section, rid, name, {ID_FIELD[name]: find(other, name)})

    try:
        with transaction() as con:
            for section in SECTIONS:
                rows = items(data.get(section, []), section)
                for number, item in enumerate(rows, 1):
                    try:
                        add(section, item)
                    except (
                        ValidationError,
                        sqlite3.Error,
                        HTTPException,
                        OverflowError,
                    ) as error:
                        message = getattr(error, "description", None) or str(error)
                        raise ValidationError(
                            f"{section} item {number}: {message}"
                        ) from None
                if rows:
                    counts[section] = len(rows)
            if not counts:
                raise ValidationError("the file contains no records")
            if dry_run:
                raise DryRun
            audit.record(con, "import", "import", None, counts)
    except DryRun:
        pass
    return counts
