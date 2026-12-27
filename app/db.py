import sqlite3
from contextlib import contextmanager
from pathlib import Path

from flask import current_app, g


def connect(path):
    con = sqlite3.connect(path, isolation_level=None, timeout=10)
    con.row_factory = sqlite3.Row
    con.execute("PRAGMA foreign_keys=ON")
    con.execute("PRAGMA secure_delete=ON")
    return con


def get_db():
    if "db" not in g:
        g.db = connect(current_app.config["DATABASE"])
    return g.db


@contextmanager
def transaction():
    """One write transaction, so a change and its audit entry succeed together."""
    con = get_db()
    if con.in_transaction:  # join the outer transaction
        yield con
        return
    con.execute("BEGIN IMMEDIATE")
    try:
        yield con
        con.execute("COMMIT")
    except BaseException:
        con.execute("ROLLBACK")
        raise


def init_app(app):
    path = Path(app.config["DATABASE"])
    con = connect(path)
    if not con.execute(
        "SELECT 1 FROM sqlite_master WHERE name='schema_migrations'"
    ).fetchone():
        con.executescript(Path(app.config["SCHEMA"]).read_text())
    con.close()
    path.chmod(0o600)

    @app.teardown_appcontext
    def close(_exc):
        if "db" in g:
            g.pop("db").close()
