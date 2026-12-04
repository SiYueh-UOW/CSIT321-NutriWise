"""Google ID token login: verify with Google, never trust client-asserted emails.

Existing local-email accounts are deliberately NOT linked just by a Google email
claim. Sign into that account first, then call /auth/google/link.
"""
import secrets

from fastapi import APIRouter, Depends, HTTPException, status
from google.auth.transport import requests as google_requests
from google.oauth2 import id_token
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from ..auth_support_models import GoogleIdentity
from ..config import settings
from ..database import get_db
from ..deps import get_current_user
from ..models import NutritionGoal, Role, User, UserDetails
from ..schemas import TokenOut
from ..security import create_access_token, hash_password
from ..timeutil import local_today
from .auth import user_out

router = APIRouter(prefix='/auth', tags=['auth'])


class GoogleTokenIn(BaseModel):
    id_token: str = Field(min_length=10, max_length=10000)


def _verify_google_token(raw: str) -> dict:
    if not settings.google_client_id:
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, 'Google login is not configured')
    try:
        data = id_token.verify_oauth2_token(raw, google_requests.Request(), settings.google_client_id)
    except Exception as ex:
        # Do not log the token or include third-party errors in client responses.
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, 'Invalid Google identity token') from ex
    if data.get('iss') not in ('accounts.google.com', 'https://accounts.google.com'):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, 'Invalid Google issuer')
    if not data.get('sub') or data.get('email_verified') is not True or not data.get('email'):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, 'Verified Google identity required')
    return data


def _issue(user: User) -> TokenOut:
    return TokenOut(access_token=create_access_token(user.user_id, user.role.access_type,
                                                    token_version=user.token_version), user=user_out(user))


@router.post('/google', response_model=TokenOut)
def google_login(body: GoogleTokenIn, db: Session = Depends(get_db)):
    data = _verify_google_token(body.id_token)
    sub = str(data['sub'])
    identity = db.get(GoogleIdentity, sub)
    if identity is not None:
        user = db.get(User, identity.user_id)
        if user is None or user.account_status != 'ACTIVE' or user.role.status != 'ACTIVE':
            raise HTTPException(status.HTTP_403_FORBIDDEN, 'Account suspended')
        return _issue(user)
    email = str(data['email']).strip().lower()
    if db.scalar(select(User).where(User.email == email)) is not None:
        raise HTTPException(status.HTTP_409_CONFLICT,
                            'An account already uses this email. Sign in with its password and link Google first.')
    role = db.scalar(select(Role).where(Role.name == 'USER', Role.access_type == 'USER'))
    if role is None:
        raise HTTPException(status.HTTP_500_INTERNAL_SERVER_ERROR, 'User role not configured')
    user = User(email=email, role_id=role.role_id,
                # Provider-created user has no known local password; reset-by-email can set one.
                password_hash=hash_password(secrets.token_urlsafe(48)))
    user.details = UserDetails(display_name=str(data.get('name', ''))[:100])
    user.goals.append(NutritionGoal(calorie_goal_kcal=2000, protein_goal_g=60,
                                    water_goal_ml=2000, omega3_goal_g=1.6,
                                    effective_from=local_today()))
    try:
        db.add(user)
        db.flush()
        db.add(GoogleIdentity(google_sub=sub, user_id=user.user_id))
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, 'Google account creation conflict')
    db.refresh(user)
    return _issue(user)


@router.post('/google/link', status_code=status.HTTP_204_NO_CONTENT)
def google_link(body: GoogleTokenIn, db: Session = Depends(get_db),
                user: User = Depends(get_current_user)):
    """Explicit account linking requires valid NutriWise bearer credentials."""
    data = _verify_google_token(body.id_token)
    sub = str(data['sub'])
    if db.get(GoogleIdentity, sub) is not None:
        raise HTTPException(status.HTTP_409_CONFLICT, 'Google identity already linked')
    if db.scalar(select(GoogleIdentity).where(GoogleIdentity.user_id == user.user_id)) is not None:
        raise HTTPException(status.HTTP_409_CONFLICT, 'This account already has a Google identity')
    # Linking should not be used to overwrite another user's identity.
    try:
        db.add(GoogleIdentity(google_sub=sub, user_id=user.user_id))
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status.HTTP_409_CONFLICT, 'Google identity already linked')
    return None
