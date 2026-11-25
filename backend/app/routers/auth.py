from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import get_current_user
from ..models import NutritionGoal, Role, User, UserDetails
from ..schemas import LoginIn, RegisterIn, TokenOut, UserOut
from ..security import create_access_token, hash_password, verify_password
from ..timeutil import local_today

router = APIRouter(tags=["auth"])


def user_out(user: User) -> UserOut:
    return UserOut(
        id=user.user_id,
        email=user.email,
        full_name=(user.details.display_name if user.details and user.details.display_name else ""),
        role=user.role.access_type.lower(),
        role_name=user.role.name,
        suspended=user.account_status != "ACTIVE",
    )


@router.post("/auth/register", response_model=UserOut, status_code=status.HTTP_201_CREATED)
def register(body: RegisterIn, db: Session = Depends(get_db)):
    """US#22. Self-registration always creates a regular app user."""
    email = body.email.lower()
    if db.scalar(select(User).where(User.email == email)):
        raise HTTPException(status.HTTP_409_CONFLICT, "An account with this email already exists")

    role = db.scalar(select(Role).where(Role.name == "USER"))
    if role is None:
        raise HTTPException(status.HTTP_500_INTERNAL_SERVER_ERROR,
                            "Role 'USER' is missing. Run nutriwise_roles.sql first.")

    user = User(email=email, password_hash=hash_password(body.password), role_id=role.role_id)
    user.details = UserDetails(display_name=body.full_name)
    # Same defaults the app shows before the user sets their own goals.
    user.goals.append(NutritionGoal(
        calorie_goal_kcal=2000, protein_goal_g=60, water_goal_ml=2000,
        omega3_goal_g=1.6, effective_from=local_today()))
    db.add(user)
    db.commit()
    db.refresh(user)
    return user_out(user)


@router.post("/auth/login", response_model=TokenOut)
def login(body: LoginIn, db: Session = Depends(get_db)):
    """US#1, #20. The role comes from the database, never from the client."""
    user = db.scalar(select(User).where(User.email == body.email.strip().lower()))
    if user is None or not verify_password(body.password, user.password_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid email or password")
    if user.account_status != "ACTIVE" or user.role.status != "ACTIVE":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Account suspended")
    return TokenOut(
        access_token=create_access_token(user.user_id, user.role.access_type),
        user=user_out(user),
    )


@router.get("/users/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)):
    """Used by the app on start-up to restore the session (works for both roles)."""
    return user_out(user)
