"""Phase 2C.1: end-to-end historical nutrition integrity, using isolated SQLite.

Exercises the real food-log, admin nutrient editor, summary/report and custom
nutrient goal endpoints with FastAPI TestClient. Auth is overridden ONLY to
simulate the selected user/admin; ownership checks in the route still run.
No MySQL tables, live records or production credentials are touched.
"""
from datetime import date, datetime
from decimal import Decimal

import pytest
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app import audit_log_model, nutrient_models  # noqa: F401: register SQLAlchemy tables
from app.custom_nutrient_goal_model import UserCustomNutrientGoal
from app.database import Base, get_db
from app.deps import require_admin, require_user
from app.models import Food, FoodLog, Role, User
from app.nutrient_models import FoodLogNutrientValue, FoodNutrientValue, NutrientDefinition
from app.routers import custom_nutrient_goals, food_logs, food_nutrient_values, summary

DAY1 = date(2026, 11, 20)
DAY2 = date(2026, 11, 21)


@pytest.fixture()
def env(monkeypatch):
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    Sessions = sessionmaker(bind=engine, expire_on_commit=False)
    with Sessions() as db:
        db.add_all([
            Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"),
            Role(role_id=2, name="ADMIN", access_type="ADMIN", status="ACTIVE"),
        ])
        db.commit()
        db.add_all([
            User(user_id=1, role_id=1, email="one@testing.invalid", password_hash="test"),
            User(user_id=2, role_id=1, email="two@testing.invalid", password_hash="test"),
            User(user_id=3, role_id=2, email="admin@testing.invalid", password_hash="test"),
            Food(food_id=1, name="Test Fish", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=250, protein_g=20,
                 omega3_g=Decimal("1.250"), omega6_g=None),
            Food(food_id=2, name="Unmeasured Food", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=100, protein_g=3),
            NutrientDefinition(nutrient_id=1, code="vitamin_d", name="Vitamin D",
                               unit="mcg", is_active=True),
            NutrientDefinition(nutrient_id=2, code="zinc", name="Zinc",
                               unit="mg", is_active=True),
        ])
        db.commit()
        db.add_all([
            FoodNutrientValue(food_id=1, nutrient_id=1, amount=Decimal("10.0000")),
            FoodNutrientValue(food_id=1, nutrient_id=2, amount=Decimal("0.0000")),
        ])
        db.commit()

    app = FastAPI()
    for router in (food_logs.router, custom_nutrient_goals.router,
                   food_nutrient_values.router, summary.router):
        app.include_router(router)

    def override_db():
        with Sessions() as db:
            yield db

    def override_user(x_test_user: int = Header(default=1), db: Session = Depends(get_db)):
        user = db.get(User, x_test_user)
        if user is None or user.role_id != 1:
            raise HTTPException(401, "Unauthenticated test user")
        return user

    def override_admin(db: Session = Depends(get_db)):
        return db.get(User, 3)

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[require_user] = override_user
    app.dependency_overrides[require_admin] = override_admin
    monkeypatch.setattr(custom_nutrient_goals, "local_today", lambda: DAY1)
    try:
        with TestClient(app) as client:
            yield client, Sessions
    finally:
        engine.dispose()


def _log(client, food_id=1, qty=100, user=1, day="2026-11-20"):
    return client.post("/food-logs", headers={"X-Test-User": str(user)}, json={
        "food_id": food_id, "quantity": qty, "meal_type": "LUNCH",
        "logged_at": day + "T12:00:00",
    })


def _goal(client, target, user=1):
    return client.put(
        "/me/custom-nutrient-goals", headers={"X-Test-User": str(user)},
        json={"values": [{"nutrient_id": 1, "target_amount": target}]},
    )


def _vitamin(summary_data):
    return next(v for v in summary_data["custom_nutrients"] if v["nutrient_id"] == 1)


def test_fixed_and_custom_historical_snapshots_survive_catalogue_edits(env):
    client, Sessions = env
    created = _log(client)
    assert created.status_code == 201, created.text
    log_id = created.json()["id"]
    with Sessions() as db:
        food = db.get(Food, 1)
        food.calories_kcal = 900
        food.protein_g = 99
        food.omega3_g = Decimal("9.999")
        food.omega6_g = Decimal("2.000")  # Previously unknown.
        db.commit()

    admin_update = client.put("/admin/food-nutrients/1", json={
        "values": [{"nutrient_id": 1, "amount": 40}]
    })
    assert admin_update.status_code == 200, admin_update.text

    # Merely reading the old day never uses the current catalogue.
    before = client.get("/summary?day=2026-11-20").json()
    assert before["calories_kcal"] == 250
    assert before["protein_g"] == 20
    assert before["omega3_g"] == 1.25
    assert before["omega6_g"] == 0
    assert _vitamin(before)["amount"] == 10

    edited = client.put(f"/food-logs/{log_id}", json={"quantity": 200})
    assert edited.status_code == 200, edited.text
    body = edited.json()
    assert body["calories_kcal"] == 500  # NOT 1800 from current catalogue.
    assert body["protein_g"] == 40       # NOT 198.
    assert body["omega3_g"] == 2.5      # NOT 19.998.
    assert body["omega6_g"] == 0        # Original NULL stays unknown.
    assert body["custom_nutrients"][0]["amount"] == 20  # NOT 80.

    updated_day = client.get("/summary?day=2026-11-20").json()
    assert updated_day["calories_kcal"] == 500
    assert _vitamin(updated_day)["amount"] == 20
    report = client.get("/reports/daily-totals?start=2026-11-20&end=2026-11-20").json()
    assert report[0]["calories_kcal"] == 500
    assert _vitamin(report[0])["amount"] == 20
    with Sessions() as db:
        row = db.get(FoodLog, log_id)
        assert row.omega6_g is None  # The stored unknown is not rewritten to zero.


def test_old_log_scales_even_when_food_is_no_longer_linked(env):
    client, Sessions = env
    log_id = _log(client, qty=100).json()["id"]
    with Sessions() as db:
        db.get(FoodLog, log_id).food_id = None  # Simulate FK ON DELETE SET NULL.
        db.commit()
    response = client.put(f"/food-logs/{log_id}", json={"quantity": 150})
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["calories_kcal"] == 375
    assert body["protein_g"] == 30
    assert body["custom_nutrients"][0]["amount"] == 15


def test_inactive_nutrient_preserves_history_but_not_new_snapshots(env):
    client, Sessions = env
    old_id = _log(client).json()["id"]
    with Sessions() as db:
        db.get(NutrientDefinition, 1).is_active = False
        db.commit()
    old = client.get("/summary?day=2026-11-20").json()
    assert _vitamin(old)["amount"] == 10
    assert _vitamin(old)["is_active"] is False
    newer = _log(client, day="2026-11-21").json()
    assert [v["nutrient_id"] for v in newer["custom_nutrients"]] == [2]
    old_edit = client.put(f"/food-logs/{old_id}", json={"quantity": 200}).json()
    assert next(v for v in old_edit["custom_nutrients"] if v["nutrient_id"] == 1)["amount"] == 20
    with Sessions() as db:
        assert db.get(FoodLogNutrientValue, (old_id, 1)).amount == Decimal("20.0000")
        assert db.get(FoodLogNutrientValue, (newer["id"], 1)) is None


def test_known_zero_and_unknown_are_distinct_in_daily_and_range_reports(env):
    client, _ = env
    assert _log(client, food_id=1).status_code == 201  # Known vitamin D 10 and zinc zero
    assert _log(client, food_id=2).status_code == 201  # Both missing
    day = client.get("/summary?day=2026-11-20").json()
    assert day["food_log_count"] == 2
    assert _vitamin(day)["recorded_food_logs"] == 1
    assert _vitamin(day)["total_food_logs"] == 2
    zinc = next(v for v in day["custom_nutrients"] if v["nutrient_id"] == 2)
    assert zinc["amount"] == 0
    assert zinc["recorded_food_logs"] == 1
    assert zinc["total_food_logs"] == 2
    days = client.get("/reports/daily-totals?start=2026-11-20&end=2026-11-21").json()
    assert days[0]["food_log_count"] == 2
    assert days[1]["food_log_count"] == 0
    assert days[1]["custom_nutrients"] == []


def test_user_ownership_for_logs_summaries_goals_and_reports(env):
    client, _ = env
    first = _log(client, qty=100, user=1).json()
    assert _goal(client, 15, user=1).status_code == 200
    second = _log(client, qty=200, user=2).json()
    assert _goal(client, 40, user=2).status_code == 200
    assert first["id"] != second["id"]
    for user_id, own_log_id, other_log_id, expected_vitamin, expected_goal in (
        (1, first["id"], second["id"], 10, 15),
        (2, second["id"], first["id"], 20, 40),
    ):
        headers = {"X-Test-User": str(user_id)}
        listing = client.get("/food-logs?day=2026-11-20", headers=headers).json()
        assert [entry["id"] for entry in listing] == [own_log_id]
        assert client.put(f"/food-logs/{other_log_id}", json={"quantity": 300},
                          headers=headers).status_code == 404
        assert client.delete(f"/food-logs/{other_log_id}", headers=headers).status_code == 404
        day = client.get("/summary?day=2026-11-20", headers=headers).json()
        assert _vitamin(day)["amount"] == expected_vitamin
        assert day["custom_nutrient_goals"][0]["target_amount"] == expected_goal
        report = client.get("/reports/daily-totals?start=2026-11-20&end=2026-11-20",
                            headers=headers).json()
        assert _vitamin(report[0])["amount"] == expected_vitamin
        goals = client.get("/me/custom-nutrient-goals?day=2026-11-20", headers=headers).json()
        assert goals[0]["target_amount"] == expected_goal


def test_goal_history_and_clear_do_not_rewrite_prior_dates(env, monkeypatch):
    client, Sessions = env
    assert _goal(client, 15).status_code == 200
    monkeypatch.setattr(custom_nutrient_goals, "local_today", lambda: DAY2)
    assert _goal(client, 20).status_code == 200
    assert client.get("/me/custom-nutrient-goals?day=2026-11-20").json()[0]["target_amount"] == 15
    assert client.get("/me/custom-nutrient-goals?day=2026-11-21").json()[0]["target_amount"] == 20
    assert _goal(client, None).status_code == 200
    assert client.get("/me/custom-nutrient-goals?day=2026-11-21").json()[0]["target_amount"] is None
    assert client.get("/summary?day=2026-11-20").json()["custom_nutrient_goals"][0]["target_amount"] == 15
    assert client.get("/summary?day=2026-11-21").json()["custom_nutrient_goals"] == []
    with Sessions() as db:
        assert db.get(UserCustomNutrientGoal, (1, 1, DAY1)).target_amount == 15
        assert db.get(UserCustomNutrientGoal, (1, 1, DAY2)).target_amount is None


def test_invalid_quantities_cannot_corrupt_food_logs(env):
    client, Sessions = env
    log_id = _log(client).json()["id"]
    for value in (0, -1, 0.001, 100000000, 1e99):
        assert client.put(f"/food-logs/{log_id}", json={"quantity": value}).status_code == 422
        assert client.post("/food-logs", json={
            "food_id": 1, "quantity": value, "meal_type": "LUNCH",
        }).status_code == 422
    with Sessions() as db:
        log = db.get(FoodLog, log_id)
        assert log.quantity == 100
        assert db.get(FoodLogNutrientValue, (log_id, 1)).amount == 10
        assert len(db.scalars(select(FoodLog)).all()) == 1


def test_fixed_nutrient_overflow_rolls_back_all_changes(env):
    client, Sessions = env
    log_id = _log(client).json()["id"]
    # 250 kcal per 100g -> 125,000,000 kcal, larger than DECIMAL(10,2).
    response = client.put(f"/food-logs/{log_id}", json={"quantity": 50000000})
    assert response.status_code == 422, response.text
    with Sessions() as db:
        log = db.get(FoodLog, log_id)
        assert log.quantity == 100
        assert log.calories_kcal == 250
        assert db.get(FoodLogNutrientValue, (log_id, 1)).amount == 10


def test_delete_log_keeps_other_users_untouched(env):
    client, Sessions = env
    one = _log(client, user=1).json()["id"]
    two = _log(client, user=2).json()["id"]
    assert client.delete(f"/food-logs/{one}").status_code == 204
    assert client.get("/summary?day=2026-11-20").json()["custom_nutrients"] == []
    other = client.get("/summary?day=2026-11-20", headers={"X-Test-User": "2"}).json()
    assert _vitamin(other)["amount"] == 10
    with Sessions() as db:
        assert db.get(FoodLogNutrientValue, (one, 1)) is None
        assert db.get(FoodLogNutrientValue, (two, 1)) is not None


def test_fixed_nutrient_overflow_on_creation_does_not_create_log(env):
    client, Sessions = env
    response = _log(client, qty=50000000)
    assert response.status_code == 422, response.text
    with Sessions() as db:
        assert db.scalars(select(FoodLog)).all() == []
        assert db.scalars(select(FoodLogNutrientValue)).all() == []


def test_initial_snapshot_decimal_precision_is_database_consistent(env):
    client, Sessions = env
    with Sessions() as db:
        food = db.get(Food, 1)
        food.calories_kcal = Decimal("123.45")
        food.protein_g = Decimal("12.345")
        db.commit()
    created = _log(client, qty=33.33)
    assert created.status_code == 201, created.text
    body = created.json()
    assert body["calories_kcal"] == 41.15  # 123.45 * 0.3333 = 41.146885 -> 41.15
    assert body["protein_g"] == 4.115
    with Sessions() as db:
        row = db.get(FoodLog, body["id"])
        assert row.calories_kcal == Decimal("41.15")
        assert row.protein_g == Decimal("4.115")
