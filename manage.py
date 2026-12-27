"""Set or reset the passphrase and get a new recovery key:  python manage.py"""

import getpass
import sys

from app import create_app
from app.db import transaction
from app.services import passphrase

first = getpass.getpass(f"New passphrase ({passphrase.MIN_LENGTH}+ characters): ")
if len(first) < passphrase.MIN_LENGTH:
    sys.exit("Too short. Nothing changed.")
if first != getpass.getpass("Repeat it: "):
    sys.exit("They do not match. Nothing changed.")
with create_app().app_context(), transaction() as con:
    key = passphrase.save(con, first)
print(
    "Passphrase saved. Recovery key, shown only once:\n\n   ",
    key,
    "\n\nWrite it down and keep it away from this computer.",
)
