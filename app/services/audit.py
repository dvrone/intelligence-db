import hashlib
import json
from datetime import datetime, timezone


def record(con, action, table, object_id, fields=()):
    """Append a hash-chained entry. Field names only, never values."""
    last = con.execute(
        "SELECT entry_hash FROM audit_logs ORDER BY id DESC LIMIT 1"
    ).fetchone()
    prev = last[0] if last else ""
    now = datetime.now(timezone.utc).isoformat()
    details = json.dumps({"fields": sorted(fields)})
    digest = hashlib.sha256(
        json.dumps([prev, now, action, table, object_id, details]).encode()
    ).hexdigest()
    con.execute(
        "INSERT INTO audit_logs(occurred_at,action,object_type,object_id,details_json,prev_hash,entry_hash)"
        " VALUES (?,?,?,?,?,?,?)",
        (now, action, table, object_id, details, prev, digest),
    )
