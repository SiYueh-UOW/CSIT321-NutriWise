"""Phase 2B.3: custom nutrient summaries/reports from saved food-log snapshots.

Run from backend/: .\\.venv\\Scripts\\python.exe -m pytest -q tests/test_custom_nutrient_reports.py
Tests are isolated SQLite; do not modify the user's MySQL database.
"""
from datetime import datetime
from decimal import Decimal

import pytest
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app import nutrient_models  # noqa: F401 - register tables
from app.database import Base, get_db
from app.deps import require_user
from app.models import Food, FoodLog, Role, User, WaterLog
from app.nutrient_models import FoodLogNutrientValue, FoodNutrientValue, NutrientDefinition
from app.routers import summary


@pytest.fixture()
def env():
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    SessionFactory = sessionmaker(bind=engine, expire_on_commit=False)
    with SessionFactory() as db:
        db.add(Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"))
        db.commit()
        db.add_all([
            User(user_id=1, role_id=1, email="owner@testing.invalid", password_hash="test"),
            User(user_id=2, role_id=1, email="another@testing.invalid", password_hash="test"),
            Food(food_id=1, name="Salmon", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=200, protein_g=20, omega3_g=Decimal("1.5")),
            Food(food_id=2, name="Rice", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=100, protein_g=3),
            NutrientDefinition(nutrient_id=1, code="vitamin_d", name="Vitamin D",
                               unit="mcg", is_active=False),
            NutrientDefinition(nutrient_id=2, code="zinc", name="Zinc",
                               unit="mg", is_active=True),
        ])
        db.commit()
        db.add_all([
            FoodLog(food_log_id=1, user_id=1, food_id=1, meal_type="LUNCH", quantity=100,
                    serving_unit="g", calories_kcal=200, protein_g=20,
                    omega3_g=Decimal("1.5"), logged_at=datetime(2026, 11, 20, 12)),
            FoodLog(food_log_id=2, user_id=1, food_id=2, meal_type="DINNER", quantity=100,
                    serving_unit="g", calories_kcal=100, protein_g=3,
                    logged_at=datetime(2026, 11, 20, 20)),
            FoodLog(food_log_id=3, user_id=1, food_id=1, meal_type="LUNCH", quantity=100,
                    serving_unit="g", calories_kcal=200, protein_g=20,
                    logged_at=datetime(2026, 11, 21, 12)),
            FoodLog(food_log_id=4, user_id=2, food_id=1, meal_type="LUNCH", quantity=100,
                    serving_unit="g", calories_kcal=200, protein_g=20,
                    logged_at=datetime(2026, 11, 20, 12)),
            WaterLog(water_log_id=1, user_id=1, amount_ml=500,
                     logged_at=datetime(2026, 11, 20, 14)),
            FoodNutrientValue(food_id=1, nutrient_id=1, amount=Decimal("999")),
            FoodLogNutrientValue(food_log_id=1, nutrient_id=1, amount=Decimal("10.1234")),
            FoodLogNutrientValue(food_log_id=1, nutrient_id=2, amount=Decimal("0")),
            FoodLogNutrientValue(food_log_id=3, nutrient_id=1, amount=Decimal("5")),
            FoodLogNutrientValue(food_log_id=4, nutrient_id=1, amount=Decimal("1000")),
        ])
        db.commit()

    app = FastAPI()
    app.include_router(summary.router)

    def override_db():
        with SessionFactory() as db:
            yield db

    def override_user(x_test_user: int = Header(default=1), db: Session = Depends(get_db)):
        user = db.get(User, x_test_user)
        if user is None:
            raise HTTPException(401, "Not authenticated")
        return user

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[require_user] = override_user
    try:
        with TestClient(app) as client:
            yield client, SessionFactory
    finally:
        engine.dispose()


def test_daily_summary_correct_totals_and_coverage(env):
    client, _ = env
    response = client.get("/summary?day=2026-11-20")
    assert response.status_code == 200, response.text
    data = response.json()
    assert data["calories_kcal"] == 300
    assert data["protein_g"] == 23
    assert data["omega3_g"] == 1.5
    assert data["water_ml"] == 500
    assert data["food_log_count"] == 2
    vitamin, zinc = data["custom_nutrients"]
    assert vitamin == {
        "nutrient_id": 1, "code": "vitamin_d", "name": "Vitamin D", "unit": "mcg",
        "amount": 10.1234, "is_active": False,
        "recorded_food_logs": 1, "total_food_logs": 2,
    }
    assert zinc["amount"] == 0  # Explicit 0 is a known measurement, not missing.
    assert zinc["recorded_food_logs"] == 1


def test_report_daily_rows_preserve_empty_days_and_partial_coverage(env):
    client, _ = env
    response = client.get("/reports/daily-totals?start=2026-11-20&end=2026-11-22")
    assert response.status_code == 200, response.text
    days = response.json()
    assert [d["day"] for d in days] == ["2026-11-20", "2026-11-21", "2026-11-22"]
    assert [d["food_log_count"] for d in days] == [2, 1, 0]
    assert days[0]["custom_nutrients"][0]["amount"] == 10.1234
    assert days[1]["custom_nutrients"][0]["amount"] == 5
    assert days[2]["custom_nutrients"] == []
    assert days[2]["calories_kcal"] == 0


def test_multiple_known_foods_are_summed_without_rounding_to_whole_units(env):
    client, Sessions = env
    with Sessions() as db:
        db.add(FoodLogNutrientValue(
            food_log_id=2, nutrient_id=1, amount=Decimal("2.3456")))
        db.commit()
    summary_body = client.get("/summary?day=2026-11-20").json()
    vitamin = summary_body["custom_nutrients"][0]
    assert vitamin["amount"] == 12.469
    assert vitamin["recorded_food_logs"] == 2
    assert vitamin["total_food_logs"] == 2


def test_inactive_and_catalogue_changes_do_not_rewrite_history(env):
    client, Sessions = env
    with Sessions() as db:
        db.get(FoodNutrientValue, (1, 1)).amount = Decimal("999999")
        db.get(NutrientDefinition, 1).is_active = False
        db.commit()
    response = client.get("/summary?day=2026-11-20").json()
    assert response["custom_nutrients"][0]["amount"] == 10.1234
    assert response["custom_nutrients"][0]["is_active"] is False


def test_separate_users_do_not_see_each_others_nutrients(env):
    client, _ = env
    theirs = client.get("/summary?day=2026-11-20", headers={"X-Test-User": "2"}).json()
    assert theirs["food_log_count"] == 1
    assert theirs["custom_nutrients"][0]["amount"] == 1000
    ours = client.get("/summary?day=2026-11-20").json()
    assert ours["custom_nutrients"][0]["amount"] == 10.1234


def test_empty_day_is_unknown_not_zero_for_custom_nutrients(env):
    client, _ = env
    day = client.get("/summary?day=2026-11-22").json()
    assert day["food_log_count"] == 0
    assert day["custom_nutrients"] == []
    assert day["calories_kcal"] == 0


def test_range_validation_and_unauthenticated_user(env):
    client, _ = env
    assert client.get("/reports/daily-totals?start=2026-11-22&end=2026-11-20").status_code == 400
    assert client.get("/reports/daily-totals?start=2025-01-01&end=2026-11-20").status_code == 400
    assert client.get("/summary?day=2026-11-20", headers={"X-Test-User": "999"}).status_code == 401
