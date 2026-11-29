"""Phase 2C.5: real manual foods, privacy, and diary snapshots.

SQLite integration tests; no production database or third-party food API needed.
"""
from decimal import Decimal

import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.deps import get_current_user, require_user
from app.models import Food, FoodLog, Role, User
from app.routers import food_logs, foods, recipes


@pytest.fixture()
def env():
    engine = create_engine(
        'sqlite+pysqlite://', connect_args={'check_same_thread': False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(engine)
    Sessions = sessionmaker(bind=engine, expire_on_commit=False)
    with Sessions() as db:
        db.add(Role(role_id=1, name='USER', access_type='USER', status='ACTIVE'))
        db.add_all([
            User(user_id=1, role_id=1, email='one@example.invalid', password_hash='unused'),
            User(user_id=2, role_id=1, email='two@example.invalid', password_hash='unused'),
            Food(food_id=50, name='Shared broccoli', source='ADMIN',
                 default_serving_size=100, serving_unit='g',
                 calories_kcal=35, protein_g=2.4, omega3_g=None, omega6_g=0),
            Food(food_id=51, name='Orphaned private food', source='MANUAL',
                 created_by_user_id=None, default_serving_size=100,
                 serving_unit='g', calories_kcal=120, protein_g=4),
        ])
        db.commit()

    app = FastAPI()
    app.include_router(foods.router)
    app.include_router(food_logs.router)

    def override_db():
        with Sessions() as db:
            yield db

    from fastapi import Request
    def current_user(request: Request):
        value = request.headers.get('X-Test-User')
        if value not in ('1', '2'):
            raise HTTPException(401, 'Not authenticated')
        with Sessions() as db:
            return db.get(User, int(value))

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[require_user] = current_user
    app.dependency_overrides[get_current_user] = current_user
    try:
        yield TestClient(app), Sessions
    finally:
        app.dependency_overrides.clear()
        engine.dispose()


def headers(user=1):
    return {'X-Test-User': str(user)}


def manual_payload(**changes):
    return {'name': 'Homemade laksa', 'calories_kcal': 150,
            'protein_g': 6.1, 'omega3_g': None, 'omega6_g': 0,
            'serving_size': 100, 'serving_unit': 'g', **changes}


def test_manual_food_persisted_and_visible_only_to_owner(env):
    client, Sessions = env
    created = client.post('/foods', headers=headers(), json=manual_payload())
    assert created.status_code == 201, created.text
    row = created.json()
    assert row['source'] == 'MANUAL'
    assert row['default_serving_size'] == 100
    assert row['omega3_g'] is None and row['omega6_g'] == 0
    with Sessions() as db:
        saved = db.get(Food, row['id'])
        assert saved.created_by_user_id == 1
        assert saved.name == 'Homemade laksa'
    assert [x['name'] for x in client.get('/foods', headers=headers()).json()] == [
        'Homemade laksa', 'Shared broccoli'
    ]
    assert [x['name'] for x in client.get('/foods', headers=headers(2)).json()] == [
        'Shared broccoli'
    ]


def test_user_cannot_log_another_users_private_food_by_id(env):
    client, Sessions = env
    food_id = client.post('/foods', headers=headers(), json=manual_payload()).json()['id']
    denied = client.post('/food-logs', headers=headers(2), json={
        'food_id': food_id, 'quantity': 100, 'meal_type': 'LUNCH',
    })
    assert denied.status_code == 404
    with Sessions() as db:
        assert db.scalars(select(FoodLog)).all() == []
    allowed = client.post('/food-logs', headers=headers(), json={
        'food_id': food_id, 'quantity': 150, 'meal_type': 'DINNER',
    })
    assert allowed.status_code == 201, allowed.text
    assert allowed.json()['calories_kcal'] == 225
    assert allowed.json()['protein_g'] == 9.15
    assert allowed.json()['omega6_g'] == 0


def test_orphaned_private_food_is_not_public(env):
    client, _ = env
    for user in (1, 2):
        assert not any(x['id'] == 51 for x in client.get('/foods', headers=headers(user)).json())
        assert client.post('/food-logs', headers=headers(user), json={
            'food_id': 51, 'quantity': 100, 'meal_type': 'LUNCH'
        }).status_code == 404


def test_shared_admin_food_can_still_be_logged_by_both_users(env):
    client, _ = env
    for user in (1, 2):
        result = client.post('/food-logs', headers=headers(user), json={
            'food_id': 50, 'quantity': 100, 'meal_type': 'SNACK',
        })
        assert result.status_code == 201, result.text
        assert result.json()['food_name'] == 'Shared broccoli'


def test_search_filters_before_limit_and_respects_query(env):
    client, _ = env
    first = client.post('/foods', headers=headers(), json=manual_payload()).json()
    assert client.get('/foods?q=laksa&limit=1', headers=headers()).json()[0]['id'] == first['id']
    assert client.get('/foods?q=laksa&limit=1', headers=headers(2)).json() == []


@pytest.mark.parametrize('field,value', [
    ('calories_kcal', -1),
    ('protein_g', -3),
    ('omega3_g', -0.5),
    ('omega6_g', -0.5),
    ('calories_kcal', 100000000),
    ('protein_g', 10000000),
    ('serving_size', 0),
    ('name', '    '),
])
def test_invalid_manual_food_rejected(env, field, value):
    client, _ = env
    data = manual_payload()
    data[field] = value
    assert client.post('/foods', headers=headers(), json=data).status_code == 422


def test_no_anonymous_manual_food_access(env):
    client, _ = env
    assert client.get('/foods').status_code == 401
    assert client.post('/foods', json=manual_payload()).status_code == 401


def test_recipe_ingredient_cannot_reference_someone_elses_private_food(env):
    client, Sessions = env
    food_id = client.post('/foods', headers=headers(), json=manual_payload()).json()['id']
    recipe = recipes.RecipeWriteIn(
        name='Meal', description='', instructions='', servings=1,
        diets=[], ingredients=[recipes.RecipeIngredientIn(
            food_id=food_id, quantity=Decimal('100'), unit='g'
        )],
    )
    with Sessions() as db:
        from fastapi import HTTPException as FastAPIHTTPException
        with pytest.raises(FastAPIHTTPException) as err:
            recipes._prepare_recipe(db, recipe, user_id=2)
        assert err.value.status_code == 422
        nutrients, _, _ = recipes._prepare_recipe(db, recipe, user_id=1)
        assert nutrients['calories_kcal'] == 150
        shared = recipe.model_copy(update={'ingredients': [recipes.RecipeIngredientIn(
            food_id=50, quantity=Decimal('100'), unit='g'
        )]})
        nutrients, _, _ = recipes._prepare_recipe(db, shared, user_id=2)
        assert nutrients['calories_kcal'] == 35
