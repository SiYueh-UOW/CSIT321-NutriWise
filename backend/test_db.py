r"""Optional manual database connectivity check.

Run from backend/: .\.venv\Scripts\python.exe test_db.py
Importing this module during pytest collection must not connect to MySQL.
The connection URL comes from app.database and backend/.env.
"""

from sqlalchemy import text

from app.database import engine


def check_connection() -> None:
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))


if __name__ == "__main__":
    try:
        check_connection()
        print("Database connection succeeded.")
    except Exception as exc:
        print("Database connection failed:")
        print(type(exc).__name__)
        raise SystemExit(1) from exc
