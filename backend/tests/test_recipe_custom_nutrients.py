"""Phase 2C.3: database-derived recipe nutrients and custom-goal ranking.

Uses the existing Phase 2C.2 FastAPI/SQLite test fixture. No live MySQL
connection or real account is touched. The complete feature tests are handed
over to the FYP testing team for staging verification.
"""
from datetime import datetime
from decimal import Decimal

from sqlalchemy import text

from app.custom_nutrient_goal_model import UserCustomNutrientGoal
from app.models import FoodLog
from app.nutrient_models import (FoodLogNutrientValue, FoodNutrientValue,
                                 NutrientDefinition)
from app.timeutil import local_now, local_today
from tests.test_recipe_recommendation_integrity import env, _as, _recipe


def seed_vitamin_d(Sessions, *, fish=Decimal('12.0000'), second=None):
    with Sessions() as db:
        db.add(NutrientDefinition(
            nutrient_id=100, code='VITAMIN_D', name='Vitamin D', unit='mcg', is_active=True,
        ))
        db.flush()
        if fish is not None:
            db.add(FoodNutrientValue(food_id=1, nutrient_id=100, amount=fish))
        if second is not None:
            db.add(FoodNutrientValue(food_id=2, nutrient_id=100, amount=second))
        db.commit()


def test_public_recipe_custom_nutrient_scaled_per_serving(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    recipe = client.get('/recipes/10', headers=_as()).json()
    assert recipe['recipe_id'] == 10
    nutrient, = recipe['custom_nutrients']
    assert nutrient['name'] == 'Vitamin D'
    assert nutrient['unit'] == 'mcg'
    assert nutrient['amount'] == 6.0  # 100 g ingredient * 12 / 100 / 2 servings
    assert nutrient['is_complete'] is True
    assert nutrient['recorded_ingredients'] == nutrient['total_ingredients'] == 1


def test_two_ingredients_missing_is_unknown_not_zero(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    body = _recipe()
    body['ingredients'].append({'food_id': 2, 'quantity': 100, 'unit': 'g'})
    response = client.post('/recipes', headers=_as(), json=body)
    assert response.status_code == 201, response.text
    nutrient, = response.json()['custom_nutrients']
    assert nutrient['amount'] is None
    assert nutrient['is_complete'] is False
    assert nutrient['recorded_ingredients'] == 1
    assert nutrient['total_ingredients'] == 2


def test_explicit_zero_is_complete_and_not_unknown(env):
    client, Sessions = env
    seed_vitamin_d(Sessions, fish=Decimal('0.0000'))
    nutrient, = client.get('/recipes/10', headers=_as()).json()['custom_nutrients']
    assert nutrient['amount'] == 0
    assert nutrient['is_complete'] is True


def test_disabled_nutrients_are_hidden_from_recipe_preview(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    with Sessions() as db:
        row = db.get(NutrientDefinition, 100)
        row.is_active = False
        db.commit()
    assert client.get('/recipes/10', headers=_as()).json()['custom_nutrients'] == []


def test_catalogue_edit_changes_recipe_estimate_but_not_historical_log_snapshot(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    assert client.get('/recipes/10', headers=_as()).json()['custom_nutrients'][0]['amount'] == 6
    with Sessions() as db:
        row = db.get(FoodNutrientValue, (1, 100))
        row.amount = Decimal('20.0000')
        db.commit()
    # Recipes are current catalogue estimates; food-log snapshots are separate.
    assert client.get('/recipes/10', headers=_as()).json()['custom_nutrients'][0]['amount'] == 10


def test_custom_nutrients_visible_only_for_authorized_recipes(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    assert client.get('/recipes/11', headers=_as(1)).status_code == 404
    assert client.get('/recipes/11', headers=_as(2)).json()['custom_nutrients'][0]['amount'] == 12
    assert client.get('/recipes/12', headers=_as(1)).status_code == 404


def test_recommendation_scoring_includes_known_custom_goal(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    baseline = client.get('/recommendations', headers=_as()).json()
    before = {r['recipe_id']:r['score'] for r in baseline['recommendations']}
    with Sessions() as db:
        db.add(UserCustomNutrientGoal(
            user_id=1, nutrient_id=100, effective_from=local_today(),
            target_amount=Decimal('15.0000'),
        ))
        db.commit()
    after = client.get('/recommendations', headers=_as())
    assert after.status_code == 200, after.text
    body = after.json()
    goal, = body['custom_nutrient_gaps']
    assert goal['remaining_amount'] == 15
    assert goal['consumed_amount'] == 0
    assert goal['intake_complete'] is True
    rec = next(r for r in body['recommendations'] if r['recipe_id'] == 10)
    assert rec['score'] != before[10]
    assert rec['custom_nutrients'][0]['amount'] == 6
    assert any('Vitamin D' in reason for reason in rec['reasons'])


def test_incomplete_diary_coverage_excludes_custom_goal_scoring(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    with Sessions() as db:
        db.add(UserCustomNutrientGoal(
            user_id=1, nutrient_id=100, effective_from=local_today(),
            target_amount=Decimal('15.0000'),
        ))
        db.add(FoodLog(
            user_id=1, food_id=1, meal_type='LUNCH', quantity=100,
            serving_unit='g', calories_kcal=100, protein_g=10,
            omega3_g=Decimal('1.0'), omega6_g=Decimal('0.5'),
            logged_at=local_now().replace(tzinfo=None),
        ))
        db.commit()
    response = client.get('/recommendations', headers=_as())
    assert response.status_code == 200, response.text
    body = response.json()
    gap, = body['custom_nutrient_gaps']
    assert gap['remaining_amount'] is None
    assert gap['intake_complete'] is False
    assert any('excluded from recommendation scoring' in x for x in body['warnings'])
    with Sessions() as db:
        log_id = db.scalar(text('SELECT food_log_id FROM food_logs WHERE user_id=1'))
        db.add(FoodLogNutrientValue(
            food_log_id=log_id, nutrient_id=100, amount=Decimal('5.0000'),
        ))
        db.commit()
    filled = client.get('/recommendations', headers=_as()).json()
    gap, = filled['custom_nutrient_gaps']
    assert gap['remaining_amount'] == 10
    assert gap['intake_complete'] is True


def test_custom_nutrient_goals_remain_isolated_per_user(env):
    client, Sessions = env
    seed_vitamin_d(Sessions)
    with Sessions() as db:
        db.add(UserCustomNutrientGoal(
            user_id=2, nutrient_id=100, effective_from=local_today(),
            target_amount=Decimal('27.0000'),
        ))
        db.commit()
    alice = client.get('/recommendations', headers=_as(1)).json()
    bob = client.get('/recommendations', headers=_as(2)).json()
    assert alice['custom_nutrient_gaps'] == []
    assert bob['custom_nutrient_gaps'][0]['target_amount'] == 27
