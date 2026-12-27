from test_api import c  # noqa: F401  (c is a fixture)
from test_import import EXAMPLE


def test_export(c):
    assert c.post("/api/import", json=EXAMPLE).status_code == 200
    case = c.get("/api/cases").json[0]
    r = c.get(f"/export/cases/{case['id']}")
    assert r.status_code == 200 and "attachment" in r.headers["Content-Disposition"]
    for text in ("Example Ltd", "director of", "## Sources", "(hidden)"):
        assert text in r.text, text
    assert "person@example.org" not in r.text
    assert "person@example.org" in c.get(f"/export/cases/{case['id']}?sensitive=1").text
    bad = c.post("/api/persons", json={"last_name": "![x](http://evil)"}).json
    assert "![x]" not in c.get(f"/export/persons/{bad['id']}").text
    for url in ("observations/1", "connections/1", "sources/1"):
        assert c.get("/export/" + url).status_code == 200, url
    c.post("/logout", json={})
    assert c.get(f"/export/cases/{case['id']}").status_code == 302
