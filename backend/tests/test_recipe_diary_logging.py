"""Phase 2C.4: complete recipe diary logs use historical food-log snapshots.

FastAPI + SQLite fixture. Run with: python -m pytest -q tests/test_recipe_diary_logging.py
"""
from decimal import Decimal

from sqlalchemy import select, text

from app.models import FoodLog, User
from app.nutrient_models import FoodLogNutrientValue, FoodNutrientValue, NutrientDefinition
from app.routers.food_logs import update_log
from app.schemas import FoodLogUpdate
from tests.test_recipe_recommendation_integrity import env, _as, _recipe


def _log(client, rid=10, *, uid=1, servings=1, meal='LUNCH'):
    return client.post(f'/recipes/{rid}/log', headers=_as(uid), json={
        'servings': servings, 'meal_type': meal,
    })


def _vitamin(Sessions, amount=Decimal('12.0000')):
    with Sessions() as db:
        db.add(NutrientDefinition(nutrient_id=100, code='VITAMIN_D',
                                  name='Vitamin D', unit='mcg', is_active=True))
        db.add(FoodNutrientValue(food_id=1, nutrient_id=100, amount=amount))
        db.commit()


def test_log_recipe_is_single_food_diary_entry(env):
    client, Sessions = env
    response = _log(client, servings=1.5)
    assert response.status_code == 201, response.text
    result = response.json()
    assert result['food_id'] is None
    assert result['food_name'] == 'Recipe: Global safe'
    assert result['meal_type'] == 'LUNCH'
    assert result['quantity'] == 1.5
    assert result['serving_unit'] == 'servings'
    assert result['calories_kcal'] == 300
    assert result['protein_g'] == 30
    assert result['omega3_g'] == 3
    assert result['omega6_g'] == 1.5
    with Sessions() as db:
        rows = db.scalars(select(FoodLog).where(FoodLog.user_id == 1)).all()
        assert len(rows) == 1
        assert rows[0].food_id is None


def test_log_recipe_custom_nutrient_complete_and_saved(env):
    client, Sessions = env
    _vitamin(Sessions)
    response = _log(client, servings=1.5)
    assert response.status_code == 201, response.text
    nutrient, = response.json()['custom_nutrients']
    assert nutrient['name'] == 'Vitamin D'
    assert nutrient['amount'] == 9.0
    with Sessions() as db:
        row = db.scalar(select(FoodLogNutrientValue))
        assert row is not None and row.amount == Decimal('9.0000')


def test_unknown_custom_nutrient_not_falsely_zero(env):
    client, Sessions = env
    _vitamin(Sessions)
    body = _recipe()
    body['ingredients'].append({'food_id': 2, 'quantity': 100, 'unit': 'g'})
    rid = client.post('/recipes', headers=_as(), json=body).json()['recipe_id']
    response = _log(client, rid)
    assert response.status_code == 201, response.text
    assert response.json()['custom_nutrients'] == []
    with Sessions() as db:
        assert db.scalar(select(FoodLogNutrientValue)) is None


def test_measured_zero_is_saved_and_disabled_nutrient_not_logged(env):
    client, Sessions = env
    _vitamin(Sessions, Decimal('0.0000'))
    assert _log(client).json()['custom_nutrients'][0]['amount'] == 0
    with Sessions() as db:
        d = db.get(NutrientDefinition, 100)
        d.is_active = False
        db.commit()
    response = _log(client)
    assert response.status_code == 201
    assert response.json()['custom_nutrients'] == []


def test_private_and_orphaned_recipes_cannot_be_logged_by_other_users(env):
    client, Sessions = env
    for rid in (11, 12):
        assert _log(client, rid, uid=1).status_code == 404
    assert _log(client, 11, uid=2).status_code == 201
    with Sessions() as db:
        assert db.scalar(select(FoodLog).where(FoodLog.user_id == 1)) is None
        assert db.scalar(select(FoodLog).where(FoodLog.user_id == 2)) is not None


def test_invalid_servings_and_meal_type_rejected(env):
    client, _ = env
    for servings in (0, -1, 0.001, 101, 100000000):
        result = _log(client, servings=servings)
        assert result.status_code == 422, (servings, result.text)
    assert _log(client, meal='BRUNCH').status_code == 422


def test_historical_recipe_log_survives_catalogue_recipe_edits(env):
    client, Sessions = env
    _vitamin(Sessions)
    entry = _log(client)
    assert entry.status_code == 201, entry.text
    log_id = entry.json()['id']
    with Sessions() as db:
        db.execute(text('UPDATE recipes SET calories_kcal = 800, protein_g=80 WHERE recipe_id=10'))
        db.get(FoodNutrientValue, (1, 100)).amount = Decimal('20.0000')
        db.commit()
        original = db.get(FoodLog, log_id)
        assert original.calories_kcal == Decimal('200.00')
        assert db.get(FoodLogNutrientValue, (log_id, 100)).amount == Decimal('6.0000')
        revised = update_log(log_id, FoodLogUpdate(quantity=2), db, db.get(User, 1))
        assert revised.calories_kcal == 400
        assert revised.protein_g == 40
        assert revised.custom_nutrients[0].amount == 12
    # New recipe log uses updated values and does not rewrite the old one.
    current = _log(client)
    assert current.status_code == 201
    assert current.json()['calories_kcal'] == 400
    assert current.json()['custom_nutrients'][0]['amount'] == 10
    with Sessions() as db:
        assert db.get(FoodLog, log_id).calories_kcal == Decimal('400.00')
        assert db.get(FoodLogNutrientValue, (log_id, 100)).amount == Decimal('12.0000')


def test_recipe_deletion_keeps_historical_diary_entry(env):
    client, Sessions = env
    created = client.post('/recipes', headers=_as(), json=_recipe())
    assert created.status_code == 201
    rid = created.json()['recipe_id']
    entry = _log(client, rid)
    assert entry.status_code == 201
    assert client.delete(f'/recipes/{rid}', headers=_as()).status_code == 204
    with Sessions() as db:
        log = db.get(FoodLog, entry.json()['id'])
        assert log is not None
        assert log.food_id is None
        assert log.custom_food_name == 'Recipe: My recipe'


def test_recipe_without_ingredients_cannot_be_logged(env):
    client, Sessions = env
    with Sessions() as db:
        db.execute(text('DELETE FROM recipe_ingredients WHERE recipe_id=10'))
        db.commit()
    result = _log(client, 10)
    assert result.status_code == 409, result.text
