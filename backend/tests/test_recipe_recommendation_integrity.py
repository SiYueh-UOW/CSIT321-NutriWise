"""Phase 2C.2: recipe visibility, ownership, favourites and recommendation safety.

Isolated SQLite; exercises real FastAPI endpoints with test-user auth overrides.
No MySQL data or real credentials are touched.
"""
import pytest
from fastapi import Depends, FastAPI, Header, HTTPException
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.deps import require_user
from app.models import Allergen, DietaryPreference, Food, Role, User
from app.routers import recipes, recommendations


@pytest.fixture()
def env():
    engine = create_engine(
        'sqlite+pysqlite://',
        connect_args={'check_same_thread': False},
        poolclass=StaticPool,
    )
    # The production recipe tables are defined in the deployed MySQL schema,
    # not in SQLAlchemy's Base.metadata. Create their minimal test equivalents.
    Base.metadata.create_all(engine)
    with engine.begin() as conn:
        for ddl in (
            '''CREATE TABLE recipes (
                recipe_id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NULL, name TEXT NOT NULL, description TEXT,
                instructions TEXT, servings INTEGER NOT NULL,
                source TEXT NOT NULL, allergen_review_status TEXT NOT NULL,
                calories_kcal NUMERIC NOT NULL, protein_g NUMERIC NOT NULL,
                omega3_g NUMERIC NULL, omega6_g NUMERIC NULL
            )''',
            '''CREATE TABLE recipe_ingredients (
                recipe_ingredient_id INTEGER PRIMARY KEY AUTOINCREMENT,
                recipe_id INTEGER NOT NULL, food_id INTEGER NOT NULL,
                quantity NUMERIC NOT NULL, unit TEXT NOT NULL
            )''',
            '''CREATE TABLE favourite_recipes (
                user_id INTEGER NOT NULL, recipe_id INTEGER NOT NULL,
                PRIMARY KEY (user_id, recipe_id)
            )''',
            '''CREATE TABLE recipe_allergens (
                recipe_id INTEGER NOT NULL, allergen_id INTEGER NOT NULL,
                PRIMARY KEY (recipe_id, allergen_id)
            )''',
            '''CREATE TABLE recipe_dietary_preferences (
                recipe_id INTEGER NOT NULL, preference_id INTEGER NOT NULL,
                PRIMARY KEY (recipe_id, preference_id)
            )''',
        ):
            conn.exec_driver_sql(ddl)

    Sessions = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
    with Sessions() as db:
        db.add_all([
            Role(role_id=1, name='USER', access_type='USER', status='ACTIVE'),
            User(user_id=1, email='alice@testing.invalid', password_hash='x', role_id=1),
            User(user_id=2, email='bob@testing.invalid', password_hash='x', role_id=1),
            Allergen(allergen_id=1, name='Peanut'),
            DietaryPreference(preference_id=1, name='Vegetarian'),
            Food(food_id=1, name='Fish', source='ADMIN',
                 default_serving_size=100, serving_unit='g',
                 calories_kcal=200, protein_g=20, omega3_g=2, omega6_g=1),
            Food(food_id=2, name='Unknown omega', source='ADMIN',
                 default_serving_size=100, serving_unit='g',
                 calories_kcal=50, protein_g=5, omega3_g=None, omega6_g=None),
        ])
        db.commit()
        db.execute(text('''INSERT INTO recipes
            (recipe_id,user_id,name,description,instructions,servings,source,
             allergen_review_status,calories_kcal,protein_g,omega3_g,omega6_g)
            VALUES
            (10,NULL,'Global safe','','',2,'ADMIN','VERIFIED',400,40,4,2),
            (11,2,'Bob private','','',1,'USER','UNVERIFIED',200,20,2,1),
            (12,NULL,'Orphan private','','',1,'USER','UNVERIFIED',200,20,2,1),
            (13,NULL,'Global unverified','','',1,'API','UNVERIFIED',200,20,2,1),
            (14,NULL,'Global peanut','','',1,'ADMIN','VERIFIED',200,20,2,1)
        '''))
        for rid in (10, 11, 12, 13, 14):
            db.execute(text('''INSERT INTO recipe_ingredients
                (recipe_id,food_id,quantity,unit) VALUES (:rid,1,100,'g')'''),
                {'rid': rid})
        db.execute(text('INSERT INTO recipe_allergens (recipe_id,allergen_id) VALUES (14,1)'))
        db.commit()

    app = FastAPI()
    app.include_router(recipes.router)
    app.include_router(recommendations.router)

    def override_db():
        with Sessions() as db:
            yield db

    def override_user(x_test_user: int = Header(default=1), db: Session = Depends(get_db)):
        user = db.get(User, x_test_user)
        if user is None:
            raise HTTPException(401, 'Unknown test user')
        return user

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[require_user] = override_user
    try:
        with TestClient(app) as client:
            yield client, Sessions
    finally:
        engine.dispose()


def _as(uid=1):
    return {'X-Test-User': str(uid)}


def _recipe(name='My recipe', quantity=100, servings=2, food_id=1, unit='g', diets=None):
    return {
        'name': name, 'description': 'Test description', 'instructions': 'Mix',
        'servings': servings, 'diets': diets or [],
        'ingredients': [{'food_id': food_id, 'quantity': quantity, 'unit': unit}],
    }


def test_public_recipes_are_visible_but_orphaned_private_recipes_are_not(env):
    client, _ = env
    alice = {r['recipe_id'] for r in client.get('/recipes', headers=_as(1)).json()}
    bob = {r['recipe_id'] for r in client.get('/recipes', headers=_as(2)).json()}
    assert alice == {10, 13, 14}
    assert bob == {10, 11, 13, 14}
    for rid in (11, 12):
        assert client.get(f'/recipes/{rid}', headers=_as(1)).status_code == 404
        assert client.post(f'/recipes/{rid}/favourite', headers=_as(1)).status_code == 404
    assert client.get('/recipes/11', headers=_as(2)).status_code == 200
    # Recommendation endpoint MUST apply exactly the same visibility policy.
    recommended = {r['recipe_id'] for r in client.get('/recommendations', headers=_as(1)).json()['recommendations']}
    assert 11 not in recommended and 12 not in recommended


def test_deleted_owner_does_not_promote_user_recipe_to_public(env):
    client, Sessions = env
    assert client.get('/recipes/11', headers=_as(2)).status_code == 200
    with Sessions() as db:
        # Mirrors MySQL recipes.user_id ON DELETE SET NULL.
        db.execute(text('UPDATE recipes SET user_id = NULL WHERE recipe_id = 11'))
        db.commit()
    for uid in (1, 2):
        assert client.get('/recipes/11', headers=_as(uid)).status_code == 404
        assert 11 not in {r['recipe_id'] for r in client.get('/recommendations', headers=_as(uid)).json()['recommendations']}


def test_favourites_are_isolated_per_user_and_idempotent(env):
    client, Sessions = env
    assert client.post('/recipes/10/favourite', headers=_as(1)).status_code == 200
    assert client.post('/recipes/10/favourite', headers=_as(1)).status_code == 200
    assert client.get('/recipes/10', headers=_as(1)).json()['is_saved'] is True
    assert client.get('/recipes/10', headers=_as(2)).json()['is_saved'] is False
    with Sessions() as db:
        count = db.scalar(text('SELECT COUNT(*) FROM favourite_recipes WHERE user_id=1'))
        assert count == 1
    assert client.delete('/recipes/10/favourite', headers=_as(1)).status_code == 204
    assert client.delete('/recipes/10/favourite', headers=_as(1)).status_code == 204
    assert client.get('/recipes/10', headers=_as(1)).json()['is_saved'] is False


def test_user_recipe_crud_per_serving_nutrients_and_ownership(env):
    client, Sessions = env
    created = client.post('/recipes', headers=_as(1), json=_recipe())
    assert created.status_code == 201, created.text
    record = created.json()
    rid = record['recipe_id']
    assert record['is_mine'] is True
    assert (record['calories_kcal'], record['protein_g'], record['omega3_g'], record['omega6_g']) == (100, 10, 1, .5)
    assert client.get(f'/recipes/{rid}', headers=_as(2)).status_code == 404
    assert client.put(f'/recipes/{rid}', headers=_as(2), json=_recipe('Stolen')).status_code == 404
    assert client.delete(f'/recipes/{rid}', headers=_as(2)).status_code == 404

    update = client.put(f'/recipes/{rid}', headers=_as(1), json=_recipe('Updated', quantity=200, servings=2))
    assert update.status_code == 200, update.text
    updated = update.json()
    assert updated['name'] == 'Updated'
    assert (updated['calories_kcal'], updated['protein_g'], updated['omega3_g'], updated['omega6_g']) == (200, 20, 2, 1)
    assert client.delete(f'/recipes/{rid}', headers=_as(1)).status_code == 204
    assert client.get(f'/recipes/{rid}', headers=_as(1)).status_code == 404
    with Sessions() as db:
        # In SQLite test tables there are no FK cascades, but recipe deletion is explicit.
        assert db.scalar(text('SELECT COUNT(*) FROM recipes WHERE recipe_id=:rid'), {'rid':rid}) == 0


def test_recipe_rejects_invalid_ingredients_and_diet_tags(env):
    client, _ = env
    bad = (
        _recipe(food_id=999),
        _recipe(unit='kg'),
        _recipe(quantity=.001),
        _recipe(quantity=0),
        _recipe(diets=['Unknown preference']),
        _recipe(diets=['Vegetarian','Vegetarian']),
    )
    for body in bad:
        response = client.post('/recipes', headers=_as(1), json=body)
        assert response.status_code == 422, (body, response.text)
    valid = client.post('/recipes', headers=_as(1), json=_recipe(diets=['Vegetarian']))
    assert valid.status_code == 201, valid.text
    assert valid.json()['diets'] == ['Vegetarian']


def test_unknown_omega_remains_unknown_on_recipe(env):
    client, _ = env
    result = client.post('/recipes', headers=_as(1), json=_recipe(food_id=2))
    assert result.status_code == 201, result.text
    assert result.json()['omega3_g'] is None
    assert result.json()['omega6_g'] is None


def test_allergy_filters_exclude_unverified_and_known_allergen_recipes(env):
    client, Sessions = env
    with Sessions() as db:
        user = db.get(User, 1)
        user.allergies.append(db.get(Allergen, 1))
        db.commit()
    response = client.get('/recommendations', headers=_as(1))
    assert response.status_code == 200, response.text
    rids = {r['recipe_id'] for r in response.json()['recommendations']}
    assert rids == {10}
    assert any('allergen' in w.lower() for w in response.json()['warnings'])


def test_diet_filters_do_not_assume_unlabelled_recipe_is_suitable(env):
    client, Sessions = env
    with Sessions() as db:
        user = db.get(User, 1)
        user.diets.append(db.get(DietaryPreference, 1))
        db.execute(text('''INSERT INTO recipe_dietary_preferences
            (recipe_id,preference_id) VALUES (10,1)'''))
        db.commit()
    response = client.get('/recommendations', headers=_as(1))
    assert response.status_code == 200, response.text
    assert {r['recipe_id'] for r in response.json()['recommendations']} == {10}
