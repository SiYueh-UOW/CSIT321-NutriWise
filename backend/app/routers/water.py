from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, Query, Response, status
from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_user
from ..models import User, WaterLog
from ..schemas import WaterDayOut, WaterEntryOut, WaterIn
from ..timeutil import day_bounds, local_now, local_today

router = APIRouter(prefix="/water", tags=["water"], dependencies=[Depends(require_user)])


def _entry(w: WaterLog) -> WaterEntryOut:
    return WaterEntryOut(id=w.water_log_id, amount_ml=w.amount_ml, logged_at=w.logged_at)


@router.get("", response_model=WaterDayOut)
def get_day(day: Optional[date] = Query(None), db: Session = Depends(get_db),
            user: User = Depends(require_user)):
    """US#51."""
    d = day or local_today()
    lo, hi = day_bounds(d, d)
    rows = list(db.scalars(select(WaterLog).where(
        WaterLog.user_id == user.user_id, WaterLog.logged_at >= lo, WaterLog.logged_at < hi
    ).order_by(WaterLog.logged_at)))
    return WaterDayOut(day=d, total_ml=sum(r.amount_ml for r in rows), entries=[_entry(r) for r in rows])


@router.post("", response_model=WaterEntryOut, status_code=status.HTTP_201_CREATED)
def add_water(body: WaterIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#50."""
    row = WaterLog(user_id=user.user_id, amount_ml=body.amount_ml, logged_at=local_now())
    db.add(row)
    db.commit()
    db.refresh(row)
    return _entry(row)


@router.delete("", status_code=status.HTTP_204_NO_CONTENT)
def reset_day(day: Optional[date] = Query(None), db: Session = Depends(get_db),
              user: User = Depends(require_user)):
    """The Reset button on the dashboard."""
    d = day or local_today()
    lo, hi = day_bounds(d, d)
    db.execute(delete(WaterLog).where(
        WaterLog.user_id == user.user_id, WaterLog.logged_at >= lo, WaterLog.logged_at < hi))
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
