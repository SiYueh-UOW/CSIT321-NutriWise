from typing import Optional

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..deps import get_current_user, require_user
from ..models import Food, User
from ..schemas import FoodIn, FoodOut

router = APIRouter(prefix="/foods", tags=["foods"])


def _f(x) -> Optional[float]:
    return None if x is None else float(x)


def food_out(f: Food) -> FoodOut:
    return FoodOut(
        id=f.food_id, name=f.name, brand=f.brand, source=f.source,
        default_serving_size=float(f.default_serving_size), serving_unit=f.serving_unit,
        calories_kcal=float(f.calories_kcal), protein_g=float(f.protein_g),
        omega3_g=_f(f.omega3_g), omega6_g=_f(f.omega6_g),
        allergens=sorted(a.name for a in f.allergens),
    )


@router.get("", response_model=list[FoodOut])
def search_foods(
    q: str = Query("", description="Part of the food name"),
    limit: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    _: User = Depends(get_current_user),
):
    """US#26."""
    stmt = select(Food).options(selectinload(Food.allergens)).order_by(Food.name).limit(limit)
    if q.strip():
        stmt = stmt.where(Food.name.ilike(f"%{q.strip()}%"))
    return [food_out(f) for f in db.scalars(stmt)]


@router.post("", response_model=FoodOut, status_code=201)
def create_food(body: FoodIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#35 manual entry."""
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
