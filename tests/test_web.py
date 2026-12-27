from test_api import c, make  # noqa: F401  (c is a fixture)


def test_pages_and_search(c):
    case = make(c, "cases", title="Harbour <script>")
    person = make(c, "persons", last_name="Беридзе")
    make(c, "aliases", entity_id=person["id"], alias="nightowl")
    make(
        c,
        "identifiers",
        entity_id=person["id"],
        identifier_type="email",
        value="secret@example.org",
    )
    obs = make(c, "observations", content="seen")
    for url in (
        "/",
        "/r/cases",
        f"/r/cases/{case['id']}",
        "/r/persons/new",
        f"/r/persons/{person['id']}",
        f"/r/observations/{obs['id']}",
    ):
        assert c.get(url).status_code == 200, url
    assert b"<script>" not in c.get(f"/r/cases/{case['id']}").data.split(b"</head>")[1]
    for term in ("бери", "owl", "ow"):
        assert f"/r/persons/{person['id']}" in c.get(f"/search?q={term}").text, term
    assert "secret@" not in c.get("/search?q=secret").text
    assert "secret@" not in c.get(f"/r/persons/{person['id']}").text
    assert c.get('/search?q=a"b*(').status_code == 200
