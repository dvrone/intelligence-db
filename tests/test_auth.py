from test_api import PHRASE, c  # noqa: F401  (c is a fixture)

from app.db import transaction
from app.services import passphrase


def test_lock(c):
    assert c.post("/logout", json={}).status_code == 200
    assert c.get("/").headers["Location"] == "/login"
    for url in ("/api/persons", "/graph.json"):
        assert c.get(url).status_code == 401
    assert c.post("/api/persons", json={}).status_code == 401
    assert c.get("/login").status_code == 200
    for _ in range(5):
        assert c.post("/login", json={"passphrase": "wrong"}).status_code == 401
    assert c.post("/login", json={"passphrase": PHRASE}).status_code == 429


def test_recovery(c):
    with c.application.app_context(), transaction() as con:
        key = passphrase.save(con, PHRASE)
    new = "a brand new passphrase"
    body = {"recovery_key": key.upper(), "passphrase": new, "confirm": new}
    assert (
        c.post("/recover", json={**body, "confirm": "different one"}).status_code == 400
    )
    assert c.post("/recover", json={**body, "recovery_key": "nope"}).status_code == 401
    r = c.post("/recover", json=body)
    assert r.status_code == 200 and r.json["recovery_key"] != key
    assert c.get("/api/persons").status_code == 401  # old session ended
    assert c.post("/recover", json=body).status_code == 401  # key works once
    assert c.post("/login", json={"passphrase": PHRASE}).status_code == 401
    assert c.post("/login", json={"passphrase": new}).status_code == 200
