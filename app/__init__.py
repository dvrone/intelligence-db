import os
import sqlite3
from datetime import timedelta

from flask import Flask, abort, jsonify, request
from werkzeug.exceptions import HTTPException

from config import Config

from . import db
from .routes.api import api
from .routes.auth import auth, require_login
from .routes.web import web
from .services.validation import ValidationError


def create_app(overrides=None):
    app = Flask(__name__)
    app.config.from_object(Config)
    app.config.update(overrides or {})
    app.config.update(
        SECRET_KEY=os.urandom(32),  # a restart locks the app
        PERMANENT_SESSION_LIFETIME=timedelta(minutes=15),  # idle timeout
        SESSION_COOKIE_SAMESITE="Strict",
    )
    db.init_app(app)
    app.register_blueprint(auth)
    app.register_blueprint(api, url_prefix="/api")
    app.register_blueprint(web)

    @app.after_request
    def headers(response):
        response.headers["Content-Security-Policy"] = (
            "default-src 'self'; frame-ancestors 'none'"
        )
        response.headers["Cache-Control"] = "no-store"
        return response

    @app.before_request
    def guard():
        # Blocks DNS rebinding and cross-site form posts.
        if request.host.split(":")[0] not in ("127.0.0.1", "localhost"):
            abort(403)
        if request.method in ("POST", "PATCH", "DELETE") and not request.is_json:
            abort(415)

    app.before_request(require_login)

    def error(message, code):
        return jsonify(error=message), code

    app.register_error_handler(ValidationError, lambda e: error(str(e), 400))
    app.register_error_handler(sqlite3.IntegrityError, lambda e: error(str(e), 409))
    app.register_error_handler(HTTPException, lambda e: error(e.description, e.code))
    return app
