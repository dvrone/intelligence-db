from flask import Blueprint, abort, render_template, request

from ..db import get_db
from ..repositories import records as repo
from ..services import search
from .api import present

web = Blueprint("web", __name__)

# resource: (title, singular, list columns, form fields)
PAGES = {
    "cases": (
        "Cases",
        "case",
        "case_number title status priority",
        "title category status priority description",
    ),
    "persons": (
        "Persons",
        "person",
        "last_name first_name birth_date country",
        "last_name first_name middle_name full_name birth_date approx_age_min approx_age_max age_as_of "
        "gender nationality country region city address occupation biography description",
    ),
    "organizations": (
        "Organizations",
        "organization",
        "name organization_type country",
        "name alternative_name organization_type registration_number country region city address website description",
    ),
    "locations": (
        "Locations",
        "location",
        "name location_type country city",
        "name location_type country region city address latitude longitude description",
    ),
    "digital-accounts": (
        "Digital accounts",
        "digital account",
        "platform username display_name",
        "platform username display_name account_id profile_url description",
    ),
    "sources": (
        "Sources",
        "source",
        "title source_type publisher reliability_rating",
        "title source_type url publisher author publication_date access_date reliability_rating description",
    ),
    "observations": (
        "Observations",
        "observation",
        "title assertion_type verification_status observed_at",
        "title content observation_type assertion_type confidence_level verification_status observed_at notes",
    ),
}
CHOICES = {
    "status": "open on_hold closed archived",
    "priority": "low medium high critical",
    "source_type": "website news_article public_document social_media official_publication image video other",
    "reliability_rating": "A B C D E F",
    "confidence_level": "low moderate high",
    "assertion_type": "reported_claim direct_observation allegation hypothesis",
    "verification_status": "unverified partially_verified confirmed disputed refuted retracted",
}
NUMBERS = {"approx_age_min", "approx_age_max", "latitude", "longitude"}
LONG = {"biography", "description", "content", "notes"}
LOCKED = {
    "title",
    "content",
    "assertion_type",
    "observed_at",
}  # observations are immutable
# record page: child collection or new record type that can be added there
EXTRAS = {
    "cases": ["entities", "observations", "sources"],
    "observations": ["sources", "entities"],
}


@web.app_context_processor
def shared():
    return {
        "PAGES": PAGES,
        "CHOICES": CHOICES,
        "NUMBERS": NUMBERS,
        "LONG": LONG,
        "LOCKED": LOCKED,
    }


def page(resource):
    return PAGES.get(resource) or abort(404)


@web.get("/")
def dashboard():
    db = get_db()
    counts = {}
    for name in PAGES:
        sql = f"SELECT count(*) FROM {repo.table_of(name)}"
        if name in repo.ENTITIES:
            sql += " JOIN entities e USING (id) WHERE e.archived_at IS NULL"
        counts[name] = db.execute(sql).fetchone()[0]
    open_cases = db.execute(
        "SELECT * FROM cases WHERE status='open' ORDER BY updated_at DESC LIMIT 8"
    ).fetchall()
    activity = db.execute(
        "SELECT * FROM audit_logs ORDER BY id DESC LIMIT 12"
    ).fetchall()
    return render_template(
        "dashboard.html", counts=counts, open_cases=open_cases, activity=activity
    )


@web.get("/search")
def find():
    q = request.args.get("q", "").strip()
    kind = request.args.get("type", "")
    return render_template(
        "search.html", q=q, kind=kind, results=search.run(q, kind) if q else []
    )


@web.get("/r/<resource>")
def index(resource):
    info = page(resource)
    number = max(request.args.get("page", 1, int), 1)
    rows = repo.list_(resource, 51, (number - 1) * 50)
    return render_template(
        "list.html",
        resource=resource,
        info=info,
        rows=rows[:50],
        number=number,
        more=len(rows) > 50,
    )


@web.get("/r/<resource>/new")
def new(resource):
    return render_template(
        "record.html", resource=resource, info=page(resource), row=None
    )


@web.get("/r/<resource>/<int:rid>")
def show(resource, rid):
    info = page(resource)
    row = repo.get(resource, rid)
    links = {
        child: repo.links(resource, rid, child) for child in EXTRAS.get(resource, [])
    }
    aliases, identifiers = [], []
    if resource in repo.ENTITIES:
        db = get_db()
        aliases = db.execute(
            "SELECT * FROM aliases WHERE entity_id=?", (rid,)
        ).fetchall()
        identifiers = [
            present("identifiers", dict(r))
            for r in db.execute("SELECT * FROM identifiers WHERE entity_id=?", (rid,))
        ]
    return render_template(
        "record.html",
        resource=resource,
        info=info,
        row=row,
        links=links,
        aliases=aliases,
        identifiers=identifiers,
        entity=resource in repo.ENTITIES,
    )
