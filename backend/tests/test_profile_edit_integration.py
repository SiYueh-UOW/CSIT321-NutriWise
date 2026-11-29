"""Phase 2C.7 profile editor integration: saved name, birth date and body measurements."""
from datetime import date, timedelta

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
        for id_, email, role in [(11, "one@profile.test", 1), (12, "two@profile.test", 1), (13, "admin@profile.test", 2)]:
            u = User(user_id=id_, email=email, role_id=role, password_hash=hash_password("Example123!"))
            u.details = UserDetails(display_name=f"User {id_}")
            db.add(u)
        db.commit()
    app = FastAPI()
    app.include_router(auth_router)
    app.include_router(me_router)

    def get_test_db():
        with SessionLocal() as db:
            yield db
    app.dependency_overrides[get_db] = get_test_db
    with TestClient(app) as client:
        yield client, SessionLocal
    engine.dispose()


def login(client, address="one@profile.test"):
    res = client.post("/auth/login", json={"email": address, "password": "Example123!"})
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def test_profile_updates_all_editable_fields_and_calculates_bmi(env):
    c, _ = env
    h = login(c)
    r = c.put("/me/profile", headers=h, json={
        "display_name": "  Alex Doe  ",
        "height_cm": 175.5,
        "weight_kg": 70.2,
        "date_of_birth": "2001-11-02",
    })
    assert r.status_code == 200, r.text
    data = r.json()
    assert data["display_name"] == "Alex Doe"
    assert data["date_of_birth"] == "2001-11-02"
    assert data["height_cm"] == 175.5
    assert data["weight_kg"] == 70.2
    assert data["bmi"] == round(70.2 / (1.755 ** 2), 1)
    assert data["age_years"] is not None
    assert c.get("/me/profile", headers=h).json() == data


def test_partial_body_update_keeps_name_and_birth_date(env):
    c, _ = env
    h = login(c)
    assert c.put("/me/profile", headers=h, json={
        "display_name": "Alex", "date_of_birth": "2001-11-02",
    }).status_code == 200
    data = c.put("/me/profile", headers=h, json={"height_cm": 180, "weight_kg": 75}).json()
    assert data["display_name"] == "Alex"
    assert data["date_of_birth"] == "2001-11-02"
    assert data["bmi"] == round(75 / (1.8 ** 2), 1)


def test_clearing_optional_birth_date_and_measurements(env):
    c, _ = env
    h = login(c)
    assert c.put("/me/profile", headers=h, json={"date_of_birth": "2001-11-02", "weight_kg": 67}).status_code == 200
    r = c.put("/me/profile", headers=h, json={"date_of_birth": None, "weight_kg": None})
    assert r.status_code == 200, r.text
    assert r.json()["date_of_birth"] is None
    assert r.json()["age_years"] is None
    assert r.json()["weight_kg"] is None


def test_rejects_invalid_name_birth_date_and_measurements(env):
    c, _ = env
    h = login(c)
    for body in [
        {"display_name": "   "},
        {"date_of_birth": "2200-01-01"},
        {"date_of_birth": "1800-01-01"},
        {"height_cm": -1},
        {"weight_kg": 900},
        {"date_of_birth": "nonsense"},
    ]:
        r = c.put("/me/profile", headers=h, json=body)
        assert r.status_code == 422, (body, r.text)


def test_update_is_private_to_current_user(env):
    c, SessionLocal = env
    a = login(c, "one@profile.test")
    b = login(c, "two@profile.test")
    assert c.put("/me/profile", headers=a, json={"display_name": "Only mine"}).status_code == 200
    assert c.get("/me/profile", headers=a).json()["display_name"] == "Only mine"
    assert c.get("/me/profile", headers=b).json()["display_name"] == "User 12"
    with SessionLocal() as db:
        assert db.scalar(select(User).where(User.user_id == 11)).details.display_name == "Only mine"


def test_unauthenticated_and_admin_cannot_edit_user_profile(env):
    c, _ = env
    assert c.put("/me/profile", json={"display_name": "Someone"}).status_code == 401
    admin = login(c, "admin@profile.test")
    assert c.put("/me/profile", headers=admin, json={"display_name": "Someone"}).status_code == 403
