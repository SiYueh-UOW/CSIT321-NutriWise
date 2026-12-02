"""Password recovery: code is never stored or logged in plaintext.

A configured SMTP server is required; this module intentionally never returns
reset codes in HTTP responses or prints them to application logs.
"""
from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
import hashlib
import hmac
import secrets
import smtplib

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..auth_support_models import PasswordResetToken, ResetCodeAttempt
from ..config import settings
from ..database import get_db
from ..models import User
from ..security import hash_password

router = APIRouter(prefix='/auth', tags=['auth'])
CODE_TTL_MINUTES = 10


def _now() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


def _code_hash(code: str, user_id: int) -> str:
    text = f'{user_id}:{code}'.encode('utf-8')
    return hmac.new(settings.jwt_secret.encode('utf-8'), text, hashlib.sha256).hexdigest()


def _mail_ready() -> bool:
    return all((settings.smtp_host, settings.smtp_from_email,
                settings.smtp_username, settings.smtp_password))


def _send_code(email: str, code: str) -> None:
    message = EmailMessage()
    message['From'] = settings.smtp_from_email
    message['To'] = email
    message['Subject'] = 'Your NutriWise password reset code'
    message.set_content(f'Your NutriWise reset code is {code}. It expires in 10 minutes. '
                        'If you did not request this, you can ignore this message.')
    if settings.smtp_port == 465:
        with smtplib.SMTP_SSL(settings.smtp_host, settings.smtp_port, timeout=10) as smtp:
            smtp.login(settings.smtp_username, settings.smtp_password)
            smtp.send_message(message)
    else:
        with smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=10) as smtp:
            smtp.starttls()  # STARTTLS is mandatory; no plaintext fallback
            smtp.login(settings.smtp_username, settings.smtp_password)
            smtp.send_message(message)


class ForgotPasswordIn(BaseModel):
    email: EmailStr


class VerifyResetCodeIn(BaseModel):
    email: EmailStr
    code: str = Field(pattern=r'^\d{6}$')


class ResetPasswordIn(VerifyResetCodeIn):
    new_password: str = Field(min_length=8, max_length=128)


def _latest(db: Session, user_id: int) -> PasswordResetToken | None:
    return db.scalar(select(PasswordResetToken)
                     .where(PasswordResetToken.user_id == user_id)
                     .order_by(PasswordResetToken.token_id.desc()).limit(1))


def _lookup_valid(db: Session, email: str, code: str) -> tuple[User, PasswordResetToken] | None:
    user = db.scalar(select(User).where(User.email == email.strip().lower()))
    if user is None or user.account_status != 'ACTIVE':
        return None
    record = _latest(db, user.user_id)
    if record is None or record.used_at is not None or record.expires_at <= _now():
        return None
    attempts = db.get(ResetCodeAttempt, record.token_id)
    if attempts is not None and attempts.attempts >= 5:
        return None
    if not hmac.compare_digest(record.token_hash, _code_hash(code, user.user_id)):
        if attempts is None:
            attempts = ResetCodeAttempt(token_id=record.token_id, attempts=0)
        attempts.attempts += 1
        db.add(attempts)
        db.commit()
        return None
    return user, record


@router.post('/forgot-password')
def forgot_password(body: ForgotPasswordIn, db: Session = Depends(get_db)):
    if not _mail_ready():
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE,
                            'Password recovery email is not configured')
    # Identical success message for known and unknown addresses.
    response = {'message': 'If the account exists, a reset code will be sent.'}
    user = db.scalar(select(User).where(User.email == body.email.lower()))
    if user is None or user.account_status != 'ACTIVE':
        return response
    recent = _latest(db, user.user_id)
    if recent is not None and recent.created_at is not None and recent.created_at > _now() - timedelta(seconds=60):
        return response  # resend cooldown, no user enumeration
    code = f'{secrets.randbelow(1000000):06d}'
    if recent is not None and recent.used_at is None:
        recent.used_at = _now()  # older code cannot be reused
    record = PasswordResetToken(user_id=user.user_id, token_hash=_code_hash(code, user.user_id),
                                expires_at=_now() + timedelta(minutes=CODE_TTL_MINUTES))
    db.add(record)
    db.commit()
    try:
        _send_code(user.email, code)
    except (OSError, smtplib.SMTPException):
        db.delete(record)
        db.commit()
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, 'Email delivery unavailable')
    return response


@router.post('/verify-reset-code')
def verify_reset_code(body: VerifyResetCodeIn, db: Session = Depends(get_db)):
    if _lookup_valid(db, body.email, body.code) is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, 'Invalid or expired reset code')
    return {'valid': True}


@router.post('/reset-password', status_code=status.HTTP_204_NO_CONTENT)
def reset_password(body: ResetPasswordIn, db: Session = Depends(get_db)):
    if len(body.new_password.encode('utf-8')) > 72:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'Password exceeds 72 bytes')
    match = _lookup_valid(db, body.email, body.code)
    if match is None:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, 'Invalid or expired reset code')
    user, record = match
    record.used_at = _now()
    user.password_hash = hash_password(body.new_password)
    user.token_version += 1
    # All outstanding codes for the same account become unusable.
    db.commit()
    return None
