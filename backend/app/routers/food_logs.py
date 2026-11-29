"""User food diary, including US#18 custom nutrient snapshots (Phase 2B.2).

Fixed nutrient response fields and existing food-log routes are unchanged.
Active custom nutrients are captured at log creation. Historic snapshots are
kept even if a definition is disabled or the source food is edited later.
"""
from datetime import date
from decimal import Decimal, ROUND_HALF_UP
from math import isfinite
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import delete, select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..deps import require_user
from ..models import Food, FoodLog, User
from .foods import can_log_food
from ..nutrient_models import FoodLogNutrientValue, FoodNutrientValue, NutrientDefinition
from ..schemas import FoodLogIn, FoodLogOut, FoodLogUpdate
from ..timeutil import day_bounds, local_now, local_today

router = APIRouter(prefix="/food-logs", tags=["food logs"], dependencies=[Depends(require_user)])

_PRECISION = Decimal("0.0001")
_MAX_AMOUNT = Decimal("99999999.9999")  # DECIMAL(12, 4)
_MAX_QUANTITY = Decimal("99999999.99")  # food_logs.quantity: DECIMAL(10, 2)
_QUANTITY_PRECISION = Decimal("0.01")
_FIXED_PLACES = {"calories_kcal": 2, "protein_g": 3, "omega3_g": 3, "omega6_g": 3}


def _checked_quantity(value: float) -> Decimal:
    """Prevent database rounding/overflow and non-finite food quantities."""
    if not isfinite(value):
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "Quantity must be finite")
    quantity = Decimal(str(value))
    if (quantity < _QUANTITY_PRECISION or quantity > _MAX_QUANTITY
            or quantity != quantity.quantize(_QUANTITY_PRECISION)):
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_ENTITY,
            "Quantity must be between 0.01 and 99999999.99 with at most 2 decimal places",
        )
    return quantity


def _scaled_fixed(value: Decimal | None, factor: Decimal, places: int) -> Decimal | None:
    """Scale the saved log value, never the current food-catalogue value.

    FoodLog fixed columns are DECIMAL(10,2) for calories, DECIMAL(10,3)
    for protein and omega fats. Preserve SQL NULL (unknown) as NULL.
    """
    if value is None:
        return None
    precision = Decimal(1).scaleb(-places)
    scaled = (Decimal(value) * factor).quantize(precision, rounding=ROUND_HALF_UP)
    limit = Decimal(10) ** (10 - places) - precision
    if scaled < 0 or scaled > limit:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_ENTITY,
            "Fixed nutrient amount exceeds the supported range for this quantity",
        )
    return scaled


class CustomLogNutrientOut(BaseModel):
    nutrient_id: int
    code: str
    name: str
    unit: str
    amount: float
    is_active: bool  # Historical values remain visible when disabled.


class FoodLogWithCustomOut(FoodLogOut):
    """Existing food log JSON plus an optional, backward-compatible field."""
    custom_nutrients: list[CustomLogNutrientOut] = Field(default_factory=list)


def snapshot(food: Food, quantity: Decimal | float) -> dict:
    """Create the original fixed snapshot at SQL column precision.

    After creation, edits scale these stored values rather than calling this
    function with the current Food record.
    """
    factor = Decimal(str(quantity)) / Decimal(food.default_serving_size)
    return {
        key: _scaled_fixed(getattr(food, key), factor, places)
        for key, places in _FIXED_PLACES.items()
    }


def _scaled_custom(value: Decimal, factor: Decimal) -> Decimal:
    """Round to the database's four decimal places, without float drift."""
    result = Decimal(value) * factor
    if result < 0 or result > _MAX_AMOUNT:
        raise HTTPException(
            status.HTTP_422_UNPROCESSABLE_ENTITY,
            "Custom nutrient amount exceeds the supported range for this quantity",
        )
    return result.quantize(_PRECISION, rounding=ROUND_HALF_UP)


def _custom_values_for_logs(
    db: Session, log_ids: list[int]
) -> dict[int, list[CustomLogNutrientOut]]:
    """Fetch custom snapshots for a page of logs in ONE query.

    Do NOT filter out disabled nutrients: historical log values must remain
    accessible. Name/status reflect the current definition (unit is immutable).
    """
    if not log_ids:
        return {}
    rows = db.execute(
        select(FoodLogNutrientValue, NutrientDefinition)
        .join(NutrientDefinition, NutrientDefinition.nutrient_id == FoodLogNutrientValue.nutrient_id)
        .where(FoodLogNutrientValue.food_log_id.in_(log_ids))
        .order_by(FoodLogNutrientValue.food_log_id, NutrientDefinition.nutrient_id)
    ).all()
    by_log: dict[int, list[CustomLogNutrientOut]] = {}
    for value, definition in rows:
        by_log.setdefault(value.food_log_id, []).append(CustomLogNutrientOut(
            nutrient_id=definition.nutrient_id,
            code=definition.code,
            name=definition.name,
            unit=definition.unit,
            amount=float(value.amount),
            is_active=bool(definition.is_active),
        ))
    return by_log


def log_out(
    log: FoodLog, custom_nutrients: list[CustomLogNutrientOut] | None = None
) -> FoodLogWithCustomOut:
    return FoodLogWithCustomOut(
        id=log.food_log_id, food_id=log.food_id,
        food_name=log.food.name if log.food else (log.custom_food_name or "Custom food"),
        meal_type=log.meal_type, quantity=float(log.quantity), serving_unit=log.serving_unit,
        calories_kcal=float(log.calories_kcal), protein_g=float(log.protein_g),
        omega3_g=float(log.omega3_g or 0), omega6_g=float(log.omega6_g or 0),
        logged_at=log.logged_at,
        custom_nutrients=custom_nutrients or [],
    )


def _own_log(db: Session, user: User, log_id: int) -> FoodLog:
    log = db.get(FoodLog, log_id)
    if log is None or log.user_id != user.user_id:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Food log not found")
    return log


@router.get("", response_model=list[FoodLogWithCustomOut])
def list_logs(
    day: Optional[date] = Query(None, description="One day (default: today)"),
    start: Optional[date] = None,
    end: Optional[date] = None,
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Today's diary, or a date range, including saved custom snapshots."""
    if start is None and end is None:
        start = end = day or local_today()
    start = start or end
    end = end or start
    lo, hi = day_bounds(start, end)
    stmt = (select(FoodLog).options(selectinload(FoodLog.food))
            .where(FoodLog.user_id == user.user_id,
                   FoodLog.logged_at >= lo, FoodLog.logged_at < hi)
            .order_by(FoodLog.logged_at))
    logs = db.scalars(stmt).all()
    customs = _custom_values_for_logs(db, [l.food_log_id for l in logs])
    return [log_out(l, customs.get(l.food_log_id, [])) for l in logs]


@router.post("", response_model=FoodLogWithCustomOut, status_code=status.HTTP_201_CREATED)
def create_log(body: FoodLogIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#32-34: create fixed and active-custom snapshots atomically."""
    food = db.get(Food, body.food_id)
    if food is None or not can_log_food(food, user):
        # Never reveal whether another user owns a private manual food ID.
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Food not found")
    quantity = _checked_quantity(body.quantity)
    if food.default_serving_size <= 0:
        raise HTTPException(status.HTTP_409_CONFLICT, "Invalid default serving size for food")

    log = FoodLog(
        user_id=user.user_id, food_id=food.food_id, meal_type=body.meal_type,
        quantity=quantity, serving_unit=food.serving_unit,
        logged_at=body.logged_at or local_now(), **snapshot(food, quantity),
    )
    try:
        db.add(log)
        db.flush()  # Assign food_log_id; no commit until custom snapshots saved.

        factor = quantity / Decimal(food.default_serving_size)
        rows = db.execute(
            select(FoodNutrientValue, NutrientDefinition)
            .join(NutrientDefinition, NutrientDefinition.nutrient_id == FoodNutrientValue.nutrient_id)
            .where(FoodNutrientValue.food_id == food.food_id,
                   NutrientDefinition.is_active.is_(True))
        ).all()
        for value, _ in rows:
            db.add(FoodLogNutrientValue(
                food_log_id=log.food_log_id, nutrient_id=value.nutrient_id,
                amount=_scaled_custom(value.amount, factor),
            ))
        db.commit()
    except Exception:
        db.rollback()
        raise

    db.refresh(log)
    customs = _custom_values_for_logs(db, [log.food_log_id])
    return log_out(log, customs.get(log.food_log_id, []))


@router.put("/{log_id}", response_model=FoodLogWithCustomOut)
def update_log(
    log_id: int, body: FoodLogUpdate, db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """US#37: scale saved fixed AND custom snapshots on quantity edits.

    Never re-read the current food catalogue: that would rewrite historical
    intake after a food is edited. Empty custom snapshots stay empty.
    """
    log = _own_log(db, user, log_id)
    try:
        if body.meal_type is not None:
            log.meal_type = body.meal_type
        if body.quantity is not None:
            old_qty = Decimal(log.quantity)
            if old_qty <= 0:
                raise HTTPException(status.HTTP_409_CONFLICT, "Invalid original log quantity")
            new_qty = _checked_quantity(body.quantity)
            factor = new_qty / old_qty
            saved = db.scalars(
                select(FoodLogNutrientValue).where(FoodLogNutrientValue.food_log_id == log_id)
            ).all()
            for item in saved:
                item.amount = _scaled_custom(item.amount, factor)

            # Fixed fields must obey the same historical snapshot rule as
            # custom fields. Re-reading Food here can replace the original
            # calorie/protein/omega values after an admin edits the catalogue.
            # Scaling the stored values also works if the food was deleted.
            for key, places in _FIXED_PLACES.items():
                setattr(log, key, _scaled_fixed(getattr(log, key), factor, places))
            log.quantity = new_qty
        db.commit()
    except Exception:
        db.rollback()
        raise

    db.refresh(log)
    customs = _custom_values_for_logs(db, [log_id])
    return log_out(log, customs.get(log_id, []))


@router.delete("/{log_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_log(log_id: int, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#38: delete the log and its custom snapshots in one transaction."""
    log = _own_log(db, user, log_id)
    try:
        # Explicit child deletion also works in SQLite tests without FK cascades.
        db.execute(delete(FoodLogNutrientValue).where(
            FoodLogNutrientValue.food_log_id == log_id
        ))
        db.delete(log)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return Response(status_code=status.HTTP_204_NO_CONTENT)
