# SSS-DB

A local, offline-first database for organizing research and investigation records from lawful sources. Built with Flask and SQLite, and runs entirely on your own computer.

This is an independent project. It is not an official government system.

## Features

- Persons, organizations, locations and digital accounts, with aliases and identifiers
- Sources and observations with confidence and verification status
- Cases that link entities, observations and sources
- Connections between records, with a relationship graph
- Full-text search with partial matching
- JSON import with a check before saving (see the example file on the Import page)
- Markdown export of cases and records
- Passphrase lock with a recovery key and 15-minute idle timeout
- Append-only, hash-chained audit log
- Light and dark themes, responsive layout

Every field describing a person may be left empty, so a record can start from a single known detail.

## Requirements

- Linux (developed for Fedora)
- Python 3 with SQLite 3.34 or later (FTS5 trigram search)

## Setup

```bash
git clone https://github.com/dvrone/intelligence-db.git
cd intelligence-db
python3 -m venv .venv
source .venv/bin/activate          # fish: source .venv/bin/activate.fish
pip install -r requirements.txt
python manage.py                   # set a passphrase (12+ characters)
python run.py
```

Open <http://127.0.0.1:5000>. The database is created on first run at `database/sss.db`.

`manage.py` prints a **recovery key** once. Keep it on paper or in a password manager.

## Forgotten passphrase

Use **Forgot your passphrase?** on the lock screen and enter the recovery key. Each key works once, and a new one is shown after a reset. Without the key, run `python manage.py` again; your records are kept.

## Using it

- A new observation or connection cannot start as `confirmed`. Save it, link a supporting source, then change the status.
- Allegations and hypotheses can never be confirmed. Record the proof as a new observation.
- An observation's title, content, date and assertion type cannot be edited. Add a new observation instead.
- A connection documents a link. It does not imply wrongdoing.
- Press `/` to jump to search.

## Tests

```bash
pip install -r requirements-dev.txt
python -m pytest
```

## Security

- The server listens on `127.0.0.1` only and has no HTTPS. Do not expose it to a network.
- **Data is not encrypted on disk.** The passphrase protects the web app, not the database file. Anyone with access to your files can read it or reset the passphrase. Use full-disk encryption (LUKS).
- Never commit `database/sss.db`, evidence files or backups. `.gitignore` excludes them; check `git status` before pushing.
- You are responsible for following the data protection laws that apply to the information you store.

## Project layout

```text
app/           routes, repositories, services, templates, static files
database/      schema.sql and DESIGN.md
storage/       local files (not committed)
tests/         pytest suite
manage.py      set or reset the passphrase
run.py         start the server
```

## Roadmap

- Evidence uploads with SHA-256 verification
- Timeline
- Reports, export, backup and restore
- Offline PWA shell and optional encryption

`database/DESIGN.md` describes the original schema design.

Graph rendering uses [Cytoscape.js](https://js.cytoscape.org/), included under its own license in `app/static/vendor/`.
