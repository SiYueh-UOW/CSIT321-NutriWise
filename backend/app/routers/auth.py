"""NutriWise registration, login, user session and authentication auditing."""

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..audit_log_model import AuditLog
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


def _record_login_event(
    db: Session, *, action: str, user_id: int | None, description: str
) -> None:
    """Persist a login audit entry before responding to the caller.

    An incorrect password does NOT prove who initiated the attempt, so failed
    credential checks use a NULL user_id (and NULL entity_id). Do not place
    email addresses, raw passwords, tokens, or request data in the description.

    The session starts a transaction when it queries the user. Explicitly
    commit the event *before* returning 401/403; otherwise a normal dependency
    cleanup would roll back the failed-login record.
    """
    db.add(AuditLog(
        user_id=user_id,
        action=action,
        entity_type="authentication",
        entity_id=user_id,
        description=description,
    ))
    try:
        db.commit()
    except Exception:
        db.rollback()
        # Fail closed rather than returning a successful login whose required
        # audit event could not be persisted. Investigate DB errors in logs.
        raise


@router.post("/auth/register", response_model=UserOut, status_code=status.HTTP_201_CREATED)
def register(body: RegisterIn, db: Session = Depends(get_db)):
    """US#22. Self-registration always creates a regular app user."""
    email = body.email.lower()
    if len(body.password.encode("utf-8")) > 72:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY,
                            "Password exceeds the supported 72-byte limit")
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
    """US#1, #20. Database-defined role and persistent auth audit events."""
    # Do not write the supplied email or password into any log.
    user = db.scalar(select(User).where(User.email == body.email.strip().lower()))

    if user is None or not verify_password(body.password, user.password_hash):
        _record_login_event(
            db,
            action="AUTH_LOGIN_FAILED",
            user_id=None,  # Never attribute an unverified attempt to an account.
            description="Login rejected: invalid credentials",
        )
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid email or password")

    if user.account_status != "ACTIVE" or user.role.status != "ACTIVE":
        _record_login_event(
            db,
            action="AUTH_LOGIN_FAILED_SUSPENDED",
            user_id=user.user_id,  # Password verified; account identity is known.
            description="Login blocked: account or role suspended",
        )
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Account suspended")

    # Construct the response before writing the success event. Only an actual
    # successful, token-issuing login should be recorded as AUTH_LOGIN_SUCCESS.
    response = TokenOut(
        access_token=create_access_token(user.user_id, user.role.access_type, token_version=user.token_version),
        user=user_out(user),
    )
    _record_login_event(
        db,
        action="AUTH_LOGIN_SUCCESS",
        user_id=user.user_id,
        description="Successful login",
    )
    return response


@router.get("/users/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)):
    """Restore the current authenticated session (both roles)."""
    return user_out(user)


@router.post("/auth/logout-all", status_code=status.HTTP_204_NO_CONTENT)
def logout_all(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """Revoke all existing access tokens for the signed-in account.

    Incrementing token_version makes this token and all other older JWTs
    unusable immediately. A subsequent login issues a new version.
    Supports both USER and ADMIN roles.
    """
    user.token_version += 1
    db.add(AuditLog(
        user_id=user.user_id,
        action="AUTH_LOGOUT_ALL",
        entity_type="authentication",
        entity_id=user.user_id,
        description="All account sessions revoked",
    ))
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
