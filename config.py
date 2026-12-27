from pathlib import Path

BASE = Path(__file__).resolve().parent


class Config:
    DATABASE = BASE / "database" / "sss.db"
    SCHEMA = BASE / "database" / "schema.sql"
    MAX_CONTENT_LENGTH = 1024 * 1024
