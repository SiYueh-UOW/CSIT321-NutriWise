from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..deps import require_user
from ..models import Food, FoodLog, User
from ..schemas import FoodLogIn, FoodLogOut, FoodLogUpdate
from ..timeutil import day_bounds, local_now, local_today

router = APIRouter(prefix="/food-logs", tags=["food logs"], dependencies=[Depends(require_user)])


def snapshot(food: Food, quantity: float) -> dict:
    """Nutrients for `quantity` of the food. Nutrient columns on `foods` are per
    default serving, so factor = quantity / default_serving_size (quantity is in the
    food's serving_unit)."""
    factor = quantity / float(food.default_serving_size)

    def scaled(v, places):
        return None if v is None else round(float(v) * factor, places)

    return {
        "calories_kcal": scaled(food.calories_kcal, 2),
        "protein_g": scaled(food.protein_g, 3),
        "omega3_g": scaled(food.omega3_g, 3),
        "omega6_g": scaled(food.omega6_g, 3),
    }


def log_out(log: FoodLog) -> FoodLogOut:
    return FoodLogOut(
        id=log.food_log_id, food_id=log.food_id,
        food_name=log.food.name if log.food else (log.custom_food_name or "Custom food"),
        meal_type=log.meal_type, quantity=float(log.quantity), serving_unit=log.serving_unit,
        calories_kcal=float(log.calories_kcal), protein_g=float(log.protein_g),
        omega3_g=float(log.omega3_g or 0), omega6_g=float(log.omega6_g or 0),
        logged_at=log.logged_at,
    )


def _own_log(db: Session, user: User, log_id: int) -> FoodLog:
    log = db.get(FoodLog, log_id)
    if log is None or log.user_id != user.user_id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Food log not found")
    return log


@router.get("", response_model=list[FoodLogOut])
def list_logs(
    day: Optional[date] = Query(None, description="One day (default: today)"),
    start: Optional[date] = None,
    end: Optional[date] = None,
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Today's diary, or any date range (for history/reports)."""
    if start is None and end is None:
        start = end = day or local_today()
    start = start or end
    end = end or start
    lo, hi = day_bounds(start, end)
    stmt = (select(FoodLog).options(selectinload(FoodLog.food))
            .where(FoodLog.user_id == user.user_id, FoodLog.logged_at >= lo, FoodLog.logged_at < hi)
            .order_by(FoodLog.logged_at))
    return [log_out(l) for l in db.scalars(stmt)]


@router.post("", response_model=FoodLogOut, status_code=status.HTTP_201_CREATED)
def create_log(body: FoodLogIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#32-34."""
    food = db.get(Food, body.food_id)
    if food is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Food not found")
    log = FoodLog(
        user_id=user.user_id, food_id=food.food_id, meal_type=body.meal_type,
        quantity=body.quantity, serving_unit=food.serving_unit,
        logged_at=body.logged_at or local_now(), **snapshot(food, body.quantity))
    db.add(log)
    db.commit()
    db.refresh(log)
    return log_out(log)


@router.put("/{log_id}", response_model=FoodLogOut)
def update_log(log_id: int, body: FoodLogUpdate, db: Session = Depends(get_db),
               user: User = Depends(require_user)):
    """US#37."""
    log = _own_log(db, user, log_id)
    if body.meal_type is not None:
        log.meal_type = body.meal_type
    if body.quantity is not None:
        log.quantity = body.quantity
        if log.food is not None:
            for k, v in snapshot(log.food, body.quantity).items():
                setattr(log, k, v)
    db.commit()
    db.refresh(log)
    return log_out(log)


@router.delete("/{log_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_log(log_id: int, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#38."""
    db.delete(_own_log(db, user, log_id))
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
