"""Phase 2B.2: custom food-log snapshots and backward-compatible responses.

Run from backend/: python -m pytest -q tests/test_custom_food_logs.py
Uses isolated SQLite, not the local NutriWise MySQL database.
"""
from decimal import Decimal

import pytest
from fastapi import Depends, FastAPI, Header
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app import nutrient_models  # noqa: F401; register the three Phase 2A tables
from app.database import Base, get_db
from app.deps import require_user
from app.models import Food, Role, User
from app.nutrient_models import FoodLogNutrientValue, FoodNutrientValue, NutrientDefinition
from app.routers import food_logs


@pytest.fixture()
def env():
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    Sessions = sessionmaker(bind=engine, expire_on_commit=False)
    with Sessions() as db:
        db.add(Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"))
        db.commit()
        db.add_all([
            User(user_id=1, role_id=1, email="a@test.invalid", password_hash="test"),
            User(user_id=2, role_id=1, email="b@test.invalid", password_hash="test"),
            Food(food_id=1, name="Food A", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=200, protein_g=20,
                 omega3_g=Decimal("1.5"), omega6_g=Decimal("0.5")),
            Food(food_id=2, name="Food B", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=80, protein_g=3),
            NutrientDefinition(nutrient_id=1, code="vitamin_d", name="Vitamin D",
                               unit="mcg", is_active=True),
            NutrientDefinition(nutrient_id=2, code="zinc", name="Zinc",
                               unit="mg", is_active=False),
        ])
        db.commit()
        db.add_all([
            FoodNutrientValue(food_id=1, nutrient_id=1, amount=Decimal("10")),
            FoodNutrientValue(food_id=1, nutrient_id=2, amount=Decimal("5")),
        ])
        db.commit()

    app = FastAPI()
    app.include_router(food_logs.router)

    def override_db():
        with Sessions() as db:
            yield db

    def override_user(x_test_user: int = Header(default=1), db: Session = Depends(get_db)):
        # This suite isolates food-log behavior; auth role checks are tested
        # elsewhere. Header selects which authenticated test user is simulated.
        return db.get(User, x_test_user)

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[require_user] = override_user
    try:
        with TestClient(app) as client:
            yield client, Sessions
    finally:
        engine.dispose()


def _create(client, food_id=1, quantity=150, user=1):
    return client.post("/food-logs", headers={"X-Test-User": str(user)}, json={
        "food_id": food_id, "quantity": quantity, "meal_type": "DINNER"
    })


def test_create_and_read_scaled_custom_nutrient(env):
    client, Sessions = env
    res = _create(client)
    assert res.status_code == 201, res.text
    payload = res.json()
    assert payload["calories_kcal"] == 300
    assert payload["protein_g"] == 30
    assert payload["omega3_g"] == 2.25
    assert len(payload["custom_nutrients"]) == 1
    vitamin = payload["custom_nutrients"][0]
    assert vitamin == {
        "nutrient_id": 1, "code": "vitamin_d", "name": "Vitamin D",
        "unit": "mcg", "amount": 15.0, "is_active": True,
    }
    with Sessions() as db:
        stored = db.get(FoodLogNutrientValue, (payload["id"], 1))
        assert stored.amount == Decimal("15")
        # Inactive Zinc has NOT been copied into the new snapshot.
        assert db.get(FoodLogNutrientValue, (payload["id"], 2)) is None
    day = payload["logged_at"][:10]
    listed = client.get(f"/food-logs?start={day}&end={day}").json()
    assert len(listed) == 1
    assert listed[0]["custom_nutrients"] == [vitamin]


def test_edit_scales_historical_snapshot_even_after_catalogue_change_and_disable(env):
    client, Sessions = env
    initial = _create(client).json()
    log_id = initial["id"]
    with Sessions() as db:
        db.get(FoodNutrientValue, (1, 1)).amount = Decimal("99")
        db.get(NutrientDefinition, 1).is_active = False
        db.commit()

    updated = client.put(f"/food-logs/{log_id}", json={"quantity": 200})
    assert updated.status_code == 200, updated.text
    data = updated.json()
    assert data["calories_kcal"] == 400
    assert data["custom_nutrients"][0]["amount"] == 20.0  # NOT 198
    assert data["custom_nutrients"][0]["is_active"] is False
    # New logs do not capture a currently disabled nutrient.
    assert _create(client).json()["custom_nutrients"] == []
    # Meal-only updates cannot rewrite any nutrient snapshot.
    res = client.put(f"/food-logs/{log_id}", json={"meal_type": "LUNCH"})
    assert res.json()["custom_nutrients"][0]["amount"] == 20.0


def test_zero_is_known_absent_is_unknown_and_legacy_log_untouched(env):
    client, Sessions = env
    with Sessions() as db:
        db.get(FoodNutrientValue, (1, 1)).amount = Decimal("0")
        db.commit()
    zero = _create(client).json()
    assert zero["custom_nutrients"][0]["amount"] == 0.0
    blank = _create(client, food_id=2).json()
    assert blank["custom_nutrients"] == []
    # Editing an old log with no custom rows doesn't backfill newly-added data.
    with Sessions() as db:
        db.add(FoodNutrientValue(food_id=2, nutrient_id=1, amount=Decimal("55")))
        db.commit()
    revised = client.put(f"/food-logs/{blank['id']}", json={"quantity": 250})
    assert revised.status_code == 200
    assert revised.json()["custom_nutrients"] == []


def test_delete_removes_custom_children(env):
    client, Sessions = env
    created = _create(client).json()
    log_id = created["id"]
    assert client.delete(f"/food-logs/{log_id}").status_code == 204
    with Sessions() as db:
        assert db.get(FoodLogNutrientValue, (log_id, 1)) is None
    assert client.get("/food-logs").json() == []


def test_owner_isolation_and_invalid_quantity(env):
    client, Sessions = env
    created = _create(client).json()
    log_id = created["id"]
    headers = {"X-Test-User": "2"}
    assert client.get("/food-logs", headers=headers).json() == []
    assert client.put(f"/food-logs/{log_id}", headers=headers, json={"quantity": 200}).status_code == 404
    assert client.delete(f"/food-logs/{log_id}", headers=headers).status_code == 404
    assert client.put(f"/food-logs/{log_id}", json={"quantity": -10}).status_code == 422
    with Sessions() as db:
        assert db.get(FoodLogNutrientValue, (log_id, 1)).amount == Decimal("15")


def test_failed_snapshot_overflow_does_not_create_partial_log(env):
    client, Sessions = env
    with Sessions() as db:
        db.get(FoodNutrientValue, (1, 1)).amount = Decimal("99999999")
        db.commit()
    res = _create(client, quantity=1000)
    assert res.status_code == 422, res.text
    with Sessions() as db:
        assert db.scalars(select(FoodLogNutrientValue)).all() == []
        from app.models import FoodLog
        assert db.scalars(select(FoodLog)).all() == []
