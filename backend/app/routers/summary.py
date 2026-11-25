from collections import defaultdict
from datetime import date, timedelta
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..deps import require_user
from ..models import FoodLog, User, WaterLog
from ..schemas import Contributor, DayTotals, SummaryOut
from ..timeutil import day_bounds, local_today
from .me import goals_out

router = APIRouter(tags=["summary & reports"], dependencies=[Depends(require_user)])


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
    for l in logs:
        name = l.food.name if l.food else (l.custom_food_name or "Custom food")
        totals[name] += float(pick(l) or 0)
    ranked = sorted(((k, v) for k, v in totals.items() if v > 0), key=lambda kv: -kv[1])[:n]
    return [Contributor(food_name=k, grams=round(v, 2)) for k, v in ranked]


@router.get("/summary", response_model=SummaryOut)
def daily_summary(day: Optional[date] = Query(None), db: Session = Depends(get_db),
                  user: User = Depends(require_user)):
    """US#42-51: everything the dashboard needs in one call."""
    d = day or local_today()
    logs = _logs(db, user, d, d)
    return SummaryOut(
        day=d,
        calories_kcal=round(sum(float(l.calories_kcal) for l in logs), 2),
        protein_g=round(sum(float(l.protein_g) for l in logs), 3),
        omega3_g=round(sum(float(l.omega3_g or 0) for l in logs), 3),
        omega6_g=round(sum(float(l.omega6_g or 0) for l in logs), 3),
        water_ml=sum(w.amount_ml for w in _water(db, user, d, d)),
        omega3_sources=_top(logs, lambda l: l.omega3_g),
        omega6_sources=_top(logs, lambda l: l.omega6_g),
        goals=goals_out(db, user, d),
    )


@router.get("/reports/daily-totals", response_model=list[DayTotals])
def daily_totals(start: date, end: date, db: Session = Depends(get_db),
                 user: User = Depends(require_user)):
    """US#67-74: one row per day (zeros for empty days) for the weekly/monthly charts."""
    if end < start:
        raise HTTPException(400, "end must not be before start")
    if (end - start).days > 366:
        raise HTTPException(400, "Range too large (max 366 days)")

    by_day: dict[date, dict[str, float]] = defaultdict(
        lambda: {"calories_kcal": 0.0, "protein_g": 0.0, "omega3_g": 0.0, "omega6_g": 0.0, "water_ml": 0})
    for l in _logs(db, user, start, end):
        t = by_day[l.logged_at.date()]
        t["calories_kcal"] += float(l.calories_kcal)
        t["protein_g"] += float(l.protein_g)
        t["omega3_g"] += float(l.omega3_g or 0)
        t["omega6_g"] += float(l.omega6_g or 0)
    for w in _water(db, user, start, end):
        by_day[w.logged_at.date()]["water_ml"] += w.amount_ml

    out = []
    d = start
    while d <= end:
        t = by_day.get(d, {"calories_kcal": 0.0, "protein_g": 0.0, "omega3_g": 0.0, "omega6_g": 0.0, "water_ml": 0})
        out.append(DayTotals(day=d, calories_kcal=round(t["calories_kcal"], 2), protein_g=round(t["protein_g"], 3),
                             omega3_g=round(t["omega3_g"], 3), omega6_g=round(t["omega6_g"], 3),
                             water_ml=int(t["water_ml"])))
        d += timedelta(days=1)
    return out
