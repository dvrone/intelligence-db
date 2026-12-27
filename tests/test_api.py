import pytest
from werkzeug.security import generate_password_hash

from app import create_app
from app.db import get_db

PHRASE = "correct horse battery"


@pytest.fixture
def c(tmp_path):
    app = create_app({"DATABASE": tmp_path / "t.db", "TESTING": True})
    client = app.test_client()
    with app.app_context():
        get_db().execute(
            "INSERT INTO users(username,password_hash,role) VALUES ('admin',?,'admin')",
            (generate_password_hash(PHRASE),),
        )
    assert client.post("/login", json={"passphrase": PHRASE}).status_code == 200
    return client


def make(c, resource, **data):
    r = c.post(f"/api/{resource}", json=data)
    assert r.status_code == 201, r.json
    return r.json


def test_entities(c):
    assert make(c, "persons")["last_name"] is None
    p = make(c, "persons", last_name="  ", birth_date="1980")
    assert p["last_name"] is None
    for r in ("organizations", "locations", "digital-accounts"):
        make(c, r)
    url = f"/api/persons/{p['id']}"
    assert (
        c.patch(url, json={"city": "Batumi", "description": "d"}).json["city"]
        == "Batumi"
    )
    assert c.post(url + "/archive", json={}).status_code == 204
    assert p["id"] not in [x["id"] for x in c.get("/api/persons").json]
    assert c.delete(url, json={}).status_code == 400
    assert c.delete(url, json={"confirm": True}).status_code == 204
    assert c.get(url).status_code == 404


def test_validation(c):
    for bad in ({"birth_date": "1980-13"}, {"id": 5}, {"nope": "x"}, {"city": 3}):
        assert c.post("/api/persons", json=bad).status_code == 400
    assert c.post("/api/persons", data="x=1").status_code == 415
    assert c.get("/api/persons", headers={"Host": "evil.example"}).status_code == 403
    assert c.get("/api/users").status_code == 404


def test_observation_rules(c):
    o = make(c, "observations", content="seen")
    url = f"/api/observations/{o['id']}"
    confirm = {"verification_status": "confirmed"}
    assert c.patch(url, json=confirm).status_code == 409
    s = make(c, "sources", title="s")
    assert c.post(url + "/sources", json={"source_id": s["id"]}).status_code == 201
    assert c.patch(url, json=confirm).status_code == 200
    assert c.patch(url, json={"content": "changed"}).status_code == 409


def test_cases_and_identifiers(c):
    assert make(c, "cases")["case_number"] == "C-000001"
    p = make(c, "persons")
    i = make(
        c,
        "identifiers",
        entity_id=p["id"],
        identifier_type="email",
        value="A@Example.org",
    )
    assert i["value"] == "••••"
    full = c.get(f"/api/identifiers/{i['id']}?reveal=1").json
    assert full["normalized_value"] == "a@example.org"
