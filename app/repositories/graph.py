from ..db import get_db


def labels():
    """{entity_id: (label, type, archived)} for every entity."""
    sql = """SELECT e.id, e.entity_type, e.archived_at,
      coalesce(p.full_name, nullif(trim(coalesce(p.first_name,'')||' '||coalesce(p.last_name,'')),''),
               o.name, l.name, l.city, d.username, d.display_name,
               (SELECT alias FROM aliases a WHERE a.entity_id=e.id ORDER BY a.id LIMIT 1), 'Unknown') AS label
      FROM entities e
      LEFT JOIN persons p ON p.id=e.id LEFT JOIN organizations o ON o.id=e.id
      LEFT JOIN locations l ON l.id=e.id LEFT JOIN digital_accounts d ON d.id=e.id"""
    return {
        r["id"]: (f'{r["label"]} #{r["id"]}', r["entity_type"], bool(r["archived_at"]))
        for r in get_db().execute(sql)
    }


def data(focus=None):
    """Nodes and edges. Retracted links and archived records are left out."""
    names = labels()
    sql = "SELECT * FROM connections WHERE verification_status<>'retracted'"
    args = ()
    if focus:
        sql += " AND (source_entity_id=? OR target_entity_id=?)"
        args = (focus, focus)
    edges = [
        dict(r)
        for r in get_db().execute(sql, args)
        if not names[r["source_entity_id"]][2] and not names[r["target_entity_id"]][2]
    ]
    ids = {e[k] for e in edges for k in ("source_entity_id", "target_entity_id")}
    nodes = [
        {"data": {"id": f"e{i}", "label": names[i][0], "type": names[i][1]}}
        for i in ids
    ]
    return {
        "nodes": nodes,
        "edges": [
            {
                "data": {
                    "id": f"c{e['id']}",
                    "source": f"e{e['source_entity_id']}",
                    "target": f"e{e['target_entity_id']}",
                    "label": e["relationship_type"],
                    "status": e["verification_status"],
                    "directed": e["is_directed"],
                }
            }
            for e in edges
        ],
    }
