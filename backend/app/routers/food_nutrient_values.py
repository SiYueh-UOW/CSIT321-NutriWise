"""US#18 Phase 2B.1: admin editing of custom nutrients per food serving.

Custom nutrient definitions are managed by nutrient_definitions.py. This router
persists amounts in the existing food_nutrient_values table. It does *not* write
food_log_nutrient_values or update summaries/reports; those are the next stage.
"""
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from ..audit_log_model import AuditLog
from ..database import get_db
from ..deps import require_admin
from ..models import Food, User
from ..nutrient_models import FoodNutrientValue, NutrientDefinition

router = APIRouter(
    prefix="/admin/food-nutrients",
    tags=["admin food nutrients"],
    dependencies=[Depends(require_admin)],
)


class FoodNutrientItemOut(BaseModel):
    nutrient_id: int
    code: str
    name: str
    unit: str
    is_active: bool
    amount: Decimal | None


class FoodNutrientsOut(BaseModel):
    food_id: int
    food_name: str
    default_serving_size: Decimal
    serving_unit: str
    nutrients: list[FoodNutrientItemOut]


class FoodNutrientEdit(BaseModel):
    model_config = ConfigDict(extra="forbid")
    nutrient_id: int = Field(gt=0)
    # Omitted nutrient ID means unchanged; explicit null clears, 0 is measured zero.
    amount: Decimal | None = Field(..., ge=0, max_digits=12, decimal_places=4)


class FoodNutrientsPatch(BaseModel):
    model_config = ConfigDict(extra="forbid")
    values: list[FoodNutrientEdit] = Field(min_length=1, max_length=100)


def _food(db: Session, food_id: int) -> Food:
    food = db.get(Food, food_id)
    if food is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Food not found")
    return food


def _out(db: Session, food: Food) -> FoodNutrientsOut:
    definitions = db.scalars(select(NutrientDefinition).order_by(
        NutrientDefinition.nutrient_id
    )).all()
    existing = {v.nutrient_id: v.amount for v in db.scalars(
        select(FoodNutrientValue).where(FoodNutrientValue.food_id == food.food_id)
    ).all()}
    return FoodNutrientsOut(
        food_id=food.food_id,
        food_name=food.name,
        default_serving_size=food.default_serving_size,
        serving_unit=food.serving_unit,
        nutrients=[FoodNutrientItemOut(
            nutrient_id=n.nutrient_id,
            code=n.code,
            name=n.name,
            unit=n.unit,
            is_active=n.is_active,
            amount=existing.get(n.nutrient_id),
        ) for n in definitions],
    )


@router.get("/{food_id}", response_model=FoodNutrientsOut)
def get_food_nutrients(food_id: int, db: Session = Depends(get_db)):
    """Include inactive definitions read-only to make retained history visible."""
    return _out(db, _food(db, food_id))


@router.put("/{food_id}", response_model=FoodNutrientsOut)
def save_food_nutrients(
    food_id: int,
    body: FoodNutrientsPatch,
    db: Session = Depends(get_db),
    admin: User = Depends(require_admin),
):
    """Partial, atomic update: only provided active nutrient IDs are changed.

    Null removes a measurement, zero is a stored *known zero*, and any omitted
    nutrient retains its previous value. Inactive definitions cannot be edited,
    but previously saved amounts are preserved.
    """
    food = _food(db, food_id)
    ids = [v.nutrient_id for v in body.values]
    if len(ids) != len(set(ids)):
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                            "A nutrient cannot appear twice in one update")
    definitions = {n.nutrient_id: n for n in db.scalars(
        select(NutrientDefinition).where(NutrientDefinition.nutrient_id.in_(ids))
    ).all()}
    for nutrient_id in ids:
        definition = definitions.get(nutrient_id)
        if definition is None:
            raise HTTPException(status.HTTP_404_NOT_FOUND,
                                f"Nutrient definition {nutrient_id} not found")
        if not definition.is_active:
            raise HTTPException(status.HTTP_409_CONFLICT,
                                f"{definition.name} is disabled; existing values are retained")

    try:
        for item in body.values:
            existing = db.get(FoodNutrientValue, (food_id, item.nutrient_id))
            if item.amount is None:
                if existing is not None:
                    db.delete(existing)
            elif existing is None:
                db.add(FoodNutrientValue(
                    food_id=food_id, nutrient_id=item.nutrient_id, amount=item.amount
                ))
            else:
                existing.amount = item.amount
        db.add(AuditLog(
            user_id=admin.user_id,
            action="ADMIN_FOOD_CUSTOM_NUTRIENTS_UPDATED",
            entity_type="food",
            entity_id=food_id,
            description=f"Custom nutrient values for food #{food_id} updated",
        ))
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT,
                            "Custom nutrient update conflicts with another change") from exc
    except Exception:
        db.rollback()
        raise
    return _out(db, food)
