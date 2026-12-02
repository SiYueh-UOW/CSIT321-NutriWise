"""Admin-only persisted preferences and safe external API configuration metadata."""
import os
import re
from urllib.parse import urlsplit

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..auth_support_models import AdminNotificationPreference, ApiConfig
from ..database import get_db
from ..deps import require_admin
from ..models import User

router = APIRouter(prefix='/admin', tags=['admin'], dependencies=[Depends(require_admin)])


class PreferencesIn(BaseModel):
    new_registrations: bool = True
    suspicious_activity: bool = True
    flagged_content: bool = True
    system_errors: bool = True
    weekly_summary: bool = False


def _pref_record(db: Session, user_id: int) -> AdminNotificationPreference:
    record = db.get(AdminNotificationPreference, user_id)
    return record or AdminNotificationPreference(user_id=user_id)


@router.get('/notification-preferences', response_model=PreferencesIn)
def get_notification_preferences(db: Session = Depends(get_db), user: User = Depends(require_admin)):
    record = _pref_record(db, user.user_id)
    defaults = PreferencesIn()
    return PreferencesIn.model_validate({
        key: getattr(record, key) if getattr(record, key, None) is not None else getattr(defaults, key)
        for key in PreferencesIn.model_fields
    })


@router.put('/notification-preferences', response_model=PreferencesIn)
def set_notification_preferences(body: PreferencesIn, db: Session = Depends(get_db),
                                 user: User = Depends(require_admin)):
    record = _pref_record(db, user.user_id)
    for key, value in body.model_dump().items():
        setattr(record, key, value)
    db.add(record)
    db.commit()
    return body


class ApiConfigIn(BaseModel):
    base_url: str = Field(min_length=12, max_length=255)
    api_key_env_var: str | None = Field(default=None, max_length=100)
    is_enabled: bool = False


class ApiConfigOut(BaseModel):
    service_name: str
    base_url: str = ''
    api_key_env_var: str | None = None
    is_enabled: bool = False
    key_configured: bool = False
    # Connectivity checks and actual external-service integration not implemented.


def _validate_config(body: ApiConfigIn) -> None:
    parts = urlsplit(body.base_url)
    if parts.scheme != 'https' or not parts.hostname or parts.username or parts.password or parts.fragment:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'A public HTTPS API base URL is required')
    if not re.fullmatch(r'[A-Z][A-Z0-9_]*', body.api_key_env_var or '') and body.api_key_env_var is not None:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, 'API key must be referenced by an environment variable name')


def _output(service: str, cfg: ApiConfig | None) -> ApiConfigOut:
    return ApiConfigOut(service_name=service,
                        base_url=cfg.base_url if cfg else '',
                        api_key_env_var=cfg.api_key_env_var if cfg else None,
                        is_enabled=bool(cfg.is_enabled) if cfg else False,
                        key_configured=bool(cfg and cfg.api_key_env_var and os.getenv(cfg.api_key_env_var)))


@router.get('/external-api-config', response_model=list[ApiConfigOut])
def list_external_configs(db: Session = Depends(get_db)):
    configs = {x.service_name: x for x in db.scalars(select(ApiConfig)
                                                  .where(ApiConfig.service_name.in_(['recipe', 'food'])))}
    return [_output(key, configs.get(key)) for key in ('recipe', 'food')]


@router.put('/external-api-config/{service_name}', response_model=ApiConfigOut)
def set_external_config(service_name: str, body: ApiConfigIn, db: Session = Depends(get_db)):
    if service_name not in ('recipe', 'food'):
        raise HTTPException(status.HTTP_404_NOT_FOUND, 'Unknown external API service')
    _validate_config(body)
    record = db.scalar(select(ApiConfig).where(ApiConfig.service_name == service_name))
    if record is None:
        record = ApiConfig(service_name=service_name, base_url=body.base_url)
    record.base_url = body.base_url
    record.api_key_env_var = body.api_key_env_var
    record.is_enabled = body.is_enabled
    record.last_status = None  # never claim a provider is connected without a live check
    record.last_checked_at = None
    db.add(record)
    db.commit()
    return _output(service_name, record)
