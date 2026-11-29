"""Phase 2B.5 custom goals: isolated SQLite, no changes to MySQL.

Run from backend/: .\\.venv\\Scripts\\python.exe -m pytest -q tests/test_custom_nutrient_goals.py
"""
from datetime import date, datetime
from decimal import Decimal

import pytest
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app import nutrient_models  # noqa: F401
from app.custom_nutrient_goal_model import UserCustomNutrientGoal
from app.database import Base, get_db
from app.deps import require_user
from app.models import Food, FoodLog, Role, User
from app.nutrient_models import FoodLogNutrientValue, NutrientDefinition
from app.routers import custom_nutrient_goals, summary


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
        db.add(Role(role_id=1, name="USER", access_type="USER", status="ACTIVE"))
        db.commit()
        db.add_all([
            User(user_id=1, email="one@example.org", password_hash="x", role_id=1),
            User(user_id=2, email="two@example.org", password_hash="x", role_id=1),
            NutrientDefinition(nutrient_id=1, name="Vitamin D", code="vitamin_d", unit="mcg", is_active=True),
            NutrientDefinition(nutrient_id=2, name="Zinc", code="zinc", unit="mg", is_active=True),
            NutrientDefinition(nutrient_id=3, name="Inactive mineral", code="mineral_x", unit="mg", is_active=False),
            Food(food_id=1, name="Egg", source="ADMIN", default_serving_size=100,
                 serving_unit="g", calories_kcal=100, protein_g=10),
        ])
        db.commit()
        db.add_all([
            FoodLog(food_log_id=1, user_id=1, food_id=1, meal_type="BREAKFAST",
                    quantity=100, serving_unit="g", calories_kcal=100, protein_g=10,
                    logged_at=datetime(2026, 11, 29, 9)),
            FoodLogNutrientValue(food_log_id=1, nutrient_id=1, amount=Decimal("10.0000")),
        ])
        db.commit()

    app = FastAPI()
    app.include_router(custom_nutrient_goals.router)
    app.include_router(summary.router)

    def test_db():
        with Sessions() as db:
            yield db

    def test_user(x_test_user: int = Header(default=1), db: Session = Depends(get_db)):
        user = db.get(User, x_test_user)
        if user is None:
            raise HTTPException(401, "Not authenticated")
        return user

    app.dependency_overrides[get_db] = test_db
    app.dependency_overrides[require_user] = test_user
    monkeypatch.setattr(custom_nutrient_goals, 'local_today', lambda: date(2026, 11, 29))
    with TestClient(app) as client:
        yield client, Sessions
    engine.dispose()


def _set(client, values, headers=None):
    return client.put('/me/custom-nutrient-goals', json={'values': values}, headers=headers or {})


def test_goals_initially_unset_and_active_only(env):
    client, _ = env
    response = client.get('/me/custom-nutrient-goals')
    assert response.status_code == 200
    rows = response.json()
    assert [row['name'] for row in rows] == ['Vitamin D', 'Zinc']
    assert all(row['target_amount'] is None for row in rows)


def test_save_and_daily_summary_progress_data(env):
    client, _ = env
    response = _set(client, [{'nutrient_id': 1, 'target_amount': 15}])
    assert response.status_code == 200, response.text
    assert response.json()[0]['target_amount'] == 15
    day = client.get('/summary?day=2026-11-29').json()
    assert day['custom_nutrient_goals'][0]['target_amount'] == 15
    assert day['custom_nutrients'][0]['amount'] == 10
    assert day['custom_nutrients'][0]['recorded_food_logs'] == 1
    assert day['goals']['calories'] == 2000  # Existing fixed goals intact.


def test_goals_are_isolated_to_authenticated_user(env):
    client, _ = env
    assert _set(client, [{'nutrient_id': 1, 'target_amount': 15}]).status_code == 200
    other = client.get('/me/custom-nutrient-goals', headers={'X-Test-User': '2'}).json()
    assert other[0]['target_amount'] is None
    assert client.get('/summary?day=2026-11-29', headers={'X-Test-User': '2'}).json()['custom_nutrient_goals'] == []
    assert client.get('/me/custom-nutrient-goals', headers={'X-Test-User': '99'}).status_code == 401


def test_goal_history_and_clear_tombstone(env, monkeypatch):
    client, _ = env
    assert _set(client, [{'nutrient_id': 1, 'target_amount': 15}]).status_code == 200
    monkeypatch.setattr(custom_nutrient_goals, 'local_today', lambda: date(2026, 11, 30))
    assert _set(client, [{'nutrient_id': 1, 'target_amount': 20}]).status_code == 200
    assert client.get('/me/custom-nutrient-goals?day=2026-11-29').json()[0]['target_amount'] == 15
    assert client.get('/me/custom-nutrient-goals?day=2026-11-30').json()[0]['target_amount'] == 20
    assert client.get('/summary?day=2026-11-29').json()['custom_nutrient_goals'][0]['target_amount'] == 15
    assert _set(client, [{'nutrient_id': 1, 'target_amount': None}]).status_code == 200
    assert client.get('/me/custom-nutrient-goals?day=2026-11-30').json()[0]['target_amount'] is None
    assert client.get('/me/custom-nutrient-goals?day=2026-11-29').json()[0]['target_amount'] == 15
    assert client.get('/summary?day=2026-11-30').json()['custom_nutrient_goals'] == []


def test_input_validation_and_inactive_targets(env):
    client, _ = env
    for invalid in [0, -1, 1000001, 1.23456]:
        assert _set(client, [{'nutrient_id': 1, 'target_amount': invalid}]).status_code == 422
    assert _set(client, [{'nutrient_id': 999, 'target_amount': 1}]).status_code == 404
    assert _set(client, [{'nutrient_id': 3, 'target_amount': 1}]).status_code == 400
    assert _set(client, [{'nutrient_id': 1, 'target_amount': 1}, {'nutrient_id': 1, 'target_amount': 2}]).status_code == 400
    assert client.get('/me/custom-nutrient-goals').json()[0]['target_amount'] is None


def test_atomic_update_when_one_definition_is_inactive(env):
    client, _ = env
    resp = _set(client, [{'nutrient_id': 1, 'target_amount': 15}, {'nutrient_id': 3, 'target_amount': 2}])
    assert resp.status_code == 400
    assert client.get('/me/custom-nutrient-goals').json()[0]['target_amount'] is None


def test_inactive_definition_is_hidden_without_erasing_existing_goal(env):
    client, Sessions = env
    assert _set(client, [{'nutrient_id': 1, 'target_amount': 15}]).status_code == 200
    with Sessions() as db:
        db.get(NutrientDefinition, 1).is_active = False
        db.commit()
        goal = db.get(UserCustomNutrientGoal, (1, 1, date(2026, 11, 29)))
        assert goal is not None
        assert goal.target_amount == 15
    assert [g['name'] for g in client.get('/me/custom-nutrient-goals').json()] == ['Zinc']
    day = client.get('/summary?day=2026-11-29').json()
    assert day['custom_nutrient_goals'] == []
    assert day['custom_nutrients'][0]['amount'] == 10  # Historical intake persists.


def test_goal_can_be_set_without_any_measured_intake(env):
    client, _ = env
    assert _set(client, [{'nutrient_id': 2, 'target_amount': 9.5}]).status_code == 200
    day = client.get('/summary?day=2026-11-29').json()
    assert len(day['custom_nutrient_goals']) == 1
    assert day['custom_nutrient_goals'][0]['nutrient_id'] == 2
    assert [value['nutrient_id'] for value in day['custom_nutrients']] == [1]
    assert client.get('/reports/daily-totals?start=2026-11-29&end=2026-11-29').status_code == 200
