import json
from pathlib import Path

from test_api import c  # noqa: F401  (c is a fixture)

EXAMPLE = json.loads(
    (Path(__file__).parents[1] / "app/static/import-example.json").read_text()
)


def test_import(c):
    assert c.get("/import").status_code == 200
    assert c.post("/api/import?dry_run=1", json=EXAMPLE).status_code == 200
    assert c.get("/api/persons").json == []  # a check saves nothing
    assert c.post("/api/import", json=EXAMPLE).json["counts"]["persons"] == 1
    assert len(c.get("/api/cases").json) == 1
    assert len(c.get("/graph.json").json["edges"]) == 1


def test_all_or_nothing(c):
    for bad in (
        {"persons": [{"last_name": "A"}, {"nope": 1}]},
        {"persons": [{}], "cases": [{"entities": ["missing"]}]},
        {"observations": [{"verification_status": "confirmed"}]},
        {"persons": "x"},
        {"users": []},
        {},
    ):
        assert c.post("/api/import", json=bad).status_code == 400, bad
    assert c.get("/api/persons").json == []
