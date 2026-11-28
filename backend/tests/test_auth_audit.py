"""Auth auditing: SQLite isolation, no MySQL credentials needed.

From backend/ run:
    python -m pytest -q tests/test_auth_audit.py
"""

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.audit_log_model import AuditLog
from app.models import Role, User
from app.routers.auth import router
from app.security import hash_password


@pytest.fixture()
def env():
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)
    with SessionLocal() as db:
        db.add_all([
            Role(role_id=1, name="ADMIN", access_type="ADMIN", status="ACTIVE"),
            Role(role_id=2, name="USER", access_type="USER", status="ACTIVE"),
        ])
        db.commit()
        db.add_all([
            User(user_id=1, email="admin@test.invalid", password_hash=hash_password("correctPass123!"), role_id=1),
            User(user_id=2, email="blocked@test.invalid", password_hash=hash_password("correctPass123!"), role_id=2, account_status="SUSPENDED"),
        ])
        db.commit()

    app = FastAPI()
    app.include_router(router)

    def override_db():
        with SessionLocal() as db:
            yield db

    app.dependency_overrides[get_db] = override_db
    yield TestClient(app), SessionLocal
    engine.dispose()


def test_auth_event_commit_and_privacy(env):
    client, SessionLocal = env
    assert client.post("/auth/login", json={"email": "none@test.invalid", "password": "badSecret!"}).status_code == 401
    assert client.post("/auth/login", json={"email": "admin@test.invalid", "password": "badSecret!"}).status_code == 401
    assert client.post("/auth/login", json={"email": "blocked@test.invalid", "password": "correctPass123!"}).status_code == 403
    r = client.post("/auth/login", json={"email": "admin@test.invalid", "password": "correctPass123!"})
    assert r.status_code == 200, r.text
    assert r.json()["user"]["role"] == "admin"
    assert r.json()["access_token"]
    with SessionLocal() as db:
        rows = db.scalars(select(AuditLog).order_by(AuditLog.audit_log_id)).all()
        assert [row.action for row in rows] == [
            "AUTH_LOGIN_FAILED", "AUTH_LOGIN_FAILED", "AUTH_LOGIN_FAILED_SUSPENDED", "AUTH_LOGIN_SUCCESS"
        ]
        assert rows[0].user_id is None and rows[1].user_id is None
        assert rows[0].entity_id is None and rows[1].entity_id is None
        assert rows[2].user_id == 2 and rows[3].user_id == 1
        audit_content = " ".join(f"{x.action} {x.description}" for x in rows)
        assert "badSecret!" not in audit_content
        assert "correctPass123!" not in audit_content
        assert "@test.invalid" not in audit_content
        assert r.json()["access_token"] not in audit_content


def test_success_login_and_me(env):
    client, _ = env
    login = client.post("/auth/login", json={"email": "ADMIN@TEST.INVALID", "password": "correctPass123!"})
    assert login.status_code == 200
    r = client.get("/users/me", headers={"Authorization": f"Bearer {login.json()['access_token']}"})
    assert r.status_code == 200 and r.json()["role"] == "admin"
