"""SQLAlchemy mapping for NutriWise's existing audit_logs table.

In production, this is ONLY a mapping: it does not create or migrate tables.
Importing it also registers the table with Base.metadata so SQLite tests that
call Base.metadata.create_all() have an audit_logs table available.
"""

from datetime import datetime

from sqlalchemy import BigInteger, DateTime, ForeignKey, Integer, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column

from .database import Base

# BIGINT in MySQL, INTEGER PRIMARY KEY on SQLite so test IDs autoincrement.
BigInt = BigInteger().with_variant(Integer, "sqlite")


class AuditLog(Base):
    __tablename__ = "audit_logs"

    audit_log_id: Mapped[int] = mapped_column(BigInt, primary_key=True, autoincrement=True)
    user_id: Mapped[int | None] = mapped_column(
        BigInt, ForeignKey("users.user_id", ondelete="SET NULL"), nullable=True
    )
    action: Mapped[str] = mapped_column(String(100), nullable=False)
    entity_type: Mapped[str | None] = mapped_column(String(100))
    entity_id: Mapped[int | None] = mapped_column(BigInt)
    description: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, server_default=func.now())
