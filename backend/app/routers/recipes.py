"""Recipe library and recipe favourites for authenticated app users.

Uses the existing recipes, recipe_ingredients, recipe_* and favourite_recipes
MySQL tables. All recipe nutrients are returned *per serving*.

Recommendation eligibility is separate: recipes shown here are for browsing,
NOT claims of allergy safety or dietary suitability for the current user.
"""

from fastapi import APIRouter, Depends, HTTPException, Path, Response, status
from sqlalchemy import text
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_user
from ..models import User
from .recommendations import _read_recipes

router = APIRouter(prefix="/recipes", tags=["recipes"])


def _list_for_user(db: Session, user_id: int) -> list[dict]:
    # Shared reader preserves the same ingredient, nutrient and allergen
    # interpretation as the working GET /recommendations endpoint.
    visible = _read_recipes(db, user_id)
    owned = {
        int(row["recipe_id"])
        for row in db.execute(
            text("SELECT recipe_id FROM recipes WHERE user_id = :uid"),
            {"uid": user_id},
        ).mappings()
    }
    saved = {
        int(row["recipe_id"])
        for row in db.execute(
            text("SELECT recipe_id FROM favourite_recipes WHERE user_id = :uid"),
            {"uid": user_id},
        ).mappings()
    }
    result = [
        {
            **recipe,
            "is_mine": rid in owned,
            "is_saved": rid in saved,
        }
        for rid, recipe in visible.items()
    ]
    return sorted(result, key=lambda item: (item["name"].casefold(), item["recipe_id"]))


def _check_visible(db: Session, user_id: int, recipe_id: int) -> None:
    exists = db.execute(
        text("""
            SELECT recipe_id FROM recipes
            WHERE recipe_id = :rid AND
                  (user_id = :uid OR (user_id IS NULL AND source IN ('ADMIN', 'API')))
        """),
        {"rid": recipe_id, "uid": user_id},
    ).first()
    if exists is None:
        raise HTTPException(status_code=404, detail="Recipe not found")


@router.get("")
def list_recipes(
    db: Session = Depends(get_db), user: User = Depends(require_user)
):
    """Browse visible recipes; expose favourites owned by this user only."""
    return _list_for_user(db, user.user_id)


@router.get("/{recipe_id}")
def get_recipe(
    recipe_id: int = Path(ge=1),
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    for recipe in _list_for_user(db, user.user_id):
        if recipe["recipe_id"] == recipe_id:
            return recipe
    raise HTTPException(status_code=404, detail="Recipe not found")


@router.post("/{recipe_id}/favourite")
def save_recipe(
    recipe_id: int = Path(ge=1),
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Idempotently favourite a visible recipe."""
    _check_visible(db, user.user_id, recipe_id)
    params = {"uid": user.user_id, "rid": recipe_id}
    already_saved = db.execute(
        text("""
            SELECT 1 FROM favourite_recipes
            WHERE user_id = :uid AND recipe_id = :rid
        """), params
    ).first()
    if already_saved is None:
        db.execute(
            text("""
                INSERT INTO favourite_recipes (user_id, recipe_id)
                VALUES (:uid, :rid)
            """), params
        )
        db.commit()
    return {"recipe_id": recipe_id, "is_saved": True}


@router.delete("/{recipe_id}/favourite", status_code=status.HTTP_204_NO_CONTENT)
def unsave_recipe(
    recipe_id: int = Path(ge=1),
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Idempotently remove this user's favourite, not the recipe itself."""
    _check_visible(db, user.user_id, recipe_id)
    db.execute(
        text("""
            DELETE FROM favourite_recipes
            WHERE user_id = :uid AND recipe_id = :rid
        """),
        {"uid": user.user_id, "rid": recipe_id},
    )
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# User-authored recipes (US#61-64). Each ingredient references a known food
# with a quantity expressed in that food's serving_unit; free-form ingredient
# names cannot be reliably used to calculate nutrients.
from decimal import Decimal, ROUND_HALF_UP
from pydantic import BaseModel, Field


class RecipeIngredientIn(BaseModel):
    food_id: int = Field(ge=1)
    quantity: Decimal = Field(gt=0, le=100000)
    unit: str = Field(min_length=1, max_length=30)


class RecipeWriteIn(BaseModel):
    name: str = Field(min_length=1, max_length=255)
    description: str = Field(default="", max_length=5000)
    instructions: str = Field(default="", max_length=16000)
    servings: int = Field(ge=1, le=100)
    diets: list[str] = Field(default_factory=list, max_length=10)
    ingredients: list[RecipeIngredientIn] = Field(min_length=1, max_length=50)


_MONEY = Decimal('0.01')
_NUTRIENT = Decimal('0.001')


def _quant(value: Decimal, scale: Decimal) -> Decimal:
    return value.quantize(scale, rounding=ROUND_HALF_UP)


def _prepare_recipe(db: Session, body: RecipeWriteIn, user_id: int) -> tuple[dict, list[dict], list[int]]:
    """Validate and calculate whole-recipe nutrition from trusted foods table."""
    name = body.name.strip()
    if not name:
        raise HTTPException(422, 'Recipe name must not be blank')

    # Each ingredient's unit must match the food's default serving unit.
    # No unverified conversion (e.g. cups -> g) is performed.
    ingredients = []
    calorie_total = Decimal('0')
    protein_total = Decimal('0')
    omega3_total = Decimal('0')
    omega6_total = Decimal('0')
    unknown_omega3 = False
    unknown_omega6 = False
    for item in body.ingredients:
        qty = _quant(item.quantity, _MONEY)
        if qty <= 0 or item.quantity != qty:
            raise HTTPException(422, 'Ingredient quantities must be positive, with at most 2 decimals')
        food = db.execute(text("""
            SELECT food_id, default_serving_size, serving_unit,
                   calories_kcal, protein_g, omega3_g, omega6_g
            FROM foods WHERE food_id = :food_id
              AND (source != 'MANUAL' OR created_by_user_id = :uid)
        """), {"food_id": item.food_id, "uid": user_id}).mappings().first()
        if food is None:
            raise HTTPException(422, f'Food ID {item.food_id} is unavailable')
        if item.unit.strip().casefold() != food['serving_unit'].casefold():
            raise HTTPException(422,
                f'Food ID {item.food_id} requires unit "{food["serving_unit"]}"')
        serving = Decimal(str(food['default_serving_size']))
        if serving <= 0:
            raise HTTPException(422, f'Food ID {item.food_id} has invalid serving size')
        factor = qty / serving
        calorie_total += Decimal(str(food['calories_kcal'])) * factor
        protein_total += Decimal(str(food['protein_g'])) * factor
        if food['omega3_g'] is None:
            unknown_omega3 = True
        else:
            omega3_total += Decimal(str(food['omega3_g'])) * factor
        if food['omega6_g'] is None:
            unknown_omega6 = True
        else:
            omega6_total += Decimal(str(food['omega6_g'])) * factor
        ingredients.append({
            'food_id': item.food_id, 'quantity': float(qty),
            'unit': food['serving_unit'],
        })

    # Store totals for the full recipe, NOT per serving.
    nutrients = {
        'calories_kcal': _quant(calorie_total, _MONEY),
        'protein_g': _quant(protein_total, _NUTRIENT),
        'omega3_g': None if unknown_omega3 else _quant(omega3_total, _NUTRIENT),
        'omega6_g': None if unknown_omega6 else _quant(omega6_total, _NUTRIENT),
    }
    if nutrients['calories_kcal'] >= Decimal('100000000'):
        raise HTTPException(422, 'Recipe calorie total is too large')
    if nutrients['protein_g'] >= Decimal('10000000'):
        raise HTTPException(422, 'Recipe protein total is too large')
    for key in ('omega3_g', 'omega6_g'):
        if nutrients[key] is not None and nutrients[key] >= Decimal('10000000'):
            raise HTTPException(422, f'Recipe {key} total is too large')

    diets = {diet.strip() for diet in body.diets if diet.strip()}
    if len(diets) != len(body.diets):
        raise HTTPException(422, 'Dietary tags cannot be empty or duplicated')
    diet_ids = []
    if diets:
        rows = db.execute(text('SELECT preference_id, name FROM dietary_preferences')).mappings()
        options = {row['name']: int(row['preference_id']) for row in rows}
        unknown = diets - set(options)
        if unknown:
            raise HTTPException(422, 'Unknown dietary tag: ' + ', '.join(sorted(unknown)))
        diet_ids = [options[tag] for tag in sorted(diets)]
    # DBAPI-compatible primitive values (also usable by SQLite test DBs).
    nutrients = {key: (None if value is None else float(value))
                 for key, value in nutrients.items()}
    return nutrients, ingredients, diet_ids


def _require_owned(db: Session, uid: int, rid: int) -> None:
    match = db.execute(text("""
        SELECT recipe_id FROM recipes WHERE recipe_id = :rid AND user_id = :uid
    """), {'rid': rid, 'uid': uid}).first()
    if match is None:
        raise HTTPException(404, 'Recipe not found or not owned by you')


def _replace_children(db: Session, rid: int, ingredients: list[dict], diet_ids: list[int]):
    db.execute(text('DELETE FROM recipe_ingredients WHERE recipe_id = :rid'), {'rid': rid})
    db.execute(text('DELETE FROM recipe_dietary_preferences WHERE recipe_id = :rid'), {'rid': rid})
    # User-supplied changes invalidate previous claims about allergens.
    db.execute(text('DELETE FROM recipe_allergens WHERE recipe_id = :rid'), {'rid': rid})
    for ingredient in ingredients:
        db.execute(text("""
            INSERT INTO recipe_ingredients (recipe_id, food_id, quantity, unit)
            VALUES (:recipe_id, :food_id, :quantity, :unit)
        """), {'recipe_id': rid, **ingredient})
    for pref_id in diet_ids:
        db.execute(text("""
            INSERT INTO recipe_dietary_preferences (recipe_id, preference_id)
            VALUES (:rid, :pref_id)
        """), {'rid': rid, 'pref_id': pref_id})


@router.post('', status_code=status.HTTP_201_CREATED)
def create_recipe(
    body: RecipeWriteIn,
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Create only for the logged-in user; nutrients come from the foods DB."""
    nutrients, ingredients, diet_ids = _prepare_recipe(db, body, user.user_id)
    try:
        result = db.execute(text("""
            INSERT INTO recipes (user_id, name, description, instructions,
              servings, source, allergen_review_status,
              calories_kcal, protein_g, omega3_g, omega6_g)
            VALUES (:uid, :name, :description, :instructions, :servings,
              'USER', 'UNVERIFIED', :calories_kcal, :protein_g, :omega3_g, :omega6_g)
        """), {
            'uid': user.user_id, 'name': body.name.strip(),
            'description': body.description.strip(),
            'instructions': body.instructions.strip(),
            'servings': body.servings, **nutrients,
        })
        rid = int(result.lastrowid)
        _replace_children(db, rid, ingredients, diet_ids)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return next(r for r in _list_for_user(db, user.user_id) if r['recipe_id'] == rid)


@router.put('/{recipe_id}')
def update_recipe(
    body: RecipeWriteIn,
    recipe_id: int = Path(ge=1),
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Overwrite only your own recipe; recalculate nutrition from ingredients."""
    _require_owned(db, user.user_id, recipe_id)
    nutrients, ingredients, diet_ids = _prepare_recipe(db, body, user.user_id)
    try:
        db.execute(text("""
            UPDATE recipes SET name = :name, description = :description,
                instructions = :instructions, servings = :servings,
                calories_kcal = :calories_kcal, protein_g = :protein_g,
                omega3_g = :omega3_g, omega6_g = :omega6_g,
                allergen_review_status = 'UNVERIFIED'
            WHERE recipe_id = :rid AND user_id = :uid
        """), {
            'rid': recipe_id, 'uid': user.user_id,
            'name': body.name.strip(), 'description': body.description.strip(),
            'instructions': body.instructions.strip(), 'servings': body.servings,
            **nutrients,
        })
        _replace_children(db, recipe_id, ingredients, diet_ids)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return next(r for r in _list_for_user(db, user.user_id) if r['recipe_id'] == recipe_id)


@router.delete('/{recipe_id}', status_code=status.HTTP_204_NO_CONTENT)
def delete_recipe(
    recipe_id: int = Path(ge=1),
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Delete your own recipe; FK cascades clear its ingredients and favourites."""
    _require_owned(db, user.user_id, recipe_id)
    try:
        db.execute(text("""
            DELETE FROM recipes WHERE recipe_id = :rid AND user_id = :uid
        """), {'rid': recipe_id, 'uid': user.user_id})
        db.commit()
    except Exception:
        db.rollback()
        raise
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# US#66: Add an entire recipe serving to the authenticated user's food diary.
# This is one standalone food_log snapshot (food_id NULL), not one log per
# ingredient. The recipe can later be edited or deleted without rewriting
# historical intake or custom-nutrient measurements.
from datetime import datetime
from ..models import FoodLog
from ..nutrient_models import FoodLogNutrientValue
from ..schemas import MealType
from ..timeutil import local_now
from .food_logs import (
    FoodLogWithCustomOut, _checked_quantity, _scaled_fixed, _scaled_custom,
    _custom_values_for_logs, log_out,
)


class RecipeLogIn(BaseModel):
    servings: Decimal = Field(gt=0, le=100, description="Number of servings eaten, max 2 decimal places")
    meal_type: MealType
    logged_at: datetime | None = None


@router.post('/{recipe_id}/log', response_model=FoodLogWithCustomOut,
             status_code=status.HTTP_201_CREATED)
def log_recipe(
    body: RecipeLogIn,
    recipe_id: int = Path(ge=1),
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Save fixed and active-custom nutrients as one immutable recipe snapshot.

    Authorisation is exactly the same as GET /recipes/{id}, including the
    handling of orphaned USER recipes. Missing custom nutrient values are
    omitted rather than pretending that unknown = 0.
    """
    # Reuse the live, permission-filtered recipe reader to check visibility,
    # ingredient existence and active custom nutrient estimates.
    recipe = _read_recipes(db, user.user_id).get(recipe_id)
    if recipe is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'Recipe not found')
    if not recipe['ingredients']:
        raise HTTPException(status.HTTP_409_CONFLICT,
                            'This recipe needs ingredients before it can be logged')

    quantity = _checked_quantity(float(body.servings))
    row = db.execute(text('''
        SELECT servings, calories_kcal, protein_g, omega3_g, omega6_g
        FROM recipes WHERE recipe_id = :rid AND
            (user_id = :uid OR (user_id IS NULL AND source IN ('ADMIN', 'API')))
    '''), {'rid': recipe_id, 'uid': user.user_id}).mappings().first()
    if row is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'Recipe not found')
    if int(row['servings']) <= 0:
        raise HTTPException(status.HTTP_409_CONFLICT, 'Recipe has invalid servings')
    # Stored recipe fixed nutrients represent the WHOLE recipe. No premature
    # per-serving rounding; scale directly to servings actually eaten.
    factor = quantity / Decimal(int(row['servings']))
    nutrient_places = {'calories_kcal': 2, 'protein_g': 3,
                       'omega3_g': 3, 'omega6_g': 3}
    fixed = {
        key: _scaled_fixed(
            None if row[key] is None else Decimal(str(row[key])),
            factor, places,
        )
        for key, places in nutrient_places.items()
    }
    log = FoodLog(
        user_id=user.user_id,
        food_id=None,
        custom_food_name=('Recipe: ' + recipe['name'])[:255],
        quantity=quantity,
        serving_unit='servings',
        meal_type=body.meal_type,
        logged_at=body.logged_at or local_now(),
        **fixed,
    )
    try:
        db.add(log)
        db.flush()
        # Current recipe custom amounts are PER serving, rounded to the same
        # four places as the API preview. Save only complete measurements;
        # actual zero is kept, unknown/partial values are not stored.
        for nutrient in recipe['custom_nutrients']:
            if not nutrient['is_complete'] or nutrient['amount'] is None:
                continue
            db.add(FoodLogNutrientValue(
                food_log_id=log.food_log_id,
                nutrient_id=nutrient['nutrient_id'],
                amount=_scaled_custom(Decimal(str(nutrient['amount'])), quantity),
            ))
        db.commit()
    except Exception:
        db.rollback()
        raise

    db.refresh(log)
    customs = _custom_values_for_logs(db, [log.food_log_id])
    return log_out(log, customs.get(log.food_log_id, []))
