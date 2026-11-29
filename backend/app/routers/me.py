from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import require_user
from ..models import Allergen, DietaryPreference, NutritionGoal, User, UserDetails
from ..schemas import GoalsIn, GoalsOut, ProfileIn, ProfileOut
from ..security import hash_password, verify_password
from ..timeutil import local_today

router = APIRouter(prefix="/me", tags=["me"], dependencies=[Depends(require_user)])


def _f(x) -> Optional[float]:
    return None if x is None else float(x)


def _profile_out(user: User) -> ProfileOut:
    d = user.details
    h = _f(d.height_cm) if d else None
    w = _f(d.weight_kg) if d else None
    bmi = round(w / ((h / 100) ** 2), 1) if h and w else None  # computed, never stored (US#23)
    dob = d.date_of_birth if d else None
    age = None
    if dob is not None:
        today = local_today()
        age = today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))
    return ProfileOut(email=user.email, display_name=d.display_name if d else None,
                      height_cm=h, weight_kg=w, bmi=bmi,
                      date_of_birth=dob, age_years=age)


@router.get("/profile", response_model=ProfileOut)
def get_profile(user: User = Depends(require_user)):
    return _profile_out(user)


@router.put("/profile", response_model=ProfileOut)
def update_profile(body: ProfileIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#24."""
    if user.details is None:
        user.details = UserDetails()
    data = body.model_dump(exclude_unset=True)
    if "display_name" in data:
        name = data["display_name"]
        if name is not None:
            name = name.strip()
            if not name:
                raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                                    "Display name cannot be blank")
        user.details.display_name = name
    if "date_of_birth" in data:
        dob = data["date_of_birth"]
        if dob is not None:
            today = local_today()
            years = today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))
            if dob > today or years > 120:
                raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                                    "Date of birth must not be in the future or over 120 years ago")
        user.details.date_of_birth = dob
    if "height_cm" in data:
        user.details.height_cm = data["height_cm"]
    if "weight_kg" in data:
        user.details.weight_kg = data["weight_kg"]
    db.commit()
    return _profile_out(user)


class ChangePasswordIn(BaseModel):
    current_password: str = Field(min_length=1)
    new_password: str = Field(min_length=8, max_length=128)


@router.post("/change-password", status_code=status.HTTP_204_NO_CONTENT)
def change_password(
    body: ChangePasswordIn,
    db: Session = Depends(get_db),
    user: User = Depends(require_user),
):
    """Change the signed-in user's password after verifying the old one.

    Do not include either password in API responses, audit descriptions, or
    log messages. Changing the password increments token_version, immediately
    revoking existing sessions on all devices. Flutter clears its local token.
    """
    if not verify_password(body.current_password, user.password_hash):
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Current password is incorrect")
    if len(body.new_password.encode("utf-8")) > 72:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                            "New password exceeds the supported 72-byte limit")
    if verify_password(body.new_password, user.password_hash):
        raise HTTPException(status.HTTP_400_BAD_REQUEST,
                            "New password must differ from the current password")
    user.password_hash = hash_password(body.new_password)
    user.token_version += 1
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("", status_code=status.HTTP_204_NO_CONTENT)
def delete_account(db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#25. Removes the user and their logs, goals and details."""
    db.delete(user)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


def current_goal(db: Session, user_id: int, day: date) -> Optional[NutritionGoal]:
    return db.scalar(
        select(NutritionGoal)
        .where(NutritionGoal.user_id == user_id, NutritionGoal.effective_from <= day)
        .order_by(NutritionGoal.effective_from.desc())
        .limit(1)
    )


def goals_out(db: Session, user: User, day: date) -> GoalsOut:
    g = current_goal(db, user.user_id, day)
    return GoalsOut(
        calories=int(g.calorie_goal_kcal) if g and g.calorie_goal_kcal else 2000,
        protein_g=int(g.protein_goal_g) if g and g.protein_goal_g else 60,
        water_ml=int(g.water_goal_ml) if g and g.water_goal_ml else 2000,
        omega3_g=_f(g.omega3_goal_g) if g else None,
        omega6_g=_f(g.omega6_goal_g) if g else None,
        diets=sorted(p.name for p in user.diets),
        allergies=sorted(a.name for a in user.allergies),
    )


@router.get("/goals", response_model=GoalsOut)
def get_goals(db: Session = Depends(get_db), user: User = Depends(require_user)):
    return goals_out(db, user, local_today())


@router.put("/goals", response_model=GoalsOut)
def update_goals(body: GoalsIn, db: Session = Depends(get_db), user: User = Depends(require_user)):
    """US#27-31. Goals are kept per effective date, so today's row is updated or created."""
    diets = list(db.scalars(select(DietaryPreference).where(DietaryPreference.name.in_(body.diets))))
    allergies = list(db.scalars(select(Allergen).where(Allergen.name.in_(body.allergies))))
    unknown = (set(body.diets) - {d.name for d in diets}) | (set(body.allergies) - {a.name for a in allergies})
    if unknown:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, f"Unknown option(s): {', '.join(sorted(unknown))}")

    today = local_today()
    previous = current_goal(db, user.user_id, today)
    row = db.scalar(select(NutritionGoal).where(
        NutritionGoal.user_id == user.user_id, NutritionGoal.effective_from == today))
    if row is None:
        row = NutritionGoal(
            user_id=user.user_id, effective_from=today,
            omega3_goal_g=previous.omega3_goal_g if previous else None,
            omega6_goal_g=previous.omega6_goal_g if previous else None)
        db.add(row)
    row.calorie_goal_kcal = body.calories
    row.protein_goal_g = body.protein_g
    row.water_goal_ml = body.water_ml

    user.diets = diets
    user.allergies = allergies
    db.commit()
    return goals_out(db, user, today)
