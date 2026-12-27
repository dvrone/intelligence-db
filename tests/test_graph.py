from test_api import c, make  # noqa: F401  (c is a fixture)


def test_connections_and_graph(c):
    a = make(c, "persons", last_name="A")
    b = make(c, "organizations", name="B Ltd")
    link = make(
        c,
        "connections",
        source_entity_id=a["id"],
        target_entity_id=b["id"],
        relationship_type="works for",
    )
    for url in (
        "/",
        "/graph",
        "/r/connections",
        "/r/connections/new",
        f"/r/connections/{link['id']}",
        f"/r/persons/{a['id']}",
    ):
        assert c.get(url).status_code == 200, url
    assert len(c.get("/graph.json").json["edges"]) == 1
    assert len(c.get(f"/graph.json?entity={a['id']}").json["nodes"]) == 2
    assert f"/r/connections/{link['id']}" in c.get("/search?q=works").text
    c.post(f"/api/persons/{a['id']}/archive", json={})
    assert c.get("/graph.json").json["edges"] == []
