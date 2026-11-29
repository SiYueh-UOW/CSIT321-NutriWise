"""Food catalogue. Legacy nutrients are unchanged; custom amounts are additive.

All nutrient amounts are for ONE food default serving, not automatically 100g.
Inactive custom nutrients are not shown to users, but their stored values are
retained for historical snapshots.
"""
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import or_, select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..deps import get_current_user, require_user
from ..models import Food, User
from ..nutrient_models import FoodNutrientValue, NutrientDefinition
from ..schemas import FoodIn, FoodOut

router = APIRouter(prefix="/foods", tags=["foods"])


class CustomNutrientValueOut(BaseModel):
    nutrient_id: int
    code: str
    name: str
    unit: str
    amount: float


class CustomFoodNutrientOut(FoodOut):
    """Backward-compatible extension of the existing FoodOut response."""
    custom_nutrients: list[CustomNutrientValueOut] = Field(default_factory=list)


def can_log_food(food: Food, user: User) -> bool:
    """Manually entered foods are private to their creator.

    Historical MANUAL rows whose owner was deleted have a NULL creator
    (because of the existing FK ON DELETE SET NULL). They must never become
    public. ADMIN/API catalogue foods stay shared.
    """
    return food.source != "MANUAL" or food.created_by_user_id == user.user_id


def _f(x) -> Optional[float]:
    return None if x is None else float(x)


def food_out(f: Food, custom_nutrients: list[dict] | None = None) -> CustomFoodNutrientOut:
    return CustomFoodNutrientOut(
        id=f.food_id, name=f.name, brand=f.brand, source=f.source,
        default_serving_size=float(f.default_serving_size), serving_unit=f.serving_unit,
        calories_kcal=float(f.calories_kcal), protein_g=float(f.protein_g),
        omega3_g=_f(f.omega3_g), omega6_g=_f(f.omega6_g),
        allergens=sorted(a.name for a in f.allergens),
        custom_nutrients=custom_nutrients or [],
    )


def _custom_values(db: Session, food_ids: list[int]) -> dict[int, list[dict]]:
    if not food_ids:
        return {}
    # One extra batched query, not a query per food (avoids N+1).
    rows = db.execute(
        select(FoodNutrientValue, NutrientDefinition)
        .join(NutrientDefinition, FoodNutrientValue.nutrient_id == NutrientDefinition.nutrient_id)
        .where(FoodNutrientValue.food_id.in_(food_ids), NutrientDefinition.is_active.is_(True))
        .order_by(NutrientDefinition.nutrient_id)
    ).all()
    by_food: dict[int, list[dict]] = {}
    for value, definition in rows:
        by_food.setdefault(value.food_id, []).append({
            "nutrient_id": definition.nutrient_id,
            "code": definition.code,
            "name": definition.name,
            "unit": definition.unit,
            "amount": float(value.amount),
        })
    return by_food


@router.get("", response_model=list[CustomFoodNutrientOut])
def search_foods(
    q: str = Query("", description="Part of the food name"),
    limit: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """US#26. Search existing foods and include known active custom values."""
    stmt = select(Food).options(selectinload(Food.allergens)).order_by(Food.name).limit(limit)
    if user.role.access_type != "ADMIN":
        stmt = stmt.where(or_(Food.source != "MANUAL", Food.created_by_user_id == user.user_id))
    if q.strip():
        stmt = stmt.where(Food.name.ilike(f"%{q.strip()}%"))
    foods = db.scalars(stmt).all()
    custom = _custom_values(db, [f.food_id for f in foods])
    return [food_out(f, custom.get(f.food_id, [])) for f in foods]


@router.post("", response_model=CustomFoodNutrientOut, status_code=201)
def create_food(body: FoodIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#35: persist a user-private manual food in MySQL."""
    if not body.name.strip():
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Food name cannot be blank")
    food = Food(
        name=body.name.strip(), source="MANUAL", created_by_user_id=user.user_id,
        default_serving_size=body.serving_size, serving_unit=body.serving_unit,
        calories_kcal=body.calories_kcal, protein_g=body.protein_g,
        omega3_g=body.omega3_g, omega6_g=body.omega6_g,
    )
    db.add(food)
    db.commit()
    db.refresh(food)
    return food_out(food)
