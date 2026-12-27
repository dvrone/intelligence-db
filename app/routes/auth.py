import time

from flask import (Blueprint, abort, current_app, jsonify, redirect,
                   render_template, request, session)
from werkzeug.security import check_password_hash

from ..db import get_db, transaction
from ..services import audit, passphrase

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
    if (
        request.endpoint in ("auth.form", "auth.login", "auth.recover", "static")
        or current_user()
    ):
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


def tries():
    state = current_app.extensions.setdefault("login_tries", {"count": 0, "until": 0})
    if time.monotonic() < state["until"]:
        abort(429, "too many attempts, wait a minute")
    return state


def fail(state, action, message):
    state["count"] += 1
    if state["count"] >= MAX_TRIES:
        state.update(count=0, until=time.monotonic() + LOCK_SECONDS)
    with transaction() as con:
        audit.record(con, action, "users", None)
    abort(401, message)


def fields(*names):
    data = request.get_json()
    values = [data.get(n) if isinstance(data, dict) else None for n in names]
    return [v if isinstance(v, str) else "" for v in values]


@auth.post("/login")
def login():
    state = tries()
    (given,) = fields("passphrase")
    user = (
        get_db()
        .execute("SELECT * FROM users WHERE is_active=1 ORDER BY id LIMIT 1")
        .fetchone()
    )
    if not (user and check_password_hash(user["password_hash"], given)):
        fail(state, "login_failed", "wrong passphrase")
    state["count"] = 0
    session.clear()
    session.permanent = True
    session.update(uid=user["id"], stamp=user["password_hash"][-16:])
    with transaction() as con:
        audit.record(con, "login", "users", user["id"])
    return jsonify(id="")


@auth.post("/recover")
def recover():
    state = tries()
    key, new, confirm = fields("recovery_key", "passphrase", "confirm")
    if len(new) < passphrase.MIN_LENGTH:
        abort(400, f"use at least {passphrase.MIN_LENGTH} characters")
    if new != confirm:
        abort(400, "the passphrases do not match")
    with transaction() as con:  # check and replace together, so a key works once
        ok = passphrase.key_matches(con, key)
        if ok:
            fresh = passphrase.save(con, new)
            audit.record(con, "passphrase_reset", "users", None)
    if not ok:
        fail(state, "recovery_failed", "wrong recovery key")
    state["count"] = 0
    session.clear()
    return jsonify(recovery_key=fresh)


@auth.post("/logout")
def logout():
    session.clear()
    return jsonify(id="")
