"""Set or reset the passphrase:  python manage.py"""

import getpass
import sys

from werkzeug.security import generate_password_hash

from app import create_app
from app.db import transaction

first = getpass.getpass("New passphrase (12+ characters): ")
if len(first) < 12:
    sys.exit("Too short. Nothing changed.")
if first != getpass.getpass("Repeat it: "):
    sys.exit("They do not match. Nothing changed.")
with create_app().app_context(), transaction() as con:
    con.execute(
        "INSERT INTO users(username,password_hash,role,can_view_sensitive) VALUES ('admin',?,'admin',1) "
        "ON CONFLICT(username) DO UPDATE SET password_hash=excluded.password_hash",
        (generate_password_hash(first),),
    )
print("Passphrase saved.")
