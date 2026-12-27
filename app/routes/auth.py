import time

from flask import (Blueprint, abort, current_app, jsonify, redirect,
                   render_template, request, session)
from werkzeug.security import check_password_hash

from ..db import get_db, transaction
from ..services import audit

auth = Blueprint("auth", __name__)
MAX_TRIES, LOCK_SECONDS = 5, 60


def current_user():
    """The logged-in user, or None. Changing the passphrase ends old sessions."""
    row = (
        get_db()
        .execute(
            "SELECT * FROM users WHERE id=? AND is_active=1", (session.get("uid"),)
        )
        .fetchone()
    )
    return row if row and session.get("stamp") == row["password_hash"][-16:] else None


def require_login():
    if request.endpoint in ("auth.form", "auth.login", "static") or current_user():
        return None
    if request.method == "GET" and not request.path.startswith(
        ("/api/", "/graph.json")
    ):
        return redirect("/login")
    abort(401, "log in first")


@auth.get("/login")
def form():
    ready = get_db().execute("SELECT 1 FROM users").fetchone()
    return render_template("login.html", ready=ready)


@auth.post("/login")
def login():
    state = current_app.extensions.setdefault("login_tries", {"count": 0, "until": 0})
    if time.monotonic() < state["until"]:
        abort(429, "too many attempts, wait a minute")
    data = request.get_json()
    given = data.get("passphrase") if isinstance(data, dict) else None
    user = (
        get_db()
        .execute("SELECT * FROM users WHERE is_active=1 ORDER BY id LIMIT 1")
        .fetchone()
    )
    if not (
        user
        and isinstance(given, str)
        and check_password_hash(user["password_hash"], given)
    ):
        state["count"] += 1
        if state["count"] >= MAX_TRIES:
            state.update(count=0, until=time.monotonic() + LOCK_SECONDS)
        with transaction() as con:
            audit.record(con, "login_failed", "users", None)
        abort(401, "wrong passphrase")
    state["count"] = 0
    session.clear()
    session.permanent = True
    session.update(uid=user["id"], stamp=user["password_hash"][-16:])
    with transaction() as con:
        audit.record(con, "login", "users", user["id"])
    return jsonify(id="")


@auth.post("/logout")
def logout():
    session.clear()
    return jsonify(id="")
