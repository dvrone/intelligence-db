from flask import Blueprint, abort, jsonify, request

from ..db import transaction
from ..repositories import records as repo
from ..services import audit, importer

api = Blueprint("api", __name__)


def present(resource, row):
    """Mask sensitive identifiers unless one record is explicitly revealed."""
    if resource == "identifiers" and row["is_sensitive"]:
        row.update(value="••••", normalized_value="••••")
    return row


@api.post("/import")
def import_file():
    dry_run = request.args.get("dry_run") == "1"
    return jsonify(counts=importer.run(request.get_json(), dry_run))


@api.get("/<resource>")
def index(resource):
    limit = min(max(request.args.get("limit", 50, int), 1), 200)
    offset = max(request.args.get("offset", 0, int), 0)
    return jsonify([present(resource, r) for r in repo.list_(resource, limit, offset)])


@api.post("/<resource>")
def create(resource):
    return jsonify(present(resource, repo.create(resource, request.get_json()))), 201


@api.get("/<resource>/<int:rid>")
def show(resource, rid):
    row = repo.get(resource, rid)
    if request.args.get("reveal") == "1" and resource == "identifiers":
        with transaction() as con:
            audit.record(con, "reveal", "identifiers", rid)
        return jsonify(row)
    return jsonify(present(resource, row))


@api.patch("/<resource>/<int:rid>")
def change(resource, rid):
    return jsonify(present(resource, repo.change(resource, rid, request.get_json())))


@api.delete("/<resource>/<int:rid>")
def delete(resource, rid):
    if request.get_json() != {"confirm": True}:
        abort(400, 'deletion requires {"confirm": true}')
    repo.delete(resource, rid)
    return "", 204


@api.post("/<resource>/<int:rid>/archive")
def archive(resource, rid):
    repo.archive(resource, rid)
    return "", 204


@api.get("/<owner>/<int:rid>/<child>")
def links(owner, rid, child):
    return jsonify(repo.links(owner, rid, child))


@api.post("/<owner>/<int:rid>/<child>")
def link(owner, rid, child):
    repo.link(owner, rid, child, request.get_json())
    return "", 201
