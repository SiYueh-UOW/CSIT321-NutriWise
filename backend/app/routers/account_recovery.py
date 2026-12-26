"""Password recovery: reset codes are never stored or logged in plaintext.

Mailtrap's HTTPS Sandbox API is used when configured. Existing SMTP delivery
remains available for local development; neither method returns codes in HTTP
responses. Sandbox messages never reach recipients' real inboxes.
"""
from datetime import datetime, timedelta, timezone
from email.message import EmailMessage
import hashlib
import hmac
import secrets
import smtplib
import requests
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


def _mailtrap_selected() -> bool:
    # A partially configured Mailtrap provider must not silently fall back to
    # SMTP. This prevents unexpected use of a different delivery channel.
    return bool(settings.mailtrap_api_token or settings.mailtrap_sandbox_id)


def _mail_ready() -> bool:
    if _mailtrap_selected():
        return bool(all((settings.mailtrap_api_token, settings.mailtrap_sandbox_id,
                         settings.mailtrap_from_email)))
    return bool(all((settings.smtp_host, settings.smtp_from_email,
                     settings.smtp_username, settings.smtp_password)))


class MailDeliveryError(Exception):
    """Delivery failed without exposing provider responses or reset codes."""


def _send_code(email: str, code: str) -> None:
    message_body = (
        f'Your NutriWise reset code is {code}. It expires in 10 minutes. '
        'If you did not request this, you can ignore this message.'
    )
    if _mailtrap_selected():
        # Do not send a request to an arbitrary URL from user input. The base
        # URL is an operator-controlled setting, not a request parameter.
        base_url = settings.mailtrap_api_base_url.rstrip('/')
        if base_url != 'https://sandbox.api.mailtrap.io':
            raise MailDeliveryError('Unexpected Mailtrap Sandbox API base URL')
        sandbox_id = settings.mailtrap_sandbox_id
        if not sandbox_id.isdecimal():
            raise MailDeliveryError('Invalid Mailtrap Sandbox ID configuration')
        response = requests.post(
            f'{base_url}/api/send/{sandbox_id}',
            headers={'Authorization': f'Bearer {settings.mailtrap_api_token}'},
            json={
                'from': {'email': settings.mailtrap_from_email, 'name': 'NutriWise'},
                'to': [{'email': email}],
                'subject': 'Your NutriWise password reset code',
                'text': message_body,
            },
            timeout=10,
        )
        response.raise_for_status()
        # Mailtrap normally returns JSON including a success flag. A response
        # declaring failure must never be treated as delivered.
        try:
            result = response.json()
        except ValueError as exc:
            raise MailDeliveryError('Non-JSON response from Mailtrap') from exc
        if not isinstance(result, dict) or result.get('success') is False:
            raise MailDeliveryError('Mailtrap did not accept the message')
        return

    message = EmailMessage()
    message['From'] = settings.smtp_from_email
    message['To'] = email
    message['Subject'] = 'Your NutriWise password reset code'
    message.set_content(message_body)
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
    except (OSError, smtplib.SMTPException, requests.RequestException, MailDeliveryError):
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
