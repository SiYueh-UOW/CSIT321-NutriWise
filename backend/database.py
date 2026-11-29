"""Legacy database import compatibility, without embedded credentials.

The single source of database configuration is app.database, which reads
DATABASE_URL from the backend/.env file or the environment. New backend code
should import from app.database directly.
"""

from app.database import Base, SessionLocal, engine

__all__ = ["Base", "SessionLocal", "engine"]
