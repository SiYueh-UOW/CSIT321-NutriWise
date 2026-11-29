"""App-user custom nutrient goals, separately saved from legacy goals.

The current day is determined by the configured application time zone.
Updates affect today onward; querying past days resolves the historical goal.
"""
from datetime import date
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..custom_nutrient_goal_model import UserCustomNutrientGoal
from ..database import get_db
from ..deps import require_user
from ..models import User
from ..nutrient_models import NutrientDefinition
from ..timeutil import local_today

router = APIRouter(prefix="/me/custom-nutrient-goals", tags=["me"], dependencies=[Depends(require_user)])


class CustomGoalOut(BaseModel):
    nutrient_id: int
    code: str
    name: str
    unit: str
    is_active: bool
    target_amount: float | None


class GoalValueIn(BaseModel):
    nutrient_id: int = Field(gt=0)
    # Null clears a target; zero/negative targets are not meaningful.
    target_amount: Decimal | None = Field(
        default=None, gt=0, le=1000000, max_digits=12, decimal_places=4
    )


class CustomGoalUpdate(BaseModel):
    values: list[GoalValueIn] = Field(min_length=1, max_length=200)


def effective_targets(db: Session, user_id: int, day: date) -> dict[int, Decimal | None]:
    """Most recent goal for each nutrient as of day (including null tombstones).

    Explicit user_id filter prevents cross-account goal leakage. Values are
    independent of food-log snapshots and the current food catalogue.
    """
    entries = db.scalars(
        select(UserCustomNutrientGoal)
        .where(
            UserCustomNutrientGoal.user_id == user_id,
            UserCustomNutrientGoal.effective_from <= day,
        )
        .order_by(UserCustomNutrientGoal.effective_from.desc())
    ).all()
    effective: dict[int, Decimal | None] = {}
    for entry in entries:
        if entry.nutrient_id not in effective:
            effective[entry.nutrient_id] = entry.target_amount
    return effective


def goals_for_day(db: Session, user_id: int, day: date) -> list[CustomGoalOut]:
    targets = effective_targets(db, user_id, day)
    definitions = db.scalars(
        select(NutrientDefinition)
        .where(NutrientDefinition.is_active.is_(True))
        .order_by(NutrientDefinition.name, NutrientDefinition.nutrient_id)
    ).all()
    return [
        CustomGoalOut(
            nutrient_id=definition.nutrient_id,
            code=definition.code,
            name=definition.name,
            unit=definition.unit,
            is_active=True,
            target_amount=float(targets[definition.nutrient_id])
            if targets.get(definition.nutrient_id) is not None else None,
        )
        for definition in definitions
    ]


@router.get("", response_model=list[CustomGoalOut])
def read_custom_goals(
    day: date | None = Query(None), db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    return goals_for_day(db, user.user_id, day or local_today())


@router.put("", response_model=list[CustomGoalOut])
def save_custom_goals(
    body: CustomGoalUpdate, db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    ids = [entry.nutrient_id for entry in body.values]
    if len(ids) != len(set(ids)):
        raise HTTPException(400, "Duplicate nutrient_id in request")
    definitions = {
        d.nutrient_id: d for d in db.scalars(
            select(NutrientDefinition).where(NutrientDefinition.nutrient_id.in_(ids))
        )
    }
    if len(definitions) != len(ids):
        raise HTTPException(404, "One or more nutrient definitions do not exist")
    if any(not d.is_active for d in definitions.values()):
        raise HTTPException(400, "Inactive nutrients cannot have their targets edited")

    today = local_today()
    for value in body.values:
        key = (user.user_id, value.nutrient_id, today)
        row = db.get(UserCustomNutrientGoal, key)
        if row is None:
            row = UserCustomNutrientGoal(
                user_id=user.user_id,
                nutrient_id=value.nutrient_id,
                effective_from=today,
            )
            db.add(row)
        row.target_amount = value.target_amount
    db.commit()
    return goals_for_day(db, user.user_id, today)
