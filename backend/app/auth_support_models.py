"""Existing password-reset and API-config tables, plus additive admin/Google tables."""
from datetime import datetime
from sqlalchemy import Boolean, DateTime, ForeignKey, Integer, String, func
from sqlalchemy.orm import Mapped, mapped_column
from .database import Base
from .models import BigInt


class PasswordResetToken(Base):
    __tablename__ = 'password_reset_tokens'  # from nutriwise_additions.sql
    token_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey('users.user_id', ondelete='CASCADE'))
    token_hash: Mapped[str] = mapped_column(String(64), unique=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    used_at: Mapped[datetime | None] = mapped_column(DateTime)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, server_default=func.now())


class ApiConfig(Base):
    __tablename__ = 'api_configs'  # from nutriwise_additions.sql
    api_config_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    service_name: Mapped[str] = mapped_column(String(100), unique=True)
    base_url: Mapped[str] = mapped_column(String(255))
    api_key_env_var: Mapped[str | None] = mapped_column(String(100))
    is_enabled: Mapped[bool] = mapped_column(Boolean, default=False)
    last_checked_at: Mapped[datetime | None] = mapped_column(DateTime)
    last_status: Mapped[str | None] = mapped_column(String(30))


class AdminNotificationPreference(Base):
    __tablename__ = 'admin_notification_preferences'
    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey('users.user_id', ondelete='CASCADE'), primary_key=True)
    new_registrations: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    suspicious_activity: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    flagged_content: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    system_errors: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    weekly_summary: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)


class GoogleIdentity(Base):
    __tablename__ = 'google_identities'
    google_sub: Mapped[str] = mapped_column(String(255), primary_key=True)
    user_id: Mapped[int] = mapped_column(BigInt, ForeignKey('users.user_id', ondelete='CASCADE'), unique=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, server_default=func.now())


class ResetCodeAttempt(Base):
    __tablename__ = 'reset_code_attempts'
    token_id: Mapped[int] = mapped_column(BigInt, ForeignKey('password_reset_tokens.token_id', ondelete='CASCADE'), primary_key=True)
    attempts: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
