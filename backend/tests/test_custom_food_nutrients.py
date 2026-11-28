"""Run: python -m pytest -q tests/test_custom_food_nutrients.py

Pure SQLite tests; the installed phase-2A schema is represented by ORM tables.
"""
from decimal import Decimal

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import audit_log_model, nutrient_models  # noqa: F401 - register tables
from app.audit_log_model import AuditLog
from app.database import Base, get_db
from app.models import Food, Role, User
from app.nutrient_models import FoodNutrientValue, NutrientDefinition
from app.routers import food_nutrient_values, foods, nutrient_definitions
from app.security import create_access_token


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
        db.add_all([
            Role(role_id=1, name="ADMIN", access_type="ADMIN", status="ACTIVE"),
            Role(role_id=2, name="USER", access_type="USER", status="ACTIVE"),
        ])
        db.commit()
        db.add_all([
            User(user_id=1, email="admin@test.invalid", password_hash="unused", role_id=1),
            User(user_id=2, email="user@test.invalid", password_hash="unused", role_id=2),
            Food(food_id=1, name="Test salmon", source="ADMIN",
                 default_serving_size=Decimal("100"), serving_unit="g",
                 calories_kcal=Decimal("208"), protein_g=Decimal("20"),
                 omega3_g=Decimal("1.5"), omega6_g=None),
            NutrientDefinition(nutrient_id=1, code="vitamin_d", name="Vitamin D",
                               unit="mcg", is_active=True),
            NutrientDefinition(nutrient_id=2, code="zinc", name="Zinc",
                               unit="mg", is_active=False),
        ])
        db.commit()

    app = FastAPI()
    for r in (food_nutrient_values.router, foods.router, nutrient_definitions.router):
        app.include_router(r)

    def override():
        with Sessions() as session:
            yield session

    app.dependency_overrides[get_db] = override
    try:
        yield (TestClient(app), Sessions,
               {"Authorization": f"Bearer {create_access_token(1, 'ADMIN')}"},
               {"Authorization": f"Bearer {create_access_token(2, 'USER')}"})
    finally:
        engine.dispose()


def test_permissions(env):
    client, _, admin, user = env
    assert client.get('/admin/food-nutrients/1').status_code == 401
    assert client.get('/admin/food-nutrients/1', headers=user).status_code == 403
    assert client.put('/admin/food-nutrients/1', headers=user, json={
        'values': [{'nutrient_id': 1, 'amount': 10}]
    }).status_code == 403
    assert client.get('/admin/food-nutrients/1', headers=admin).status_code == 200
    assert client.get('/admin/food-nutrients/999', headers=admin).status_code == 404


def test_save_food_value_and_user_food_search(env):
    client, Sessions, admin, user = env
    result = client.put('/admin/food-nutrients/1', headers=admin, json={
        'values': [{'nutrient_id': 1, 'amount': 10.125}]
    })
    assert result.status_code == 200, result.text
    values = result.json()
    assert values['food_name'] == 'Test salmon'
    assert values['default_serving_size'] == '100.00' or float(values['default_serving_size']) == 100
    vitamin = next(x for x in values['nutrients'] if x['nutrient_id'] == 1)
    assert float(vitamin['amount']) == 10.125
    assert values['nutrients'][1]['is_active'] is False

    result = client.get('/foods', headers=user)
    assert result.status_code == 200, result.text
    food = result.json()[0]
    assert food['calories_kcal'] == 208
    assert food['protein_g'] == 20
    assert food['omega3_g'] == 1.5
    assert food['custom_nutrients'] == [{
        'nutrient_id': 1, 'code': 'vitamin_d', 'name': 'Vitamin D',
        'unit': 'mcg', 'amount': 10.125,
    }]
    with Sessions() as db:
        assert db.scalar(select(AuditLog.action)) == 'ADMIN_FOOD_CUSTOM_NUTRIENTS_UPDATED'


def test_null_means_unknown_zero_is_stored(env):
    client, Sessions, admin, user = env
    for value in (0, None):
        response = client.put('/admin/food-nutrients/1', headers=admin, json={
            'values': [{'nutrient_id': 1, 'amount': value}]
        })
        assert response.status_code == 200, response.text
        with Sessions() as db:
            stored = db.get(FoodNutrientValue, (1, 1))
            if value is None:
                assert stored is None
            else:
                assert stored is not None and stored.amount == Decimal('0')
    assert client.get('/foods', headers=user).json()[0]['custom_nutrients'] == []


def test_disabled_keeps_previous_values_but_hidden_from_user(env):
    client, Sessions, admin, user = env
    with Sessions() as db:
        db.add(FoodNutrientValue(food_id=1, nutrient_id=2, amount=Decimal('4.5000')))
        db.commit()
    response = client.get('/admin/food-nutrients/1', headers=admin)
    assert response.status_code == 200
    assert response.json()['nutrients'][1]['is_active'] is False
    assert float(response.json()['nutrients'][1]['amount']) == 4.5
    assert client.get('/foods', headers=user).json()[0]['custom_nutrients'] == []
    response = client.put('/admin/food-nutrients/1', headers=admin, json={
        'values': [{'nutrient_id': 2, 'amount': 5}]
    })
    assert response.status_code == 409
    with Sessions() as db:
        assert db.get(FoodNutrientValue, (1, 2)).amount == Decimal('4.5000')


def test_invalid_and_atomic_updates(env):
    client, Sessions, admin, user = env
    for payload, expected in [
        ({'values': [{'nutrient_id': 1, 'amount': -2}]}, 422),
        ({'values': [{'nutrient_id': 1, 'amount': 1.12345}]}, 422),
        ({'values': [{'nutrient_id': 1, 'amount': 2},
                     {'nutrient_id': 1, 'amount': 3}]}, 422),
        ({'values': [{'nutrient_id': 100, 'amount': 3}]}, 404),
        ({'values': [{'nutrient_id': 1, 'amount': 2},
                     {'nutrient_id': 2, 'amount': 8}]}, 409),
    ]:
        res = client.put('/admin/food-nutrients/1', headers=admin, json=payload)
        assert res.status_code == expected, res.text
    with Sessions() as db:
        assert db.scalars(select(FoodNutrientValue)).all() == []


def test_missing_amount_rejected(env):
    client, _, admin, _ = env
    res = client.put('/admin/food-nutrients/1', headers=admin,
                     json={'values': [{'nutrient_id': 1}]})
    assert res.status_code == 422, res.text
