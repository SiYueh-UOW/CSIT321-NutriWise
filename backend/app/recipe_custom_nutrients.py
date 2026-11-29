"""Current per-serving custom nutrients for visible recipe ingredients.

Unlike food-log snapshots, recipe estimates are deliberately recalculated from
TODAY'S ingredient catalogue data. They are never used to rewrite food logs.
Only active nutrient definitions are presented. Missing ingredient measurements
are unknown, not zero; an incomplete recipe amount is therefore None.
"""
from decimal import Decimal, ROUND_HALF_UP

from sqlalchemy import select
from sqlalchemy.orm import Session

from .models import Food
from .nutrient_models import FoodNutrientValue, NutrientDefinition


_SCALE = Decimal("0.0001")


def attach_recipe_custom_nutrients(db: Session, recipes: dict[int, dict]) -> None:
    """Populate each recipe's ``custom_nutrients`` list using bulk DB reads.

    The dictionary is already restricted to recipes visible to the caller by
    the recipes/recommendations reader. This helper makes no user-wide queries.
    """
    if not recipes:
        return
    definitions = db.scalars(
        select(NutrientDefinition)
        .where(NutrientDefinition.is_active.is_(True))
        .order_by(NutrientDefinition.name, NutrientDefinition.nutrient_id)
    ).all()
    for recipe in recipes.values():
        recipe["custom_nutrients"] = []
    if not definitions:
        return

    food_ids = {
        int(ingredient["food_id"])
        for recipe in recipes.values() for ingredient in recipe["ingredients"]
    }
    if not food_ids:
        return
    foods = {
        food.food_id: food
        for food in db.scalars(select(Food).where(Food.food_id.in_(food_ids)))
    }
    values = {
        (value.food_id, value.nutrient_id): Decimal(str(value.amount))
        for value in db.scalars(
            select(FoodNutrientValue)
            .where(
                FoodNutrientValue.food_id.in_(food_ids),
                FoodNutrientValue.nutrient_id.in_(
                    [definition.nutrient_id for definition in definitions]
                ),
            )
        )
    }
    for recipe in recipes.values():
        ingredients = recipe["ingredients"]
        total = len(ingredients)
        servings = Decimal(int(recipe["servings"]))
        for definition in definitions:
            known = 0
            whole_recipe = Decimal(0)
            for ingredient in ingredients:
                food_id = int(ingredient["food_id"])
                food = foods.get(food_id)
                measured = values.get((food_id, definition.nutrient_id))
                if food is None or measured is None:
                    continue
                default_size = Decimal(str(food.default_serving_size))
                if default_size <= 0:
                    continue
                known += 1
                whole_recipe += (measured * Decimal(str(ingredient["quantity"]))) / default_size
            complete = total > 0 and known == total
            per_serving = (
                float((whole_recipe / servings).quantize(_SCALE, rounding=ROUND_HALF_UP))
                if complete else None
            )
            recipe["custom_nutrients"].append({
                "nutrient_id": definition.nutrient_id,
                "code": definition.code,
                "name": definition.name,
                "unit": definition.unit,
                "amount": per_serving,
                "recorded_ingredients": known,
                "total_ingredients": total,
                "is_complete": complete,
            })
