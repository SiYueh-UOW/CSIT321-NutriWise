"""Admin change-own-password integration tests using in-memory SQLite."""

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.models import Role, User, UserDetails
from app.routers.admin_password import router as admin_password_router
from app.routers.auth import router as auth_router
from app.security import hash_password, verify_password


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
            Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"),
            Role(role_id=2, name="ADMIN", access_type="ADMIN", status="ACTIVE"),
        ])
        db.commit()
        for uid, email, role_id in [
            (1, "admin@test.invalid", 2),
            (2, "another-admin@test.invalid", 2),
            (3, "user@test.invalid", 1),
        ]:
            db.add(User(user_id=uid, email=email, role_id=role_id,
                        password_hash=hash_password("OriginalPassword123!"),
                        details=UserDetails(display_name="Test User")))
        db.commit()

    api = FastAPI()
    api.include_router(auth_router)
    api.include_router(admin_password_router)

    def override_db():
        with SessionLocal() as db:
            yield db

    api.dependency_overrides[get_db] = override_db
    with TestClient(api) as client:
        yield client, SessionLocal
    engine.dispose()


def login(client, email="admin@test.invalid", password="OriginalPassword123!"):
    res = client.post("/auth/login", json={"email": email, "password": password})
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def body(current="OriginalPassword123!", new="ChangedPassword456!"):
    return {"current_password": current, "new_password": new}


def test_requires_authenticated_admin(env):
    client, _ = env
    assert client.post("/admin/me/change-password", json=body()).status_code == 401
    normal_user = login(client, "user@test.invalid")
    assert client.post("/admin/me/change-password", headers=normal_user, json=body()).status_code == 403


def test_rejects_wrong_old_same_new_or_overlong_password(env):
    client, _ = env
    auth = login(client)
    for payload, expected in [
        (body(current="WrongPassword123!"), 400),
        (body(new="OriginalPassword123!"), 400),
        (body(new="short"), 422),
        (body(new="é" * 40), 422),
    ]:
        res = client.post("/admin/me/change-password", headers=auth, json=payload)
        assert res.status_code == expected, res.text
    assert login(client)


def test_admin_can_change_own_password_and_revoke_all_tokens(env):
    client, SessionLocal = env
    first = login(client)
    second = login(client)
    another = login(client, "another-admin@test.invalid")
    res = client.post("/admin/me/change-password", headers=first, json=body())
    assert res.status_code == 204, res.text
    assert res.content == b""
    assert client.get("/users/me", headers=first).status_code == 401
    assert client.get("/users/me", headers=second).status_code == 401
    assert client.get("/users/me", headers=another).status_code == 200
    assert client.post("/auth/login", json={"email": "admin@test.invalid", "password": "OriginalPassword123!"}).status_code == 401
    login(client, password="ChangedPassword456!")
    with SessionLocal() as db:
        admin = db.scalar(select(User).where(User.email == "admin@test.invalid"))
        other_admin = db.scalar(select(User).where(User.email == "another-admin@test.invalid"))
        assert admin.token_version == 1
        assert admin.password_hash != "ChangedPassword456!"
        assert verify_password("ChangedPassword456!", admin.password_hash)
        assert verify_password("OriginalPassword123!", other_admin.password_hash)
