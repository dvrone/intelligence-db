import secrets

from werkzeug.security import check_password_hash, generate_password_hash

MIN_LENGTH = 12


def normalize(key):
    return key.replace("-", "").replace(" ", "").lower()


def save(con, phrase):
    """Set the passphrase and issue a new recovery key. Only hashes are stored."""
    con.execute(
        "INSERT INTO users(username,password_hash,role,can_view_sensitive) VALUES ('admin',?,'admin',1) "
        "ON CONFLICT(username) DO UPDATE SET password_hash=excluded.password_hash",
        (generate_password_hash(phrase),),
    )
    raw = secrets.token_hex(16)  # 128 random bits
    con.execute(
        "INSERT INTO app_settings(key,value) VALUES ('recovery_hash',?) "
        "ON CONFLICT(key) DO UPDATE SET value=excluded.value",
        (generate_password_hash(raw),),
    )
    return "-".join(raw[i : i + 4] for i in range(0, 32, 4))


def key_matches(con, key):
    row = con.execute(
        "SELECT value FROM app_settings WHERE key='recovery_hash'"
    ).fetchone()
    return bool(row) and check_password_hash(row[0], normalize(key))
