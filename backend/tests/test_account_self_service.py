"""Self-service account password changes and account deletion.

In-memory SQLite; no production DB connections. Password fields must never be
returned in an API response.
"""
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.models import Role, User, UserDetails
from app.routers.auth import router as auth_router
from app.routers.me import router as me_router
from app.security import hash_password


@pytest.fixture()
def env():
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)
    with SessionLocal() as db:
        db.add(Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"))
        db.add(Role(role_id=2, name="ADMIN", access_type="ADMIN", status="ACTIVE"))
        db.commit()
        for user_id, email, role_id in [
            (1, "one@test.invalid", 1),
            (2, "two@test.invalid", 1),
            (3, "admin@test.invalid", 2),
        ]:
            u = User(user_id=user_id, email=email, role_id=role_id,
                     password_hash=hash_password("OriginalPassword123!"))
            u.details = UserDetails(display_name=f"User {user_id}")
            db.add(u)
        db.commit()

    api = FastAPI()
    api.include_router(auth_router)
    api.include_router(me_router)

    def db_override():
        with SessionLocal() as db:
            yield db

    api.dependency_overrides[get_db] = db_override
    with TestClient(api) as client:
        yield client, SessionLocal
    engine.dispose()


def login(client, email="one@test.invalid", password="OriginalPassword123!"):
    res = client.post("/auth/login", json={"email": email, "password": password})
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def test_change_password_requires_authentication(env):
    client, _ = env
    r = client.post("/me/change-password", json={"current_password": "OriginalPassword123!", "new_password": "NewPassword123!"})
    assert r.status_code == 401


def test_wrong_current_password_does_not_change_credentials(env):
    client, _ = env
    headers = login(client)
    r = client.post("/me/change-password", headers=headers,
                    json={"current_password": "incorrect123", "new_password": "NewPassword123!"})
    assert r.status_code == 400
    assert login(client)
    assert client.post("/auth/login", json={"email": "one@test.invalid", "password": "NewPassword123!"}).status_code == 401


def test_password_must_be_new_and_long_enough(env):
    client, _ = env
    headers = login(client)
    for body, code in [
        ({"current_password": "OriginalPassword123!", "new_password": "short"}, 422),
        ({"current_password": "OriginalPassword123!", "new_password": "OriginalPassword123!"}, 400),
        ({"current_password": "OriginalPassword123!", "new_password": "é" * 40}, 422),
    ]:
        assert client.post("/me/change-password", headers=headers, json=body).status_code == code


def test_password_change_works_without_affecting_other_accounts(env):
    client, SessionLocal = env
    headers = login(client)
    other_header = login(client, "two@test.invalid")
    r = client.post("/me/change-password", headers=headers,
                    json={"current_password": "OriginalPassword123!", "new_password": "NewPassword123!"})
    assert r.status_code == 204, r.text
    assert r.content == b""
    assert client.post("/auth/login", json={"email": "one@test.invalid", "password": "OriginalPassword123!"}).status_code == 401
    assert login(client, "one@test.invalid", "NewPassword123!")
    assert client.get("/me/profile", headers=other_header).status_code == 200
    with SessionLocal() as db:
        u = db.scalar(select(User).where(User.email == "one@test.invalid"))
        assert u.password_hash != "NewPassword123!"
        assert u.password_hash != "OriginalPassword123!"
        assert db.scalar(select(User).where(User.email == "two@test.invalid")) is not None


def test_account_deletion_clears_account_and_blocks_existing_token(env):
    client, SessionLocal = env
    headers = login(client)
    other_header = login(client, "two@test.invalid")
    assert client.delete("/me", headers=headers).status_code == 204
    assert client.get("/me/profile", headers=headers).status_code == 401
    assert client.post("/auth/login", json={"email": "one@test.invalid", "password": "OriginalPassword123!"}).status_code == 401
    assert client.get("/me/profile", headers=other_header).status_code == 200
    with SessionLocal() as db:
        assert db.scalar(select(User).where(User.email == "one@test.invalid")) is None
        assert db.scalar(select(User).where(User.email == "two@test.invalid")) is not None


def test_admin_cannot_use_user_password_change_endpoint(env):
    client, _ = env
    admin = login(client, "admin@test.invalid")
    assert client.post("/me/change-password", headers=admin,
                       json={"current_password": "OriginalPassword123!", "new_password": "NewPassword123!"}).status_code == 403
