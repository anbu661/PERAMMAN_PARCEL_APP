import os
import sys

_BACKEND_DIR = os.path.dirname(os.path.abspath(__file__))
if _BACKEND_DIR not in sys.path:
    sys.path.insert(0, _BACKEND_DIR)

from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

load_dotenv(os.path.join(_BACKEND_DIR, ".env"))
load_dotenv()

raw_url = os.getenv("DATABASE_URL", "").strip()
if not raw_url:
    raise RuntimeError(
        "DATABASE_URL is not configured. Copy backend/.env.example to backend/.env "
        "and set your PostgreSQL connection string."
    )

# Normalize legacy postgres:// URLs (Render, Railway, Heroku, Supabase) for SQLAlchemy 2.0
DATABASE_URL = (
    "postgresql://" + raw_url[len("postgres://") :]
    if raw_url.startswith("postgres://")
    else raw_url
)

engine = create_engine(DATABASE_URL, pool_pre_ping=True, future=True)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine, future=True)


class Base(DeclarativeBase):
    pass


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
