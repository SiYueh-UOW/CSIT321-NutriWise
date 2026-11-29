"""Phase 2C.9: endpoint regression tests, SQLite in-memory integration."""
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.models import Role, User, UserDetails
from app.audit_log_model import AuditLog
from app.routers.auth import router as auth_router
from app.security import hash_password


@pytest.fixture()
def env():
    engine = create_engine(
        "sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )
    Base.metadata.create_all(engine)
    SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)
    with SessionLocal() as db:
        db.add_all([
            Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"),
            Role(role_id=2, name="ADMIN", access_type="ADMIN", status="ACTIVE"),
        ])
        db.commit()
        for uid, role in [(1, 1), (2, 1), (3, 2)]:
            db.add(User(
                user_id=uid, email=f"phase2c9-{uid}@test.invalid", role_id=role,
                password_hash=hash_password("ExamplePassword123!"),
                details=UserDetails(display_name="Example Test User"),
            ))
        db.commit()

    app = FastAPI()
    app.include_router(auth_router)

    def override_db():
        with SessionLocal() as db:
            yield db

    app.dependency_overrides[get_db] = override_db
    with TestClient(app) as client:
        yield client, SessionLocal
    engine.dispose()


def login(client, uid):
    response = client.post("/auth/login", json={
        "email": f"phase2c9-{uid}@test.invalid",
        "password": "ExamplePassword123!",
    })
    assert response.status_code == 200, response.text
    return {"Authorization": "Bearer " + response.json()["access_token"]}


def test_logout_all_revokes_all_tokens_and_allows_new_login(env):
    client, SessionLocal = env
    token_1 = login(client, 1)
    token_2 = login(client, 1)
    assert client.get("/users/me", headers=token_1).status_code == 200
    assert client.post("/auth/logout-all", headers=token_1).status_code == 204
    assert client.get("/users/me", headers=token_1).status_code == 401
    assert client.get("/users/me", headers=token_2).status_code == 401
    assert client.post("/auth/logout-all", headers=token_2).status_code == 401
    token_new = login(client, 1)
    assert client.get("/users/me", headers=token_new).status_code == 200
    with SessionLocal() as db:
        assert db.get(User, 1).token_version == 1
        events = list(db.scalars(select(AuditLog).where(AuditLog.action == "AUTH_LOGOUT_ALL")))
        assert len(events) == 1
        assert events[0].user_id == 1


def test_logout_all_does_not_affect_other_users(env):
    client, _ = env
    first = login(client, 1)
    other = login(client, 2)
    assert client.post("/auth/logout-all", headers=first).status_code == 204
    assert client.get("/users/me", headers=other).status_code == 200


def test_logout_all_supports_admin_and_requires_auth(env):
    client, _ = env
    assert client.post("/auth/logout-all").status_code == 401
    admin = login(client, 3)
    assert client.post("/auth/logout-all", headers=admin).status_code == 204
    assert client.get("/users/me", headers=admin).status_code == 401
