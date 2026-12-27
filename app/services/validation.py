import re
from datetime import date

DATES = {
    "birth_date",
    "age_as_of",
    "publication_date",
    "access_date",
    "observed_at",
    "valid_from",
    "valid_to",
    "event_date",
    "end_date",
}
SYSTEM = {"id", "entity_type", "created_at", "updated_at", "created_by", "archived_at"}


class ValidationError(ValueError):
    pass


def check_date(name, value):
    """Accept YYYY, YYYY-MM or YYYY-MM-DD, with an optional time."""
    m = re.fullmatch(r"(\d{4})(?:-(\d\d)(?:-(\d\d)(?:T[\d:.+\-]+Z?)?)?)?", value)
    try:
        date(int(m[1]), int(m[2] or 1), int(m[3] or 1))
    except (TypeError, ValueError):
        raise ValidationError(f"{name}: invalid date") from None


def clean(data, columns):
    """Whitelist fields, check types, turn blank strings into NULL."""
    if not isinstance(data, dict):
        raise ValidationError("expected a JSON object")
    out = {}
    for name, value in data.items():
        if name not in columns or name in SYSTEM:
            raise ValidationError(f"unknown or read-only field: {name}")
        if isinstance(value, str):
            value = value.strip() or None
        if value is not None:
            kind = columns[name]
            expected = {"TEXT": str, "INTEGER": int, "REAL": (int, float)}[kind]
            if not isinstance(value, expected):
                raise ValidationError(f"{name}: expected {kind.lower()}")
            if name in DATES:
                check_date(name, value)
        out[name] = value
    return out


def normalize_identifier(kind, value):
    if kind in ("email", "domain"):
        return value.lower()
    if kind == "phone":
        return re.sub(r"[^\d+]", "", value) or None
    return value
