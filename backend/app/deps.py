import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from .database import get_db
from .models import User
from .security import decode_access_token

bearer = HTTPBearer(auto_error=False)


def get_current_user(
    creds: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> User:
    if creds is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Not authenticated")
    try:
        payload = decode_access_token(creds.credentials)
        user_id = int(payload["sub"])
    except (jwt.PyJWTError, KeyError, ValueError):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid or expired token")

    # Re-check the database on every request so suspending an account or a role
    # takes effect immediately, not when the token expires.
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Account no longer exists")
    if user.account_status != "ACTIVE" or user.role.status != "ACTIVE":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Account suspended")
    return user


def require_admin(user: User = Depends(get_current_user)) -> User:
    if user.role.access_type != "ADMIN":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Admin access required")
    return user


def require_user(user: User = Depends(get_current_user)) -> User:
    if user.role.access_type != "USER":
        raise HTTPException(status.HTTP_403_FORBIDDEN, "App user access required")
    return user
