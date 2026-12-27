from test_api import PHRASE, c  # noqa: F401  (c is a fixture)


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
