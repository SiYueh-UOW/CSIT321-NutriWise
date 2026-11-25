"""End-to-end API tests on an in-memory SQLite database (no MySQL needed).
Run with:  pytest -q
"""
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.main import app
from app.models import Allergen, DietaryPreference, Role, User, UserDetails
from app.security import hash_password


@pytest.fixture()
def env():
    engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    Session = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    with Session() as s:
        admin_role = Role(name="ADMIN", access_type="ADMIN")
        user_role = Role(name="USER", access_type="USER")
        s.add_all([admin_role, user_role,
                   Allergen(name="Fish"), Allergen(name="Dairy"),
                   DietaryPreference(name="Vegetarian")])
        s.flush()
        admin = User(email="admin@test.com", password_hash=hash_password("adminpass1"), role_id=admin_role.role_id)
        admin.details = UserDetails(display_name="Admin")
        s.add(admin)
        s.commit()

    def override():
        db = Session()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override
    yield TestClient(app), Session
    app.dependency_overrides.clear()


def register_and_login(client, email="alice@test.com", pw="password123"):
    r = client.post("/auth/register", json={"email": email, "password": pw, "full_name": "Alice Tan"})
    assert r.status_code == 201, r.text
    r = client.post("/auth/login", json={"email": email, "password": pw})
    assert r.status_code == 200, r.text
    return {"Authorization": f"Bearer {r.json()['access_token']}"}, r.json()


def test_auth_flow_and_roles(env):
    client, _ = env
    headers, login = register_and_login(client)
    assert login["user"]["role"] == "user"
    assert login["user"]["full_name"] == "Alice Tan"

    # duplicate email, wrong password, no token
    assert client.post("/auth/register", json={"email": "ALICE@test.com", "password": "password123", "full_name": "x"}).status_code == 409
    assert client.post("/auth/login", json={"email": "alice@test.com", "password": "nope"}).status_code == 401
    assert client.get("/users/me").status_code == 401
    assert client.get("/users/me", headers=headers).json()["email"] == "alice@test.com"

    # role separation, enforced by the server
    assert client.get("/admin/roles", headers=headers).status_code == 403
    r = client.post("/auth/login", json={"email": "admin@test.com", "password": "adminpass1"})
    assert r.json()["user"]["role"] == "admin"
    admin_headers = {"Authorization": f"Bearer {r.json()['access_token']}"}
    assert client.get("/admin/roles", headers=admin_headers).status_code == 200
    assert client.get("/me/profile", headers=admin_headers).status_code == 403  # admin can't use user endpoints


def test_profile_goals(env):
    client, _ = env
    h, _ = register_and_login(client)

    p = client.get("/me/profile", headers=h).json()
    assert p["bmi"] is None
    p = client.put("/me/profile", headers=h, json={"height_cm": 170, "weight_kg": 65}).json()
    assert p["bmi"] == 22.5

    g = client.get("/me/goals", headers=h).json()
    assert (g["calories"], g["protein_g"], g["water_ml"], g["omega3_g"]) == (2000, 60, 2000, 1.6)

    g = client.put("/me/goals", headers=h, json={
        "calories": 1800, "protein_g": 90, "water_ml": 2500,
        "diets": ["Vegetarian"], "allergies": ["Fish"]}).json()
    assert g["calories"] == 1800 and g["diets"] == ["Vegetarian"] and g["allergies"] == ["Fish"]
    assert g["omega3_g"] == 1.6  # kept from the previous goal row
    bad = client.put("/me/goals", headers=h, json={
        "calories": 1800, "protein_g": 90, "water_ml": 2500, "diets": ["Nope"], "allergies": []})
    assert bad.status_code == 400


def test_food_logging_summary_water_reports(env):
    client, _ = env
    h, _ = register_and_login(client)

    salmon = client.post("/foods", headers=h, json={
        "name": "Salmon", "calories_kcal": 208, "protein_g": 22, "omega3_g": 2.2, "omega6_g": 0.8}).json()
    rice = client.post("/foods", headers=h, json={"name": "Rice", "calories_kcal": 130, "protein_g": 2.7}).json()
    assert [f["name"] for f in client.get("/foods?q=salm", headers=h).json()] == ["Salmon"]

    log = client.post("/food-logs", headers=h, json={
        "food_id": salmon["id"], "quantity": 150, "meal_type": "DINNER"}).json()
    assert log["calories_kcal"] == 312 and log["omega3_g"] == 3.3 and log["food_name"] == "Salmon"
    client.post("/food-logs", headers=h, json={"food_id": rice["id"], "quantity": 200, "meal_type": "LUNCH"})
    assert len(client.get("/food-logs", headers=h).json()) == 2

    # edit recomputes the snapshot (US#37)
    upd = client.put(f"/food-logs/{log['id']}", headers=h, json={"quantity": 200}).json()
    assert upd["calories_kcal"] == 416

    client.post("/water", headers=h, json={"amount_ml": 250})
    client.post("/water", headers=h, json={"amount_ml": 500})
    assert client.get("/water", headers=h).json()["total_ml"] == 750

    s = client.get("/summary", headers=h).json()
    assert s["calories_kcal"] == 416 + 260
    assert s["water_ml"] == 750
    assert s["omega3_sources"][0]["food_name"] == "Salmon"
    assert s["goals"]["calories"] == 2000

    day = s["day"]
    rep = client.get(f"/reports/daily-totals?start={day}&end={day}", headers=h).json()
    assert len(rep) == 1 and rep[0]["calories_kcal"] == 676 and rep[0]["water_ml"] == 750
    assert client.get(f"/reports/daily-totals?start={day}&end=2000-01-01", headers=h).status_code == 400

    # delete (US#38) and water reset
    assert client.delete(f"/food-logs/{log['id']}", headers=h).status_code == 204
    assert client.get("/summary", headers=h).json()["calories_kcal"] == 260
    assert client.delete("/water", headers=h).status_code == 204
    assert client.get("/water", headers=h).json()["total_ml"] == 0


def test_users_cannot_touch_each_others_logs(env):
    client, _ = env
    a, _ = register_and_login(client, "a@test.com")
    b, _ = register_and_login(client, "b@test.com")
    food = client.post("/foods", headers=a, json={"name": "Egg", "calories_kcal": 155, "protein_g": 13}).json()
    log = client.post("/food-logs", headers=a, json={"food_id": food["id"], "quantity": 100, "meal_type": "BREAKFAST"}).json()
    assert client.put(f"/food-logs/{log['id']}", headers=b, json={"quantity": 1}).status_code == 404
    assert client.delete(f"/food-logs/{log['id']}", headers=b).status_code == 404
    assert client.get("/food-logs", headers=b).json() == []


def test_suspension_and_account_deletion(env):
    client, Session = env
    h, _ = register_and_login(client)

    with Session() as s:
        u = s.query(User).filter_by(email="alice@test.com").one()
        u.account_status = "SUSPENDED"
        s.commit()
    assert client.get("/users/me", headers=h).status_code == 403          # existing token stops working
    assert client.post("/auth/login", json={"email": "alice@test.com", "password": "password123"}).status_code == 403

    with Session() as s:
        u = s.query(User).filter_by(email="alice@test.com").one()
        u.account_status = "ACTIVE"
        s.commit()
    assert client.get("/users/me", headers=h).status_code == 200

    # suspending the ROLE blocks everyone with that role
    with Session() as s:
        s.query(Role).filter_by(name="USER").one().status = "SUSPENDED"
        s.commit()
    assert client.get("/users/me", headers=h).status_code == 403
    with Session() as s:
        s.query(Role).filter_by(name="USER").one().status = "ACTIVE"
        s.commit()

    assert client.delete("/me", headers=h).status_code == 204              # US#25
    assert client.post("/auth/login", json={"email": "alice@test.com", "password": "password123"}).status_code == 401
