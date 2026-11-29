"""Daily summaries and reports, including historical custom nutrient snapshots.

Phase 2B.3 is additive: legacy totals and endpoint URLs remain unchanged.
Unknown custom nutrient values are NOT converted to zero. Disabled custom
nutrients remain in historical reports when saved snapshots exist.
"""
from collections import defaultdict
from datetime import date, timedelta
from decimal import Decimal
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from .custom_nutrient_goals import CustomGoalOut, goals_for_day
from ..deps import require_user
from ..models import FoodLog, User, WaterLog
from ..nutrient_models import FoodLogNutrientValue, NutrientDefinition
from ..schemas import Contributor, DayTotals, SummaryOut
from ..timeutil import day_bounds, local_today
from .me import goals_out

router = APIRouter(tags=["summary & reports"], dependencies=[Depends(require_user)])


class CustomNutrientTotal(BaseModel):
    nutrient_id: int
    code: str
    name: str
    unit: str
    amount: float  # Sum of KNOWN saved snapshots, not an estimated total
    is_active: bool
    recorded_food_logs: int  # Food logs with a saved value for this nutrient
    total_food_logs: int  # All food logs for this day, including unknown values


class SummaryWithCustom(SummaryOut):
    food_log_count: int = 0
    custom_nutrients: list[CustomNutrientTotal] = Field(default_factory=list)
    custom_nutrient_goals: list[CustomGoalOut] = Field(default_factory=list)


class DayTotalsWithCustom(DayTotals):
    food_log_count: int = 0
    custom_nutrients: list[CustomNutrientTotal] = Field(default_factory=list)


def _logs(db: Session, user: User, start: date, end: date) -> list[FoodLog]:
    lo, hi = day_bounds(start, end)
    return list(db.scalars(
        select(FoodLog).options(selectinload(FoodLog.food))
        .where(FoodLog.user_id == user.user_id, FoodLog.logged_at >= lo, FoodLog.logged_at < hi)))


def _water(db: Session, user: User, start: date, end: date) -> list[WaterLog]:
    lo, hi = day_bounds(start, end)
    return list(db.scalars(select(WaterLog).where(
        WaterLog.user_id == user.user_id, WaterLog.logged_at >= lo, WaterLog.logged_at < hi)))


def _top(logs: list[FoodLog], pick, n: int = 3) -> list[Contributor]:
    totals: dict[str, float] = defaultdict(float)
    for log in logs:
        name = log.food.name if log.food else (log.custom_food_name or "Custom food")
        totals[name] += float(pick(log) or 0)
    ranked = sorted(((k, v) for k, v in totals.items() if v > 0), key=lambda kv: -kv[1])[:n]
    return [Contributor(food_name=k, grams=round(v, 2)) for k, v in ranked]


def _custom_by_day(db: Session, logs: list[FoodLog]) -> dict[date, list[CustomNutrientTotal]]:
    """Batch-load ONLY this user's log IDs; no catalogue lookup or N+1 calls.

    Each stored row means a known value, including explicitly known zero.
    Logs without a row are unknown, and are not added as artificial zeroes.
    No active-only filter: historical disabled nutrients remain reportable.
    """
    if not logs:
        return {}
    log_days = {log.food_log_id: log.logged_at.date() for log in logs}
    day_counts: dict[date, int] = defaultdict(int)
    for log in logs:
        day_counts[log.logged_at.date()] += 1

    rows = db.execute(
        select(FoodLogNutrientValue, NutrientDefinition)
        .join(NutrientDefinition,
              NutrientDefinition.nutrient_id == FoodLogNutrientValue.nutrient_id)
        .where(FoodLogNutrientValue.food_log_id.in_(list(log_days)))
        .order_by(NutrientDefinition.nutrient_id)
    ).all()
    grouped: dict[tuple[date, int], dict] = {}
    for saved, definition in rows:
        day = log_days.get(saved.food_log_id)
        if day is None:
            continue
        key = (day, definition.nutrient_id)
        entry = grouped.setdefault(key, {
            "nutrient_id": definition.nutrient_id,
            "code": definition.code,
            "name": definition.name,
            "unit": definition.unit,
            "amount": Decimal("0"),
            "is_active": bool(definition.is_active),
            "recorded_food_logs": 0,
            "total_food_logs": day_counts[day],
        })
        entry["amount"] += Decimal(saved.amount)
        entry["recorded_food_logs"] += 1

    by_day: dict[date, list[CustomNutrientTotal]] = defaultdict(list)
    for (day, _nutrient_id), data in sorted(grouped.items()):
        by_day[day].append(CustomNutrientTotal(**data))
    return dict(by_day)


@router.get("/summary", response_model=SummaryWithCustom)
def daily_summary(day: Optional[date] = Query(None), db: Session = Depends(get_db),
                  user: User = Depends(require_user)):
    """US#42-51 daily totals plus custom nutrients with coverage metadata."""
    d = day or local_today()
    logs = _logs(db, user, d, d)
    custom = _custom_by_day(db, logs)
    return SummaryWithCustom(
        day=d,
        calories_kcal=round(sum(float(l.calories_kcal) for l in logs), 2),
        protein_g=round(sum(float(l.protein_g) for l in logs), 3),
        omega3_g=round(sum(float(l.omega3_g or 0) for l in logs), 3),
        omega6_g=round(sum(float(l.omega6_g or 0) for l in logs), 3),
        water_ml=sum(w.amount_ml for w in _water(db, user, d, d)),
        omega3_sources=_top(logs, lambda l: l.omega3_g),
        omega6_sources=_top(logs, lambda l: l.omega6_g),
        goals=goals_out(db, user, d),
        food_log_count=len(logs),
        custom_nutrients=custom.get(d, []),
        custom_nutrient_goals=[g for g in goals_for_day(db, user.user_id, d)
                               if g.target_amount is not None],
    )


@router.get("/reports/daily-totals", response_model=list[DayTotalsWithCustom])
def daily_totals(start: date, end: date, db: Session = Depends(get_db),
                 user: User = Depends(require_user)):
    """US#67-74: one record per day, including optional custom nutrient sums."""
    if end < start:
        raise HTTPException(400, "end must not be before start")
    if (end - start).days > 366:
        raise HTTPException(400, "Range too large (max 366 days)")

    def empty_day():
        return {"calories_kcal": 0.0, "protein_g": 0.0,
                "omega3_g": 0.0, "omega6_g": 0.0, "water_ml": 0,
                "food_log_count": 0}

    by_day: dict[date, dict[str, float]] = defaultdict(empty_day)
    logs = _logs(db, user, start, end)
    custom = _custom_by_day(db, logs)
    for log in logs:
        totals = by_day[log.logged_at.date()]
        totals["calories_kcal"] += float(log.calories_kcal)
        totals["protein_g"] += float(log.protein_g)
        totals["omega3_g"] += float(log.omega3_g or 0)
        totals["omega6_g"] += float(log.omega6_g or 0)
        totals["food_log_count"] += 1
    for water in _water(db, user, start, end):
        by_day[water.logged_at.date()]["water_ml"] += water.amount_ml

    output = []
    d = start
    while d <= end:
        totals = by_day.get(d, empty_day())
        output.append(DayTotalsWithCustom(
            day=d, calories_kcal=round(totals["calories_kcal"], 2),
            protein_g=round(totals["protein_g"], 3),
            omega3_g=round(totals["omega3_g"], 3),
            omega6_g=round(totals["omega6_g"], 3),
            water_ml=int(totals["water_ml"]),
            food_log_count=int(totals["food_log_count"]),
            custom_nutrients=custom.get(d, []),
        ))
        d += timedelta(days=1)
    return output
